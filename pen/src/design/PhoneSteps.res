open EpureVitest

// Steps for Phone.feature: the phone page, a mobile pad with the host option
// `finger`, in a window of 390 by 844. A finger touches a cell of the tray
// at its middle, as the layout of the tray places it.

let finger = 20

let wellsByName = [("text", 0), ("accent", 1), ("red", 2), ("blue", 3), ("amber", 4)]

let wellOf = (name: string) =>
  switch wellsByName->Array.find(((one, _)) => one == name) {
  | Some((_, index)) => index
  | None => JsError.throwWithMessage(`no well named ${name}`)
  }

let points = (text: string) => Fixture.points(text->String.replaceRegExp(/[()]/g, ""))

given("the phone page", ({step}) => {
  let host = Fixture.host()
  let pad = Pad.make(
    ~finger=true,
    ~mobile=true,
    ~wet=true,
    ~onSettings=json => {
      host.saved = Some(json)
      host.heard->Array.push(json)
    },
  )
  pad.fits({width: 390., height: 844.})
  // Where the finger on the tray is.
  let at: ref<Tray.spot> = ref({Gesture.x: 0., y: 0.})
  let middleOf = (cell: Tray.cell) =>
    Pad.cellMiddle(pad, cell)->Option.getOrThrow(~message="the cell does not show")
  let pointer = (spot: Tray.spot): Tray.pointer => {id: finger, kind: Touch, x: spot.x, y: spot.y}
  let down = (cell: Tray.cell, spot: Tray.spot) => {
    at := spot
    pad.trays(Down(pointer(spot), cell))
  }
  let moves = (spot: Tray.spot) => {
    at := spot
    pad.trays(Move(pointer(spot)))
  }
  let lifts = () => pad.trays(Up(pointer(at.contents)))
  let taps = (cell: Tray.cell) => {
    down(cell, middleOf(cell))
    lifts()
  }
  let optionOf = name =>
    Pad.optionCells(pad)
    ->Array.find(cell => TraySteps.cellName(cell) == name)
    ->Option.getOrThrow(~message=`no option ${name} shows`)
  let wellPaint = index =>
    pad.wells[index]
    ->Option.flatMap(well => well)
    ->Option.flatMap(well => well.color)
    ->Option.map(color => Pad.shownColor(pad, color))
    ->Option.getOrThrow(~message="the well holds no color")

  step("the tray lies at the bottom of the window, across its width", () => {
    let {place, width, shape} = Pad.trayLayout(pad)
    expect((place.x, width, place.y +. Tray.heightOf(shape, ~width))).toEqual((0., 390., 844.))
  })
  step("the system covers {number} px at the bottom of the window", bottom =>
    pad.insets = {...pad.insets, bottom}
  )
  step("the person chose dry paper and one row of wells", () =>
    pad.sets({...pad.settings, paper: "strokes", rows: 1})
  )
  step("the finger mode is on", () => expect(pad.finger).toBe(true))
  step("the board shows under the tray", () => {
    expect(Pad.boardShows(pad)).toBe(true)
    expect(Pad.boardBoxOf(pad).y > middleOf(Well(0)).y).toBe(true)
  })
  step("the pen is set to the width {number} at {number}%", (width, percent) =>
    pad.sets({...pad.settings, width, opacity: percent /. 100.})
  )
  step("the paper became wet", () => pad.sets({...pad.settings, paper: "wet"}))
  step("the drop is {string}", drop => pad.sets({...pad.settings, drop}))
  step("the setting {string} is on", name =>
    switch name {
    | "gravity" => pad.sets({...pad.settings, gravity: true})
    | _ => JsError.throwWithMessage(`no setting named ${name}`)
    }
  )
  step("the phone is {number}° up", tilt => pad.tilts(tilt))
  step("a finger drags the line button by ({number},{number}) past the safe zone", (dx, dy) => {
    let safe = Pad.trayContext(pad).safe
    let dx = dx > 0. ? dx +. safe : dx < 0. ? dx -. safe : 0.
    let from = middleOf(LineButton)
    down(LineButton, from)
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t => moves({x: from.x +. dx *. t, y: from.y +. dy *. t}))
    lifts()
  })
  step("a finger drags the line button by ({number},{number})", (dx, dy) => {
    let from = middleOf(LineButton)
    down(LineButton, from)
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t => moves({x: from.x +. dx *. t, y: from.y +. dy *. t}))
    lifts()
  })
  step("a finger touches the line button", () => down(LineButton, middleOf(LineButton)))
  step("a finger taps the line button", () => taps(LineButton))
  step("the brush options are open", () =>
    expect(Pad.openRows(pad)->Array.includes(BrushRow)).toBe(true)
  )
  step("the pen has the width {number} at {number}%", (width, percent) =>
    expect((pad.settings.width, pad.settings.opacity)).toEqual((width, percent /. 100.))
  )
  step("the pen has a width of about {number}", (width: float) =>
    expect(pad.settings.width).toBeCloseTo(width, ~digits=3)
  )
  step("the preview of the line is {number} px wide, at the top left of the finger", (
    width: float,
  ) => {
    let (line, kind) =
      Tray.dialOf(pad.tray)->Option.getOrThrow(~message="the line button does not turn")
    let shown = Pad.dialShown(pad, line, kind)
    let box = Tray.previewBox(line, ~shown)
    expect((shown, box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((
      width,
      true,
      true,
    ))
  })
  let tapsWell = name => taps(Well(wellOf(name)))
  step("a finger taps the {string} well", tapsWell)
  step("a finger tapped the {string} well", tapsWell)
  let draws = text => Fixture.traces(pad, points(text))
  step("the finger drew through {string}", draws)
  step("the finger draws through {string}", draws)
  step("the finger draws through {string} without lifting", text => Fixture.traces(pad, points(text), ~lifts=false))
  step("the color button shows a load of {number}%", (percent: float) =>
    expect(Pad.penLoad(pad)->Option.getOr(-1.)).toBeCloseTo(percent /. 100., ~digits=1)
  )
  step("a finger touches the color button", () => down(PenCell, middleOf(PenCell)))
  step("the ring of the pen is open", () =>
    expect(Tray.menuOf(pad.tray)->Option.map(menu => menu.well)).toEqual(Some(Tray.penWell))
  )
  step("the ring is not in the middle of the window", () =>
    switch Tray.menuOf(pad.tray) {
    | Some({phase: Coloring({ring})} as menu) => {
        let center = Rings.scale(ring.center, Tray.scaleOf(menu))
        expect(Rings.dist(center, {x: 195., y: 422.}) > 10.).toBe(true)
      }
    | _ => JsError.throwWithMessage("no ring shows")
    }
  )
  step("the dot lies {number} units of the ring above the finger", units => {
    let (dot, _, _) = Tray.fingerMarks(pad.tray)->Option.getOrThrow(~message="no dot above the finger")
    let scale = Tray.menuOf(pad.tray)->Option.mapOr(0., Tray.scaleOf)
    expect(dot.x).toBeCloseTo(at.contents.x, ~digits=6)
    expect(dot.y).toBeCloseTo(at.contents.y -. units *. scale, ~digits=6)
  })
  step("the pen has the color of the {string} well", name =>
    expect(Some(pad.settings.color)).toEqual(
      pad.wells[wellOf(name)]->Option.flatMap(well => well)->Option.flatMap(well => well.color),
    )
  )
  // The painter answers the shot it drew.
  let given: ref<option<option<string>>> = ref(None)
  let shotOf = (shot: Pad.shot) =>
    `${shot.x->Float.toString},${shot.y->Float.toString} ${shot.w->Int.toString}x${shot.h->Int.toString} ${shot.k->Float.toString}`
  step("a finger taps the check", async () => {
    pad.shoots = Some(shot => Some(shotOf(shot)))
    await Check.ends(pad, ~ratio=2., ~onDone=image => given := Some(image))
  })
  step("the host gets the image of the screen", () => {
    let {x, y, width, height} = Pad.screenOf(pad)
    let scale = Check.imageScale(pad, ~ratio=2.)
    let shot = Pad.shot(~x, ~y, ~width, ~height, ~scale)->Option.getOrThrow(~message="no shot")
    expect(given.contents).toEqual(Some(Some(shotOf(shot))))
  })
  let pans = (dx, dy) =>
    Fixture.pinches(pad, (100., 300.), (200., 300.), (100. +. dx, 300. +. dy), (200. +. dx, 300. +. dy))
  step("two fingers move together by ({number},{number})", pans)
  step("two fingers moved together by ({number},{number})", pans)
  step("the home button shows", () => expect(Check.homeShows(pad)).toBe(true))
  step("a finger taps the home button", () => Check.goesHome(pad))
  step("the view shows ({number},{number}) at zoom {number}", (x, y, zoom) =>
    expect((pad.view.x, pad.view.y, pad.view.zoom)).toEqual((x, y, zoom))
  )
  // A rest on the board, with the timer of the view for its frames.
  step("a finger rests {number} ms on the board", ms => {
    let board = Pad.boardBoxOf(pad)
    down(Board, {x: board.x +. 20., y: board.y +. 20.})
    pad.trays(Rests(finger, ms))
  })
  step("the paint of the brush shows above the finger", () => {
    let {color, load} = Pad.wetBrush(pad)
    let paint = color->Option.getOrThrow(~message="the brush holds no paint")
    let drop = pad.fingerDrop->Option.getOrThrow(~message="no drop shows")
    expect((drop.at, drop.color)).toEqual((at.contents, Color.hex(paint)))
    expect(load > 0.).toBe(true)
  })
  step("a finger tapped the color button", () => taps(PenCell))
  step("a finger taps the option {string}", name => taps(optionOf(name)))
  step("the curves of the brush read {string}", line => expect(Pad.tuneOf(pad)).toBe(line))
  // A place on the slider of a curve, from 0% at its left to 100% at its
  // right.
  let onSlider = (name, share) => {
    let cell = optionOf(name)
    let (left, right) = Pad.trayContext(pad).tuneTrack
    ({x: left +. (right -. left) *. share /. 100., y: middleOf(cell).y}: Tray.spot, cell)
  }
  step("a finger taps the {string} slider at {number}%", (name, share) => {
    let (spot, cell) = onSlider(name, share)
    down(cell, spot)
    lifts()
  })
  step("a finger slides the {string} slider from {number}% to {number}%", (name, from, to) => {
    let (start, cell) = onSlider(name, from)
    let (end, _) = onSlider(name, to)
    down(cell, start)
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t => moves({x: start.x +. (end.x -. start.x) *. t, y: start.y}))
    lifts()
  })
  step("a finger taps the curve of {string}", name => taps(optionOf(name)))
  step("the rows of the curves of the brush show", () =>
    expect(Pad.openRows(pad)->Array.filter(row => row != BrushRow && row != PaintRow)).toEqual([
      TuneRow(Shape),
      TuneRow(Fill),
      TuneRow(Pick),
    ])
  )
  step("no row of the curves of the brush shows", () =>
    expect(Pad.openRows(pad)->Array.some(row => switch row { | TuneRow(_) => true | _ => false })).toBe(false)
  )
  step("a finger tapped the option {string}", name => taps(optionOf(name)))
  step("a finger holds the option {string}", name => {
    let cell = optionOf(name)
    down(cell, middleOf(cell))
    pad.trays(Held(finger))
  })
  step("the desk is the color of the {string} well", name =>
    expect(pad.page.desk).toBe(`${Ink.opaque(wellPaint(wellOf(name)))}ff`)
  )
  step("the ring of the paper is open", () =>
    expect(Tray.menuOf(pad.tray)->Option.map(menu => menu.well)).toEqual(Some(Tray.deskSwatch))
  )
})
