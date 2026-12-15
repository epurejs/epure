open EpureVitest

// Steps for Wet.feature. The pad's view is at the top left corner with zoom
// 1, so screen points and pad points are the same. The tray takes its own
// pointer events, in window pixels, with the cell they started on. A color
// matches a well within 0.01 in Oklab: the kept paint has one byte a channel.

let names = [("red", 2), ("blue", 3), ("brush 3", 9)]

/** The well that holds the drop of wet paper, and the well that a step
 * gives a drop. A drop needs a line, so the two hold the pen's width. */
let wetting = 5
let dropping = 6

let indexOf = (name: string) =>
  switch names->Array.find(((one, _)) => one == name) {
  | Some((_, index)) => index
  | None => JsError.throwWithMessage(`no well named ${name}`)
  }

let toolOf = (name: string): Tray.tool =>
  switch name {
  | "eraser" => Eraser
  | "undo" => Undo
  | "redo" => Redo
  | _ => JsError.throwWithMessage(`no tool named ${name}`)
  }

/** "(x,y) (x,y) …" as points, at full pressure. */
let points = (text: string) => Fixture.points(text->String.replaceRegExp(/[()]/g, ""))

given("a blank pad with wet paper", ({step}) => {
  let host = Fixture.host()
  let wells = Tray.first()
  wells->Array.setUnsafe(wetting, Some({width: Ink.defaults.width, drop: "half"}))
  host.saved = Some(Pad.saving({...Ink.defaults, paper: "wet"}, wells, None))
  let make = (~paint=?) =>
    Pad.make(
      ~settings=?host.saved,
      ~onSettings=json => {
        host.saved = Some(json)
        host.heard->Array.push(json)
      },
      ~wet=true,
      ~paint?,
    )
  let pad = ref(make())

  let place = (): Tray.spot => {
    let {x, y} = Pad.trayPlace(pad.contents)
    {x, y}
  }
  let taps = (cell: Tray.cell, spot: Tray.spot) => {
    let pointer: Tray.pointer = {id: Fixture.pen, kind: Pen, x: spot.x, y: spot.y}
    pad.contents.trays(Down(pointer, cell))
    pad.contents.trays(Up(pointer))
  }
  let tapsIndex = index =>
    taps(
      Well(index),
      Tray.middleOf(
        ~column=Tray.wellColumn(index),
        ~row=Tray.wellRow(index),
        ~place=place(),
        ~hand=pad.contents.settings.hand,
      ),
    )
  let tapsWell = name => tapsIndex(indexOf(name))
  let tapsTool = name =>
    taps(
      Tool(toolOf(name)),
      Tray.middleOf(~column=Tray.columnOf(toolOf(name)), ~row=Tray.toolsRow, ~place=place(), ~hand=pad.contents.settings.hand),
    )
  let draws = text => Fixture.draws(pad.contents, points(text))
  let wellPaint = name =>
    Pad.wellOf(pad.contents, indexOf(name))
    ->Option.flatMap(well => well.color)
    ->Option.map(color => Color.ofHex(Pad.shownColor(pad.contents, color)))
    ->Option.getOrThrow(~message=`the ${name} well holds no color`)
  let paintAt = (x, y) =>
    Wet.at(pad.contents.paper, {x, y})->Option.getOrThrow(~message=`the paper is bare at (${x->Float.toString},${y->Float.toString})`)
  let brushColor = () =>
    Pad.wetBrush(pad.contents).color->Option.getOrThrow(~message="the brush holds no paint")
  let holdsWell = (color, name) => expect(Fixture.apart(color, wellPaint(name))).toBeLessThan(0.01)
  let holdsMix = (color, one, other) => expect(Fixture.mixes(color, wellPaint(one), wellPaint(other))).toEqual((true, true))

  step("the pen taps the {string} well", tapsWell)
  step("the pen tapped the {string} well", tapsWell)
  step("the pen taps the tool {string}", tapsTool)
  step("the pen tapped the tool {string}", tapsTool)
  step("the pen taps a well with the drop {string}", drop => {
    pad.contents.wells->Array.setUnsafe(dropping, Some({width: Ink.defaults.width, drop}))
    tapsIndex(dropping)
  })
  step("the pen draws through {string}", draws)
  step("the pen drew through {string}", draws)
  step("the pen taps at ({number},{number})", (x, y) => Fixture.draws(pad.contents, [{x, y, p: 1.}]))
  step("the pen writes through {string} without lifting", text =>
    points(text)->Array.forEachWithIndex((point, index) => {
      let at = Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=point.x, ~y=point.y)
      pad.contents.takes(index == 0 ? Down(at) : Move(at))
    })
  )
  step("the setting {string} is on", name =>
    switch name {
    | "pressure" => pad.contents.sets({...pad.contents.settings, pressure: true})
    | _ => JsError.throwWithMessage(`no setting ${name}`)
    }
  )
  step("the pen draws through {string} at pressure {string}, {number} ms apart", (text, pressures, ms) => {
    let pressures = pressures->String.split(" ")->Array.map(one => one->Float.fromString->Option.getOrThrow)
    Fixture.draws(
      pad.contents,
      points(text)->Array.mapWithIndex((point, index) => {
        ...point,
        p: pressures->Array.getUnsafe(index),
        t: Int.toFloat(index) *. ms,
      }),
    )
  })
  step("the paper is dry", () => pad.contents.sets({...pad.contents.settings, paper: "strokes"}))
  step("the drop is {string}", drop => pad.contents.sets({...pad.contents.settings, drop}))
  step("the paper is {string}", paper => expect(pad.contents.settings.paper).toBe(paper))
  step("the brush drops {string} after a stroke", drop => expect(pad.contents.settings.drop).toBe(drop))
  step("the host loads the pad again with its paint", () => pad := make(~paint=Pad.paint(pad.contents)))

  step("the pad has {number} stroke(s)", (count: int) => expect(pad.contents.strokes->Array.length).toBe(count))
  step("the paper holds the color of the {string} well at ({number},{number})", (name, x, y) =>
    holdsWell(paintAt(x, y)->Pair.first, name)
  )
  step("the paper at ({number},{number}) holds the same paint as at ({number},{number})", (x0, y0, x1, y1) =>
    expect(Wet.at(pad.contents.paper, {x: x0, y: y0})).toEqual(Some(paintAt(x1, y1)))
  )
  step("the paper at ({number},{number}) holds a mix of the {string} and the {string} wells", (x, y, one, other) =>
    holdsMix(paintAt(x, y)->Pair.first, one, other)
  )
  step("the paper is bare at ({number},{number})", (x, y) => expect(Wet.at(pad.contents.paper, {x, y})).toEqual(None))
  step("the brush holds the color of the {string} well", name => holdsWell(brushColor(), name))
  step("the brush holds the color of the {string} well with a full load", name => {
    holdsWell(brushColor(), name)
    expect(Pad.wetBrush(pad.contents).load).toBe(1.)
  })
  step("the brush holds a mix of the {string} and the {string} wells", (one, other) =>
    holdsMix(brushColor(), one, other)
  )
  step("the brush holds a mix of the {string} and the {string} wells with a full load", (one, other) => {
    holdsMix(brushColor(), one, other)
    expect(Pad.wetBrush(pad.contents).load).toBe(1.)
  })
  step("the brush holds no paint", () => expect(Pad.wetBrush(pad.contents).color).toEqual(None))
  step("the brush has a load of about {number}", (load: float) =>
    expect(Pad.wetBrush(pad.contents).load).toBeCloseTo(load, ~digits=1)
  )
  step("the brush is empty", () => expect(Pad.wetBrush(pad.contents).load).toBe(0.))
})
