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
  let made = (~start=?, ~zoom=?, ~tiles=?) => {
    let pad = Pad.make(
      ~finger=true,
      ~mobile=true,
      ~onSettings=json => {
        host.saved = Some(json)
        host.heard->Array.push(json)
      },
      ~start?,
      ~zoom?,
      ~tiles?,
    )
    pad.fits({width: 390., height: 844.})
    pad
  }
  let current = ref(made())
  // Where the finger on the tray is.
  let at: ref<Tray.spot> = ref({Gesture.x: 0., y: 0.})
  let middleOf = (cell: Tray.cell) =>
    Pad.cellMiddle(current.contents, cell)->Option.getOrThrow(~message="the cell does not show")
  let pointer = (spot: Tray.spot): Tray.pointer => {id: finger, kind: Touch, x: spot.x, y: spot.y}
  let down = (cell: Tray.cell, spot: Tray.spot) => {
    at := spot
    current.contents.trays(Down(pointer(spot), cell))
  }
  let moves = (spot: Tray.spot) => {
    at := spot
    current.contents.trays(Move(pointer(spot)))
  }
  let lifts = () => current.contents.trays(Up(pointer(at.contents)))
  let taps = (cell: Tray.cell) => {
    down(cell, middleOf(cell))
    lifts()
  }
  let optionOf = name =>
    Pad.optionCells(current.contents)
    ->Array.find(cell => TraySteps.cellName(cell) == name)
    ->Option.getOrThrow(~message=`no option ${name} shows`)
  let wellPaint = index =>
    current.contents.wells[index]
    ->Option.flatMap(well => well)
    ->Option.flatMap(well => well.color)
    ->Option.map(color => Pad.shownColor(current.contents, color))
    ->Option.getOrThrow(~message="the well holds no color")

  step("the tray lies at the bottom of the window, across its width", () => {
    let {place, width, shape} = Pad.trayLayout(current.contents)
    expect((place.x, width, place.y +. Tray.heightOf(shape, ~width))).toEqual((0., 390., 844.))
  })
  step("the system covers {number} px at the bottom of the window", bottom =>
    current.contents.insets = {...current.contents.insets, bottom}
  )
  step("the person chose dry paper and one row of wells", () =>
    current.contents.sets({...current.contents.settings, paper: "strokes", rows: 1})
  )
  step("the finger mode is on", () => expect(current.contents.finger).toBe(true))
  step("the board shows under the tray", () => {
    expect(Pad.boardShows(current.contents)).toBe(true)
    expect(Pad.boardBoxOf(current.contents).y > middleOf(Well(0)).y).toBe(true)
  })
  step("the pen is set to the width {number} at {number}%", (width, percent) =>
    current.contents.sets({...current.contents.settings, width, opacity: percent /. 100.})
  )
  step("the paper became wet", () => current.contents.sets({...current.contents.settings, paper: "wet"}))
  step("the drop is {string}", drop => current.contents.sets({...current.contents.settings, drop}))
  step("the setting {string} is on", name =>
    switch name {
    | "gravity" => current.contents.sets({...current.contents.settings, gravity: true})
    | _ => JsError.throwWithMessage(`no setting named ${name}`)
    }
  )
  step("the phone is {number}° up", tilt => current.contents.tilts(tilt))
  step("a finger drags the line button by ({number},{number}) past the safe zone", (dx, dy) => {
    let safe = Tray.safeAt(Pad.trayContext(current.contents).safe, ~opacity=Pad.trayPen(current.contents).opacity)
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
    expect(Pad.openRows(current.contents)->Array.includes(BrushRow)).toBe(true)
  )
  step("the pen has the width {number} at {number}%", (width, percent) =>
    expect((current.contents.settings.width, current.contents.settings.opacity)).toEqual((width, percent /. 100.))
  )
  step("the pen has more than {number}% of opacity", percent =>
    expect(current.contents.settings.opacity).toBeGreaterThan(percent /. 100.)
  )
  step("the pen has a width of about {number}", (width: float) =>
    expect(current.contents.settings.width).toBeCloseTo(width, ~digits=3)
  )
  step("the preview of the line is {number} px wide, at the top left of the finger", (
    width: float,
  ) => {
    let (line, kind) =
      Tray.dialOf(current.contents.tray)->Option.getOrThrow(~message="the line button does not turn")
    let shown = Pad.dialShown(current.contents, line, kind)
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
  let draws = text => Fixture.traces(current.contents, points(text))
  step("the finger drew through {string}", draws)
  step("the finger draws through {string}", draws)
  step("the finger draws through {string} without lifting", text => Fixture.traces(current.contents, points(text), ~lifts=false))
  step("the color button shows a load of {number}%", (percent: float) =>
    expect(Pad.penLoad(current.contents)->Option.getOr(-1.)).toBeCloseTo(percent /. 100., ~digits=1)
  )
  step("a finger touches the color button", () => down(PenCell, middleOf(PenCell)))
  step("the ring of the pen is open", () =>
    expect(Tray.menuOf(current.contents.tray)->Option.map(menu => menu.well)).toEqual(Some(Tray.penWell))
  )
  step("the ring is not in the middle of the window", () =>
    switch Tray.menuOf(current.contents.tray) {
    | Some({phase: Coloring({ring})} as menu) => {
        let center = Rings.scale(ring.center, Tray.scaleOf(menu))
        expect(Rings.dist(center, {x: 195., y: 422.}) > 10.).toBe(true)
      }
    | _ => JsError.throwWithMessage("no ring shows")
    }
  )
  step("the dot lies {number} units of the ring above the finger", units => {
    let (dot, _, _) = Tray.fingerMarks(current.contents.tray)->Option.getOrThrow(~message="no dot above the finger")
    let scale = Tray.menuOf(current.contents.tray)->Option.mapOr(0., Tray.scaleOf)
    expect(dot.x).toBeCloseTo(at.contents.x, ~digits=6)
    expect(dot.y).toBeCloseTo(at.contents.y -. units *. scale, ~digits=6)
  })
  step("the pen has the color of the {string} well", name =>
    expect(Some(current.contents.settings.color)).toEqual(
      current.contents.wells[wellOf(name)]->Option.flatMap(well => well)->Option.flatMap(well => well.color),
    )
  )
  // The painter answers the shot it drew.
  let given: ref<option<option<string>>> = ref(None)
  let shotOf = (shot: Pad.shot) =>
    `${shot.x->Float.toString},${shot.y->Float.toString} ${shot.w->Int.toString}x${shot.h->Int.toString} ${shot.k->Float.toString}`
  step("a finger taps the check", async () => {
    current.contents.shoots = Some(shot => Some(shotOf(shot)))
    await Check.ends(current.contents, ~ratio=2., ~onDone=image => given := Some(image))
  })
  step("the host gets the image of the screen", () => {
    let {x, y, width, height} = Pad.screenOf(current.contents)
    let scale = Check.imageScale(current.contents, ~ratio=2.)
    let shot = Pad.shot(~x, ~y, ~width, ~height, ~scale)->Option.getOrThrow(~message="no shot")
    expect(given.contents).toEqual(Some(Some(shotOf(shot))))
  })
  let pans = (dx, dy) =>
    Fixture.pinches(current.contents, (100., 300.), (200., 300.), (100. +. dx, 300. +. dy), (200. +. dx, 300. +. dy))
  step("two fingers move together by ({number},{number})", pans)
  step("two fingers moved together by ({number},{number})", pans)
  step("the host starts at zoom {number}, with a zoom from {number} to {number}", (start, least, most) => {
    current := made(~start, ~zoom=(least, most))
  })
  step("the host gives a zoom from {number} to {number}", (least, most) => {
    current := made(~zoom=(least, most))
  })
  let pinchesIn = () =>
    Fixture.pinches(current.contents, (10., 300.), (380., 300.), (194.5, 300.), (195.5, 300.))
  step("two fingers pinch together as far as they can", pinchesIn)
  step("two fingers pinched together as far as they can", pinchesIn)
  step("the zoom is {number}", (zoom: float) => expect(current.contents.view.zoom).toBeCloseTo(zoom, ~digits=6))
  step("the host allows {number} wet tiles", tiles => {
    current := made(~tiles)
    current.contents.sets({...current.contents.settings, paper: "strokes", rows: 1})
  })
  let paints = text => {
    current.contents.sets({...current.contents.settings, paper: "wet", drop: "full"})
    draws(text)
  }
  step("the finger painted through {string}", paints)
  step("the finger paints through {string}", paints)
  let wetAt = text => Wet.at(current.contents.paper, Pad.spotOf(points(text)->Array.getUnsafe(0))) != None
  step("the paper is wet at {string}", text => expect(wetAt(text)).toBe(true))
  step("the paper is bare at {string}", text => expect(wetAt(text)).toBe(false))
  step("a message says that the paper is full", () =>
    expect(current.contents.notice->Option.getOr("")->String.startsWith("The paper is full")).toBe(true)
  )
  step("no message shows", () => expect(current.contents.notice).toEqual(None))
  step("the lines become pixels", () => {
    current.contents.rasters = Some(
      (~x, ~y, ~columns, ~rows, ~only as _, ~alone as _, ~fresh as _) => {
        let pixels = Uint8Array.fromLength(columns * rows * 4)
        for index in 0 to columns * rows * 4 - 1 {
          pixels->Wet.setByte(index, 255)
        }
        Some({Wet.x, y, columns, rows, scale: 1, pixels})
      },
    )
    current.contents.selection = current.contents.strokes->Array.map(stroke => stroke.id)
    Fixture.turnsToPixels(current.contents, ~kind=Touch)
  })
  step("{number} line stays ink", count => {
    expect(current.contents.strokes->Array.length).toBe(count)
    expect(current.contents.notice->Option.getOr("")->String.includes("1 line stays ink")).toBe(true)
  })
  step("the paper has {number} wet tiles", count =>
    expect(current.contents.paper.tiles->Dict.keysToArray->Array.length).toBe(count)
  )
  step("the person undid the last line", () => taps(Tool(Undo)))
  step("the home button shows", () => expect(Check.homeShows(current.contents)).toBe(true))
  step("a finger taps the home button", () => Check.goesHome(current.contents))
  step("the view shows ({number},{number}) at zoom {number}", (x, y, zoom) =>
    expect((current.contents.view.x, current.contents.view.y, current.contents.view.zoom)).toEqual((x, y, zoom))
  )
  // A rest on the board, with the timer of the view for its frames.
  step("a finger rests {number} ms on the board", ms => {
    let board = Pad.boardBoxOf(current.contents)
    down(Board, {x: board.x +. 20., y: board.y +. 20.})
    current.contents.trays(Rests(finger, ms))
  })
  step("the paint of the brush shows above the finger", () => {
    let {color, load} = Pad.wetBrush(current.contents)
    let paint = color->Option.getOrThrow(~message="the brush holds no paint")
    let drop = current.contents.fingerDrop->Option.getOrThrow(~message="no drop shows")
    expect((drop.at, drop.color)).toEqual((at.contents, Color.hex(paint)))
    expect(load > 0.).toBe(true)
  })
  step("a finger tapped the color button", () => taps(PenCell))
  step("a finger taps the option {string}", name => taps(optionOf(name)))
  step("the curves of the brush read {string}", line => expect(Pad.tuneOf(current.contents)).toBe(line))
  // A place on the slider of a curve, from 0% at its left to 100% at its
  // right.
  let onSlider = (name, share) => {
    let cell = optionOf(name)
    let (left, right) = Pad.trayContext(current.contents).tuneTrack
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
    expect(Pad.openRows(current.contents)->Array.filter(row => row != BrushRow && row != PaintRow)).toEqual([
      TuneRow(Shape),
      TuneRow(Fill),
      TuneRow(Pick),
    ])
  )
  step("no row of the curves of the brush shows", () =>
    expect(Pad.openRows(current.contents)->Array.some(row => switch row { | TuneRow(_) => true | _ => false })).toBe(false)
  )
  step("a finger tapped the option {string}", name => taps(optionOf(name)))
  step("a finger holds the option {string}", name => {
    let cell = optionOf(name)
    down(cell, middleOf(cell))
    current.contents.trays(Held(finger))
  })
  step("the desk is the color of the {string} well", name =>
    expect(current.contents.page.desk).toBe(`${Ink.opaque(wellPaint(wellOf(name)))}ff`)
  )
  step("the ring of the paper is open", () =>
    expect(Tray.menuOf(current.contents.tray)->Option.map(menu => menu.well)).toEqual(Some(Tray.deskSwatch))
  )
})
