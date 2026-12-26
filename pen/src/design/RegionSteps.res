open EpureVitest

// Steps for Region.feature: a pad with no view, and frames that the test gives.

given("a narrow pad with a floating tray", ({step}) => {
  // 400 px wide and 800 high.
  let (width, height) = (400., 800.)
  let make = (~mobile) => {
    let pad = Pad.make(~wet=true, ~mobile)
    pad.pane = {width, height}
    pad.fits({width, height})
    pad.trayHidden = false
    pad
  }
  let pad = ref(make(~mobile=false))
  let boxOf = (text): Ink.bounds =>
    switch Fixture.points(text->String.replaceRegExp(/[()]/g, "")) {
    | [a, b] => {left: a.x, top: a.y, right: b.x, bottom: b.y}
    | _ => JsError.throwWithMessage("a region has two corners")
    }
  let frames = ref((boxOf("(0,0) (1,1)"), boxOf("(0,0) (1,1)")))
  let answer = ref(None)
  let opens = () => {
    let (close, whole) = frames.contents
    pad.contents->Region.opens(~frame=kind => kind == Whole ? whole : close, ~ends=box => answer := Some(box))
  }
  let zone = () => (pad.contents.region->Option.getOrThrow(~message="no region is open")).zone
  let near = (a: Ink.bounds, b: Ink.bounds) => {
    expect(a.left).toBeCloseTo(b.left, ~digits=6)
    expect(a.top).toBeCloseTo(b.top, ~digits=6)
    expect(a.right).toBeCloseTo(b.right, ~digits=6)
    expect(a.bottom).toBeCloseTo(b.bottom, ~digits=6)
  }
  let at = (id, (x, y)) => Fixture.pointer(~id, ~kind=Touch, ~x, ~y)
  let two = text => {
    let {left, top, right, bottom} = boxOf(text)
    ((left, top), (right, bottom))
  }
  let takes = event => Region.takes(pad.contents, event)

  step("the close frame is {string}, and the whole one {string}", (close, whole) =>
    frames := (boxOf(close), boxOf(whole))
  )
  step("the region of the preview opens", opens)
  step("the tray of the pen was hidden", () => pad.contents.trayHidden = true)
  step("the tray is docked", () => {
    pad := make(~mobile=true)
    opens()
  })
  step("a finger drags the region from {string} to {string}", (from, to_) => {
    let (from, _) = two(`${from} ${from}`)
    let (to_, _) = two(`${to_} ${to_}`)
    takes(Down(at(1, from)))
    takes(Move(at(1, to_)))
    takes(Up(at(1, to_)))
  })
  step("a finger starts to drag the region from {string} to {string}", (from, to_) => {
    let (from, _) = two(`${from} ${from}`)
    let (to_, _) = two(`${to_} ${to_}`)
    takes(Down(at(1, from)))
    takes(Move(at(1, to_)))
  })
  step("a second finger comes and the two pan the paper by ({number},{number})", (dx, dy) => {
    let (x, y) = (260., 240.)
    takes(Down(at(2, (x +. 80., y))))
    takes(Move(at(1, (x +. dx, y +. dy))))
    takes(Move(at(2, (x +. 80. +. dx, y +. dy))))
    takes(Up(at(1, (x +. dx, y +. dy))))
    // The finger that stays moves nothing more.
    takes(Move(at(2, (x +. 10., y))))
    takes(Up(at(2, (x +. 10., y))))
  })
  step("two fingers go from {string} to {string}", (from, to_) => {
    let (a, b) = two(from)
    let (c, d) = two(to_)
    takes(Down(at(1, a)))
    takes(Down(at(2, b)))
    takes(Move(at(1, c)))
    takes(Move(at(2, d)))
    takes(Up(at(1, c)))
    takes(Up(at(2, d)))
  })
  step("I tap the option {string}", name =>
    switch Zone.kinds->Array.find(kind => Zone.nameOf(kind) == name) {
    | Some(kind) => Region.chooses(pad.contents, kind)
    | None => Region.squares(pad.contents)
    }
  )
  step("I take back the last step", () => Region.undoes(pad.contents))
  step("I take the region", () => Region.closes(pad.contents, ~keeps=true))
  step("I leave the region", () => Region.closes(pad.contents, ~keeps=false))
  step("the bar of the region is dragged to ({number},{number})", (x, y) => Region.drags(pad.contents, {x, y}))

  step("the region is {string} on the screen", text => near(zone().now.box, boxOf(text)))
  step("the frame is {string} on the paper", text => near(Zone.frameOf(zone().now), boxOf(text)))
  step("the paper has the zoom {number}", zoom => expect(pad.contents.view.zoom).toBeCloseTo(zoom, ~digits=6))
  step("the whole region is on the screen", () => {
    let {left, top, right, bottom} = zone().now.box
    expect(left >= 0. && top >= 0. && right <= width && bottom <= height).toBe(true)
  })
  step("the option {string} is on", name =>
    expect(zone().now.choice->Option.map(Zone.nameOf)).toEqual(Some(name))
  )
  step("no option is on", () => expect(zone().now.choice).toEqual(None))
  step("the tray of the pen shows", () => expect(Pad.trayShows(pad.contents)).toBe(true))
  step("the tray of the pen does not show", () => expect(Pad.trayShows(pad.contents)).toBe(false))
  step("the host gets the frame {string}", text =>
    near(answer.contents->Option.flatMap(box => box)->Option.getOrThrow(~message="the host has no frame"), boxOf(text))
  )
  step("the host gets no frame", () => expect(answer.contents).toEqual(Some(None)))
  step("the bar of the region is at ({number},{number})", (x, y) => {
    let place = Region.placeOf(pad.contents)
    expect((place.x, place.y)).toEqual((x, y))
  })
  step("the bar of the region lies at the bottom of the window", () => {
    let shape = Region.shapeOf(pad.contents)
    let {x, y} = Region.placeOf(pad.contents)
    expect(x).toBe(0.)
    expect(y +. Tray.heightOf(shape, ~width=Region.widthOf(pad.contents))).toBeCloseTo(height, ~digits=6)
  })
})
