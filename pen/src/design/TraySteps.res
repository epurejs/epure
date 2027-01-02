open EpureVitest

@module("node:fs") external readCss: ('url, string) => string = "readFileSync"
let cssUrl: 'url = %raw(`new URL("../view/pen.css", import.meta.url)`)

// Steps for Tray.feature. The tray takes its own pointer events, in window
// pixels, with the cell they started on, at the middle that `Tray` gives
// the cell. An option is touched only while its row shows. The timers of
// the view are counted here: a hold comes after `Tray.holdOf` ms.

let names = [
  ("text", 0),
  ("accent", 1),
  ("red", 2),
  ("blue", 3),
  ("amber", 4),
  ("empty", 5),
  ("brush 1.5", 8),
  ("brush 3", 9),
  ("brush 8", 10),
  ("highlighter", 11),
  ("paper", Tray.deskSwatch),
  ("page color", Tray.pageSwatch),
]

let indexOf = (name: string) =>
  switch names->Array.find(((one, _)) => one == name) {
  | Some((_, index)) => index
  | None => JsError.throwWithMessage(`no well named ${name}`)
  }

let toolOf = (name: string): Tray.tool =>
  switch name {
  | "undo" => Undo
  | "redo" => Redo
  | "eraser" => Eraser
  | "paint" => Paint
  | "picker" => Picker
  | "pressure" => PressureTool
  | _ => JsError.throwWithMessage(`no tool named ${name}`)
  }

/** The names that the scenarios give the cells of the tray. */
let cellName = (cell: Tray.cell) =>
  switch cell {
  | Extra(Rows) => "rows"
  | Extra(Pick) => "pick"
  | Tool(Picker) => "palettes"
  | Well(index) if index == Tray.deskSwatch => "paper color"
  | Extra(Paper) => "paper"
  | Extra(Palettes) => "palette"
  | Extra(ClearPaper) => "clear paper"
  | Extra(Blend) => "mix"
  | Tool(Paint) => "fill"
  | Extra(Theme) => "theme"
  | Tool(Redo) => "redo"
  | Tool(PressureTool) => "pressure"
  | Extra(Gravity) => "gravity"
  | Extra(Shape) => "shape"
  | Extra(Style) => "paint"
  | Extra(Zoom) => "zoom"
  | Extra(Hand) => "hand"
  | Extra(Help) => "help"
  | Extra(Fingers) => "finger"
  | Extra(Sheets) => "pages"
  | Extra(Rotate) => "rotate"
  | Well(index) if index == Tray.pageSwatch => "page color"
  | Rule(Guide("none")) => "no guides"
  | Rule(Guide(kind)) => kind
  | Rule(Edge("none")) => "no margin"
  | Rule(Edge(kind)) => `${kind} margin`
  | Rule(Every(mm)) => `${mm->Float.toString} mm`
  | Unit => "mm"
  | Keep(KeepColor) => "color"
  | Keep(KeepLine) => "line"
  | Keep(KeepOpacity) => "opacity"
  | Keep(KeepPressure) => "pressure"
  | Keep(KeepBrush) => "brush"
  | Keep(KeepTeacher) => "teacher"
  | Keep(KeepZoom) => "zoom"
  | Extra(Numbers) => "number"
  | Extra(CopyPalette) => "copy"
  | Extra(ResetPalette) => "reset"
  | Extra(EmptyPalette) => "clear"
  | Numbered(number) => `palette ${(number + 1)->Int.toString}`
  | Keep(Clears) => "empty"
  | Tool(Undo) => "undo"
  | Tool(Eraser) => "eraser"
  | PenCell => "color"
  | LineButton => "line"
  | Grip => "handle"
  | Bar => "bar"
  | Board => "board"
  | Well(_) => "well"
  | Mixer(mode) => (Mix.modes->Array.getUnsafe(mode)).name
  | Brusher(brush) => `brush ${brush->Int.toString}`
  | Tuner(knob) => Tune.nameOf(knob)
  | Palette(_) | Page => "other"
  | Gap => "gap"
  | AllPixels => "all pixels"
  | DryInk => "dry ink"
  }

let choiceName = (choice: Tray.choice) =>
  switch choice {
  | Fixed => "palette"
  | Eyedropper => "picker"
  | Shades => "square"
  | Width => "width"
  | Opacity => "opacity"
  | Options => "options"
  | Pressure => "pressure"
  | Drop => "drop"
  | Opt(Empty) => "empty"
  | Opt(Half) => "half"
  | Opt(Full) => "full"
  }

let finger = 20

@module("node:fs") external readFileSync: ('path, string) => string = "readFileSync"

let penCss = () => readFileSync(%raw(`new URL("../view/pen.css", import.meta.url)`), "utf8")

let starts: array<(string, Color.t)> = [
  ("red", {l: 0.6491, c: 0.2367, h: 27.}),
  ("yellow", {l: 0.8863, c: 0.1801, h: 95.}),
  ("green", {l: 0.8817, c: 0.2226, h: 150.}),
  ("cyan", {l: 0.8707, c: 0.1481, h: 200.}),
  ("blue", {l: 0.6065, c: 0.1998, h: 255.}),
  ("magenta", {l: 0.6652, c: 0.3033, h: 330.}),
]

// A well keeps its color in eight bits a channel: a start color comes back
// within 0.005 of lightness and of strength, and within 1° of hue.
let near = (a: Color.t, b: Color.t) => {
  let turn = Float.mod(Math.abs(a.h -. b.h), 360.)
  Math.abs(a.l -. b.l) < 0.005 && Math.abs(a.c -. b.c) < 0.005 && Math.min(turn, 360. -. turn) < 1.
}

given("a blank pad with its first tray", ({step}) => {
  let host = Fixture.host()
  let themed = ref(false)
  let fingers = ref(false)
  let mobile = ref(false)
  // The taps the host takes, and where they were.
  let takesTaps = ref(false)
  let taken: array<Gesture.spot> = []
  // The page settings the host heard.
  let pageHeard: array<Pages.t> = []
  let make = () =>
    Pad.make(
      ~onPage=page => pageHeard->Array.push(page),
      ~settings=?host.saved->Fixture.withFinger(~on=fingers.contents),
      ~onSettings=json => {
        host.saved = Some(json)
        host.heard->Array.push(json)
      },
      ~onTheme=?themed.contents ? Some(_ => ()) : None,
      ~onTap=?takesTaps.contents
        ? Some(
            spot => {
              taken->Array.push(spot)
              true
            },
          )
        : None,
      ~mobile=mobile.contents,
    )
  let pad = ref(make())
  let first = Tray.first()
  // Where the pointer on the tray is.
  let at: ref<Tray.spot> = ref({Gesture.x: 0., y: 0.})
  let drew = Array.make(~length=Tray.wells, 0)

  let place = (): Tray.spot => {
    let {x, y} = Pad.trayPlace(pad.contents)
    {x, y}
  }
  // The middle of a cell, as the view lays it out. A cell that does not
  // show, as the well that has none, is touched at the place of the tray:
  // the tray reads the cell.
  let cellMiddle = cell => Pad.cellMiddle(pad.contents, cell)->Option.getOr(place())
  let middle = (index): Tray.spot => cellMiddle(Well(index))
  let pointer = (~id, ~kind, spot: Tray.spot): Tray.pointer => {id, kind, x: spot.x, y: spot.y}
  let down = (~id=Fixture.pen, ~kind=Gesture.Pen, cell: Tray.cell, spot: Tray.spot) => {
    at := spot
    pad.contents.trays(Down(pointer(~id, ~kind, spot), cell))
  }
  // The color that the lift would give, or the color the ring opened on.
  let selected = () =>
    switch Tray.menuOf(pad.contents.tray) {
    | Some({phase: Coloring({ring, value})}) => Some(value->Option.getOr(ring.base))
    | Some({phase: Squaring({value})}) => Some(value)
    | _ => None
    }
  // The selected color after the last move, and before the move of a When.
  let lastUnder: ref<option<Color.t>> = ref(None)
  let beforeMove: ref<option<Color.t>> = ref(None)
  let moves = (~id=Fixture.pen, ~kind=Gesture.Pen, spot: Tray.spot) => {
    at := spot
    pad.contents.trays(Move(pointer(~id, ~kind, spot)))
    switch selected() {
    | Some(color) => lastUnder := Some(color)
    | None => ()
    }
  }
  let lifts = (~id=Fixture.pen, ~kind=Gesture.Pen) =>
    pad.contents.trays(Up(pointer(~id, ~kind, at.contents)))
  let taps = (~id=Fixture.pen, ~kind=Gesture.Pen, cell, spot) => {
    down(~id, ~kind, cell, spot)
    lifts(~id, ~kind)
  }
  // The pointer stays on a cell for some ms, with the timers of the view, then lifts.
  let stays = (
    ~id=Fixture.pen,
    ~kind=Gesture.Pen,
    cell: Tray.cell,
    spot,
    ms: float,
    ~lift=true,
  ) => {
    down(~id, ~kind, cell, spot)
    let hold = Int.toFloat(Tray.holdOf(cell, kind))
    if ms >= hold {
      pad.contents.trays(Held(id))
    }
    if lift {
      lifts(~id, ~kind)
    }
  }
  let holds = name => stays(Well(indexOf(name)), middle(indexOf(name)), 150., ~lift=false)
  let menu = () =>
    switch Tray.menuOf(pad.contents.tray) {
    | Some(menu) => menu
    | None => JsError.throwWithMessage("no ring is open")
    }
  let current = () =>
    switch menu().phase {
    | Coloring({ring}) => ring
    | _ => JsError.throwWithMessage("the ring shows no color")
    }
  let group = () =>
    switch menu().phase {
    | Hexagons({groups}) => groups->Array.getUnsafe(groups->Array.length - 1)
    | _ => JsError.throwWithMessage("no hexagons are open")
    }
  // The color of the hexagon that the pen moved to.
  let reached = ref(None)
  let drags = (~id, ~kind, cell, from: Tray.spot, dx, dy) => {
    down(~id, ~kind, cell, from)
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t =>
      moves(~id, ~kind, {x: from.x +. dx *. t, y: from.y +. dy *. t})
    )
    lifts(~id, ~kind)
  }
  let well = name => Pad.wellOf(pad.contents, indexOf(name))
  let gives = (name, change: Tray.well => Tray.well) =>
    pad.contents.wells->Array.setUnsafe(indexOf(name), Some(change(well(name)->Option.getOr({}))))
  let line = () => Fixture.only(pad.contents)
  let heightOf = index => 300. +. Int.toFloat(index) *. 40.
  let draws = count => {
    let drawn = pad.contents.strokes->Array.length
    for index in drawn + 1 to drawn + count {
      let y = heightOf(index)
      Fixture.draws(
        pad.contents,
        Fixture.points(
          `100,${Float.toString(y)} 160,${Float.toString(y)} 220,${Float.toString(y)}`,
        ),
      )
    }
  }
  let nth = (index: int) =>
    pad.contents.strokes[index - 1]->Option.getOrThrow(
      ~message=`the page has no line ${index->Int.toString}`,
    )
  // A pen crosses an edge: it does not jump over it. A glide moves in steps
  // of 2 px, and stops early when `stops` says so.
  let glides = (path: float => Tray.spot, length, ~stops=() => false) => {
    let count = Math.Int.max(1, Math.ceil(length /. 2.)->Float.toInt)
    let index = ref(1)
    while index.contents <= count {
      moves(path(Int.toFloat(index.contents) /. Int.toFloat(count)))
      index := (stops() ? count + 1 : index.contents + 1)
    }
  }
  let glidesTo = (to: Tray.spot, ~stops=?) => {
    let from = at.contents
    glides(t => Rings.add(from, Rings.scale(Rings.sub(to, from), t)), Rings.dist(from, to), ~stops?)
  }
  let form = () => Tray.menuOf(pad.contents.tray)->Option.flatMap(Tray.choicesOf)
  let choices = () => form()->Option.mapOr([], Around.places)
  let names = places => places->Array.map(((choice, _)) => choiceName(choice))->Array.join(", ")
  // The hexagons of the center, as they opened.
  let centerForm: ref<option<Around.t<Tray.choice>>> = ref(None)
  let centered = () => centerForm.contents->Option.getOrThrow(~message="the pen entered no center")
  // The pen glides to the middle of the ring, and stops as soon as it enters
  // the center.
  let ringCenter = ref(None)
  // A ring for a finger is larger: its places are the window's divided by
  // its scale. The pen moves in the window.
  let scaled = (spot: Tray.spot) =>
    Rings.scale(spot, Tray.menuOf(pad.contents.tray)->Option.mapOr(1., Tray.scaleOf))
  let intoCenter = () => {
    let middle = scaled(current().center)
    ringCenter := Some(middle)
    glidesTo(middle, ~stops=() =>
      switch menu().phase {
      | Squaring(_) => true
      | _ => form() != None
      }
    )
    centerForm := form()
  }
  // The pen glides to the hexagon of a choice, and stops as soon as it is on
  // it, or as soon as its hexagon opens a ring, colors, a line or hexagons
  // around it.
  let moveTo = (name: string) => {
    let (choice, spot) =
      choices()
      ->Array.find(((choice, _)) => choiceName(choice) == name)
      ->Option.getOrThrow(~message=`the hexagons show no ${name}`)
    // The width opens the dial: the ring is then no more open.
    let reached = () =>
      switch Tray.menuOf(pad.contents.tray)->Option.map(menu => menu.phase) {
      | Some(Choosing({form, on})) => on == Some(choice) || Rings.dist(form.center, spot) < 1.
      | _ => true
      }
    glidesTo(scaled(spot), ~stops=reached)
  }
  let penCellMiddle = () => cellMiddle(PenCell)
  // A press on the color button opens the ring of the pen at once, with the
  // pen on the pen's hue, halfway to the outer edge.
  let holdsPenCell = () => down(PenCell, penCellMiddle())

  step("the pen is set to the width {number} at {number}%", (width, percent) =>
    pad.contents.sets({...pad.contents.settings, width, opacity: percent /. 100.})
  )
  step("the pen's pressure is set {string}", (state: string) =>
    pad.contents.sets({...pad.contents.settings, pressure: state == "on"})
  )
  step("the {string} well is given the pressure", name =>
    gives(name, well => {...well, pressure: true})
  )
  step("the {string} well is given the drop {string}", (name, drop) =>
    gives(name, well => {...well, drop})
  )
  step("the {string} well is given the opacity {number}%", (name, percent) =>
    gives(name, well => {...well, opacity: percent /. 100.})
  )
  step("the {string} well is given the width {number}", (name, width) =>
    gives(name, well => {...well, width})
  )
  step("the {string} well is given the color {string}", (name, color) =>
    gives(name, well => {...well, color})
  )
  step("the brush took the paint of the {string} well", name =>
    pad.contents.brush = Some({
      color: Some(
        Color.ofHex(
          Pad.shownColor(pad.contents, well(name)->Option.flatMap(well => well.color)->Option.getOrThrow),
        ),
      ),
      load: 0.5,
    })
  )
  step("the pen paints on wet paper", () =>
    pad.contents.sets({...pad.contents.settings, paper: "wet"})
  )
  step("the pen paints on wet paper with the drop {string}", drop =>
    pad.contents.sets({...pad.contents.settings, paper: "wet", drop})
  )
  step("the host gives the theme switch", () => {
    themed := true
    pad := make()
  })
  step("the host takes the finger taps", () => {
    takesTaps := true
    pad := make()
  })
  step("the host has the tap at ({number},{number})", (x, y) =>
    expect(taken).toEqual([({x, y}: Gesture.spot)])
  )
  step("a left hand", () => pad.contents.sets({...pad.contents.settings, hand: "left"}))
  step("the tray is at ({number},{number}) in a window of {number} by {number}", (
    x,
    y,
    width,
    height,
  ) => {
    pad.contents.fits({width, height})
    pad.contents.trayAt = Some({x, y})
  })
  step("the window becomes {number} by {number}", (width, height) =>
    pad.contents.fits({width, height})
  )
  step(
    "the tray is at ({number},{number}) in a window of {number} by {number} with {number} px of status bar",
    (x, y, width, height, top) => {
      pad.contents.insets = {...Tray.noInsets, top}
      pad.contents.fits({width, height})
      pad.contents.trayAt = Some({x, y})
    },
  )
  step("the window has {number} px of status bar", top => {
    pad.contents.insets = {...Tray.noInsets, top}
    pad.contents.fits(pad.contents.window)
  })
  step("the host loads the pad again from its settings", () => pad := make())
  step("the theme becomes dark", () => pad.contents.theme = "dark")
  step("the page gives the purple {string}", purple =>
    pad.contents.tokens = {...Ink.noTokens, purple}
  )
  let saves = (name, value: JSON.t) => {
    let fields = switch host.saved {
    | Some(Object(fields)) => fields->Dict.copy
    | _ => Dict.make()
    }
    fields->Dict.set(name, value)
    host.saved = Some(Object(fields))
  }
  step("the wells of another device come, with its pen blue and its tray at ({number},{number})", (
    x,
    y,
  ) => {
    let wells = Tray.first()
    wells->Array.setUnsafe(indexOf("empty"), Some({color: "#123456ff"}))
    let settings = {...Ink.defaults, color: "#0000ffff", width: 9.}
    pad.contents->Pad.takesShared(Pad.saving(settings, wells, Some({x, y}), ~hidden=true))
  })
  step("the shared part of the settings has the wells, and no color, width, tool or tray", () => {
    let has = part =>
      switch host.saved->Option.map(part) {
      | Some(JSON.Object(fields)) =>
        ["wells", "picker", "color", "width", "tool", "tray"]->Array.filter(
          name => fields->Dict.get(name) != None,
        )
      | _ => []
      }
    expect((has(Pad.sharedOf), has(Pad.deviceOf))).toEqual((
      ["wells", "picker"],
      ["color", "width", "tool", "tray"],
    ))
  })
  step("the shared part of the settings holds {string}", list => {
    let names = list->String.split(", ")
    expect(
      switch host.saved->Option.map(Pad.sharedOf) {
      | Some(JSON.Object(fields)) => names->Array.filter(name => fields->Dict.get(name) != None)
      | _ => []
      },
    ).toEqual(names)
  })
  step("the device keeps {string}", list => {
    let names = list->String.split(", ")
    expect(
      switch host.saved->Option.map(Pad.deviceOf) {
      | Some(JSON.Object(fields)) => names->Array.filter(name => fields->Dict.get(name) != None)
      | _ => []
      },
    ).toEqual(names)
  })
  step(
    "another device sends {number} rows of wells, the drop {string}, wet paper and the pressure on",
    (rows: int, drop) => {
      let wells = Tray.first()
      let settings = {...Ink.defaults, rows, drop, paper: "wet", pressure: true}
      pad.contents->Pad.takesShared(Pad.sharedOf(Pad.saving(settings, wells, None)))
    },
  )
  step("the host saved the color {string}", color => saves("color", String(color)))
  step("the host saved the picker {string}", picker => saves("picker", String(picker)))
  step("the host saved the setting {string} as {string}", (name, value) => saves(name, String(value)))
  step("the host saved the pen mode that the person chose", () => {
    saves("finger", Boolean(false))
  })
  step("the host sets the picker {string}", picker =>
    pad.contents.sets({...pad.contents.settings, picker})
  )
  step("the host saved the paper {string}", paper => saves("paper", String(paper)))
  let savesWell = (name, value: JSON.t) => {
    let wells = Tray.first()->Array.map(well => Pad.json(well))
    wells->Array.setUnsafe(indexOf(name), value)
    saves("wells", Array(wells))
  }
  step("the host saved the {string} well as {string}", (name, _) => savesWell(name, Number(3.)))
  step("the host saved {number} wells, each with the width {number}", (count: int, width) =>
    saves("wells", Array(Array.make(~length=count, Pad.json(({width: width}: Tray.well)))))
  )
  step("the host saved the {string} well with the pressure off", name =>
    savesWell(
      name,
      Pad.json({...first->Array.getUnsafe(indexOf(name))->Option.getOr({}), pressure: false}),
    )
  )
  step("the host saved the {string} well with the pressure on", name =>
    savesWell(
      name,
      Pad.json({...first->Array.getUnsafe(indexOf(name))->Option.getOr({}), pressure: true}),
    )
  )
  step("the host saved the {string} well with the drop {string}", (name, drop) =>
    savesWell(name, Pad.json({...first->Array.getUnsafe(indexOf(name))->Option.getOr({}), drop}))
  )
  step("the host saved the {string} well with the opacity {number}%", (name, percent) =>
    savesWell(
      name,
      Pad.json({
        ...first->Array.getUnsafe(indexOf(name))->Option.getOr({}),
        opacity: percent /. 100.,
      }),
    )
  )
  step("the wells are watched", () =>
    drew->Array.forEachWithIndex(
      (_, index) => {
        let seen = ref(false)
        let read = ref(None)
        Tilia.observe(
          () => {
            read := pad.contents.wells->Array.getUnsafe(index)
            if seen.contents {
              drew->Array.setUnsafe(index, drew->Array.getUnsafe(index) + 1)
            }
            seen := true
          },
        )->ignore
      },
    )
  )

  let tapsWell = name => taps(Well(indexOf(name)), middle(indexOf(name)))
  step("the pen taps the {string} well", tapsWell)
  step("the pen tapped the {string} well", tapsWell)
  let toolMiddle = name => cellMiddle(Tool(toolOf(name)))
  let tapsTool = name => taps(Tool(toolOf(name)), toolMiddle(name))
  let tapsPenCell = () => taps(PenCell, penCellMiddle())
  step("the pen taps the color button", tapsPenCell)
  step("the pen tapped the color button", tapsPenCell)
  step("a finger taps the color button", () => taps(~id=finger, ~kind=Touch, PenCell, penCellMiddle()))
  step("the pen presses the color button", holdsPenCell)
  step("the pen pressed the color button", holdsPenCell)
  step("the pen touches the color button", () => down(PenCell, penCellMiddle()))
  step("the pen touched the color button", () => down(PenCell, penCellMiddle()))
  step("a finger touches the color button", () => down(~id=finger, ~kind=Touch, PenCell, penCellMiddle()))
  step("a finger touched the color button", () => down(~id=finger, ~kind=Touch, PenCell, penCellMiddle()))
  // The finger mode.
  step("the finger mode is turned on", () =>
    if !pad.contents.finger {
      pad.contents.sets({...pad.contents.settings, finger: true})
    }
  )
  step("the finger mode is on", () => expect(pad.contents.finger).toBe(true))
  step("the finger mode is off", () => expect(pad.contents.finger).toBe(false))
  step("the device keeps the field {string}", field =>
    expect(Pad.deviceFields->Array.includes(field)).toBe(true)
  )
  step("a finger taps the {string} well", name => {
    down(~id=finger, ~kind=Touch, Well(indexOf(name)), middle(indexOf(name)))
    lifts(~id=finger, ~kind=Touch)
  })
  step("the pen has the color of the {string} well before", name =>
    expect(pad.contents.settings.color).toBe(
      Tray.first()[indexOf(name)]
      ->Option.flatMap(well => well)
      ->Option.flatMap(well => well.color)
      ->Option.getOrThrow(~message=`the ${name} well had no color`),
    )
  )
  step("no well has its options open", () => expect(pad.contents.wellRow).toEqual(None))
  step("the middle of the well {number} is at ({number},{number})", (number, x, y) => {
    let at = middle(number->Float.toInt - 1)
    expect((at.x, at.y)).toEqual((x, y))
  })
  step("the middle of the well {number} is not at ({number},{number})", (number, x, y) =>
    expect(Rings.dist(middle(number->Float.toInt - 1), {x, y}) > 10.).toBe(true)
  )
  let corner = (~right) => {
    let {place, width, shape}: Tray.layout = Pad.trayLayout(pad.contents)
    ({Gesture.x: right ? place.x +. width : place.x, y: place.y +. Tray.heightOf(shape, ~width)})
  }
  let pitch = () => Tray.wellPitch(Pad.trayLayout(pad.contents))
  step("the bottom left corner of the tray is one well left and one row up from ({number},{number})", (x, y) => {
    let at = corner(~right=false)
    let (column, row) = pitch()
    expect(at.x).toBeCloseTo(x -. column, ~digits=6)
    expect(at.y).toBeCloseTo(y -. row, ~digits=6)
  })
  step("the bottom right corner of the tray is one well right and one row up from ({number},{number})", (x, y) => {
    let at = corner(~right=true)
    let (column, row) = pitch()
    expect(at.x).toBeCloseTo(x +. column, ~digits=6)
    expect(at.y).toBeCloseTo(y -. row, ~digits=6)
  })
  step("the tray is at ({number},{number}) to a hundredth", (x, y) => {
    let at = Pad.trayPlace(pad.contents)
    expect(at.x).toBeCloseTo(x, ~digits=2)
    expect(at.y).toBeCloseTo(y, ~digits=2)
  })
  step("the bottom left corner of the tray is at ({number},{number})", (x, y) => {
    let at = corner(~right=false)
    expect((at.x, at.y)).toEqual((x, y))
  })
  step("the bottom right corner of the tray is at ({number},{number})", (x, y) => {
    let at = corner(~right=true)
    expect((at.x, at.y)).toEqual((x, y))
  })
  step("the board lies above ({number},{number})", (x, y) => {
    let board = Pad.boardBoxOf(pad.contents)
    expect((Pad.boardShows(pad.contents), board.y +. board.h <= y, board.x <= x)).toEqual((true, true, true))
  })
  step("the color button is not at ({number},{number})", (x, y) =>
    expect(Rings.dist(penCellMiddle(), {x, y}) > 10.).toBe(true)
  )
  // The bar and the handle.
  step("the pen drags the bar by ({number},{number})", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, Bar, cellMiddle(Bar), dx, dy)
  )
  step("a finger drags the bar by ({number},{number})", (dx, dy) =>
    drags(~id=finger, ~kind=Touch, Bar, cellMiddle(Bar), dx, dy)
  )
  step("a finger drags the color button by ({number},{number})", (dx, dy) =>
    drags(~id=finger, ~kind=Touch, PenCell, penCellMiddle(), dx, dy)
  )
  step("a finger drags from the option {string} by ({number},{number})", (name, dx, dy) => {
    let cell = Pad.optionCells(pad.contents)
      ->Array.find(cell => cellName(cell) == name)
      ->Option.getOrThrow(~message=`no option ${name} shows`)
    drags(~id=finger, ~kind=Touch, cell, cellMiddle(cell), dx, dy)
  })
  step("the pen stays {number} ms on the color button", ms =>
    stays(PenCell, penCellMiddle(), ms, ~lift=false)
  )
  step("a finger stays {number} ms on the color button", ms =>
    stays(~id=finger, ~kind=Touch, PenCell, penCellMiddle(), ms, ~lift=false)
  )
  step("the pen taps the tool {string}", tapsTool)
  step("the pen tapped the tool {string}", tapsTool)
  let fingerTapsTool = name => taps(~id=finger, ~kind=Touch, Tool(toolOf(name)), toolMiddle(name))
  step("a finger tapped the tool {string}", fingerTapsTool)
  step("a finger taps the tool {string}", fingerTapsTool)
  step("the pen touches the tool {string}", name => down(Tool(toolOf(name)), toolMiddle(name)))
  let holdsTool = name => {
    let cell: Tray.cell = Tool(toolOf(name))
    stays(cell, toolMiddle(name), Int.toFloat(Tray.holdOf(cell, Pen)), ~lift=false)
  }
  step("a finger holds the tool {string}", name => {
    let cell: Tray.cell = Tool(toolOf(name))
    stays(~id=finger, ~kind=Touch, cell, toolMiddle(name), Int.toFloat(Tray.holdOf(cell, Touch)), ~lift=false)
  })
  step("the finger moves up {number} px", (dy: float) => {
    let from = at.contents
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t => moves(~id=finger, ~kind=Touch, {x: from.x, y: from.y -. dy *. t}))
  })
  step("the pen holds the tool {string}", holdsTool)
  step("the pen held the tool {string}", holdsTool)
  let palettesForm = () => Tray.palettesOf(pad.contents.tray, ~hand=pad.contents.settings.hand)
  let palettes = () => palettesForm()->Option.mapOr([], Around.places)
  let paletteAt = sign =>
    palettes()
    ->Array.find(((palette, _)) => palette.sign == sign)
    ->Option.getOrThrow(~message=`no hexagon of the palette ${sign} is open`)
  let tapsPalette = (~id=Fixture.pen, ~kind=Gesture.Pen, sign) => {
    let (palette, spot) = paletteAt(sign)
    taps(~id, ~kind, Palette(palette.picker), spot)
  }
  step("the pen taps the palette {string}", sign => tapsPalette(sign))
  step("a finger taps the palette {string}", sign => tapsPalette(~id=finger, ~kind=Touch, sign))
  step("the pen moves to the palette {string}", sign => glidesTo(paletteAt(sign)->Pair.second))
  step("the picker shows the Teacher colors", () =>
    pad.contents.sets({...pad.contents.settings, picker: "T"})
  )
  // An option of the row that shows, by its name.
  // The fill and the drop of the bar answer to their names too.
  let optionOf = name =>
    [
      ...Pad.optionCells(pad.contents),
      ...Tray.bar,
    ]
    ->Array.find(cell => cellName(cell) == name)
    ->Option.getOrThrow(~message=`no option ${name} shows`)
  let optionMiddle = cell =>
    Pad.cellMiddle(pad.contents, cell)->Option.getOrThrow(~message="the option does not show")
  let tapsOption = (~id=Fixture.pen, ~kind=Gesture.Pen, name) => {
    let cell = optionOf(name)
    taps(~id, ~kind, cell, optionMiddle(cell))
  }
  let holdsOption = name => {
    let cell = optionOf(name)
    stays(cell, optionMiddle(cell), Int.toFloat(Tray.holdOf(cell, Pen)), ~lift=false)
  }
  // The rectangles of the mix button and of the paint button.
  let mixGrid = () => Pad.mixGrid(pad.contents)
  let styleGrid = () => Tray.styleGridOf(Pad.trayLayout(pad.contents), ~window=pad.contents.window)
  let modeAt = name => {
    let index = Mix.indexOf(name)
    (index, mixGrid().places->Array.getUnsafe(index))
  }
  let styleAt = name => {
    let index = Tray.styles->Array.indexOf(name)
    (index, styleGrid().places->Array.getUnsafe(index))
  }
  let inColumns = (grid: Tray.grid, count: int, name, ~columns=2, ~above) => {
    let button = optionMiddle(optionOf(name))
    let far = place => above ? button.y -. place : place -. button.y
    let {places, box, pitch} = grid
    expect(places->Array.length).toBe(count)
    expect(places->Array.map(({x}) => x)->Set.fromArray->Set.size).toBe(columns)
    // The first row is the closest, with the button in its middle.
    let closest = places->Array.toSorted((a, b) => far(a.y) -. far(b.y))
    let first = closest->Array.getUnsafe(0)
    let row = closest->Array.slice(~start=0, ~end=columns)
    row->Array.forEach(({y}) => expect(y).toBe(first.y))
    expect(row->Array.reduce(0., (sum, {x}) => sum +. x) /. Int.toFloat(columns)).toBeCloseTo(button.x, ~digits=6)
    expect(far(first.y)).toBeLessThan(1.8 *. pitch)
    expect(far(first.y)).toBeGreaterThan(pitch /. 2.)
    places->Array.forEach(({x, y}) => {
      expect(far(y) >= far(first.y)).toBe(true)
      expect((x > box.x, x < box.x +. box.w, y > box.y, y < box.y +. box.h)).toEqual((true, true, true, true))
    })
    expect(Tray.gridAt(grid, button)).toEqual(None)
  }
  step("the mixing modes show {number} options in three columns right above the button {string}", (count: int, name) => {
    expect(Tray.mixingOf(pad.contents.tray) != None).toBe(true)
    inColumns(mixGrid(), count, name, ~columns=Mix.columns, ~above=true)
  })
  step("the mixing modes show these rows, from the top:", (rows: array<array<string>>) => {
    let places = mixGrid().places
    let sorted = Mix.modes->Array.mapWithIndex(({name}, index) => (name, places->Array.getUnsafe(index)))
    sorted->Array.sort(((_, a), (_, b)) => a.y == b.y ? a.x -. b.x : a.y -. b.y)
    expect(sorted->Array.map(((name, _)) => name)).toEqual(rows->Array.flat->Array.map(String.trim)->Array.filter(name => name != ""))
  })
  step("the mixing modes show {number} options in three columns right under the button {string}", (count: int, name) => {
    expect(Tray.mixingOf(pad.contents.tray) != None).toBe(true)
    inColumns(mixGrid(), count, name, ~columns=Mix.columns, ~above=false)
  })
  step("the styles show {number} options in two columns right above the button {string}", (count: int, name) => {
    expect(Tray.brushingOf(pad.contents.tray) != None).toBe(true)
    inColumns(styleGrid(), count, name, ~above=true)
  })
  step("the pixels show in a row of their own above the modes", () => {
    let {places, box, pitch, beyond} = mixGrid()
    let {x, y} = beyond->Option.getOrThrow(~message="the modes show no pixels")
    let top = places->Array.reduce(Float.Constants.positiveInfinity, (top, place) => Math.min(top, place.y))
    expect(top -. y).toBeCloseTo(pitch, ~digits=6)
    expect((x > box.x, x < box.x +. box.w, y > box.y)).toEqual((true, true, true))
  })
  step("the modes show no pixels", () => expect(mixGrid().beyond).toEqual(None))
  step("the pen taps the pixels above the modes", () =>
    taps(AllPixels, mixGrid().beyond->Option.getOrThrow(~message="the modes show no pixels"))
  )
  step("the window is {number} high", (height: float) =>
    pad.contents.window = {...pad.contents.window, height}
  )
  step("all the modes and the pixels lie in the window", () => {
    let {y, h} = mixGrid().box
    expect((y >= 0., y +. h <= pad.contents.window.height)).toEqual((true, true))
  })
  step("the mixing modes are closed", () => expect(Tray.mixingOf(pad.contents.tray)).toEqual(None))
  step("the tray is moved to ({number},{number})", (x, y) => pad.contents.trayAt = Some({x, y}))
  step("the pen slides to the mode {string} and lifts", name => {
    let (_, place) = modeAt(name)
    moves(place)
    lifts()
  })
  step("the pen taps the mode {string}", name => {
    let (index, place) = modeAt(name)
    taps(Mixer(index), place)
  })
  step("a pad where the finger draws", () => {
    fingers := true
    pad := make()
  })
  step("the styles are open", () => expect(Tray.brushingOf(pad.contents.tray) != None).toBe(true))
  step("the styles are closed", () => expect(Tray.brushingOf(pad.contents.tray)).toEqual(None))
  // The drag stops beside the button, on no style.
  let dragsOut = name => {
    let cell = optionOf(name)
    let from = optionMiddle(cell)
    down(cell, from)
    moves({x: from.x -. 20., y: from.y})
  }
  step("the pen drags out of the option {string}", dragsOut)
  step("the pen dragged out of the option {string}", dragsOut)
  step("the styles show these rows, from the top:", (rows: array<array<string>>) => {
    let places = styleGrid().places
    let sorted = Tray.styles->Array.mapWithIndex((name, index) => (name, places->Array.getUnsafe(index)))
    sorted->Array.sort(((_, a), (_, b)) => a.y == b.y ? a.x -. b.x : a.y -. b.y)
    expect(sorted->Array.map(((name, _)) => name)).toEqual(rows->Array.flat->Array.map(String.trim)->Array.filter(name => name != ""))
  })
  let takesStyle = name => {
    dragsOut("paint")
    let (_, place) = styleAt(name)
    moves(place)
    lifts()
  }
  step("the pen takes the style {string}", takesStyle)
  step("the pen took the style {string}", takesStyle)
  step("the style of the pen is {string}", name => expect(Pad.styleOf(pad.contents)).toBe(name))
  step("the paint button shows {string}", name =>
    expect(Pad.extraSign(pad.contents, Style)->Pair.first).toBe(name)
  )
  let laneOf = button => {
    let (_, first, last) =
      Pad.linkedOptions(pad.contents)
      ->Array.find(((one, _, _)) => one == button)
      ->Option.getOrThrow(~message="no link")
    let layout = Pad.trayLayout(pad.contents)
    let link = Tray.linkOf(layout, button, ~at=?Pad.optionIndex(pad.contents, button), ~first, ~last)->Option.getOrThrow(~message="no lane")
    (link, Array.fromInitializer(~length=last - first + 1, k => Tray.optionMiddle(layout, first + k)))
  }
  let holdsOptions = button => {
    let ({Tray.ring: ring, line, lane}, options) = laneOf(button)
    options->Array.forEach(at => {
      let {x, y} = at->Option.getOrThrow
      expect((x > lane.x, x < lane.x +. lane.w, y > lane.y, y < lane.y +. lane.h)).toEqual((true, true, true, true))
    })
    expect((ring, line.y == ring.y, line.y +. line.h > lane.y)).toEqual((
      switch button {
      | Well(_) | Extra(_) => Pad.cellMiddle(pad.contents, button)->Option.getOrThrow
      | _ => Tray.barMiddle(Pad.trayLayout(pad.contents), button)
      },
      true,
      true,
    ))
  }
  step("the lane of the {string} well holds its options", name => holdsOptions(Well(indexOf(name))))
  step("the lane of the line button holds its options", () => holdsOptions(LineButton))
  step("the lane of the color button holds its options", () => holdsOptions(PenCell))
  step("the lane of the paper button holds its options", () => holdsOptions(Extra(Paper)))
  step("the lane of the paper button has {number} lines", (count: int) => {
    let ({Tray.lane: lane}, _) = laneOf(Extra(Paper))
    expect(Math.round(lane.h /. 36.)->Float.toInt).toBe(count)
  })
  step("the person chose {number} rows of wells", (rows: int) =>
    pad.contents.sets({...pad.contents.settings, rows})
  )
  // The box reads the strokes in the middle of their change.
  step("the box of the selection is watched", () =>
    ignore(Tilia.watch(() => (pad.contents.selection, pad.contents.selectionBox), _ => ()))
  )
  step("the page has {number} line", (count: int) => expect(pad.contents.strokes->Array.length).toBe(count))
  step("the page has {number} lines", (count: int) =>
    expect(pad.contents.strokes->Array.length).toBe(count)
  )
  let redoAt = () => Tray.redoPlace(Pad.trayLayout(pad.contents))
  step("the pen slides to redo and lifts", () => {
    moves(redoAt())
    lifts()
  })
  step("the pen taps redo above undo", () => taps(Tool(Redo), redoAt()))
  step("redo shows above undo", () => {
    expect(Tray.redoing(pad.contents.tray) != None).toBe(true)
    expect(redoAt().y).toBeLessThan(Tray.barMiddle(Pad.trayLayout(pad.contents), Tool(Undo)).y)
  })
  step("redo is hidden", () => expect(Tray.redoing(pad.contents.tray)).toEqual(None))
  step("a finger drags from the eraser by ({number},{number})", (dx, dy) => {
    let {x, y} = Tray.barMiddle(Pad.trayLayout(pad.contents), Tool(Eraser))
    down(~id=7, ~kind=Touch, Tool(Eraser), {x, y})
    moves(~id=7, ~kind=Touch, {x: x +. dx, y: y +. dy})
    lifts(~id=7, ~kind=Touch)
  })
  step("the pen slides to the style {string} and lifts", name => {
    let (_, place) = styleAt(name)
    moves(place)
    lifts()
  })
  step("the pen taps the style {string}", name => {
    let (index, place) = styleAt(name)
    taps(Brusher(index), place)
  })
  step("the pen turns all the lines into pixels", () => {
    pad.contents.selection = pad.contents.strokes->Array.map(stroke => stroke.id)
    Fixture.turnsToPixels(pad.contents)
  })
  step("the brush of the pen is {string} with the mode {string}", (name, mix) => {
    pad.contents.sets({...pad.contents.settings, mix, brushName: name})
  })
  step("the {string} well is given the brush {string} with the mode {string}", (name, brush, mix) =>
    gives(name, well => {...well, brush, mix})
  )
  step("the {string} well holds the brush {string} with the mode {string}", (name, brush, mix) => {
    expect(well(name)->Option.flatMap(well => well.brush)).toEqual(Some(brush))
    expect(well(name)->Option.flatMap(well => well.mix)).toEqual(Some(mix))
  })
  step("the {string} well holds the mode {string}", (name, mix) =>
    expect(well(name)->Option.flatMap(well => well.mix)).toEqual(Some(mix))
  )
  step("the {string} well holds no brush", name =>
    expect(well(name)->Option.flatMap(well => well.mix)).toEqual(None)
  )
  step("the mixing mode of the pen is {string}", name => expect(pad.contents.settings.mix).toBe(name))
  step("the pen taps the option {string}", name => tapsOption(name))
  step("the pen taps the button {string} of the bar", name => tapsOption(name))
  step("the pen tapped the button {string} of the bar", name => tapsOption(name))
  step("the pen tapped the option {string}", name => tapsOption(name))
  step("a finger taps the option {string}", name => tapsOption(~id=finger, ~kind=Touch, name))
  step("a finger tapped the option {string}", name => tapsOption(~id=finger, ~kind=Touch, name))
  step("the pen holds the option {string}", holdsOption)
  step("the pen held the option {string}", holdsOption)
  step("the pen touches the option {string}", name => {
    let cell = optionOf(name)
    down(cell, optionMiddle(cell))
  })
  let opensPaint = () =>
    if !(Pad.openRows(pad.contents)->Array.includes(PaintRow)) {
      tapsPenCell()
    }
  let opensBrush = () =>
    if !(Pad.openRows(pad.contents)->Array.includes(BrushRow)) {
      taps(LineButton, cellMiddle(LineButton))
    }
  let opensSub = (row: Tray.row, name) => {
    opensPaint()
    if !(Pad.openRows(pad.contents)->Array.includes(row)) {
      tapsOption(name)
    }
  }
  let opensPaper = () => opensSub(PaperRow, "paper")
  step("the pen opened the paint options", opensPaint)
  step("the pen opened the brush options", opensBrush)
  step("the pen opened the paper options", opensPaper)
  // The paper and the page color are in the paper options.
  let swatchName = name => name == "paper" ? "paper color" : name
  // The color of the pages shows with the pages.
  let opensSwatches = name => {
    opensPaper()
    if name == "page color" && !pad.contents.page.on {
      tapsOption("pages")
    }
  }
  let holdsSwatch = name => {
    opensSwatches(name)
    holdsOption(swatchName(name))
  }
  let tapsSwatch = name => {
    opensSwatches(name)
    tapsOption(swatchName(name))
  }
  step("the host lays the images of a PDF", () =>
    pad.contents.lays(
      Some({
        paper: "#ffffffff",
        tiles: [{key: "pdf-1", image: Backdrop.image(0), x: 0., y: 0., width: 800., height: 1131.}],
        kept: [],
      }),
    )
  )
  step("the pen taps the swatch {string}", tapsSwatch)
  step("the pen tapped the swatch {string}", tapsSwatch)
  step("the pen holds the swatch {string}", holdsSwatch)
  step("the pen held the swatch {string}", holdsSwatch)
  step("the pen stays {number} ms on the {string} well", (ms, name) =>
    stays(Well(indexOf(name)), middle(indexOf(name)), ms, ~lift=false)
  )
  step("a finger stays {number} ms on the {string} well", (ms, name) =>
    stays(~id=finger, ~kind=Touch, Well(indexOf(name)), middle(indexOf(name)), ms, ~lift=false)
  )
  step("the pen stays {number} ms on the tool {string}", (ms, name) =>
    stays(Tool(toolOf(name)), place(), ms)
  )
  step("the pen holds the {string} well", holds)
  step("the pen touches the {string} well", name => down(Well(indexOf(name)), middle(indexOf(name))))
  // A finger that slides a little on a well, then stays: the hold counts
  // from the touch.
  step("a finger moves {number} px on the {string} well and stays there {number} ms", (
    distance,
    name,
    ms,
  ) => {
    let from = middle(indexOf(name))
    down(~id=finger, ~kind=Touch, Well(indexOf(name)), from)
    moves(~id=finger, ~kind=Touch, {x: from.x +. distance, y: from.y})
    if ms >= Int.toFloat(Tray.holdOf(Well(indexOf(name)), Touch)) {
      pad.contents.trays(Held(finger))
    }
    lifts(~id=finger, ~kind=Touch)
  })
  step("the pen rolls {number} px on the option {string} and stays there {number} ms", (distance, name, ms) => {
    let cell = optionOf(name)
    let from = optionMiddle(cell)
    down(cell, from)
    moves({x: from.x +. distance, y: from.y})
    if ms >= Int.toFloat(Tray.holdOf(cell, Pen)) {
      pad.contents.trays(Held(1))
    }
    lifts()
  })
  step("a finger moves {number} px on the option {string} and stays there {number} ms", (
    distance,
    name,
    ms,
  ) => {
    let cell = optionOf(name)
    let from = optionMiddle(cell)
    down(~id=finger, ~kind=Touch, cell, from)
    moves(~id=finger, ~kind=Touch, {x: from.x +. distance, y: from.y})
    if ms >= Int.toFloat(Tray.holdOf(cell, Touch)) {
      pad.contents.trays(Held(finger))
    }
    lifts(~id=finger, ~kind=Touch)
  })
  // A hold on a well opens its options: the pen then lifts.
  step("the pen held the {string} well", name => {
    holds(name)
    lifts()
  })
  step("a finger tapped the {string} well", name => {
    down(~id=finger, ~kind=Touch, Well(indexOf(name)), middle(indexOf(name)))
    lifts(~id=finger, ~kind=Touch)
  })
  let opensCenter = name => {
    holds(name)
    intoCenter()
  }
  step("the pen opens the hexagons of the {string} well", opensCenter)
  step("the pen opened the hexagons of the {string} well", opensCenter)
  let opensChoice = (choice, name) => {
    opensCenter(name)
    moveTo(choice)
  }
  step("the pen opens the width of the {string} well", name => opensChoice("width", name))
  step("the pen opened the width of the {string} well", name => opensChoice("width", name))
  step("the pen opened the opacity of the {string} well", name => opensChoice("opacity", name))
  // The center of the ring of the pen holds no hexagons: the width is the
  // dial of the line button, and the rest the hexagons of a swatch.
  let opensOfPen = choice =>
    if choice == "width" {
      down(LineButton, cellMiddle(LineButton))
    } else {
      holdsPenCell()
      intoCenter()
      moveTo(choice)
    }
  step("the pen opens the width of the pen", () => opensOfPen("width"))
  step("the pen opened the width of the pen", () => opensOfPen("width"))
  step("the pen opens the opacity of the pen", () => opensOfPen("opacity"))
  step("the pen opened the opacity of the pen", () => opensOfPen("opacity"))
  step("the pen opened the options of the pen", () => opensOfPen("options"))
  let opensPenCenter = () => {
    holdsPenCell()
    intoCenter()
  }
  step("the pen opens the hexagons of the pen", opensPenCenter)
  step("the pen opened the hexagons of the pen", opensPenCenter)
  // The eyedropper of the pen: the pick of the paint options.
  let picksForPen = () => {
    opensPaint()
    tapsOption("pick")
  }
  step("the pen chooses the picker of the pen", picksForPen)
  step("the pen chose the picker of the pen", picksForPen)

  // The buttons of the bar.
  let lineMiddle = () => cellMiddle(LineButton)
  step("the pen taps the line button", () => taps(LineButton, lineMiddle()))
  step("the pen tapped the line button", () => taps(LineButton, lineMiddle()))
  step("a finger taps the line button", () =>
    taps(~id=finger, ~kind=Touch, LineButton, lineMiddle())
  )
  step("the pen touches the line button", () => down(LineButton, lineMiddle()))
  // A move to the side past the safe zone of the line button: its sign
  // carries the zone.
  let past = dx => {
    let safe = Tray.safeAt(Pad.trayContext(pad.contents).safe, ~opacity=Pad.trayPen(pad.contents).opacity)
    dx > 0. ? dx +. safe : dx < 0. ? dx -. safe : 0.
  }
  step("the pen drags the line button by ({number},{number}) past the safe zone", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, LineButton, lineMiddle(), past(dx), dy)
  )
  step("the pen drags the line button by ({number},{number})", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, LineButton, lineMiddle(), dx, dy)
  )
  step("a finger drags the line button by ({number},{number})", (dx, dy) =>
    drags(~id=finger, ~kind=Touch, LineButton, lineMiddle(), dx, dy)
  )
  step("the pen moves by ({number},{number})", (dx, dy) =>
    moves({x: at.contents.x +. dx, y: at.contents.y +. dy})
  )
  step("the tray shows {number} of its {number} wells", (shown: int, all: int) =>
    expect((Tray.shown, Tray.wells)).toEqual((shown, all))
  )
  step("the dot of the line button is {number} px wide", (width: float) =>
    expect(Pad.lineDot(pad.contents)).toBe(width)
  )
  step("the preview of the line is {number} px wide, at the top left of the pen", (
    width: float,
  ) => {
    let (line, kind) =
      Tray.dialOf(pad.contents.tray)->Option.getOrThrow(~message="the line button does not turn")
    let shown = Pad.dialShown(pad.contents, line, kind)
    let box = Tray.previewBox(line, ~shown, ~hand=pad.contents.settings.hand, ~window=pad.contents.window)
    expect((shown, box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((
      width,
      true,
      true,
    ))
  })
  step("the numbers of the dial are {string}, over the preview", text => {
    let (line, kind) = Tray.dialOf(pad.contents.tray)->Option.getOrThrow(~message="the line button does not turn")
    let window = pad.contents.window
    let shown = Pad.dialShown(pad.contents, line, kind)
    let box = Tray.previewBox(line, ~shown, ~hand=pad.contents.settings.hand, ~window)
    let relative = pad.contents.settings.screenWidth
    expect((Tray.valuesOf(line, ~relative), Tray.valuesAt(box, ~window).y < box.y)).toEqual((Some(text), true))
  })
  step("the dial shows no number", () => {
    let (line, _) = Tray.dialOf(pad.contents.tray)->Option.getOrThrow(~message="the line button does not turn")
    let relative = pad.contents.settings.screenWidth
    expect(Tray.valuesOf(line, ~relative)).toEqual(None)
  })
  step("the dial is at {number}%", (percent: float) => {
    let (line, _) = Tray.dialOf(pad.contents.tray)->Option.getOrThrow(~message="the line button does not turn")
    expect(Math.round(line.opacity *. 100.)).toBe(percent)
  })
  step("no preview shows", () => expect(Tray.dialOf(pad.contents.tray)).toEqual(None))
  // The round of the eraser while the line button turns it, as the view draws it.
  let eraserRound = () =>
    switch pad.contents.tray {
    | Dialing({line, well}) if well == Tray.eraserWell => {
        let shown = Pad.dialShown(pad.contents, line, Pen)
        (shown, Tray.previewBox(line, ~shown, ~hand=pad.contents.settings.hand, ~window=pad.contents.window))
      }
    | _ => JsError.throwWithMessage("the eraser does not turn")
    }
  step("the round of the eraser lies at the top left of the finger", () => {
    let (_, box) = eraserRound()
    expect((box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((true, true))
  })
  step("the round of the eraser is {number} px wide, at the top left of the pen", (width: float) => {
    let (shown, box) = eraserRound()
    expect((shown, box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((
      width,
      true,
      true,
    ))
  })
  step("the ring of the pen is open in the middle of the window", () => {
    let center = scaled(current().center)
    expect((menu().well, center.x, center.y)).toEqual((
      Tray.penWell,
      pad.contents.window.width /. 2.,
      pad.contents.window.height /. 2.,
    ))
  })
  step("the ring opens on the color of the {string} well", name =>
    expect(current().base).toEqual(
      Color.ofHex(
        Pad.shownColor(
          pad.contents,
          first->Array.getUnsafe(indexOf(name))->Option.flatMap(well => well.color)->Option.getOr(""),
        ),
      ),
    )
  )
  // A tap on the band, a quarter turn from its start.
  step("the pen taps the band of the ring a quarter turn from its start", () => {
    let ring = current()
    let spot = Rings.add(ring.center, Rings.scale(Rings.turned(ring.way, Math.Constants.pi /. 2.), Rings.start))
    taps(Page, scaled(spot))
  })
  step("the pen taps the page off the ring", () => taps(Page, {x: 4., y: 4.}))
  let touchesCenter = () => down(Page, scaled(current().center))
  step("the pen touches the center of the ring", touchesCenter)
  step("the pen touched the center of the ring", touchesCenter)

  step("the pen lifts", () => lifts())
  step("the browser cancels the pen", () =>
    pad.contents.trays(Cancel(pointer(~id=Fixture.pen, ~kind=Pen, at.contents)))
  )
  step("the page is zoomed to {number}", zoom => pad.contents.view = {...pad.contents.view, zoom})
  step("the width stays on the screen at any zoom", () =>
    pad.contents.sets({...pad.contents.settings, screenWidth: true})
  )
  step("the pen lifted", () => lifts())
  let radial = (center: Tray.spot, radius, ~stops=?) => {
    let from = at.contents
    let to = Rings.add(center, Rings.scale(Rings.unit(Rings.sub(from, center)), radius))
    glides(t => Rings.add(from, Rings.scale(Rings.sub(to, from), t)), Rings.dist(from, to), ~stops?)
  }
  let arc = (center: Tray.spot, turn) => {
    let from = Rings.sub(at.contents, center)
    glides(
      t => Rings.add(center, Rings.turned(from, turn *. t)),
      Rings.magnitude(from) *. Math.abs(turn),
    )
  }
  let quarterTurn = () => arc(current().center, Math.Constants.pi /. 2.)
  step("the pen moves a quarter turn along the band", quarterTurn)
  step("a pad where the finger draws", () => {
    fingers := true
    pad := make()
  })
  // The drop goes along the band: the finger follows under it, or above it
  // where the drop lies under the finger.
  step("the finger moves a quarter turn along the band", () => {
    let scale = Tray.scaleOf(menu())
    let center = Rings.scale(current().center, scale)
    let lift = Tray.liftOf(scale)
    let from = Rings.sub(Tray.dropAbove(at.contents, ~scale), center)
    let fingerFor = (drop: Tray.spot): Tray.spot => {
      let below: Tray.spot = {x: drop.x, y: drop.y +. lift}
      Rings.dist(Tray.dropAbove(below, ~scale), drop) < 0.001 ? below : {x: drop.x, y: drop.y -. lift}
    }
    let count = Math.Int.max(1, Math.ceil(Rings.magnitude(from) *. Math.Constants.pi /. 4.)->Float.toInt)
    for index in 1 to count {
      let turn = Math.Constants.pi /. 2. *. Int.toFloat(index) /. Int.toFloat(count)
      moves(~id=finger, ~kind=Touch, fingerFor(Rings.add(center, Rings.turned(from, turn))))
    }
  })
  step("the pen moved a quarter turn along the band", quarterTurn)
  // The finger brings the dot above it into the center of the ring.
  step("the finger moves the dot into the center", () => {
    let scale = Tray.scaleOf(menu())
    let center = Rings.scale(current().center, scale)
    let target: Tray.spot = {x: center.x, y: center.y +. Tray.liftOf(scale)}
    let from = at.contents
    for index in 1 to 12 {
      let t = Int.toFloat(index) /. 12.
      moves(~id=finger, ~kind=Touch, Rings.add(from, Rings.scale(Rings.sub(target, from), t)))
    }
  })
  step("the pen moves {number} px along the band", distance => {
    let center = current().center
    arc(center, distance /. Rings.dist(at.contents, center))
  })
  // The pen glides out of the band, and stops as soon as the square opens.
  let movesOut = () =>
    radial(current().center, Rings.outer +. 10., ~stops=() =>
      switch menu().phase {
      | Squaring(_) => true
      | _ => false
      }
    )
  step("the pen moves out of the band, away from the circle", movesOut)
  step("the pen moved out of the band, away from the circle", movesOut)
  let radially = distance => {
    beforeMove := selected()
    let center = current().center
    radial(center, Rings.dist(at.contents, center) +. distance)
  }
  step("the pen moves {number} px toward the center", distance => radially(-.distance))
  step("the pen moves {number} px away from the center", radially)
  step("the pen moves into the center", intoCenter)
  step("the pen moved into the center", intoCenter)
  // The pen goes through the middle of its hexagon, so it crosses no other.
  step("the pen moves to the hexagon at the top", () => {
    let top = group()
    reached := Some(Rings.compassColor(top, 0))
    glidesTo(top.at)
    glidesTo(Rings.add(top.at, Rings.scale(Rings.compassDir(0), Rings.hop)))
  })
  step("the pen moves to {string}", moveTo)
  step("the pen moved to {string}", moveTo)
  let by = (dx, dy) => {
    beforeMove := selected()
    glidesTo({x: at.contents.x +. dx, y: at.contents.y +. dy})
  }
  step("the pen moves up {number} px", distance => by(0., -.distance))
  step("the pen moved up {number} px", distance => by(0., -.distance))
  step("the pen moves down {number} px", distance => by(0., distance))
  step("the pen moved down {number} px", distance => by(0., distance))
  step("the pen moves left {number} px", distance => by(-.distance, 0.))
  step("the pen moved left {number} px", distance => by(-.distance, 0.))
  step("the pen moves right {number} px", distance => by(distance, 0.))
  step("the pen moves right {number} px past the safe zone", distance => by(past(distance), 0.))
  step("the pen moves left {number} px past the safe zone", distance => by(past(-.distance), 0.))
  step("the pen moves to the place of {string}", name =>
    centered()
    ->Around.places
    ->Array.find(((choice, _)) => choiceName(choice) == name)
    ->Option.getOrThrow(~message=`the center has no ${name}`)
    ->Pair.second
    ->glidesTo
  )
  let fingerDrags = (name, dx, dy) =>
    drags(~id=finger, ~kind=Touch, Well(indexOf(name)), middle(indexOf(name)), dx, dy)
  step("a finger drags from the {string} well by ({number},{number})", fingerDrags)
  step("a finger dragged from the {string} well by ({number},{number})", fingerDrags)
  step("the pen drags from the handle by ({number},{number})", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, Grip, cellMiddle(Grip), dx, dy)
  )
  step("the pen taps the handle", () => taps(Grip, cellMiddle(Grip)))
  step("the pen tapped the handle", () => taps(Grip, cellMiddle(Grip)))
  step("the pen drags from the {string} well by ({number},{number})", (name, dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, Well(indexOf(name)), middle(indexOf(name)), dx, dy)
  )
  step("the pen draws a line on the page", () => draws(1))
  step("the pen draws a line {number} long on the page", length => {
    let y = heightOf(pad.contents.strokes->Array.length + 1)->Float.toString
    let x = k => Float.toString(100. +. length *. Int.toFloat(k) /. 4.)
    Fixture.draws(pad.contents, Fixture.points(`${x(0)},${y} ${x(1)},${y} ${x(2)},${y} ${x(3)},${y} ${x(4)},${y}`))
  })
  step("the pen draws a line {number} long on the page without lifting", length => {
    let y = heightOf(pad.contents.strokes->Array.length + 1)
    [0, 1, 2, 3, 4]->Array.forEach(k => {
      let at = Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=100. +. length *. Int.toFloat(k) /. 4., ~y)
      pad.contents.takes(k == 0 ? Down(at) : Move(at))
    })
  })
  step("the pen drew {number} lines on the page", (count: int) => draws(count))
  let touches = () =>
    pad.contents.takes(Down(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=300., ~y=400.)))
  let fingerTaps = () => Fixture.taps(pad.contents, 300., 400.)
  step("one finger taps the page", fingerTaps)
  step("one finger tapped the page", fingerTaps)
  step("one finger taps the page at ({number},{number})", (x, y) =>
    Fixture.taps(pad.contents, x, y)
  )
  step("one finger tapped the page at ({number},{number})", (x, y) =>
    Fixture.taps(pad.contents, x, y)
  )
  step("the pane is at ({number},{number}) in the window", (x, y) => pad.contents.paneAt = {x, y})
  step("the tray is hidden", () => expect(pad.contents.trayHidden).toBe(true))
  step("the tray shows", () => expect(pad.contents.trayHidden).toBe(false))
  step("the pen touches the page", touches)
  step("the pen touched the page", touches)
  step("the pen moves {number} px on the page and lifts", distance => {
    pad.contents.takes(
      Move(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=300. +. distance, ~y=400.)),
    )
    pad.contents.takes(
      Up(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=300. +. distance, ~y=400.)),
    )
  })
  step("the pen lifts from the page", () =>
    pad.contents.takes(Up(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=300., ~y=400.)))
  )
  let tapsAt = (x, y) => {
    pad.contents.takes(Down(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)))
    pad.contents.takes(Up(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)))
  }
  step("the pen taps the page", () => tapsAt(300., 400.))
  // The first line runs from (100, 340) to (220, 340).
  step("the pen taps the first line", () => tapsAt(160., heightOf(1)))
  // Where the zoom of the page shows the line.
  let tapsShown = index => {
    let {x, y, zoom} = pad.contents.view
    tapsAt((160. -. x) *. zoom, (heightOf(index) -. y) *. zoom)
  }
  step("the pen taps the first line where it shows", () => tapsShown(1))
  step("the pen taps the last of the two lines where it shows", () => tapsShown(2))
  let hovers = (x, y) =>
    pad.contents.takes(Move(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~pressure=0.)))
  step("the pen hovers over the page at ({number},{number})", hovers)
  step("the circle of the eraser shows at ({number},{number})", (x, y) =>
    expect(Pad.eraserAt(pad.contents)).toEqual(Some({x, y}))
  )
  step("no circle of the eraser shows", () => expect(Pad.eraserAt(pad.contents)).toEqual(None))
  step("the pen hovers over the first line", () => hovers(160., heightOf(1)))
  step("a mouse moves over the page at ({number},{number})", (x, y) =>
    pad.contents.takes(
      Move({...Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~pressure=0.), mouse: true}),
    )
  )
  step("the pen moves on the page to ({number},{number})", (x, y) =>
    pad.contents.takes(Move(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)))
  )
  // The view reads the color under a point of the window from what it draws:
  // here the page shows one color everywhere, or none.
  step("the page shows {string} under the pen", color =>
    pad.contents.samples = Some((_, ~exact as _) => Some(color))
  )
  step("the page shows no color under the pen", () =>
    pad.contents.samples = Some((_, ~exact as _) => None)
  )

  let colorOf = name =>
    first->Array.getUnsafe(indexOf(name))->Option.flatMap(well => well.color)->Option.getOr("")
  step("the pen has the color of the {string} well", name =>
    expect(
      Pad.sameColor(
        pad.contents,
        Pad.penColor(pad.contents),
        well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
      ),
    ).toBe(true)
  )
  step("the pen has the width {number} at {number}%", (width, percent) =>
    expect((pad.contents.settings.width, pad.contents.settings.opacity)).toEqual((
      width,
      percent /. 100.,
    ))
  )
  step("the pen has the color {string}", color => expect(pad.contents.settings.color).toBe(color))
  step("the eyedropper is on", () =>
    expect(Tray.targetOf(pad.contents.tray)).toEqual(Some(Tray.penWell))
  )
  step("the eyedropper is off", () => expect(Tray.targetOf(pad.contents.tray)).toEqual(None))
  step("the eyedropper is on for the {string} well", name =>
    expect(Tray.targetOf(pad.contents.tray)).toEqual(Some(indexOf(name)))
  )
  step("the color button shows the eyedropper", () =>
    expect(Tray.picksFor(pad.contents.tray, Tray.penWell)).toBe(true)
  )
  step("the {string} well shows the eyedropper", name =>
    expect(Tray.picksFor(pad.contents.tray, indexOf(name))).toBe(true)
  )
  step("the disc is at ({number},{number})", (x, y) =>
    expect(Tray.discOf(pad.contents.tray)).toEqual(Some(({x, y}: Tray.spot)))
  )
  step("no disc shows", () => expect(Tray.discOf(pad.contents.tray)).toEqual(None))
  step("the disc shows {string}", color => expect(pad.contents.under).toEqual(Some(color)))
  step("the disc shows the color of the {string} well", name =>
    expect(pad.contents.under->Option.map(Ink.opaque)).toEqual(
      Some(Ink.opaque(Pad.shownColor(pad.contents, colorOf(name)))),
    )
  )
  step("the pen's pressure is {string}", state =>
    expect(pad.contents.settings.pressure ? "on" : "off").toBe(state)
  )
  step("the pen's drop is {string}", drop => expect(pad.contents.settings.drop).toBe(drop))
  step("the tool is {string}", tool => expect(pad.contents.settings.tool).toBe(tool))
  step("the eraser has the width {number}", width =>
    expect(pad.contents.settings.eraser).toBe(width)
  )
  step("the eraser has the opacity {number}%", (percent: float) =>
    expect(Math.round(pad.contents.settings.eraserOpacity *. 100.)).toBe(percent)
  )
  step("the line above the pen is {number} px wide", width =>
    expect(
    Tray.lineOf(pad.contents.tray)->Option.map(line =>
      Tray.shownWidth(line, ~zoom=Pad.shownZoom(pad.contents))
    ),
  ).toEqual(Some(width))
  )
  step("the pen has a width of about {number}", (width: float) =>
    expect(pad.contents.settings.width).toBeCloseTo(width, ~digits=3)
  )
  step("the line shows a width of about {number}", (width: float) =>
    expect(Tray.lineOf(pad.contents.tray)->Option.mapOr(0., line => line.width)).toBeCloseTo(
      width,
      ~digits=3,
    )
  )
  step("the {string} well holds a width of about {number}", (name, width: float) =>
    expect(well(name)->Option.flatMap(well => well.width)->Option.getOr(0.)).toBeCloseTo(
      width,
      ~digits=3,
    )
  )
  // The preview of the dial, as the view places it.
  let preview = () => {
    let (line, kind) =
      Tray.dialOf(pad.contents.tray)->Option.getOrThrow(~message="no dial is open")
    let shown = Pad.dialShown(pad.contents, line, kind)
    Tray.previewBox(line, ~shown, ~hand=pad.contents.settings.hand, ~window=pad.contents.window)
  }
  step("the preview of the line shows at the top left of the pen", () => {
    let box = preview()
    expect((box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((true, true))
  })
  step("the preview of the line shows at the top right of the pen", () => {
    let box = preview()
    expect((box.x >= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((true, true))
  })
  step("the preview of the line is inside the window", () => {
    let box = preview()
    let window = pad.contents.window
    expect(
      box.x >= 0. && box.y >= 0. && box.x +. box.w <= window.width && box.y +. box.h <= window.height,
    ).toBe(true)
  })
  step("the line shows the width {number}", width =>
    expect(Tray.lineOf(pad.contents.tray)->Option.map(line => line.width)).toEqual(Some(width))
  )
  step("the line shows the opacity {number}%", percent =>
    expect(Tray.lineOf(pad.contents.tray)->Option.map(line => line.opacity)).toEqual(
      Some(percent /. 100.),
    )
  )
  // The view draws a refused line in --pen-refused: pen.css gives it a red.
  let red = () => {
    expect(penCss()).toContain(".scribble .tray__lining.refused")
    Tray.lineOf(pad.contents.tray)->Option.mapOr(false, Tray.refuses)
  }
  step("the line shows in red", () => expect(red()).toBe(true))
  step("the line shows no red", () => expect(red()).toBe(false))
  step("the host heard the tool {string}", tool =>
    expect(
      switch host.heard->Array.at(-1) {
      | Some(Object(fields)) => fields->Dict.get("tool")
      | _ => None
      },
    ).toEqual(Some(String(tool)))
  )
  // The Teacher lock.
  let teacherPlace = (index, place) =>
    expect(pad.contents.wells->Array.getUnsafe(index)->Option.flatMap(well => well.color)).toEqual(Some(Tray.teacher(place)))
  let locks = index => {
    let middle = Pad.cellMiddle(pad.contents, Well(index))->Option.getOrThrow
    stays(Well(index), middle, 330.)
    tapsOption("teacher")
    // The options of the well close, and the pen keeps what it held.
    pad.contents.wellRow = None
  }
  let lockedCount = () =>
    pad.contents.wells->Array.filter(well => well->Option.flatMap(well => well.teacher) == Some(true))->Array.length
  step("the first {number} wells hold the Teacher colors", (count: int) =>
    Array.fromInitializer(~length=count, index => index)->Array.forEach(index => teacherPlace(index, index))
  )
  step("the {string} well holds place {number} of Teacher", (name, place: int) => teacherPlace(indexOf(name), place))
  step("the {string} well is locked", name => locks(indexOf(name)))
  step("the well {number} is locked", (index: int) => locks(index))
  step("no well is locked", () => expect(lockedCount()).toBe(0))
  step("{number} well is locked", (count: int) => expect(lockedCount()).toBe(count))
  step("{number} wells are locked", (count: int) => expect(lockedCount()).toBe(count))
  step("the {string} well holds the color {string}", (name, color) =>
    pad.contents.wells->Array.setUnsafe(indexOf(name), Some({color: color}))
  )
  // The zoom of a well.
  step("the {string} well has the zoom", name => {
    holds(name)
    lifts()
    tapsOption("zoom")
    pad.contents.wellRow = None
  })
  step("the {string} well holds the zoom", name =>
    expect(well(name)->Option.flatMap(well => well.screenWidth)).toEqual(Some(true))
  )
  step("the pen taps the last option {string}", name => {
    let cells = Pad.optionCells(pad.contents)
    let index = cells->Array.findLastIndex(cell => cellName(cell) == name)
    taps(cells->Array.getUnsafe(index), Tray.optionMiddle(Pad.trayLayout(pad.contents), index)->Option.getOrThrow)
  })
  step("the switch zoom is {string}", state => expect(pad.contents.settings.screenWidth ? "on" : "off").toBe(state))
  // The palettes.
  let rowName = (row: Tray.row) =>
    switch row {
    | PaintRow => "paint"
    | BrushRow => "brush"
    | PaperRow => "paper"
    | PaletteRow => "palette"
    | WellRow(_) => "well"
    | TuneRow(_) => "curve"
    }
  step("the rows of options are {string}", names =>
    expect(Pad.openRows(pad.contents)->Array.map(rowName)->Array.join(", ")).toBe(names)
  )
  step("the pen opened the palette options", () => {
    tapsPenCell()
    tapsOption("number")
  })
  step("the pen redoes the palettes", () => {
    let undo = toolMiddle("undo")
    stays(Tool(Undo), undo, 330., ~lift=false)
    moves(Tray.redoPlace(Pad.trayLayout(pad.contents)))
    lifts()
  })
  step("undo has nothing to take back", () => expect(Pad.undoes(pad.contents)).toBe(false))
  step("the palette {number} is empty", (number: int) => expect(Pad.isBare(pad.contents, number - 1)).toBe(true))
  step("all the wells are empty", () => expect(pad.contents.wells->Array.every(well => well == None)).toBe(true))
  let menuAt = number =>
    switch Tray.numberingOf(pad.contents.tray) {
    | Some((at, _)) => Tray.numberPlaces(at, ~window=pad.contents.window)->Array.getUnsafe(number - 1)
    | None => JsError.throwWithMessage("the menu of the palettes is closed")
    }
  step("the pen holds the number and slides to the palette {number}", number => {
    holdsOption("number")
    moves(menuAt(number))
  })
  step("the pen taps the palette {number} of the menu", number => taps(Numbered(number - 1), menuAt(number)))
  step("the host opens the pad again", () => {
    // As the host keeps it: a text.
    host.saved = host.saved->Option.map(saved => saved->JSON.stringify->JSON.parseOrThrow)
    pad := make()
    pad.contents.trayHidden = false
  })
  step("another device of the person has the palette {number} open, and the wells of the palette {number}", (number, before) => {
    let other = Pad.make()
    let shared = host.saved->Option.getOrThrow->Pad.sharedOf->JSON.stringify->JSON.parseOrThrow
    other->Pad.takesShared(shared)
    expect(other.settings.palette).toBe(number - 1)
    expect(other.wells->Array.every(well => well == None)).toBe(true)
    let first = other.settings.palettes->Array.getUnsafe(before - 1)
    expect(first->Array.getUnsafe(2)->Option.flatMap(well => well.color)).toEqual(Some(Tray.teacher(2)))
  })
  step("the picker is {string}", picker => expect(pad.contents.settings.picker).toBe(picker))
  step("a new width is on the screen", () => expect(pad.contents.settings.screenWidth).toBe(true))
  step("the person has the hand {string}", hand => pad.contents.sets({...pad.contents.settings, hand: hand}))
  step("the hand is {string}", hand => expect(pad.contents.settings.hand).toBe(hand))
  step("the paper is {string}", paper => expect(pad.contents.settings.paper).toBe(paper))
  step("the {string} well holds the color of the {string} well", (name, other) =>
    expect(
      Pad.sameColor(pad.contents, well(name)->Option.flatMap(well => well.color)->Option.getOr(""), colorOf(other)),
    ).toBe(true)
  )
  step("the {string} well holds no line", name =>
    expect(well(name)->Option.flatMap(well => well.width)).toEqual(None)
  )
  step("the {string} well holds no opacity", name =>
    expect(well(name)->Option.flatMap(well => well.opacity)).toEqual(None)
  )
  step("the {string} well holds the opacity {number}%", (name, percent) =>
    expect(well(name)->Option.flatMap(well => well.opacity)).toEqual(Some(percent /. 100.))
  )
  step("the {string} well holds the width {number}", (name, width) =>
    expect(well(name)->Option.flatMap(well => well.width)).toEqual(Some(width))
  )
  step("the {string} well holds no color", name =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(None)
  )
  step("the {string} well holds the width {number} at {number}%", (name, width, percent) =>
    expect(well(name)->Option.map(well => (well.width, well.opacity))).toEqual(
      Some((Some(width), Some(percent /. 100.))),
    )
  )
  step("the {string} well holds the width {number} at less than {number}%", (
    name,
    width,
    percent,
  ) =>
    expect(
      well(name)->Option.map(
        well => (well.width, well.opacity->Option.getOr(1.) < percent /. 100.),
      ),
    ).toEqual(Some((Some(width), true)))
  )
  step("the {string} well is empty", name => expect(well(name)).toEqual(None))
  step("the {string} well keeps what it held", name =>
    expect(well(name)).toEqual(first->Array.getUnsafe(indexOf(name)))
  )
  step("the {string} well holds {string}", (name, color) =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(Some(color))
  )
  // A point of the board is given in px of the board, from its top left
  // corner. A stroke moves in steps of 2 px.
  let onBoard = (x, y): Tray.spot => {
    let box = Pad.boardBoxOf(pad.contents)
    let k = box.w /. Board.width
    {x: box.x +. x *. k, y: box.y +. y *. k}
  }
  let paintAt = (x, y) =>
    Board.at(pad.contents.board, {x, y})
    ->Option.getOrThrow(~message="the board holds no paint there")
    ->Color.hex
  let tapsBoard = (x, y) => taps(Board, onBoard(x, y))
  let strokesBoard = (x0, y0, x1, y1) => {
    let (from, to) = (onBoard(x0, y0), onBoard(x1, y1))
    down(Board, from)
    let count = Math.Int.max(1, Math.ceil(Rings.dist(from, to) /. 2.)->Float.toInt)
    for index in 1 to count {
      moves(
        Rings.add(from, Rings.scale(Rings.sub(to, from), Int.toFloat(index) /. Int.toFloat(count))),
      )
    }
    lifts()
  }
  // The board opens in every kind of palette.
  step("the picker shows the Board", () => pad.contents.boardShut = false)
  step("the pen laid the {string} well at ({number},{number}) on the board", (name, x, y) => {
    tapsWell(name)
    tapsBoard(x, y)
  })
  step("the pen taps the board at ({number},{number})", tapsBoard)
  step("the pen strokes the board from ({number},{number}) to ({number},{number})", strokesBoard)
  step("the pen hovers over the board at ({number},{number})", (x, y) =>
    pad.contents.trays(Move(pointer(~id=Fixture.pen, ~kind=Pen, onBoard(x, y))))
  )
  step("the {string} well holds the paint of the board at ({number},{number})", (name, x, y) =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(Some(paintAt(x, y)))
  )
  step("the pen has the paint of the board at ({number},{number})", (x, y) =>
    expect(Pad.sameColor(pad.contents, Pad.penColor(pad.contents), paintAt(x, y))).toBe(true)
  )
  step("the board is empty at ({number},{number})", (x, y) =>
    expect(Board.at(pad.contents.board, {x, y})).toEqual(None)
  )
  step("the disc shows the paint of the board at ({number},{number})", (x, y) =>
    expect(pad.contents.under).toEqual(Some(paintAt(x, y)))
  )
  step("the {string} well holds another hue", name => {
    let hue = color => Color.ofHex(Pad.shownColor(pad.contents, color)).h
    let now = well(name)->Option.flatMap(well => well.color)->Option.getOr("")
    expect(Math.abs(hue(now) -. hue(colorOf(name))) > 2.).toBe(true)
  })
  let shades = name => {
    let shade = color => Color.ofHex(Pad.shownColor(pad.contents, color))
    let now = well(name)->Option.flatMap(well => well.color)->Option.getOr("")
    (shade(now), shade(colorOf(name)))
  }
  step("the {string} well holds another lightness", name => {
    let (now, was) = shades(name)
    expect(Math.abs(now.l -. was.l) > 0.02).toBe(true)
  })
  // The well keeps its color in eight bits a channel, so its hue moves a little.
  step("the {string} well holds the same hue", name => {
    let (now, was) = shades(name)
    expect(Math.abs(now.h -. was.h) < 2.).toBe(true)
  })
  step("the {string} well has the pressure", name =>
    expect(well(name)->Option.flatMap(well => well.pressure)).toEqual(Some(true))
  )
  step("the {string} well has no drop", name =>
    expect(well(name)->Option.flatMap(well => well.drop)).toEqual(None)
  )
  step("the {string} well has the drop {string}", (name, drop) =>
    expect(well(name)->Option.flatMap(well => well.drop)).toEqual(Some(drop))
  )
  step("the pen has the same hue as the {string} well", name => {
    let shade = color => Color.ofHex(Pad.shownColor(pad.contents, color))
    expect(Math.abs(shade(Pad.penColor(pad.contents)).h -. shade(colorOf(name)).h) < 2.).toBe(true)
  })
  step("the pen has another lightness than the {string} well", name => {
    let shade = color => Color.ofHex(Pad.shownColor(pad.contents, color))
    expect(Math.abs(shade(Pad.penColor(pad.contents)).l -. shade(colorOf(name)).l) > 0.02).toBe(true)
  })
  step("the pen has the color of that hexagon", () =>
    expect(Some(Pad.penColor(pad.contents))).toEqual(reached.contents->Option.map(Color.hex))
  )
  step("the pen has the width {number} at less than {number}%", (width, percent) =>
    expect((pad.contents.settings.width, pad.contents.settings.opacity < percent /. 100.)).toEqual((
      width,
      true,
    ))
  )
  step("the {string} well holds the color of the pen", name =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(Some(Pad.penColor(pad.contents)))
  )
  step("the page holds {number} lines", (count: int) =>
    expect(pad.contents.strokes->Array.length).toBe(count)
  )
  step("the page holds {number} line", (count: int) =>
    expect(pad.contents.strokes->Array.length).toBe(count)
  )
  let squareHue = () =>
    switch menu().phase {
    | Squaring({square}) => square.h
    | _ => JsError.throwWithMessage("the square is not open")
    }
  let wellHue = name => Color.ofHex(Pad.shownColor(pad.contents, colorOf(name))).h
  step("no hexagons show around the pen", () =>
    expect(Tray.menuOf(pad.contents.tray)->Option.flatMap(Tray.choicesOf)).toEqual(None)
  )
  step("the square holds another hue than the {string} well", name =>
    expect(Math.abs(squareHue() -. wellHue(name)) > 2.).toBe(true)
  )
  step("the pen has another hue than the {string} well", name => {
    let hue = color => Color.ofHex(Pad.shownColor(pad.contents, color)).h
    expect(Math.abs(hue(Pad.penColor(pad.contents)) -. hue(colorOf(name))) > 2.).toBe(true)
  })
  step("the {string} well has no pressure", name =>
    expect(well(name)->Option.flatMap(well => well.pressure)).toEqual(None)
  )
  let ringed = name =>
    pad.contents.wellRow == Some(indexOf(name)) || Pad.outlines(pad.contents, indexOf(name))
  step("the {string} well has a ring", name => expect(ringed(name)).toBe(true))
  step("the {string} well has no ring", name => expect(ringed(name)).toBe(false))
  let hasColorOf = (stroke: Pad.stroke, name) =>
    expect(
      Ink.opaque(Look.colorOf(stroke, ~theme=pad.contents.theme, ~tokens=pad.contents.tokens)),
    ).toBe(
      Ink.opaque(
        Pad.shownColor(
          pad.contents,
          well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
        ),
      ),
    )
  let hasWidth = (stroke: Pad.stroke, width, percent) => {
    expect(Pad.widthOf(stroke, pad.contents.settings)).toBe(width)
    // The ink keeps its opacity in one byte.
    expect(Look.opacityOf(stroke, ~theme=pad.contents.theme)).toBeCloseTo(
      percent /. 100.,
      ~digits=2,
    )
  }
  step("the line has the color of the {string} well", name => hasColorOf(line(), name))
  step("the first line has the color of the {string} well", name => hasColorOf(nth(1), name))
  step("the second line has the color of the {string} well", name => hasColorOf(nth(2), name))
  let hasColor = (stroke: Pad.stroke, color: option<Color.t>) =>
    expect(
      Some(
        Ink.opaque(Look.colorOf(stroke, ~theme=pad.contents.theme, ~tokens=pad.contents.tokens)),
      ),
    ).toEqual(color->Option.map(color => Ink.opaque(Color.hex(color))))
  step("the first line has the color under the pen", () => hasColor(nth(1), lastUnder.contents))
  step("the first line has the color the pen reached", () => hasColor(nth(1), lastUnder.contents))
  step("the pen has the color the pen reached", () =>
    expect(Some(Pad.penColor(pad.contents))).toEqual(lastUnder.contents->Option.map(Color.hex))
  )
  step("the first line has the color {string}", color =>
    expect(
      Ink.opaque(Look.colorOf(nth(1), ~theme=pad.contents.theme, ~tokens=pad.contents.tokens)),
    ).toBe(Ink.opaque(color))
  )
  step("the line has the width {number} at {number}%", (width, percent) =>
    hasWidth(line(), width, percent)
  )
  step("the second line has the width {number} at {number}%", (width, percent) =>
    hasWidth(nth(2), width, percent)
  )
  step("the first line has the width {number} at {number}%", (width, percent) =>
    hasWidth(nth(1), width, percent)
  )
  let circles = lines => {
    let (top, bottom) = (heightOf(1) -. 20., heightOf(lines) +. 18.)
    Fixture.traces(
      pad.contents,
      [(80., top), (240., top), (240., bottom), (80., bottom), (80., top +. 5.)]->Array.map(((
        x,
        y,
      )): Ink.point => {
        x,
        y,
        p: 1.,
      }),
    )
  }
  step("a finger circled the first line", () => circles(1))
  step("the tray shows the width {number}", width => expect(Pad.trayPen(pad.contents).width).toBe(width))
  step("a finger circles the first line", () => circles(1))
  step("a finger circled the first two lines", () => circles(2))
  step("the first line is selected", () => expect(pad.contents.selection).toEqual([nth(1).id]))
  step("the line shows the color {string}", color =>
    expect(Look.colorOf(line(), ~theme=pad.contents.theme, ~tokens=pad.contents.tokens)).toBe(color)
  )
  step("the line has place {number} of Teacher", (place: int) =>
    expect(
      switch line().ink {
      | Some(Cell({palette, place})) => Some((palette, place))
      | _ => None
      },
    ).toEqual(Some(("Teacher", place)))
  )
  step("the line has the text color of the dark theme", () => {
    let (_, dark) = Ink.text
    expect(Look.colorOf(line(), ~theme=pad.contents.theme, ~tokens=pad.contents.tokens)).toBe(
      Ink.opaque(dark),
    )
  })
  step("the ring of the {string} well is open", name =>
    expect(Tray.menuOf(pad.contents.tray)->Option.map(menu => menu.well)).toEqual(
      Some(indexOf(name)),
    )
  )
  step("the palette is the hexagons", () =>
    pad.contents.sets({...pad.contents.settings, picker: "H"})
  )
  step("no ring of hues shows", () =>
    expect(
      switch Tray.menuOf(pad.contents.tray) {
      | Some({phase: Coloring(_)}) => true
      | _ => false
      },
    ).toBe(false)
  )
  step("the pen taps the well {number}", (index: int) => taps(Well(index), middle(index)))
  step("the pen holds the well {number}", (index: int) =>
    stays(Well(index), middle(index), 150., ~lift=false)
  )
  step("the pen stays {number} ms on the well {number}", (ms, index: int) =>
    stays(Well(index), middle(index), ms, ~lift=false)
  )
  step("the well options of the well {number} are open", (index: int) =>
    expect(pad.contents.wellRow).toEqual(Some(index))
  )
  step("no ring is open", () =>
    expect(
      switch Tray.menuOf(pad.contents.tray) {
      | Some({phase: Coloring(_) | Hexagons(_)}) => false
      | _ => true
      },
    ).toBe(true)
  )
  step("the ring of the pen is open", () =>
    expect(
      switch Tray.menuOf(pad.contents.tray) {
      | Some({well, phase: Coloring(_)}) => well == Tray.penWell
      | _ => false
      },
    ).toBe(true)
  )
  step("the pen is halfway between the center and the outer edge", () =>
    expect(Rings.dist(at.contents, current().center)).toBeCloseTo(Rings.outer /. 2., ~digits=6)
  )
  // The pen in the places of the ring: a ring with `finger` is larger.
  let penOn = () => Rings.scale(at.contents, 1. /. Tray.scaleOf(menu()))
  let under = () => Rings.hueAt(current(), penOn(), ~gaps=pad.contents.settings.gaps)
  step("the band shows the color of the {string} well under the pen", name =>
    expect(Color.hex(Rings.hueAt(current(), penOn(), ~gaps=false))).toBe(
      Color.hex(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))),
    )
  )
  step("the band shows a middle green at the dot", () =>
    expect(Color.hex(Rings.hueAt(current(), Tray.selectorOf(at.contents, Tray.scaleOf(menu()), ~touch=true), ~gaps=false))).toBe(Color.hex(Tray.green))
  )
  step("the color button shows the color under the pen", () =>
    expect(
      Tray.shownWell(pad.contents.tray, Tray.penWell, None)->Option.flatMap(well => well.color),
    ).toEqual(Some(Color.hex(under())))
  )
  step("the band shows a middle green under the pen", () =>
    expect(Color.hex(under())).toBe(Color.hex(Tray.green))
  )
  step("the {string} well shows the color under the pen", name =>
    expect(
      Tray.shownWell(pad.contents.tray, indexOf(name), well(name))->Option.flatMap(
        well => well.color,
      ),
    ).toEqual(Some(Color.hex(under())))
  )
  step("the {string} well shows what it held", name =>
    expect(Tray.shownWell(pad.contents.tray, indexOf(name), well(name))).toEqual(
      first->Array.getUnsafe(indexOf(name)),
    )
  )
  // The zones on each side of an edge, a hundredth of a pixel away.
  // The radius in px of the window: a ring for a finger reads the window's
  // places divided by its scale.
  let edge = (radius, ~inside: Rings.zone, ~outside: Rings.zone) => {
    let ring = current()
    let scale = Tray.scaleOf(menu())
    let zone = r => Rings.zoneOf(ring, Rings.add(ring.center, {x: 0., y: r /. scale}))
    expect((zone(radius -. 0.01), zone(radius +. 0.01))).toEqual((inside, outside))
  }
  step("the inner edge of the band is {number} px from the center of the circle", radius =>
    edge(radius, ~inside=Inside, ~outside=Band)
  )
  step("the outer edge of the band is {number} px from the center of the circle", radius =>
    edge(radius, ~inside=Band, ~outside=Outside)
  )
  let sideOfPen = () => current().center.x < at.contents.x ? "left" : "right"
  step("the center of the circle is on the left of the pen", () => expect(sideOfPen()).toBe("left"))
  step("the center of the circle is on the right of the pen", () => expect(sideOfPen()).toBe("right"))
  // The hue at a clock place of the band, halfway to the outer edge.
  let hueAtClock = (way: Tray.spot) => {
    let ring = current()
    Rings.hueAt(ring, Rings.add(ring.center, Rings.scale(way, Rings.start)), ~gaps=false).h
  }
  let turnApart = (a, b) => {
    let turn = Float.mod(Math.abs(a -. b), 360.)
    Math.min(turn, 360. -. turn)
  }
  // An hour of the clock as a way from the center: 3 is to the right, 12 up.
  let clock = hour => {
    let a = (3. -. hour) *. Math.Constants.pi /. 6.
    ({x: Math.cos(a), y: -.Math.sin(a)}: Tray.spot)
  }
  // The base hue lies at 6 o'clock: a quarter turn counterclockwise is 3 o'clock.
  step("the band shows the hues counterclockwise", () => {
    let base = Rings.rooted(current().base).h
    expect(turnApart(hueAtClock(clock(3.)), base +. 90.)).toBeLessThan(1.)
  })
  step("the pen is at {number} o'clock from the center of the circle", hour => {
    let way = Rings.unit(Rings.sub(at.contents, current().center))
    expect(Rings.dist(way, clock(hour))).toBeLessThan(1e-6)
  })
  step("the pen is farther from the center than halfway to the outer edge", () =>
    expect(Rings.dist(at.contents, current().center)).toBeGreaterThan(Rings.start +. 1.)
  )
  step("the center of the circle is inside the window", () => {
    let {center} = current()
    let {width, height} = pad.contents.window
    expect(center.x >= 0. && center.y >= 0. && center.x <= width && center.y <= height).toBe(true)
  })
  step("the pen starts off the base hue", () =>
    expect(Math.abs(Rings.turnOf(current(), at.contents))).toBeGreaterThan(1. /. 360.)
  )
  // The dot above the finger, in the places of the ring.
  let dropOn = () => Tray.selectorIn(menu(), at.contents)
  // The finger in the window that puts the selector there, in the places of the ring.
  let fingerFor = (dot: Tray.spot): Tray.spot => {
    let scale = Tray.scaleOf(menu())
    switch menu().offset {
    | Some(offset) => Rings.sub(Rings.scale(dot, scale), offset)
    | None => {x: dot.x *. scale, y: dot.y *. scale +. Tray.liftOf(scale)}
    }
  }
  let shownDrop = () => pad.contents.fingerDrop->Option.getOrThrow(~message="no drop shows")
  let marks = () => Tray.fingerMarks(pad.contents.tray)->Option.getOrThrow(~message="no dot shows")
  step("the dot is black", () => expect(Tray.dotIsWhite(Color.ofHex(shownDrop().color))).toBe(false))
  step("the dot is white", () => expect(Tray.dotIsWhite(Color.ofHex(shownDrop().color))).toBe(true))
  step("the drop shows the selected color", () => {
    let color = selected()->Option.getOrThrow(~message="no ring is open")
    expect(shownDrop().color).toBe(Color.hex(color))
  })
  step("the drop lies above the ring at its top left", () => {
    let (_, chosen, radius) = marks()
    let scale = Tray.scaleOf(menu())
    let v = Rings.sub(chosen, Rings.scale(current().center, scale))
    expect((v.x < 0., v.y < 0.)).toEqual((true, true))
    expect(Rings.magnitude(v)).toBeCloseTo(Rings.outer *. scale +. Tray.chosenGap +. radius, ~digits=6)
  })
  step("the ring shows the drop and no dot", () => {
    let (chosen, radius, color) =
      Tray.pencilDrop(pad.contents.tray)->Option.getOrThrow(~message="no drop shows")
    let scale = Tray.scaleOf(menu())
    let v = Rings.sub(chosen, Rings.scale(current().center, scale))
    expect((v.x < 0., v.y < 0.)).toEqual((true, true))
    expect(Rings.magnitude(v)).toBeCloseTo(Rings.outer *. scale +. Tray.chosenGap +. radius, ~digits=6)
    expect(Color.hex(color)).toBe(Color.hex(selected()->Option.getOr(menu().before)))
    expect((Tray.fingerMarks(pad.contents.tray), pad.contents.fingerDrop)).toEqual((None, None))
  })
  step("the drop of the pencil shows the selected color", () => {
    let (_, _, color) =
      Tray.pencilDrop(pad.contents.tray)->Option.getOrThrow(~message="no drop shows")
    expect(Some(Color.hex(color))).toEqual(selected()->Option.map(Color.hex))
  })
  step("the dot is out of the ring", () =>
    expect(Rings.zoneOf(current(), dropOn())).toBe(Outside)
  )
  step("the band shows the color of the {string} well at the dot", name =>
    expect(Color.hex(Rings.hueAt(current(), dropOn(), ~gaps=false))).toBe(
      Color.hex(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))),
    )
  )
  step("the dot is halfway between the center and the outer edge", () =>
    expect(Rings.dist(dropOn(), current().center)).toBeCloseTo(Rings.start, ~digits=6)
  )
  step("the square is open", () =>
    expect(
      switch menu().phase {
      | Squaring(_) => true
      | _ => false
      },
    ).toBe(true)
  )
  let chosen = () => selected()->Option.getOrThrow(~message="no color is selected")
  let before = () => beforeMove.contents->Option.getOrThrow(~message="the pen made no move")
  step("the selected color is the same as before the move", () =>
    expect(Color.hex(chosen())).toBe(Color.hex(before()))
  )
  step("the selected color is lighter than before the move", () =>
    expect(chosen().l).toBeGreaterThan(before().l)
  )
  step("the selected color is stronger than before the move", () =>
    expect(Rings.share(chosen())).toBeGreaterThan(Rings.share(before()))
  )
  // The center of the ring: the color before the hold, then the selected color.
  let halves = () =>
    switch Tray.swatch(menu()) {
    | Some((at, before, selected)) => {
        expect(at).toEqual(current().center)
        (before, selected)
      }
    | None => JsError.throwWithMessage("the ring shows no center")
    }
  let shownOf = name =>
    Color.ofHex(
      Pad.shownColor(
        pad.contents,
        well(name)->Option.flatMap(well => well.color)->Option.getOr(colorOf(name)),
      ),
    )
  step("the two halves of the center show the color of the {string} well", name => {
    let (before, selected) = halves()
    expect((Color.hex(before), Color.hex(selected))).toEqual((
      Color.hex(shownOf(name)),
      Color.hex(shownOf(name)),
    ))
  })
  step("one half of the center shows the selected color", () => {
    let (_, selected) = halves()
    expect(Some(Color.hex(selected))).toEqual(lastUnder.contents->Option.map(Color.hex))
  })
  step("the other half of the center shows the color of the {string} well", name => {
    let (before, _) = halves()
    expect(Color.hex(before)).toBe(Color.hex(shownOf(name)))
  })
  step("the selected color has the lightness of the {string} well", name =>
    expect(chosen().l).toBeCloseTo(shownOf(name).l, ~digits=2)
  )
  step("the selected color has the lightness {number}", lightness =>
    expect(chosen().l).toBeCloseTo(lightness, ~digits=3)
  )
  step("the selected color is not a grey", () =>
    expect(chosen().c).toBeGreaterThanOrEqual(Rings.grey)
  )
  step("the ring is inside the window", () => {
    let {center} = current()
    let {width, height} = pad.contents.window
    expect(
      center.x -. Rings.outer >= 0. &&
      center.y -. Rings.outer >= 0. &&
      center.x +. Rings.outer <= width &&
      center.y +. Rings.outer <= height,
    ).toBe(true)
  })
  step("the pen is in the band", () => expect(Rings.zoneOf(current(), at.contents)).toBe(Band))
  step("the pen is in the center of the ring", () =>
    expect(Rings.zoneOf(current(), at.contents)).toBe(Inside)
  )
  step("the selected color has the share of the strongest strength of the {string} well", name =>
    expect(Math.abs(Rings.share(chosen()) -. Rings.share(shownOf(name)))).toBeLessThan(0.02)
  )
  step("the {string} well holds the color of that hexagon", name =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(
      reached.contents->Option.map(Color.hex),
    )
  )
  step("the six hexagons show {string}", text => {
    let top = group()
    let shown = Array.fromInitializer(
      ~length=6,
      direction =>
        starts
        ->Array.find(((_, color)) => near(Rings.compassColor(top, direction), color))
        ->Option.mapOr("another color", ((name, _)) => name),
    )
    expect(shown->Array.join(", ")).toBe(text)
  })
  step("the hexagons of the center are closed", () => expect(choices()).toEqual([]))
  // Each hexagon is one hop from the center, and no two share a direction.
  let glued = (spots: array<Tray.spot>, center: Tray.spot) => {
    expect(spots->Array.length > 0).toBe(true)
    spots->Array.forEach(spot => expect(Rings.dist(spot, center)).toBeCloseTo(Rings.hop, ~digits=6))
    let directions = spots->Array.map(spot => Rings.compassSector(Rings.sub(spot, center)))
    expect(Set.fromArray(directions)->Set.size).toBe(spots->Array.length)
  }
  step("the hexagons of the center are glued around the center of the ring", () => {
    let center = centered().center
    let middle = ringCenter.contents->Option.getOrThrow(~message="the pen entered no center")
    expect(Rings.dist(center, middle)).toBeLessThan(0.001)
    glued(choices()->Array.map(Pair.second), center)
  })
  step("the hexagons around the pen show {string}", text => {
    let shown = form()->Option.getOrThrow(~message="no hexagons are open")
    expect(
      switch Around.at(shown, penOn()) {
      | Some((Center, _)) => true
      | _ => false
      },
    ).toBe(true)
    glued(Around.places(shown)->Array.map(Pair.second), shown.center)
    expect(names(Around.places(shown))).toBe(text)
  })
  // The directions of the six hexagons, clockwise from the top.
  let isAt = (name, direction) => {
    let center = centered().center
    let (_, spot) =
      choices()
      ->Array.find(((choice, _)) => choiceName(choice) == name)
      ->Option.getOrThrow(~message=`the center has no ${name}`)
    expect(Rings.compassSector(Rings.sub(spot, center))).toBe(direction)
  }
  step("{string} is at the top right of the pen", name => isAt(name, 1))
  step("{string} is at the bottom right of the pen", name => isAt(name, 2))
  step("{string} is at the top left of the pen", name => isAt(name, 5))
  step("the hexagons of the center are the mirror of those of a right hand", () => {
    let center = centered().center
    let left = choices()
    let right = Tray.centerAround(center, ~swatch=false, ~hand="right")->Around.places
    expect(left->Array.length).toBe(right->Array.length)
    left->Array.forEachWithIndex(
      ((choice, spot), index) => {
        let (other, mirror) = right->Array.getUnsafe(index)
        expect(choice).toEqual(other)
        expect(spot.x -. center.x).toBeCloseTo(center.x -. mirror.x, ~digits=6)
        expect(spot.y).toBeCloseTo(mirror.y, ~digits=6)
      },
    )
    expect(left->Array.some(((_, spot)) => Math.abs(spot.x -. center.x) > 1.)).toBe(true)
  })
  let lineBox = () =>
    Tray.lineOf(pad.contents.tray)
    ->Option.getOrThrow(~message="no line shows")
    ->Tray.lineBox(
    ~window=pad.contents.window,
    ~hand=pad.contents.settings.hand,
    ~zoom=Pad.shownZoom(pad.contents),
  )
  step("the line shows above the pen", () => {
    let box = lineBox()
    expect(box.y +. box.h).toBeCloseTo(at.contents.y -. Tray.lift, ~digits=6)
    expect(box.x < at.contents.x && at.contents.x < box.x +. box.w).toBe(true)
  })
  step("the line shows left of the pen", () => {
    let box = lineBox()
    expect(box.x +. box.w).toBeCloseTo(at.contents.x -. Tray.lift, ~digits=6)
    expect(box.y >= 0.).toBe(true)
  })
  step("the line shows right of the pen", () =>
    expect(lineBox().x).toBeCloseTo(at.contents.x +. Tray.lift, ~digits=6)
  )
  // What a well shows.
  let look = name => Tray.lookOf(well(name))
  step("the {string} well is filled with its color", name =>
    expect(
      switch look(name) {
      | Filled(_) => true
      | _ => false
      },
    ).toBe(true)
  )
  step("the {string} well shows a dot of its color on white", name =>
    expect(
      switch look(name) {
      | Dotted(color) => well(name)->Option.flatMap(well => well.color) == Some(color)
      | _ => false
      },
    ).toBe(true)
  )
  step("the {string} well shows a black dot on white", name => expect(look(name)).toEqual(Lined))
  step("the {string} well shows its opacity as a sign", name =>
    expect(
      switch look(name) {
      | Shaded(_) => true
      | _ => false
      },
    ).toBe(true)
  )
  step("the {string} well is dashed", name => expect(look(name)).toEqual(Dashed))
  step("the {string} well shows at {number}%", (name, percent) =>
    expect(well(name)->Option.flatMap(well => well.opacity)->Option.getOr(1.)).toEqual(percent /. 100.)
  )
  let dotOf = name =>
    Pad.dotOf(pad.contents, well(name)->Option.flatMap(well => well.width)->Option.getOrThrow(~message=`the ${name} well holds no line`))
  step("the dot of the {string} well is {number}% of its well", (name, percent) =>
    expect(dotOf(name) *. 100.).toBeCloseTo(percent, ~digits=1)
  )
  step("the dot of a width of {number} is {number}% of its well", (width, percent) =>
    expect(Pad.dotOf(pad.contents, width) *. 100.).toBeCloseTo(percent, ~digits=1)
  )
  step("the dot of a width of {number} is wider than the dot of a width of {number}", (a, b) =>
    expect(Pad.dotOf(pad.contents, a)).toBeGreaterThan(Pad.dotOf(pad.contents, b))
  )
  step("the color button shows a load of {number}% in its circle", percent =>
    expect(Pad.penLoad(pad.contents)->Option.map(load => Math.round(load *. 100.))).toEqual(Some(percent))
  )
  step("the color button shows no load", () => expect(Pad.penLoad(pad.contents)).toEqual(None))
  step("a width of {number} is written {string}", (width, text) =>
    expect(Tray.short(width)).toBe(text)
  )
  // The bar, from the left.
  let layout = () => Pad.trayLayout(pad.contents)
  step("the bar holds {string}", text =>
    expect(
      Tray.bar
      ->Array.toSorted((a, b) => Tray.barMiddle(layout(), a).x -. Tray.barMiddle(layout(), b).x)
      ->Array.map(cellName)
      ->Array.join(", "),
    ).toBe(text)
  )
  step("the bar is above the wells", () =>
    Tray.bar->Array.forEach(cell =>
      expect(Tray.barMiddle(layout(), cell).y < middle(0).y).toBe(true)
    )
  )
  let fromLeft = (middle: Tray.spot) => middle.x -. place().x
  step("the middle of the color button is {number} px from the left of the tray", (x: float) =>
    expect(fromLeft(penCellMiddle())).toBe(x)
  )
  step("the middle of the {string} button is {number} px from the left of the tray", (
    name,
    x: float,
  ) => expect(fromLeft(cellMiddle(Tool(toolOf(name))))).toBe(x))
  step("the {string} button of the bar is over column {number} of the wells", (name, column: int) => {
    let cell =
      Tray.bar
      ->Array.find(cell => cellName(cell) == name)
      ->Option.getOrThrow(~message=`no button ${name} in the bar`)
    expect(Tray.barMiddle(layout(), cell).x).toBeCloseTo(middle(column - 1).x, ~digits=6)
  })
  step("the middle of the {string} well is {number} px from the left of the tray", (name, x: float) =>
    expect(fromLeft(middle(indexOf(name)))).toBeCloseTo(x, ~digits=6)
  )
  // The wells lie seven a row, from the left, and the rows from the top.
  let columnRow = index => {
    let at = Tray.wellMiddle(layout(), index)->Option.getOrThrow(~message="the well has no cell")
    let first = Tray.wellMiddle(layout(), 0)->Option.getOrThrow(~message="no well shows")
    let last = Tray.wellMiddle(layout(), Tray.perRow - 1)->Option.getOrThrow(~message="no row shows")
    let step = (last.x -. first.x) /. Int.toFloat(Tray.perRow - 1)
    let m = Tray.metricsOf(layout().shape)
    (
      Math.round((at.x -. first.x) /. step)->Float.toInt + 1,
      Math.round((at.y -. first.y) /. (m.well +. m.space))->Float.toInt + 1,
    )
  }
  step("the {string} well is in column {number} of row {number}", (name, column: int, row: int) =>
    expect(columnRow(indexOf(name))).toEqual((column, row))
  )
  step("the well {number} is in column {number} of row {number}", (
    number: int,
    column: int,
    row: int,
  ) => expect(columnRow(number - 1)).toEqual((column, row)))
  step("the well {number} has no cell", (number: int) =>
    expect(Tray.wellMiddle(layout(), number - 1)).toEqual(None)
  )
  step("the tray shows {number} rows of wells", (rows: int) => {
    expect(Pad.trayShape(pad.contents).rows).toBe(rows)
    expect(Tray.wellMiddle(layout(), rows * Tray.perRow)).toEqual(None)
    if rows > 0 {
      expect(Tray.wellMiddle(layout(), rows * Tray.perRow - 1) != None).toBe(true)
    }
  })
  step("the tray has {number} wells", (count: int) =>
    expect(pad.contents.wells->Array.length).toBe(count)
  )
  step("every well holds the width {number}", width =>
    expect(
      pad.contents.wells->Array.every(
        well => well->Option.flatMap(well => well.width) == Some(width),
      ),
    ).toBe(true)
  )
  step("the color button shows the color of the {string} well", name =>
    expect(
      Pad.sameColor(
        pad.contents,
        Pad.penCell(pad.contents).color,
        well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
      ),
    ).toBe(true)
  )
  step("the line button shows the width {number} at {number}%", (width, percent) => {
    let pen = Pad.ownPen(pad.contents)
    expect((pen.width, pen.opacity)).toEqual((width, percent /. 100.))
  })
  step("the hexagons of the palettes show {string}", text =>
    expect(palettes()->Array.map(((palette, _)) => palette.sign)->Array.join(", ")).toBe(text)
  )
  step("the hexagons of the palettes are open", () =>
    expect(palettes()->Array.length).toBe(Tray.palettes->Array.length)
  )
  step("the hexagons of the palettes are closed", () => expect(palettes()).toEqual([]))
  step("the hexagons of the palettes are glued around the hexagon under the pen", () => {
    let shown =
      palettesForm()->Option.getOrThrow(~message="the hexagons of the palettes are closed")
    expect(Rings.dist(shown.center, at.contents)).toBeLessThan(1.)
    glued(palettes()->Array.map(Pair.second), shown.center)
  })
  // The view names the class of every hexagon of a choice after the look,
  // and pen.css fills that class with the background color of the tray
  // (--pen-tray-bg: the host's palette, or the panel).
  let looks = look => {
    expect(Tray.look).toBe(look)
    expect(penCss()).toContain(`.scribble .tray__${look} > polygon { fill: var(--pen-tray-bg);`)
  }
  step("the hexagons of the palettes have the look {string}", look => {
    expect(palettes()->Array.length > 0).toBe(true)
    looks(look)
  })
  step("the center of the hexagons shows the color of the {string} well", name =>
    expect(
      Tray.menuOf(pad.contents.tray)->Option.flatMap(Tray.underPen)->Option.map(Color.hex),
    ).toEqual(Some(Color.hex(shownOf(name))))
  )
  step("the hexagons of the center have the look {string}", look => {
    expect(choices()->Array.length > 0).toBe(true)
    looks(look)
  })
  // The rows of options.
  let rows = () => Pad.openRows(pad.contents)
  let holds = (row: Tray.row, text) => {
    expect(rows()->Array.some(one => one == row)).toBe(true)
    expect(
      Pad.rowCells(pad.contents, row)
      ->Array.filter(cell => cell != Gap)
      ->Array.map(cellName)
      ->Array.join(", "),
    ).toBe(text)
  }
  step("no options show", () => expect(rows()).toEqual([]))
  step("the paint options are open", () => expect(rows()->Array.includes(PaintRow)).toBe(true))
  step("the paint options are closed", () => expect(rows()->Array.includes(PaintRow)).toBe(false))
  step("the brush options are open", () => expect(rows()->Array.includes(BrushRow)).toBe(true))
  step("the brush options are closed", () => expect(rows()->Array.includes(BrushRow)).toBe(false))
  step("the paper options are open", () => expect(rows()->Array.includes(PaperRow)).toBe(true))
  step("the paper options are closed", () => expect(rows()->Array.includes(PaperRow)).toBe(false))
  step("the paint options and the brush options are open, the brush options above", () => {
    expect(rows()).toEqual([BrushRow, PaintRow])
    let paint = Pad.cellMiddle(pad.contents, Extra(Rows))->Option.getOrThrow(~message="no paint options")
    let brush = Pad.cellMiddle(pad.contents, Tool(PressureTool))->Option.getOrThrow(~message="no brush options")
    expect(brush.y < paint.y).toBe(true)
  })
  step("the paint options hold {string}", text => holds(PaintRow, text))
  step("the brush options hold {string}", text => holds(BrushRow, text))
  step("the paper options hold {string}", text => holds(PaperRow, text))
  step("the palette options hold {string}", text => holds(PaletteRow, text))
  step("the well options of the {string} well hold {string}", (name, text) =>
    holds(WellRow(indexOf(name)), text)
  )
  step("the well options hold {string}", text =>
    expect(
      Pad.optionCells(pad.contents)->Array.map(cellName)->Array.join(", "),
    ).toBe(text)
  )
  step("the well options of the {string} well are open", name =>
    expect(pad.contents.wellRow).toEqual(Some(indexOf(name)))
  )
  step("the option {string} is in column {number} of line {number} of the options", (name, column, line) => {
    let cells = Pad.optionCells(pad.contents)
    let index = cells->Array.findIndex(cell => cellName(cell) == name)
    let at = Tray.optionMiddle(layout(), index)->Option.getOrThrow(~message=`no option ${name} shows`)
    let first = Tray.optionMiddle(layout(), 0)->Option.getOrThrow(~message="no option shows")
    let m = Tray.metricsOf(layout().shape)
    expect(at.x).toBeCloseTo(Tray.columnX(layout(), column->Float.toInt - 1, m.well), ~digits=6)
    expect(at.y).toBeCloseTo(first.y +. (line -. 1.) *. (m.well +. m.space), ~digits=6)
  })
  step("the option {string} lies right of the option {string}", (one, other) => {
    let cells = Pad.optionCells(pad.contents)
    let x = name =>
      Tray.optionMiddle(layout(), cells->Array.findIndex(cell => cellName(cell) == name))
      ->Option.getOrThrow(~message=`no option ${name} shows`)
      ->(at => at.Gesture.x)
    expect(x(one) > x(other)).toBe(true)
  })
  step("the options lie under the wells", () => {
    let top = Tray.optionMiddle(layout(), 0)->Option.getOrThrow(~message="no option shows")
    expect(top.y > middle(Tray.shown - 1).y).toBe(true)
  })
  step("the options lie under the bar", () => {
    let top = Tray.optionMiddle(layout(), 0)->Option.getOrThrow(~message="no option shows")
    expect(top.y > penCellMiddle().y).toBe(true)
  })
  // The style of the tray, as pen.css writes it: a rule is read by its
  // selector, after ".scribble ".
  let style = () => readCss(cssUrl, "utf8")
  // Every rule of that selector, one after the other.
  let ruleOf = (selector: string) => {
    let text = style()->String.replaceRegExp(/\/\*[\s\S]*?\*\//g, "")
    let head = selector == ".scribble" ? "\n.scribble {" : `.scribble ${selector} {`
    let parts = text->String.split(head)->Array.slice(~start=1)
    if parts == [] {
      JsError.throwWithMessage(`no rule for ${selector}`)
    }
    parts->Array.map(part => part->String.slice(~start=0, ~end=part->String.indexOf("}")))->Array.join(";")
  }
  step("the paint options hold nothing of the tray's colors", () =>
    expect(
      Tray.paintCells(~themeSwitch=true)->Array.map(cellName)->Array.filter(name => name->String.includes("tray")),
    ).toEqual([])
  )
  step("the rule {string} sets {string} to {string}", (selector, property, value) =>
    expect(
      ruleOf(selector)
      ->String.split(";")
      ->Array.map(String.trim)
      ->Array.includes(`${property}: ${value}`),
    ).toBe(true)
  )
  let eraserMarkup = () => ReactDOMServer.renderToStaticMarkup(<TrayView.Round pad=pad.contents tool=Eraser />)
  step("the eraser of the bar shows it is on", () =>
    expect(eraserMarkup()->String.includes("tray__tool on")).toBe(true)
  )
  step("the eraser of the bar shows it is off", () =>
    expect(eraserMarkup()->String.includes("tray__tool on")).toBe(false)
  )
  step("the button {string} of the bar is on", name =>
    expect(TrayView.optionOn(pad.contents, optionOf(name))).toBe(true)
  )
  step("the option {string} is on", name =>
    expect(TrayView.optionOn(pad.contents, optionOf(name))).toBe(true)
  )
  step("the option {string} is off", name =>
    expect(TrayView.optionOn(pad.contents, optionOf(name))).toBe(false)
  )
  step("the option {string} shows {string}", (name, text) =>
    switch optionOf(name) {
    | Extra(extra) => expect(Pad.extraSign(pad.contents, extra)->Pair.first).toBe(text)
    | _ => JsError.throwWithMessage(`the option ${name} shows no sign`)
    }
  )
  // Every option of a row has one size, seven a line.
  step("every option is {number} px wide, seven a line", (width: float) => {
    expect(Tray.metricsOf(layout().shape).well).toBe(width)
    let cells = Pad.optionCells(pad.contents)
    let spots = cells->Array.mapWithIndex((_, index) =>
      Tray.optionMiddle(layout(), index)->Option.getOrThrow(~message="an option does not show")
    )
    spots->Array.forEachWithIndex((spot, index) =>
      if index >= Tray.perRow {
        let above = spots->Array.getUnsafe(index - Tray.perRow)
        expect((spot.x, spot.y > above.y)).toEqual((above.x, true))
      }
    )
  })
  step("the lines of wells and of options are one pitch apart", () => {
    let wells = Array.fromInitializer(~length=layout().shape.rows, row =>
      Tray.wellMiddle(layout(), row * Tray.perRow)->Option.getOrThrow(~message="a well does not show")
    )
    let options =
      Tray.optionMiddle(layout(), 0)->Option.mapOr([], first => [first])
    let lines = [...wells, ...options]->Array.map(spot => spot.y)
    let m = Tray.metricsOf(layout().shape)
    expect(lines->Array.length >= 3).toBe(true)
    lines->Array.forEachWithIndex((y, index) =>
      if index > 0 {
        expect(y -. lines->Array.getUnsafe(index - 1)).toBeCloseTo(m.well +. m.space, ~digits=6)
      }
    )
  })
  // The help mode.
  step("the help mode is on", () => expect(pad.contents.help).toBe(true))
  step("the help mode is off", () => expect(pad.contents.help).toBe(false))
  step("the help shows {string}", title =>
    expect(
      pad.contents.helped->Option.map(cell => Tray.helpOf(cell)->Pair.first),
    ).toEqual(Some(title))
  )
  step("the help line lies under the rows", () => {
    let box = Tray.helpBox(layout())->Option.getOrThrow(~message="no help line shows")
    let last = Pad.optionCells(pad.contents)->Array.length - 1
    let under = Tray.optionMiddle(layout(), last)->Option.getOr(middle(0))
    expect(box.y > under.y).toBe(true)
  })
  step("the option {string} shows in blue", name => {
    let cell = optionOf(name)
    expect(pad.contents.helped).toEqual(Some(cell))
    expect(TrayView.classOf(pad.contents, "tray__option", cell)).toContain("asked")
  })
  step("the color button shows in blue", () =>
    expect(TrayView.classOf(pad.contents, "tray__round", PenCell)).toContain("asked")
  )
  step("no toggle shows on or off", () =>
    Pad.optionCells(pad.contents)->Array.forEach(cell =>
      expect(
        TrayView.classOf(pad.contents, "tray__option", cell, ~on=TrayView.optionOn(pad.contents, cell))->String.includes(" on"),
      ).toBe(false)
    )
  )
  step("every part of the tray has a title and one or two plain sentences", () => {
    let cells: array<Tray.cell> = [
      ...Tray.bar,
      Well(0),
      Grip,
      Bar,
      Board,
      ...Tray.paintCells(~themeSwitch=true)->Array.filter(cell => cell != Gap),
      ...Tray.brushCells(~shaped=true),
      ...Tray.paperCells(~pages=true, ~on=false, ~themeSwitch=true)->Array.filter(cell => cell != Gap),
      ...Tray.keepCells(~index=0)->Array.filter(cell => cell != Gap),
      Keep(KeepZoom),
      ...Tray.paletteCells,
    ]
    cells->Array.forEach(cell => {
      let (title, text) = Tray.helpOf(cell)
      let sentences = text->String.split(". ")->Array.length
      let jargon = ["toggle", "pad unit", "drop", "opacity", "swatch"]->Array.filter(word =>
        text->String.toLowerCase->String.includes(word)
      )
      expect((title, text->String.endsWith("."), sentences <= 2, text->String.length <= 140, jargon)).toEqual((
        title == "" ? "a title" : title,
        true,
        true,
        true,
        [],
      ))
    })
  })
  // The sizes.
  step("a mobile pad in a window of {number} by {number} with a size unit of {number}", (
    width,
    height,
    unit,
  ) => {
    mobile := true
    pad := make()
    pad.contents.unit = unit
    pad.contents.fits({width, height})
  })
  let handleEdges = () => {
    let at = cellMiddle(Grip)
    let wide = Tray.handleWidth(layout().shape)
    (at.x -. wide /. 2., at.x +. wide /. 2.)
  }
  step("the handle lies at the right edge of the tray", () => {
    let {place, width, shape} = layout()
    expect(handleEdges()->Pair.second).toBeCloseTo(place.x +. width -. Tray.metricsOf(shape).side, ~digits=6)
  })
  step("the handle lies at the left edge of the tray", () => {
    let {place, shape} = layout()
    expect(handleEdges()->Pair.first).toBeCloseTo(place.x +. Tray.metricsOf(shape).side, ~digits=6)
  })
  step("the handle lies over the board", () => {
    let handle = cellMiddle(Grip)
    let board = Pad.boardBoxOf(pad.contents)
    let m = Tray.metricsOf(layout().shape)
    expect(handle.y).toBeCloseTo(board.y -. m.handle /. 2., ~digits=6)
  })
  step("the handle takes the cell of well {number}", (number: float) => {
    let index = number->Float.toInt - 1
    expect(Tray.handleWell(layout().shape)).toEqual(Some(index))
    let well = Tray.wellMiddle(layout(), index)->Option.getOrThrow(~message="no such well")
    expect(cellMiddle(Grip)).toEqual(well)
  })
  step("the handle lies left of well {number}", (number: float) => {
    let well = Tray.wellMiddle(layout(), number->Float.toInt - 1)->Option.getOrThrow(~message="no such well")
    expect(cellMiddle(Grip).x < well.x).toBe(true)
  })
  step("well {number} does not show", (number: float) =>
    expect(Tray.handleWell(layout().shape)).toEqual(Some(number->Float.toInt - 1))
  )
  step("the board starts right under the strip of the handle", () => {
    let {place, shape} = layout()
    let board = Pad.boardBoxOf(pad.contents)
    expect(board.y).toBeCloseTo(
      place.y +. Tray.barHeight(shape) +. Tray.panelHeight(shape) +. Tray.handleStrip(shape),
      ~digits=6,
    )
  })
  step("the system covers {number} px at the bottom of the window", bottom =>
    pad.contents.insets = {...pad.contents.insets, bottom}
  )
  step("the handle lies in its strip", () => {
    let shape = layout().shape
    expect(Tray.handleWell(shape)).toEqual(None)
    expect(Tray.handleStrip(shape) > 0.).toBe(true)
  })
  step("the tray reaches the bottom of the window", () => {
    let {place, shape, width} = layout()
    expect(place.y +. Tray.heightOf(shape, ~width)).toBeCloseTo(pad.contents.window.height, ~digits=6)
  })
  step("the tray is {number} px over the bottom of the window", gap => {
    let {place, shape, width} = layout()
    expect(place.y +. Tray.heightOf(shape, ~width)).toBeCloseTo(pad.contents.window.height -. gap, ~digits=6)
  })
  step("the board reaches the bottom of the window", () => {
    let board = Pad.boardBoxOf(pad.contents)
    expect(board.y +. board.h).toBeCloseTo(pad.contents.window.height, ~digits=6)
  })
  // The pill of the docked handle is 15 px high.
  step("the handle lies inside the window", () => {
    let handle = cellMiddle(Grip)
    expect(handle.y +. 7.5 <= pad.contents.window.height).toBe(true)
  })
  step("the board shows some rows", () => expect(Pad.boardRows(pad.contents) > 0).toBe(true))
  step("the board shows {number} rows", rows => expect(Pad.boardRows(pad.contents)->Int.toFloat).toBe(rows))
  step("a finger drags the handle by ({number},{number})", (dx, dy) =>
    drags(~id=finger, ~kind=Touch, Grip, cellMiddle(Grip), dx, dy)
  )
  // The zone of the handle, as the view lays it, and the cells it covers:
  // the wells and the options, each as wide as it shows.
  step("the zone of the handle covers no option and no well", () => {
    let layout = Pad.trayLayout(pad.contents)
    let m = Tray.metricsOf(layout.shape)
    let {x, y, w, h} = Tray.handleZone(layout)
    let (left, right, top, bottom) = (x, x +. w, y, y +. h)
    let covered = (cell: Tray.cell, size) =>
      switch Pad.cellMiddle(pad.contents, cell) {
      | Some(c) =>
        c.x +. size /. 2. > left && c.x -. size /. 2. < right && c.y +. size /. 2. > top && c.y -. size /. 2. < bottom
      | None => false
      }
    let wells =
      Array.fromInitializer(~length=Tray.shown, index => index)
      ->Array.filter(index => Tray.handleWell(layout.shape) != Some(index))
      ->Array.map(index => Tray.Well(index))
    expect(
      [
        ...Pad.optionCells(pad.contents)->Array.filter(cell => cell != Gap && covered(cell, m.well)),
        ...wells->Array.filter(cell => covered(cell, m.well)),
      ]->Array.map(cellName),
    ).toEqual([])
  })
  step("a finger taps the handle", () => taps(~id=finger, ~kind=Touch, Grip, cellMiddle(Grip)))
  step("a finger tapped the handle", () => taps(~id=finger, ~kind=Touch, Grip, cellMiddle(Grip)))
  step("a finger tapped the color button", () => taps(~id=finger, ~kind=Touch, PenCell, cellMiddle(PenCell)))
  step("a finger tapped the line button", () => taps(~id=finger, ~kind=Touch, LineButton, cellMiddle(LineButton)))
  step("a finger drags the option {string} down {number} px", (name, dy) => {
    let cell =
      Pad.optionCells(pad.contents)
      ->Array.find(cell => cellName(cell) == name)
      ->Option.getOrThrow(~message=`no option ${name} shows`)
    drags(~id=finger, ~kind=Touch, cell, cellMiddle(cell), 0., dy)
  })
  step("a brush that mixes has {number} lanes", (count: int) => expect(pad.contents.paper.lanes).toBe(count))
  step("a finger holds the option {string}", name => {
    let cell =
      Pad.optionCells(pad.contents)
      ->Array.find(cell => cellName(cell) == name)
      ->Option.getOrThrow(~message=`no option ${name} shows`)
    stays(~id=finger, ~kind=Touch, cell, cellMiddle(cell), Int.toFloat(Tray.holdOf(cell, Touch)), ~lift=false)
  })
  step("the ring is {number} times larger", scale => expect(Tray.scaleOf(menu())).toBeCloseTo(scale, ~digits=6))
  step("the finger lifts", () => lifts(~id=finger, ~kind=Touch))
  let squareOf = () =>
    switch menu().phase {
    | Squaring({square}) => square
    | _ => JsError.throwWithMessage("no square is open")
    }
  // The finger slides in steps of 2 px, and stops as soon as the square
  // opens.
  let slides = (way: Tray.spot, ~until) => {
    let count = ref(0)
    while !until() && count.contents < 400 {
      moves(~id=finger, ~kind=Touch, Rings.add(at.contents, way))
      count := count.contents + 1
    }
  }
  let squares = () =>
    switch Tray.menuOf(pad.contents.tray) {
    | Some({phase: Squaring(_)}) => true
    | _ => false
    }
  step("a finger presses the color button and slides left until the square opens", () => {
    down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
    slides({x: -2., y: 0.}, ~until=squares)
    expect(squares()).toBe(true)
  })
  // The finger glides so the dot goes to a place of the ring.
  let glidesDot = (dot: Tray.spot, ~until=() => false) => {
    let from = at.contents
    let to = fingerFor(dot)
    let count = Math.Int.max(1, Math.ceil(Rings.dist(from, to) /. 2.)->Float.toInt)
    for index in 1 to count {
      if !until() {
        let t = Int.toFloat(index) /. Int.toFloat(count)
        moves(~id=finger, ~kind=Touch, Rings.add(from, Rings.scale(Rings.sub(to, from), t)))
      }
    }
  }
  // The place of a hue on the ring, this far from its center.
  let placeOf = (ring: Rings.ring, hue, far): Tray.spot => {
    let turn = -.(hue -. Rings.rooted(ring.base).h) *. Math.Constants.pi /. 180.
    Rings.add(ring.center, Rings.scale(Rings.turned(ring.way, turn), far))
  }
  // To the band, along it to the hue, then into the center.
  let slidesOver = hue => {
    let ring = current()
    let to = Rings.sub(placeOf(ring, hue, Rings.start), ring.center)
    let v = Rings.sub(dropOn(), ring.center)
    let from = Rings.scale(Rings.unit(v), Rings.start)
    let turn = Math.atan2(~y=Rings.cross(from, to), ~x=Rings.dot(from, to))
    for index in 0 to 24 {
      glidesDot(Rings.add(ring.center, Rings.turned(from, turn *. Int.toFloat(index) /. 24.)))
    }
    glidesDot(placeOf(ring, hue, Rings.inner -. 2.), ~until=squares)
  }
  step("a finger presses the color button and slides the dot onto the hue of the {string} well", name => {
    down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
    let hue = Rings.rooted(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))).h
    moves(~id=finger, ~kind=Touch, fingerFor(placeOf(current(), hue, Rings.start)))
  })
  let slidesIn = hue => {
    down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
    slidesOver(hue)
  }
  step("a finger presses the color button and slides into the center at the hue of the {string} well", name =>
    slidesIn(Rings.rooted(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))).h)
  )
  // From each hue of the ring, the finger goes to the four edges of the square,
  // and never nearer than the margin to an edge of the window.
  step("from every hue, the finger reaches the four edges of the square inside the window", () => {
    let {width, height} = pad.contents.window
    let margin = Tray.fingerMargin -. 0.01
    let hues = Array.fromInitializer(~length=24, index => Int.toFloat(index) *. 15.)
    hues->Array.forEach(hue => {
      slidesIn(hue)
      expect(squares()).toBe(true)
      let {corner, side} = squareOf()
      let middle = side /. 2.
      let reaches = (x, y) => {
        let {x, y} = fingerFor({x: corner.x +. x, y: corner.y +. y})
        // The square opens up to 2 px past the edge of the ring.
        let far = Math.max(
          Math.max(margin -. x, x -. (width -. margin)),
          Math.max(margin -. y, y -. (height -. margin)),
        )
        expect(far).toBeLessThan(3.)
      }
      reaches(0., middle)
      reaches(side, middle)
      reaches(middle, 0.)
      reaches(middle, side)
      glidesDot({x: corner.x +. middle, y: corner.y +. side})
      expect(chosen().l).toBeLessThan(0.01)
      glidesDot({x: corner.x +. middle, y: corner.y})
      expect(chosen().l).toBeGreaterThan(0.99)
      pad.contents.trays(Cancel(pointer(~id=finger, ~kind=Touch, at.contents)))
    })
  })
  step("the color of the pen is the nearest to the dot", () => {
    let ring = current()
    expect(Rings.dist(Rings.unit(Rings.sub(dropOn(), ring.center)), ring.way)).toBeLessThan(1e-6)
  })
  step("the dot lies on the color of the pen", () => {
    let ring = current()
    expect(Rings.zoneOf(ring, dropOn())).toBe(Band)
    expect(Color.hex(Rings.hueAt(ring, dropOn(), ~gaps=false))).toBe(Color.hex(Rings.rooted(ring.base)))
  })
  let isOutOfSquare = (chosen: Tray.spot, radius) => {
    let {corner, side} = squareOf()
    let scale = Tray.scaleOf(menu())
    let (top, bottom) = (corner.y *. scale, (corner.y +. side) *. scale)
    expect(chosen.y +. radius <= top || chosen.y -. radius >= bottom).toBe(true)
  }
  step("the drop lies out of the square", () => {
    let (_, chosen, radius) = marks()
    isOutOfSquare(chosen, radius)
  })
  step("the drop of the pencil lies out of the square", () => {
    let (chosen, radius, _) =
      Tray.pencilDrop(pad.contents.tray)->Option.getOrThrow(~message="no drop shows")
    isOutOfSquare(chosen, radius)
  })
  step("the finger moves right {number} px", px => {
    let from = at.contents
    for index in 1 to 10 {
      moves(~id=finger, ~kind=Touch, {x: from.x +. px *. Int.toFloat(index) /. 10., y: from.y})
    }
  })
  step("the finger slides the dot into the center at the purple of {string}", hex =>
    slidesOver(Color.ofHex(hex).h)
  )
  step("the ring lies right above the dot, at the same place for {string} and {string}", (one, other) => {
    let placeFor = hex => {
      pad.contents.sets({...pad.contents.settings, color: hex})
      down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
      let ring = current()
      let v = Rings.sub(dropOn(), ring.center)
      pad.contents.trays(Cancel(pointer(~id=finger, ~kind=Touch, at.contents)))
      expect(v.x).toBeCloseTo(0., ~digits=6)
      expect(v.y).toBeCloseTo(Rings.start, ~digits=6)
      ring.center
    }
    expect(placeFor(one)).toEqual(placeFor(other))
  })
  // The color before the crossing of an edge.
  step("from every hue, the way out over the outer edge keeps the color", () =>
    Array.fromInitializer(~length=24, index => Int.toFloat(index) *. 15.)->Array.forEach(hue => {
      down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
      let ring = current()
      let place = far => placeOf(ring, hue, far)
      moves(~id=finger, ~kind=Touch, fingerFor(place(Rings.outer -. 0.5)))
      let before = chosen()
      moves(~id=finger, ~kind=Touch, fingerFor(place(Rings.outer +. 0.5)))
      expect(squares()).toBe(true)
      expect(Color.hex(chosen())).toBe(Color.hex(before))
      // The next move goes on from the same color, and the square shows whole.
      moves(~id=finger, ~kind=Touch, {x: at.contents.x, y: at.contents.y +. 0.01})
      expect(Math.abs(chosen().l -. before.l)).toBeLessThan(0.001)
      expect(Math.abs(Rings.share(chosen()) -. Rings.share(before))).toBeLessThan(0.001)
      let scale = Tray.scaleOf(menu())
      let {corner, side} = squareOf()
      let {width, height} = pad.contents.window
      expect((
        corner.x >= 0.,
        corner.y >= 0.,
        (corner.x +. side) *. scale <= width,
        (corner.y +. side) *. scale <= height,
      )).toEqual((true, true, true, true))
      pad.contents.trays(Cancel(pointer(~id=finger, ~kind=Touch, at.contents)))
    })
  )
  step("the finger jumps past the outer edge of the band", () => {
    let ring = current()
    let out = Rings.add(ring.center, Rings.scale(Rings.unit(Rings.sub(dropOn(), ring.center)), Rings.outer +. 8.))
    glidesDot(out)
  })
  step("the finger slides the dot down to {string}", hex => {
    let color = Color.ofHex(hex)
    let {corner, side} = squareOf()
    glidesDot({x: corner.x +. Rings.share(color) *. side, y: corner.y +. (1. -. color.l) *. side})
  })
  step("the selected color is about {string}", hex => {
    let (a, b) = (chosen(), Color.ofHex(hex))
    expect((Math.abs(a.l -. b.l) < 0.01, Math.abs(a.c -. b.c) < 0.01)).toEqual((true, true))
  })
  step("the finger is inside the window", () => {
    let {width, height} = pad.contents.window
    let {x, y} = at.contents
    expect((x >= 0., x <= width, y >= 0., y <= height)).toEqual((true, true, true, true))
  })
  step("the square is open on the hue of the pen", () => {
    let hue = Color.ofHex(Pad.penColor(pad.contents)).h
    expect(Math.abs(squareOf().h -. hue)).toBeLessThan(6.)
  })
  step("the square is open on the hue of the {string} well", name => {
    let hue = Rings.rooted(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))).h
    expect(Math.abs(squareOf().h -. hue)).toBeLessThan(6.)
  })
  step("the finger moves to the bottom edge of the window", () => {
    let {height} = pad.contents.window
    while at.contents.y < height -. 1. {
      moves(~id=finger, ~kind=Touch, {x: at.contents.x, y: Math.min(at.contents.y +. 2., height -. 1.)})
    }
  })
  step("no square is open", () => expect(squares()).toBe(false))
  step("the selected color is nearly black", () => expect(chosen().l).toBeLessThan(0.05))
  step("the pen has the color of {string}", name => {
    let color = switch name {
    | "purple" => "#8a2be2ff"
    | "blue" => "#2f6fd0ff"
    | "yellow" => "#e0a21bff"
    | "green" => "#3c9d4eff"
    | "light yellow" => "#fff9b0ff"
    | "white" => "#ffffffff"
    | "black" => "#000000ff"
    | "dark purple" => "#3b0a5eff"
    | _ => "#d6453dff"
    }
    pad.contents.sets({...pad.contents.settings, color})
  })
  step("a finger touches the color button and moves down {number} px", dy => {
    down(~id=finger, ~kind=Touch, PenCell, penCellMiddle())
    let from = at.contents
    for step in 1 to 4 {
      moves(~id=finger, ~kind=Touch, {x: from.x, y: from.y +. dy *. Int.toFloat(step) /. 4.})
    }
  })
  step("the square lies whole in the window", () => {
    let scale = Tray.scaleOf(menu())
    let {corner, side} = squareOf()
    let far = Rings.scale(Rings.add(corner, {x: side, y: side}), scale)
    let near = Rings.scale(corner, scale)
    let {width, height} = pad.contents.window
    expect((near.x >= 0., near.y >= 0., far.x <= width, far.y <= height)).toEqual((true, true, true, true))
  })
  step("the dot lies on the selected color in the square", () => {
    let (dot, _, _) = marks()
    let color = Rings.squareColor(squareOf(), Rings.scale(dot, 1. /. Tray.scaleOf(menu())))
    expect(Color.hex(color)).toBe(Color.hex(chosen()))
  })
  let edge = x => {
    let from = at.contents
    let count = Math.Int.max(1, Math.ceil(Math.abs(x -. from.x) /. 2.)->Float.toInt)
    for index in 1 to count {
      let t = Int.toFloat(index) /. Int.toFloat(count)
      moves(~id=finger, ~kind=Touch, {x: from.x +. (x -. from.x) *. t, y: from.y})
    }
  }
  step("the finger moves to the left edge of the window", () => edge(0.))
  step("the finger moves to the right edge of the window", () => edge(pad.contents.window.width))
  step("the selected color has no strength", () => expect(Rings.share(chosen())).toBeLessThan(1e-6))
  step("the selected color has the full strength", () => expect(Rings.share(chosen())).toBeCloseTo(1., ~digits=6))
  step("the dot lies {number} px above the finger", px =>
    expect(at.contents.y -. Rings.scale(dropOn(), Tray.scaleOf(menu())).y).toBeCloseTo(px, ~digits=6)
  )
  step("the floating bar is about {number} of the mobile bar", (share: float) =>
    {
      let docked = Tray.scaled(Tray.floating, Tray.dockedScale)
      [(Tray.floating.button, docked.button), (Tray.floating.line, docked.line)]
    }->Array.forEach(((
      small,
      large,
    )) => expect(Math.abs(small /. large -. share)).toBeLessThan(0.05))
  )
  step("a mobile pad in a window of {number} by {number}", (width, height) => {
    mobile := true
    pad := make()
    pad.contents.fits({width, height})
  })
  step("the tray lies at the bottom of the window, across its width", () => {
    let {place, width, shape} = layout()
    let window = pad.contents.window
    expect((place.x, width, place.y +. Tray.heightOf(shape, ~width))).toEqual((
      0.,
      window.width,
      window.height,
    ))
  })
  step("the tray has no handle", () => expect(Tray.metricsOf(layout().shape).handle).toBe(0.))
  step("the board shows under the wells", () => {
    expect(Pad.boardShows(pad.contents)).toBe(true)
    expect(Pad.boardBoxOf(pad.contents).y > middle(0).y).toBe(true)
  })
  step("the color button is {number} px wide", (size: float) =>
    expect(Tray.metricsOf(layout().shape).button).toBeCloseTo(size, ~digits=6)
  )
  step("the line button is {number} px wide", (size: float) =>
    expect(Tray.metricsOf(layout().shape).line).toBeCloseTo(size, ~digits=6)
  )
  step("a well is {number} px wide", (size: float) =>
    expect(Tray.metricsOf(layout().shape).well).toBeCloseTo(size, ~digits=6)
  )
  step("an option is {number} px wide", (size: float) =>
    expect(Tray.metricsOf(layout().shape).well).toBeCloseTo(size, ~digits=6)
  )
  step("the floating tray is {number} px wide", (width: float) => expect(layout().width).toBe(width))
  step("the page color is set to {string}", color =>
    pad.contents.setsPage({...pad.contents.page, color})
  )
  step("the pages have their first color", () => expect(pad.contents.page.color).toBe(Pages.defaults.color))
  step("the desk is still {string}", desk => expect(pad.contents.page.desk).toBe(desk))
  step("the desk color is set to {string}", desk => pad.contents.setsDesk(desk))
  step("the paper has no color", () => expect(pad.contents.page.desk).toBe(""))
  let paperFace = () =>
    ReactDOMServer.renderToStaticMarkup(TrayView.optionFace(pad.contents, Extra(Paper)))
  step("the paper option shows a filled sheet", () =>
    expect(paperFace()->String.includes("paper-filled")).toBe(true)
  )
  step("no icon of the options takes the tap of its option", () => {
    let cells = [
      ...TrayView.extras->Array.map(extra => Tray.Extra(extra)),
      ...TrayView.rules->Array.map(rule => Tray.Rule(rule)),
      Well(Tray.deskSwatch),
      Well(Tray.pageSwatch),
    ]
    let taking = cells->Array.filter(cell =>
      ReactDOMServer.renderToStaticMarkup(TrayView.optionFace(pad.contents, cell))->String.includes("data-testid")
    )
    expect(taking->Array.map(cellName)).toEqual([])
  })
  step("the paper option shows an empty sheet", () =>
    expect(paperFace()->String.includes("paper-empty")).toBe(true)
  )
  step("the tray is {string}", theme => expect(Pad.trayTheme(pad.contents)).toEqual(Some(theme)))
  step("the tray has the colors of the theme", () =>
    expect(Pad.trayTheme(pad.contents)).toEqual(None)
  )
  step("the {string} well shows the text color of the dark theme", name =>
    expect(
      Pad.shownColor(
        pad.contents,
        well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
      ),
    ).toBe(Pair.second(Ink.text))
  )
  let onOff = on => on ? "on" : "off"
  step("the pages are {string}", state => expect(onOff(pad.contents.page.on)).toBe(state))
  step("the guides are {string}", guides => expect(pad.contents.page.guides).toBe(guides))
  step("the page options in use are {string}", text =>
    expect(
      Pad.optionCells(pad.contents)
      ->Array.filter(cell =>
        switch cell {
        | Rule(rule) => Pad.ruled(pad.contents, rule)
        | _ => false
        }
      )
      ->Array.map(cellName)
      ->Array.join(", "),
    ).toBe(text)
  )
  step("the distances are {string}", state =>
    expect(Pad.distanceAlone(pad.contents, Every(8.)) ? "pale" : "clear").toBe(state)
  )
  step("the guides are set to {string}", guides => pad.contents.setsPage({...pad.contents.page, guides}))
  step("the spacing is {number} mm", spacing => expect(pad.contents.page.spacing).toBe(spacing))
  step("the brush has the form {number} and an angle of {number}", (flat, angle) => {
    let near = (value, expected) => expect(Math.abs(value -. expected) < 0.01).toBe(true)
    near(pad.contents.settings.brushForm, flat)
    near(pad.contents.settings.brushAngle, angle)
  })
  let outline = ref(1.)
  step("the option {string} shows a new outline", _ => {
    expect(pad.contents.outline == outline.contents).toBe(false)
    outline := pad.contents.outline
  })
  step("the option {string} shows the same outline", _ => expect(pad.contents.outline).toBe(outline.contents))
  step("the spacing is set to {number} mm", spacing =>
    pad.contents.setsPage({...pad.contents.page, spacing})
  )
  step("the margin is {string}", state => expect(onOff(pad.contents.page.margin)).toBe(state))
  step("the margin width is {string}", width => expect(pad.contents.page.marginWidth).toBe(width))
  step("the host heard the guides {string}", guides =>
    expect(pageHeard->Array.map(page => page.guides)).toEqual([guides])
  )
  let swatchColor = name =>
    Pad.wellOf(pad.contents, indexOf(name))->Option.flatMap(well => well.color)
  step("the {string} swatch has the color of the {string} well", (swatch, name) =>
    expect(swatchColor(swatch)).toEqual(
      Some(
        `${Ink.opaque(
            Pad.shownColor(
              pad.contents,
              well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
            ),
          )}ff`,
      ),
    )
  )
  step("the {string} swatch has place {number} of Teacher as it shows", (swatch, place: int) =>
    expect(swatchColor(swatch)).toEqual(
      Some(`${Ink.opaque(Pad.shownColor(pad.contents, Tray.teacher(place)))}ff`),
    )
  )
  step("the {string} swatch has the color under the pen", swatch =>
    expect(swatchColor(swatch)).toEqual(lastUnder.contents->Option.map(Color.hex))
  )
  step("the ring of the {string} swatch is open", name =>
    expect(Tray.menuOf(pad.contents.tray)->Option.map(menu => menu.well)).toEqual(
      Some(indexOf(name)),
    )
  )
  step("the page is blank", () => expect(pad.contents.strokes->Array.length).toBe(0))
  step("the page shows a dot under the pen", () =>
    expect(
      pad.contents.live->Option.map(live => live.raw->Array.map(point => (point.x, point.y))),
    ).toEqual(Some([(300., 400.)]))
  )
  step("the page has one line, from the place of the press", () =>
    expect(line().raw->Array.map(point => (point.x, point.y))).toEqual([(300., 400.), (340., 400.)])
  )
  step("the page has one dot", () =>
    expect(
      switch line().line {
      | Some(Single(point)) => Some((point.x, point.y))
      | _ => None
      },
    ).toEqual(Some((300., 400.)))
  )
  step("the tray is at ({number},{number})", (x, y) => {
    let at = place()
    expect((at.x, at.y)).toEqual((x, y))
  })
  step("no well drew again", () =>
    expect(drew->Array.reduce(0, (sum, count) => sum + count)).toBe(0)
  )
  step("only the {string} well drew again", name =>
    expect(
      drew
      ->Array.mapWithIndex((count, index) => count > 0 ? Some(index) : None)
      ->Array.filterMap(index => index),
    ).toEqual([indexOf(name)])
  )
  step("the host heard the place ({number},{number}) once", (x, y) =>
    expect(
      host.heard
      ->Array.filter(json => Pad.readTray(Some(json))->Pair.second == Some({x, y}))
      ->Array.length,
    ).toBe(1)
  )
  step("the wells {number} to {number} hold only a color", (from: int, to: int) =>
    expect(
      pad.contents.wells
      ->Array.slice(~start=from - 1, ~end=to)
      ->Array.every(
        well =>
          switch well {
          | Some({color: _, width: ?None, opacity: ?None}) => true
          | _ => false
          },
      ),
    ).toBe(true)
  )
  let unit = ref(0.)
  let lays = (~touch, screenWidth, screenHeight, width, height) =>
    unit :=
      Browser.unitOf({width, height, screen: {width: screenWidth, height: screenHeight}, touch})
  step(
    "a touch screen of {number} by {number} lays the page out {number} by {number} px",
    lays(~touch=true, ...),
  )
  step(
    "a screen with no touch of {number} by {number} lays the page out {number} by {number} px",
    lays(~touch=false, ...),
  )
  step("the size unit is about {number}", value =>
    expect(unit.contents).toBeCloseTo(value, ~digits=3)
  )
  step("the size unit is {number}", value => expect(unit.contents).toBe(value))
  step("{number} wells are empty", (count: int) =>
    expect(pad.contents.wells->Array.filter(well => well == None)->Array.length).toBe(count)
  )
})
