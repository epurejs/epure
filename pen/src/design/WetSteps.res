open EpureVitest

// Steps for Wet.feature. The pad's view is at the top left corner with zoom
// 1, so screen points and pad points are the same. The tray takes its own
// pointer events, in window pixels, with the cell they started on. A color
// matches a well within 0.01 in Oklab: the kept paint has one byte a channel.

let names = [("red", 2), ("blue", 3), ("brush 3", 9)]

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
  | "fill" => Paint
  | _ => JsError.throwWithMessage(`no tool named ${name}`)
  }

/** "(x,y) (x,y) …" as points, at full pressure. */
let points = (text: string) => Fixture.points(text->String.replaceRegExp(/[()]/g, ""))

given("a blank pad with wet paper", ({step}) => {
  let host = Fixture.host()
  host.saved = Some(Pad.saving({...Ink.defaults, paper: "wet"}, Tray.first(), None))
  let fingers = ref(false)
  let mobile = ref(false)
  let most = ref(None)
  let cells = ref(None)
  let make = (~paint=?) =>
    Pad.make(
      ~mobile=mobile.contents,
      // The finger draws on a screen of 2 pixels for a unit, and the pen of 1.
      ~scale=?(cells.contents),
      ~tiles=?most.contents,
      ~settings=?host.saved->Fixture.withFinger(~on=fingers.contents),
      ~onSettings=json => {
        host.saved = Some(json)
        host.heard->Array.push(json)
      },
      ~paint?,
    )
  let pad = ref(make())
  let hiddenBefore = ref(false)

  let place = (): Tray.spot => {
    let {x, y} = Pad.trayPlace(pad.contents)
    {x, y}
  }
  let taps = (cell: Tray.cell, spot: Tray.spot) => {
    let pointer: Tray.pointer = {id: Fixture.pen, kind: Pen, x: spot.x, y: spot.y}
    pad.contents.trays(Down(pointer, cell))
    pad.contents.trays(Up(pointer))
  }
  // A cell is touched at its middle, or at the place of the tray when it
  // does not show: the tray reads the cell.
  let middle = cell => Pad.cellMiddle(pad.contents, cell)->Option.getOr(place())
  let tapsIndex = index => taps(Well(index), middle(Well(index)))
  let tapsWell = name => tapsIndex(indexOf(name))
  let tapsTool = name => taps(Tool(toolOf(name)), middle(Tool(toolOf(name))))
  let draws = text => Fixture.draws(pad.contents, points(text))
  // A stroke of the pen on the board, under the Board, in steps of 2 px. A
  // point of the board is given from its top left corner.
  let strokesBoard = text => {
    pad.contents.boardShut = false
    let {x, y}: Tray.box = Pad.boardBoxOf(pad.contents)
    let corner: Tray.spot = {x, y}
    let spots = points(text)->Array.map((p): Tray.spot => {x: corner.x +. p.x, y: corner.y +. p.y})
    let pointer = (spot: Tray.spot): Tray.pointer => {id: Fixture.pen, kind: Pen, x: spot.x, y: spot.y}
    spots->Array.forEachWithIndex((spot, index) =>
      if index == 0 {
        pad.contents.trays(Down(pointer(spot), Board))
      } else {
        let from = spots->Array.getUnsafe(index - 1)
        let count = Math.Int.max(1, Math.ceil(Rings.dist(from, spot) /. 2.)->Float.toInt)
        for step in 1 to count {
          pad.contents.trays(Move(pointer(Rings.add(from, Rings.scale(Rings.sub(spot, from), Int.toFloat(step) /. Int.toFloat(count))))))
        }
      }
    )
    spots->Array.at(-1)->Option.forEach(spot => pad.contents.trays(Up(pointer(spot))))
  }
  let wellPaint = name =>
    Pad.wellOf(pad.contents, indexOf(name))
    ->Option.flatMap(well => well.color)
    ->Option.map(color => Color.ofHex(Pad.shownColor(pad.contents, color)))
    ->Option.getOrThrow(~message=`the ${name} well holds no color`)
  let paintAt = (x, y) =>
    Wet.at(pad.contents.paper, {x, y})->Option.getOrThrow(~message=`the paper is bare at (${x->Float.toString},${y->Float.toString})`)
  let brushColor = () =>
    Pad.shownBrush(pad.contents).color->Option.getOrThrow(~message="the brush holds no paint")
  let holdsWell = (color, name) => expect(Fixture.apart(color, wellPaint(name))).toBeLessThan(0.01)
  let holdsMix = (color, one, other) => expect(Fixture.mixes(color, wellPaint(one), wellPaint(other))).toEqual((true, true))

  // With `finger`, a painter that draws the screen by hand, one pixel for each cell
  // of the paper: the paint as the view shows it, then the lines, each
  // pixel inside a line taking its color. It keeps the last picture it gave.
  let tips = ref(Fixture.Tips.make())
  let screen = (~x, ~y, ~columns, ~rows, ~only: option<array<string>>=?, ~alone=false, ~fresh=true) => {
    let pad = pad.contents
    let scale = pad.paper.scale.contents
    let wide = columns * scale
    let pixels = Uint8Array.fromLength(wide * rows * scale * 4)
    let drawn = Pad.shown(pad)->Array.filter(stroke => only->Option.mapOr(true, ids => ids->Array.includes(stroke.id)))
    let lines = drawn->Array.map(stroke => {
      let color = Pad.shownColor(pad, Pad.wellColorOf(pad, stroke))
      (stroke.raw, Pad.widthOf(stroke, pad.settings) /. 2., [Color.channel(color, 1), Color.channel(color, 3), Color.channel(color, 5), 255])
    })
    for py in 0 to rows * scale - 1 {
      for px in 0 to wide - 1 {
        let at = 4 * (py * wide + px)
        let shown = [0, 0, 0, 0]
        switch Wet.cellAt(pad.paper, x * scale + px, y * scale + py) {
        | Some((tile, index)) if !alone =>
          Wet.screenBytes(tile, index)->Array.forEachWithIndex((value, k) => shown->Array.setUnsafe(k, value))
        | _ => ()
        }
        let point: Ink.point = {
          x: Int.toFloat(x) +. (Int.toFloat(px) +. 0.5) /. Int.toFloat(scale),
          y: Int.toFloat(y) +. (Int.toFloat(py) +. 0.5) /. Int.toFloat(scale),
          p: 1.,
        }
        if fresh {
          tips.contents.lines()->Array.forEach(({color: (r, g, b), points}) =>
            if points->Array.some(((x, y, radius)) => Math.hypot(x -. point.x, y -. point.y) <= radius) {
              [r, g, b, 255]->Array.forEachWithIndex((value, k) => shown->Array.setUnsafe(k, value))
            }
          )
        }
        lines->Array.forEach(((raw, half, color)) =>
          if raw->Array.someWithIndex((q, index) => Ink.toSegment(point, raw[index - 1]->Option.getOr(q), q) <= half) {
            color->Array.forEachWithIndex((value, k) => shown->Array.setUnsafe(k, value))
          }
        )
        shown->Array.forEachWithIndex((value, k) => pixels->Wet.setByte(at + k, value))
      }
    }
    pixels
  }
  let shot: ref<option<Wet.raster>> = ref(None)
  let fingerPad = () => {
    fingers := true
    if cells.contents == None {
      cells := Some(2)
    }
    pad := make()
    // A small pane: the painter of the scenarios draws each pixel by hand.
    pad.contents.pane = {width: 120., height: 80.}
    tips := Fixture.Tips.make()
    pad.contents.box.kept.tips = Some(tips.contents.engine)
    pad.contents.rasters = Some(
      (~x, ~y, ~columns, ~rows, ~only, ~alone, ~fresh) => {
        let raster: Wet.raster = {x, y, columns, rows, scale: pad.contents.paper.scale.contents, pixels: screen(~x, ~y, ~columns, ~rows, ~only?, ~alone, ~fresh)}
        shot := Some(raster)
        Some(raster)
      },
    )
  }
  step("a pad where the finger draws", fingerPad)
  step("the host allows {number} wet tiles", (count: int) => {
    most := Some(count)
    fingerPad()
  })
  step("a screen with {number} pixels for a unit", (count: int) => {
    cells := Some(count)
    pad := make()
  })
  step("the paint of the column {number} is {number} cells high", (x: float, count: int) => {
    let {paper} = pad.contents
    let k = Int.toFloat(paper.scale.contents)
    let found = Array.fromInitializer(~length=Float.toInt(60. *. k), y => y)->Array.filter(y =>
      Wet.amountAt(paper, Float.toInt(x *. k), y) > 0.1
    )
    expect(found->Array.length).toBe(count)
  })
  step("the paint of the column {number} is about {number} units high", (x: float, high: float) => {
    let {paper} = pad.contents
    let k = Int.toFloat(paper.scale.contents)
    let sum = Array.fromInitializer(~length=Float.toInt(60. *. k), y => Wet.amountAt(paper, Float.toInt(x *. k), y))
    expect(Math.abs(sum->Array.reduce(0., (a, b) => a +. b) /. k -. high)).toBeLessThan(0.8)
  })
  step("a phone's pad", () => {
    mobile := true
    fingerPad()
  })
  step("the paper holds paint at ({number},{number})", (x, y) =>
    expect(Wet.at(pad.contents.paper, {x, y})->Option.isSome).toBe(true)
  )
  step("the screen shows the same pixels as before the switch", () => {
    let {x, y, columns, rows, pixels} = shot.contents->Option.getOrThrow(~message="the painter gave no picture")
    let now = screen(~x, ~y, ~columns, ~rows)
    let differ = ref(0)
    let inked = ref(0)
    for k in 0 to pixels->TypedArray.length - 1 {
      if now->Wet.byte(k) != pixels->Wet.byte(k) {
        differ := differ.contents + 1
      }
      if mod(k, 4) == 3 && pixels->Wet.byte(k) > 0 {
        inked := inked.contents + 1
      }
    }
    expect(inked.contents > 0).toBe(true)
    expect(differ.contents).toBe(0)
  })
  step("the finger draws through {string} with the phone {number}° up", (text, tilt) => {
    pad.contents.tilts(tilt)
    Fixture.traces(pad.contents, points(text))
  })
  step("a pencil came to the pad", () => pad.contents.sets({...pad.contents.settings, penMet: true}))
  step("one finger draws through {string}", text => Fixture.traces(pad.contents, points(text)))
  step("one finger draws through {string}, and a second one comes after {number} ms", (text, ms) => {
    let path = points(text)
    path->Array.forEachWithIndex(({x, y}, index) => {
      let at = Fixture.pointer(~id=51, ~kind=Touch, ~x, ~y, ~t=Int.toFloat(index))
      pad.contents.takes(index == 0 ? Down(at) : Move(at))
    })
    pad.contents.takes(Down(Fixture.pointer(~id=52, ~kind=Touch, ~x=300., ~y=300., ~t=ms)))
  })
  step("the pen writes at ({number},{number}), and a palm slides through {string}", (x, y, text) => {
    pad.contents.takes(Down(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)))
    Fixture.traces(pad.contents, points(text))
  })
  step("the tray hides or shows", () => expect(pad.contents.trayHidden).toBe(!hiddenBefore.contents))
  step("the pad can undo {string}", can => expect(pad.contents.undoable).toBe(can == "something"))
  step("the paint button shows {string}", style =>
    expect((Pad.smudges(pad.contents) ? "smudge of " : "") ++ Pad.styleShown(pad.contents)).toBe(style)
  )
  step("one finger taps ({number},{number})", (x, y) => {
    hiddenBefore := pad.contents.trayHidden
    Fixture.taps(pad.contents, x, y)
  })
  step("one finger stays {number} ms at ({number},{number})", (ms, x, y) =>
    ignore(Fixture.staysStill(pad.contents, x, y, ms))
  )
  step("one finger stays {number} ms at ({number},{number}) and lifts", (ms, x, y) => {
    let id = Fixture.staysStill(pad.contents, x, y, ms)
    pad.contents.takes(Up(Fixture.pointer(~id, ~kind=Touch, ~x, ~y)))
  })
  // The finger rolls as it presses: it slides at once, then stays.
  step("one finger slides {number} px from ({number},{number}) in {number} ms and stays {number} ms", (px, x, y, slide, ms) => {
    let id = Fixture.finger()
    let pad = pad.contents
    pad.takes(Down(Fixture.pointer(~id, ~kind=Touch, ~x, ~y, ~t=0.)))
    let t = ref(Fixture.frame)
    while t.contents < slide +. ms {
      let at = Math.min(1., t.contents /. slide)
      pad.takes(Move(Fixture.pointer(~id, ~kind=Touch, ~x=x +. px *. at, ~y, ~t=t.contents)))
      pad.rests(id, t.contents)
      t := t.contents +. Fixture.frame
    }
    pad.rests(id, slide +. ms)
  })
  step("one finger stays {number} ms at ({number},{number}), then draws to ({number},{number}) and lifts", (ms, x, y, x1, y1) => {
    let pad = pad.contents
    let id = Fixture.staysStill(pad, x, y, ms)
    for k in 1 to 10 {
      let part = Int.toFloat(k) /. 10.
      let at = Fixture.pointer(~id, ~kind=Touch, ~x=x +. (x1 -. x) *. part, ~y=y +. (y1 -. y) *. part, ~t=ms +. 16. *. Int.toFloat(k))
      pad.takes(Move(at))
    }
    pad.takes(Up(Fixture.pointer(~id, ~kind=Touch, ~x=x1, ~y=y1, ~t=ms +. 170.)))
  })
  // The pen stays still on the paper, with the view's timer, then lifts.
  step("the pen stays {number} ms at ({number},{number}) and lifts", (ms, x, y) => {
    let pad = pad.contents
    pad.takes(Down(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~t=0.)))
    Fixture.rests(pad, Fixture.pen, ms)
    pad.takes(Up(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~t=ms)))
  })
  // A still pen sends its moves at the same place, every 4 ms, as the
  // Pencil does.
  step("the pen stays {number} ms at ({number},{number}) with its moves and lifts", (ms, x, y) => {
    let pad = pad.contents
    let pen = Fixture.pen
    pad.takes(Down(Fixture.pointer(~id=pen, ~kind=Pen, ~x, ~y, ~t=0.)))
    let t = ref(4.)
    while t.contents < ms {
      pad.takes(Move(Fixture.pointer(~id=pen, ~kind=Pen, ~x, ~y, ~t=t.contents)))
      pad.rests(pen, t.contents)
      t := t.contents +. 4.
    }
    pad.rests(pen, ms)
    pad.takes(Up(Fixture.pointer(~id=pen, ~kind=Pen, ~x, ~y, ~t=ms)))
  })
  step("the pen stays {number} ms at ({number},{number}), roams to ({number},{number}) and stays {number} ms there", (ms, x, y, x1, y1, more) => {
    let pad = pad.contents
    let pen = Fixture.pen
    pad.takes(Down(Fixture.pointer(~id=pen, ~kind=Pen, ~x, ~y, ~t=0.)))
    Fixture.rests(pad, pen, ms)
    for k in 1 to 10 {
      let part = Int.toFloat(k) /. 10.
      let t = ms +. 16. *. Int.toFloat(k)
      pad.takes(Move(Fixture.pointer(~id=pen, ~kind=Pen, ~x=x +. (x1 -. x) *. part, ~y=y +. (y1 -. y) *. part, ~t)))
      pad.rests(pen, t)
    }
    let start = ms +. 160.
    let t = ref(start +. Fixture.frame)
    while t.contents < start +. more {
      pad.rests(pen, t.contents)
      t := t.contents +. Fixture.frame
    }
    pad.rests(pen, start +. more)
    pad.takes(Up(Fixture.pointer(~id=pen, ~kind=Pen, ~x=x1, ~y=y1, ~t=start +. more)))
  })
  step("the brush has a load under {number}", (load: float) =>
    expect(Pad.wetBrush(pad.contents).load < load).toBe(true)
  )
  step("the pen stays {number} ms at ({number},{number}), then draws to ({number},{number}) and lifts", (ms, x, y, x1, y1) => {
    let pad = pad.contents
    let pen = Fixture.pen
    pad.takes(Down(Fixture.pointer(~id=pen, ~kind=Pen, ~x, ~y, ~t=0.)))
    Fixture.rests(pad, pen, ms)
    for k in 1 to 10 {
      let part = Int.toFloat(k) /. 10.
      pad.takes(Move(Fixture.pointer(~id=pen, ~kind=Pen, ~x=x +. (x1 -. x) *. part, ~y=y +. (y1 -. y) *. part, ~t=ms +. 16. *. Int.toFloat(k))))
    }
    pad.takes(Up(Fixture.pointer(~id=pen, ~kind=Pen, ~x=x1, ~y=y1, ~t=ms +. 170.)))
  })
  step("a drop above the finger shows the color of the {string} well", name =>
    holdsWell(
      pad.contents.fingerDrop
      ->Option.map(drop => Color.ofHex(drop.color))
      ->Option.getOrThrow(~message="no drop above the finger"),
      name,
    )
  )
  step("the pen taps the {string} well", tapsWell)
  step("the pen tapped the {string} well", tapsWell)
  step("the pen takes the fill", () => pad.contents.sets({...pad.contents.settings, tool: "paint"}))
  step("the pen taps the tool {string}", tapsTool)
  step("the pen tapped the tool {string}", tapsTool)
  step("the pen taps the tool {string} {number} times", (name, times) =>
    for _ in 1 to times {
      tapsTool(name)
    }
  )
  // A drag from the paint button that stops on no style, then a tap on a style.
  let takes = name => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: place().x, y: place().y}
    pad.contents.trays(Down(at, Extra(Style)))
    let beside = {...at, x: at.x -. 20.}
    pad.contents.trays(Move(beside))
    pad.contents.trays(Up(beside))
    taps(Brusher(Tray.styles->Array.indexOf(name)), place())
  }
  // A tap on the paint button goes from the refill to the smudge and back.
  let rec choosesDrop = drop =>
    if pad.contents.settings.drop != drop {
      taps(Extra(Style), place())
      choosesDrop(drop)
    }
  step("the pen taps the paint button", () => taps(Extra(Style), place()))
  let wetsWith = drop => {
    if pad.contents.settings.paper != "wet" {
      takes("gouache")
    }
    choosesDrop(drop)
  }
  step("the pen makes the paper wet with the drop {string}", wetsWith)
  step("the pen made the paper wet with the drop {string}", wetsWith)
  let holdsWet = () => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: place().x, y: place().y}
    pad.contents.trays(Down(at, Extra(Blend)))
    pad.contents.trays(Held(Fixture.pen))
    pad.contents.trays(Up(at))
  }
  step("the pen taps the mix button", () => taps(Extra(Blend), place()))
  let laysAt = (~load, ~d, percent) => Tune.lays(~shape=Tune.shape, ~fill=0., ~load, ~d, ~opacity=percent /. 100.)
  step("a touch of an empty brush at {number}% lays {number} of its paint at its center and {number} halfway to its edge", (
    percent: float,
    center: float,
    side: float,
  ) => {
    expect(laysAt(~load=0.2, ~d=0., percent)).toBeCloseTo(center, ~digits=6)
    expect(laysAt(~load=0.2, ~d=0.5, percent)).toBeCloseTo(side, ~digits=6)
  })
  step("a touch of a full brush lays all its paint at {number}% and at {number}%", (one: float, other: float) =>
    expect((laysAt(~load=1., ~d=0.5, one), laysAt(~load=1., ~d=0.5, other))).toEqual((1., 1.))
  )
  step("the pen holds the mix button", holdsWet)
  // A hold, a slide to the pixels above the modes, or beside them, and a lift.
  let holdsAndSlides = far => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: place().x, y: place().y}
    let above = Pad.mixGrid(pad.contents).beyond->Option.getOrThrow(~message="the modes show no pixels")
    pad.contents.trays(Down(at, Extra(Blend)))
    pad.contents.trays(Held(Fixture.pen))
    let to = {...at, x: above.x +. far, y: above.y}
    pad.contents.trays(Move(to))
    pad.contents.trays(Up(to))
  }
  step("the pen holds the mix button, slides to the pixels above the modes and lifts", () => holdsAndSlides(0.))
  step("the pen holds the mix button, slides beside the pixels and lifts", () => holdsAndSlides(-120.))
  step("the pen holds the mix button, slides to the dry icon and lifts", () => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: place().x, y: place().y}
    let {x, y} = Pad.mixGrid(pad.contents).drying->Option.getOrThrow(~message="the modes show no dry icon")
    pad.contents.trays(Down(at, Extra(Blend)))
    pad.contents.trays(Held(Fixture.pen))
    pad.contents.trays(Move({...at, x, y}))
    pad.contents.trays(Up({...at, x, y}))
  })
  step("the modes show no dry icon", () => expect(Pad.mixGrid(pad.contents).drying).toEqual(None))
  step("no ink is fresh, and the paper holds the line", () => {
    expect(Pad.freshInk(pad.contents)).toBe(false)
    expect(Wet.at(pad.contents.paper, {x: 35., y: 30.}) != None).toBe(true)
  })
  step("the eraser takes {number} of the fresh ink", (opacity: float) => expect(tips.contents.wiped.contents).toBe(opacity))
  step("the ink is fresh again", () => {
    expect(Pad.freshInk(pad.contents)).toBe(true)
    expect(Wet.at(pad.contents.paper, {x: 35., y: 30.})).toEqual(None)
  })
  step("the pen holds the brush {string}", brush => expect(Pad.heldBrush(pad.contents)).toBe(brush))
  step("the modes show with the pixels above them", () => {
    expect(Tray.mixingOf(pad.contents.tray) != None).toBe(true)
    expect(Pad.mixGrid(pad.contents).beyond != None).toBe(true)
  })
  let allPixels = () => {
    pad.contents.selection = pad.contents.strokes->Array.map(stroke => stroke.id)
    Fixture.turnsToPixels(pad.contents)
  }
  step("the pen turns all the lines into pixels", allPixels)
  step("the pen turned all the lines into pixels", allPixels)
  step("the pen takes the brush {string}", takes)
  step("the pen took the brush {string}", takes)
  let steps = ref(0)
  step("the count of painted steps is known", () => steps := tips.contents.engine.steps())
  step("no line is painted again", () => expect(tips.contents.engine.steps()).toBe(steps.contents))
  step("the brush holds {number} line(s) of {string}", (count: int, name) => {
    expect(tips.contents.lines()->Array.filter(line => line.points != [])->Array.length).toBe(count)
    expect(tips.contents.engine.held()).toEqual(Tip.kindOf(name))
  })
  let lastTip = () => (tips.contents.lines()->Array.at(-1)->Option.getOrThrow).start
  step("the tip of the last line started clean", () => {
    let {keeps, load} = lastTip()
    expect((keeps, load)).toEqual((false, 0.))
  })
  step("the tip of the last line has a flatness of {number} and an angle of {number}", (flat, angle) => {
    let {ratio, angle: turned} = lastTip().nib
    expect(ratio).toBeCloseTo(1. -. flat *. (1. -. Nib.flattest), ~digits=6)
    // Chance turns it a little.
    expect(Math.abs(turned *. 180. /. Math.Constants.pi -. angle)).toBeLessThan(Nib.sways +. 0.01)
  })
  step("the paint of the brush is bare at ({number},{number})", (x, y) =>
    expect(tips.contents.engine.at({x, y})).toBe(None)
  )
  step("the paint of the brush shows at ({number},{number})", (x, y) =>
    expect(tips.contents.engine.at({x, y}) != None).toBe(true)
  )
  // A second finger comes: the two move the view, and the line goes.
  step("a second finger takes the line back", () => {
    let pad = pad.contents
    let at = (id, x): Gesture.pointer => {id, kind: Touch, x, y: 60., pressure: 0.5, t: x, mouse: false}
    pad.takes(Down(at(41, 10.)))
    pad.takes(Move(at(41, 30.)))
    pad.takes(Move(at(41, 50.)))
    pad.brushing()
    expect(tips.contents.lines()->Array.length).toBe(1)
    pad.takes(Down(at(42, 90.)))
  })
  // The pencil of the phone page: its lines soak as dry lines, then gouache
  // comes on wet paper.
  step("a pencil line soaked through {string}, and the pen takes gouache", text => {
    takes("pencil")
    draws(text)
    takes("gouache")
  })
  let cellOf = (x, y) => {
    let {paper} = pad.contents
    Wet.cellAt(paper, x * paper.scale.contents, y * paper.scale.contents)
  }
  let lineAt = (x, y) =>
    cellOf(x, y)->Option.flatMap(((tile, index)) =>
      tile.dry->Option.map(({pixels}) => Int.toFloat(pixels->Wet.byte(4 * index + 3)) /. 255.)
    )->Option.getOr(0.)
  step("where the paint is whole, no dry line shows along the row {number}", (y: int) => {
    let whole = Array.fromInitializer(~length=100, x => x + 10)->Array.filter(x =>
      cellOf(x, y)->Option.mapOr(false, ((tile, index)) => Wet.amountOf(tile, index) > 0.99)
    )
    expect(whole->Array.length > 20).toBe(true)
    expect(whole->Array.filter(x => lineAt(x, y) > 0.02)).toEqual([])
  })
  step("the dry line at ({number},{number}) shows by {number}", (x: int, y: int, share: float) =>
    expect(Math.abs(lineAt(x, y) -. share)).toBeLessThan(0.02)
  )
  step("the pen draws through {string}", draws)
  step("the pen draws {number} times through {string}", (times, text) =>
    for _ in 1 to times {
      draws(text)
    }
  )
  let total = () => {
    let sum = ref(0.)
    pad.contents.paper.tiles->Dict.forEach(tile => {
      Wet.cpu(tile)
      for index in 0 to Wet.countOf(tile.scale) / 4 - 1 {
        sum := sum.contents +. Wet.amountOf(tile, index)
      }
    })
    sum.contents
  }
  let known = ref(0.)
  step("the total paint is known", () => known := total())
  step("the total paint is at least {number}% of it", (least: float) =>
    expect(100. *. total() /. known.contents).toBeGreaterThanOrEqual(least)
  )
  step("the pen drew through {string}", draws)
  step("the pen taps at ({number},{number})", (x, y) => Fixture.draws(pad.contents, [{x, y, p: 1.}]))
  step("the pen tapped at ({number},{number})", (x, y) => Fixture.draws(pad.contents, [{x, y, p: 1.}]))
  step("the pen writes through {string} without lifting", text =>
    points(text)->Array.forEachWithIndex((point, index) => {
      let at = Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=point.x, ~y=point.y)
      pad.contents.takes(index == 0 ? Down(at) : Move(at))
    })
  )
  step("the pen strokes the board through {string}", strokesBoard)
  // Each line goes down 256 units from where the one before ended, so it
  // changes a tile that holds paint, and its step keeps a copy of that tile.
  let drawsLines = (count, apart, x, y) =>
    for index in 0 to count - 1 {
      let top = y +. apart *. Int.toFloat(index)
      Fixture.draws(pad.contents, [{x, y: top, p: 1.}, {x, y: top +. apart, p: 1.}])
    }
  step("the pen draws {number} lines of paint, {number} units apart, from ({number},{number}) down", drawsLines)
  step("the pen drew {number} lines of paint, {number} units apart, from ({number},{number}) down", drawsLines)
  step("the setting {string} is {number}", (name, value) =>
    switch name {
    | "width" => pad.contents.sets({...pad.contents.settings, width: value})
    | "opacity" => pad.contents.sets({...pad.contents.settings, opacity: value})
    | "eraser" => pad.contents.sets({...pad.contents.settings, eraser: value})
    | "form" => pad.contents.sets({...pad.contents.settings, brushForm: value})
    | "angle" => pad.contents.sets({...pad.contents.settings, brushAngle: value})
    | "eraserOpacity" => pad.contents.sets({...pad.contents.settings, eraserOpacity: value})
    | _ => JsError.throwWithMessage(`no setting ${name}`)
    }
  )
  step("the brush holds the color of the {string} well with a load of {number}", (name, load) =>
    pad.contents.brush = Some({color: Some(wellPaint(name)), load})
  )
  // The most that the outline changes between two touches, in radii.
  let changes = (~form, a, b) => {
    let nibAt = time => Nib.make(~form, ~angle=0., ~time=Some(time))
    let (one, other) = (nibAt(a), nibAt(b))
    Array.fromInitializer(~length=72, index => {
      let around = Int.toFloat(index) *. Math.Constants.pi /. 36.
      Math.abs(Nib.outline(one, around) -. Nib.outline(other, around))
    })->Math.maxMany
  }
  step("two touches {number} ms apart have outlines at most {number} apart", (wait, most) =>
    [1000., 13000., 50000.]->Array.forEach(start => expect(changes(~form=0.15, start, start +. wait)).toBeLessThan(most))
  )
  step("two touches {number} ms apart have outlines at least {number} apart", (wait, least) =>
    [1000., 13000., 50000.]->Array.forEach(start => expect(changes(~form=0.15, start, start +. wait)).toBeGreaterThan(least))
  )
  step("a brush with the form {number} is the same circle at each touch", form => expect(Nib.make(~form, ~angle=30., ~time=Some(5000.))).toEqual(Nib.round))
  step("a brush with the form {number} has a flatness of {number} and {number} of the irregularity", (form, flat, share) => {
    let {ratio, waves} = Nib.make(~form, ~angle=0., ~time=Some(5000.))
    let {waves: whole} = Nib.make(~form=1., ~angle=0., ~time=Some(5000.))
    expect((1. -. ratio) /. (1. -. Nib.flattest)).toBeCloseTo(flat, ~digits=3)
    expect(waves->Array.getUnsafe(0) /. whole->Array.getUnsafe(0)).toBeCloseTo(share, ~digits=3)
  })
  // Straight from one point to the other, in 60 points, 8 ms apart.
  step("the pen draws from ({number},{number}) to ({number},{number}) while it turns from {number} to {number} degrees", (
    x0,
    y0,
    x1,
    y1,
    from,
    to,
  ) =>
    Fixture.draws(
      pad.contents,
      Array.fromInitializer(~length=60, index => {
        let at = (a, b) => a +. (b -. a) *. Int.toFloat(index) /. 59.
        ({x: at(x0, x1), y: at(y0, y1), p: 1., t: 8. *. Int.toFloat(index), turn: at(from, to) *. Math.Constants.pi /. 180.}: Ink.point)
      }),
    )
  )
  let hand = Nib.hand()
  let turn = ref(None)
  let degrees = value => value *. Math.Constants.pi /. 180.
  let tells = (twist, tilt, azimuth) =>
    turn := Nib.turnOf(hand, ~twist=Some(twist), ~altitude=Some(degrees(90. -. tilt)), ~azimuth=Some(degrees(azimuth)))
  step("the pen tells a rotation of {number}, a tilt of {number} and a direction of {number} degrees", tells)
  step("the pen told a rotation of {number}, a tilt of {number} and a direction of {number} degrees", tells)
  step("the pen turns the brush by {number} degrees", value =>
    expect(turn.contents->Option.getOr(-1.)).toBeCloseTo(degrees(value), ~digits=6)
  )
  step("a pen that turns from {number} to {number} degrees turns the brush by {number} degrees", (from, to, by) => {
    let point = (t, turn): Ink.point => {x: 0., y: 0., p: 1., t, turn: degrees(turn)}
    let turns = Nib.turns([point(0., from), point(1000., to)])
    expect(turns->Array.getUnsafe(1) -. turns->Array.getUnsafe(0)).toBeCloseTo(degrees(by), ~digits=6)
  })
  step("the mixing mode is {string}", mix => pad.contents.sets({...pad.contents.settings, mix}))
  step("the curves of the brush are shape {number}, fill {number}, pickup {number}", (shape, fill, pick) =>
    pad.contents.sets({...pad.contents.settings, brushShape: shape, brushFill: fill, brushPick: pick})
  )
  step("the setting {string} reads {string}", (name, value) =>
    switch name {
    | "mix" => expect(pad.contents.settings.mix).toBe(value)
    | _ => JsError.throwWithMessage(`no setting ${name}`)
    }
  )
  step("the paper at ({number},{number}) is darker than the {string} well", (x, y, name) =>
    expect(paintAt(x, y)->Pair.first).toSatisfy(color => color.l < wellPaint(name).l -. 0.02)
  )
  step("the paper at ({number},{number}) holds some paint", (x, y) =>
    expect(paintAt(x, y)->Pair.second).toBeGreaterThan(0.)
  )
  step("the setting {string} reads {number}", (name, value) =>
    switch name {
    | "width" => expect(pad.contents.settings.width).toBe(value)
    | _ => JsError.throwWithMessage(`no setting ${name}`)
    }
  )
  step("the setting {string} is on", name =>
    switch name {
    | "pressure" => pad.contents.sets({...pad.contents.settings, pressure: true})
    | "gravity" => pad.contents.sets({...pad.contents.settings, gravity: true})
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
  step("the paper is dry", () =>
    if pad.contents.settings.paper == "wet" {
      takes("vector")
    }
  )
  step("the paper is that of a phone", () => {
    mobile := true
    pad := make()
    expect(pad.contents.paper.lanes).toBe(3)
  })
  step("the drop is {string}", drop => pad.contents.sets({...pad.contents.settings, drop}))
  step("the paper is {string}", paper => expect(pad.contents.settings.paper).toBe(paper))
  step("the brush drops {string} after a stroke", drop => expect(pad.contents.settings.drop).toBe(drop))
  step("the host clears the pad", () => pad.contents.clears())
  step("the host loads the pad again with its paint", () => pad := make(~paint=Pad.paint(pad.contents)))

  step("a message says that the paper is full", () =>
    expect(pad.contents.notice->Option.getOr("")->String.startsWith("The paper is full")).toBe(true)
  )
  let whole = ref(Wet.make())
  step("a host saves the whole paper", () => whole := Pad.wholePaper(pad.contents))
  step("the saved paper holds paint at ({number},{number})", (x, y) =>
    expect(Wet.at(whole.contents, {x, y}) != None).toBe(true)
  )
  step("the paper has no tile", () => expect(pad.contents.paper.tiles->Dict.keysToArray).toEqual([]))
  step("the paper has {number} tile(s)", (count: int) =>
    expect(pad.contents.paper.tiles->Dict.keysToArray->Array.length).toBe(count)
  )
  step("the stroke through ({number},{number}) is selected", (x, y) => {
    let found = pad.contents.strokes->Array.filter(stroke => {
      let box = Pad.widthBox(pad.contents, stroke)
      x >= box.left && x <= box.right && y >= box.top && y <= box.bottom
    })
    pad.contents.selection = found->Array.map(stroke => stroke.id)
  })
  step("the budget of the switch is {number} tiles", (count: int) => pad.contents.soakBudget = count)
  step("the pad says {string}", text => expect(pad.contents.notice).toEqual(Some(text)))
  step("the pad says nothing", () => expect(pad.contents.notice).toEqual(None))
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
  step("the paper at ({number},{number}) holds {number} of paint at most", (x, y, amount: float) =>
    expect(paintAt(x, y)->Pair.second).toBeLessThanOrEqual(amount +. 0.005)
  )
  step("the paper at ({number},{number}) holds between {number} and {number} of paint", (x, y, least: float, most: float) => {
    let amount = paintAt(x, y)->Pair.second
    expect((amount, amount >= least && amount <= most)).toEqual((amount, true))
  })
  // The cells of a row, each with the share that the grain lets it take.
  let grains = (x0, x1, y) => {
    let scale = Int.toFloat(pad.contents.paper.scale.contents)
    let count = ((x1 -. x0) *. scale)->Float.toInt
    Array.fromInitializer(~length=count, k => {
      let cx = Math.floor(x0 *. scale) +. Int.toFloat(k)
      let cy = Math.floor(y *. scale)
      (paintAt((cx +. 0.5) /. scale, (cy +. 0.5) /. scale), Mix.share(Mix.indexOf("grain"), ~x=cx, ~y=cy))
    })
  }
  step("the cells from ({number},{number}) to ({number},{number}) hold paint by their grain", (x0, y, x1, _) => {
    let cells = grains(x0, x1, y)
    expect(cells->Array.filter((((_, amount), share)) => Math.abs(amount -. share) > 0.02)).toEqual([])
    expect(cells->Array.some(((_, share)) => share < 0.5)).toBe(true)
  })
  step("the cells from ({number},{number}) to ({number},{number}) took the {string} well over the {string} one by their grain", (x0, y, x1, _, paint, under) => {
    let (own, old) = (wellPaint(paint), wellPaint(under))
    let cells = grains(x0, x1, y)
    expect(
      cells->Array.filter((((color, _), share)) =>
        Wet.gap(old, color) > Wet.gap(old, Board.blend(old, own, share)) +. 0.01
      ),
    ).toEqual([])
    expect(cells->Array.some(((_, share)) => share < 0.5)).toBe(true)
  })
  step("the paper at ({number},{number}) holds less paint than at ({number},{number})", (x, y, u, v) =>
    expect(paintAt(x, y)->Pair.second).toBeLessThan(paintAt(u, v)->Pair.second)
  )
  step("the paper at ({number},{number}) holds {number} of paint", (x, y, amount: float) =>
    expect(paintAt(x, y)->Pair.second).toBeCloseTo(amount, ~digits=2)
  )
  step("the paper at ({number},{number}) holds a color at most {number} of the way from the {string} to the {string} well", (x, y, part: float, one, other) => {
    let (from, to) = (wellPaint(one), wellPaint(other))
    let color = paintAt(x, y)->Pair.first
    expect(Wet.gap(from, color)).toBeLessThanOrEqual(Wet.gap(from, Board.blend(from, to, part)) +. 0.001)
    expect(Wet.gap(from, color)).toBeGreaterThan(0.)
  })
  step("the paper at ({number},{number}) holds a color at least {number} of the way from the {string} to the {string} well", (x, y, part: float, one, other) => {
    let (from, to) = (wellPaint(one), wellPaint(other))
    let color = paintAt(x, y)->Pair.first
    expect(Wet.gap(from, color)).toBeGreaterThanOrEqual(Wet.gap(from, Board.blend(from, to, part)) -. 0.001)
  })
  step("the paper at ({number},{number}) holds more of the {string} well than at ({number},{number})", (x, y, name, ox, oy) => {
    let well = wellPaint(name)
    expect(Wet.gap(well, paintAt(x, y)->Pair.first) +. 0.02).toBeLessThan(Wet.gap(well, paintAt(ox, oy)->Pair.first))
  })
  step("the paper is bare at ({number},{number})", (x, y) => expect(Wet.at(pad.contents.paper, {x, y})).toEqual(None))
  step("the brush holds the color of the {string} well", name => holdsWell(brushColor(), name))
  step("the pen has the color of the {string} well", name =>
    holdsWell(Color.ofHex(Pad.shownColor(pad.contents, Pad.penColor(pad.contents))), name)
  )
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
  step("the color button shows the color of the {string} well", name =>
    holdsWell(Pad.paintShown(pad.contents)->Option.getOrThrow(~message="the button shows the pen")->Color.ofHex, name)
  )
  step("the brush holds no paint", () => expect(Pad.wetBrush(pad.contents).color).toEqual(None))
  step("the brush has a load of about {number}", (load: float) =>
    expect(Pad.wetBrush(pad.contents).load).toBeCloseTo(load, ~digits=1)
  )
  step("the moments of undo keep {number} MB of paper at most", (mb: float) => {
    let {past, future} = pad.contents.box.kept
    let kept =
      [...past, ...future]->Array.reduce(0., (sum, moment) =>
        sum +. EpureSurface.Surface.bytes(moment.patch, Pad.wetLayer)
      )
    expect(kept).toBeGreaterThan(0.)
    expect(kept).toBeLessThanOrEqual(mb *. 1e6)
  })
  step("the first moment keeps the points of its stroke and no paper", () =>
    switch pad.contents.box.kept.past[0] {
    | Some({patch: None, laid: ?Some(Brushed({raw}))}) => expect(raw->Array.length).toBe(2)
    | _ => JsError.throwWithMessage("the first moment keeps its paper, or no points")
    }
  )
  step("the brush is empty", () => expect(Pad.wetBrush(pad.contents).load).toBe(0.))

  // The lift of ink: see `Tip.lifted`.
  let share = ref(0.)
  step("ink that lifts {number}% of old paint", percent => share := percent /. 100.)
  step("{number}% of it stays after {number} passes", (percent, passes) =>
    expect(Tip.stays(~share=share.contents, ~part=passes)).toBeCloseTo(percent /. 100., ~digits=6)
  )
  step("{number}% of it stays after one pass", percent =>
    expect(Tip.stays(~share=share.contents, ~part=1.)).toBeCloseTo(percent /. 100., ~digits=6)
  )
  step("one long step leaves as much as {number} short ones", count => {
    let some = Tip.stays(~share=share.contents, ~part=1. /. count)
    let all = Array.fromInitializer(~length=Float.toInt(count), _ => some)->Array.reduce(1., (left, one) => left *. one)
    expect(all).toBeCloseTo(Tip.stays(~share=share.contents, ~part=1.), ~digits=6)
  })
})
