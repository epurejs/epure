open EpureVitest

// Steps for Tray.feature. The tray takes its own pointer events, in window
// pixels, with the cell they started on. The timers of the view are counted
// here: a hold comes after `Tray.holdOf` ms, and undo repeats each
// `Tray.again` ms.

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
  ("desk", Tray.deskSwatch),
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
  | "settings" => Settings
  | "pressure" => PressureTool
  | _ => JsError.throwWithMessage(`no tool named ${name}`)
  }

let toolName = (tool: Tray.tool) =>
  switch tool {
  | Undo => "undo"
  | Redo => "redo"
  | Eraser => "eraser"
  | Paint => "paint"
  | Picker => "picker"
  | Settings => "settings"
  | PressureTool => "pressure"
  }

let extraOf = (name: string): Tray.extra =>
  switch name {
  | "hand" => Hand
  | "zoom" => Zoom
  | "theme" => Theme
  | "page" => Page
  | "pages" => Sheets
  | "guides" => Guides
  | "spacing" => Spacing
  | "margin" => Margin
  | "margin width" => MarginWidth
  | _ => JsError.throwWithMessage(`no switch named ${name}`)
  }

let extraName = (extra: Tray.extra) =>
  switch extra {
  | Hand => "hand"
  | Zoom => "zoom"
  | Theme => "theme"
  | Page => "page"
  | Sheets => "pages"
  | Guides => "guides"
  | Spacing => "spacing"
  | Margin => "margin"
  | MarginWidth => "margin width"
  }

let cellName = (cell: Tray.cell) =>
  switch cell {
  | Well(index) if index == Tray.deskSwatch => "desk"
  | Well(_) => "page color"
  | Extra(extra) => extraName(extra)
  | _ => ""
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
  let wet = ref(false)
  let themed = ref(false)
  // The taps the host takes, and where they were.
  let takesTaps = ref(false)
  let taken: array<Gesture.spot> = []
  // The page settings the host heard.
  let pageHeard: array<Pages.t> = []
  let make = () =>
    Pad.make(
      ~onPage=page => pageHeard->Array.push(page),
      ~settings=?host.saved,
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
      ~wet=wet.contents,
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
  // A swatch is in the page row, in its column.
  let middle = (index): Tray.spot => {
    let (column, row) = Tray.isSwatch(index)
      ? (Tray.paneCells->Array.findIndex(cell => cell == Well(index)), Tray.paneRow)
      : (Tray.wellColumn(index), Tray.wellRow(index))
    Tray.middleOf(~column, ~row, ~place=place(), ~hand=pad.contents.settings.hand)
  }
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
      let left = ref(ms -. hold)
      while left.contents >= Int.toFloat(Tray.again) {
        pad.contents.trays(Again(id))
        left := left.contents -. Int.toFloat(Tray.again)
      }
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
  let intoCenter = () => {
    let middle = current().center
    ringCenter := Some(middle)
    glidesTo(middle, ~stops=() => form() != None)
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
    glidesTo(spot, ~stops=reached)
  }
  let penCellMiddle = () =>
    Tray.middleOf(
      ~column=Tray.penColumn,
      ~row=Tray.penRow,
      ~place=place(),
      ~hand=pad.contents.settings.hand,
    )
  let holdsPenCell = () =>
    stays(PenCell, penCellMiddle(), Int.toFloat(Tray.holdOf(PenCell, Pen)), ~lift=false)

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
  step("the pen paints on wet paper", () =>
    pad.contents.sets({...pad.contents.settings, paper: "wet"})
  )
  step("the pen paints on wet paper with the drop {string}", drop =>
    pad.contents.sets({...pad.contents.settings, paper: "wet", drop})
  )
  step("the host allows wet paper", () => {
    wet := true
    pad := make()
  })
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
  step("the host saved the color {string}", color => saves("color", String(color)))
  step("the host saved the picker {string}", picker => saves("picker", String(picker)))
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
  let toolMiddle = name =>
    Tray.middleOf(
      ~column=Tray.columnOf(toolOf(name)),
      ~row=Tray.toolsRow,
      ~place=place(),
      ~hand=pad.contents.settings.hand,
    )
  let tapsTool = name => taps(Tool(toolOf(name)), toolMiddle(name))
  let tapsPenCell = () => taps(PenCell, penCellMiddle())
  step("the pen taps the pen cell", tapsPenCell)
  step("the pen tapped the pen cell", tapsPenCell)
  step("a finger taps the pen cell", () => taps(~id=finger, ~kind=Touch, PenCell, penCellMiddle()))
  step("the pen holds the pen cell", holdsPenCell)
  step("the pen held the pen cell", holdsPenCell)
  step("the pen taps the tool {string}", tapsTool)
  step("the pen tapped the tool {string}", tapsTool)
  step("a finger tapped the tool {string}", name =>
    taps(~id=finger, ~kind=Touch, Tool(toolOf(name)), toolMiddle(name))
  )
  step("the pen touches the tool {string}", name => down(Tool(toolOf(name)), toolMiddle(name)))
  let holdsTool = name => {
    let cell: Tray.cell = Tool(toolOf(name))
    stays(cell, toolMiddle(name), Int.toFloat(Tray.holdOf(cell, Pen)), ~lift=false)
  }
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
  let tapsSwitch = name => taps(Extra(extraOf(name)), place())
  step("the pen taps the switch {string}", tapsSwitch)
  step("the pen tapped the switch {string}", tapsSwitch)
  step("the host lays the images of a PDF", () =>
    pad.contents.lays(
      Some({
        paper: "#ffffffff",
        tiles: [{key: "pdf-1", image: Backdrop.image(0), x: 0., y: 0., width: 800., height: 1131.}],
        kept: [],
      }),
    )
  )
  step("the pen taps the swatch {string}", tapsWell)
  step("the pen tapped the swatch {string}", tapsWell)
  step("the pen holds the swatch {string}", holds)
  step("the pen held the swatch {string}", holds)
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
  step("the pen held the {string} well", holds)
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
  step("the pen chose the picker of the {string} well", name => {
    opensChoice("picker", name)
    lifts()
  })
  let opensOfPen = choice => {
    holdsPenCell()
    intoCenter()
    moveTo(choice)
  }
  step("the pen opened the width of the pen", () => opensOfPen("width"))
  step("the pen opened the opacity of the pen", () => opensOfPen("opacity"))
  step("the pen opened the options of the pen", () => opensOfPen("options"))
  // The eyedropper of the pen: the picker of the ring of the pen.
  let picksForPen = () => {
    opensOfPen("picker")
    lifts()
  }
  step("the pen chooses the picker of the pen", picksForPen)
  step("the pen chose the picker of the pen", picksForPen)

  // The buttons: the pen cell is the color button, and the line button
  // follows it.
  let lineMiddle = () =>
    Tray.middleOf(
      ~column=Tray.lineColumn,
      ~row=Tray.penRow,
      ~place=place(),
      ~hand=pad.contents.settings.hand,
    )
  step("the pen taps the line button", () => taps(LineButton, lineMiddle()))
  step("a finger taps the line button", () =>
    taps(~id=finger, ~kind=Touch, LineButton, lineMiddle())
  )
  step("the pen touches the line button", () => down(LineButton, lineMiddle()))
  step("the pen drags the line button by ({number},{number})", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, LineButton, lineMiddle(), dx, dy)
  )
  step("a finger drags the line button by ({number},{number})", (dx, dy) =>
    drags(~id=finger, ~kind=Touch, LineButton, lineMiddle(), dx, dy)
  )
  step("the pen moves by ({number},{number})", (dx, dy) =>
    moves({x: at.contents.x +. dx, y: at.contents.y +. dy})
  )
  step("the line button is in column {number} of row {number}", (column: int, row: int) =>
    expect((Tray.lineColumn + 1, Tray.penRow + 1)).toEqual((column, row))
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
  step("no preview shows", () => expect(Tray.dialOf(pad.contents.tray)).toEqual(None))
  step("the ring of the pen is open in the middle of the window", () => {
    let ring = current()
    expect((menu().well, ring.center.x, ring.center.y)).toEqual((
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
    let spot = Rings.add(ring.center, Rings.scale(Rings.turned(ring.dir, Math.Constants.pi /. 2.), Rings.start))
    taps(Page, spot)
  })
  step("the pen taps the page off the ring", () => taps(Page, {x: 4., y: 4.}))
  let touchesCenter = () => down(Page, current().center)
  step("the pen touches the center of the ring", touchesCenter)
  step("the pen touched the center of the ring", touchesCenter)
  step("the row of settings is open", () => expect(pad.contents.panel).toBe(true))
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
  step("the pen moved a quarter turn along the band", quarterTurn)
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
  step("the pen drags from the grip by ({number},{number})", (dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, Grip, place(), dx, dy)
  )
  step("the pen drags from the {string} well by ({number},{number})", (name, dx, dy) =>
    drags(~id=Fixture.pen, ~kind=Pen, Well(indexOf(name)), middle(indexOf(name)), dx, dy)
  )
  step("the pen draws a line on the page", () => draws(1))
  step("the pen draws a line {number} long on the page", length => {
    let y = heightOf(pad.contents.strokes->Array.length + 1)->Float.toString
    let x = k => Float.toString(100. +. length *. Int.toFloat(k) /. 4.)
    Fixture.draws(pad.contents, Fixture.points(`${x(0)},${y} ${x(1)},${y} ${x(2)},${y} ${x(3)},${y} ${x(4)},${y}`))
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
  let hovers = (x, y) =>
    pad.contents.takes(Move(Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~pressure=0.)))
  step("the pen hovers over the page at ({number},{number})", hovers)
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
  step("the pen cell shows the eyedropper", () =>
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
  step("the picker is {string}", picker => expect(pad.contents.settings.picker).toBe(picker))
  step("a new width is on the screen", () => expect(pad.contents.settings.screenWidth).toBe(true))
  step("the hand is {string}", hand => expect(pad.contents.settings.hand).toBe(hand))
  step("the paper is {string}", paper => expect(pad.contents.settings.paper).toBe(paper))
  step("the {string} well holds the color of the {string} well", (name, other) =>
    expect(well(name)->Option.flatMap(well => well.color)).toEqual(Some(colorOf(other)))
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
  // A point of the board is given from its top left corner. A stroke moves
  // in steps of 2 px.
  let onBoard = (x, y): Tray.spot => {
    let corner = Tray.boardAt(~place=place(), ~hand=pad.contents.settings.hand)
    {x: corner.x +. x, y: corner.y +. y}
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
  step("the picker shows the Board", () =>
    pad.contents.sets({...pad.contents.settings, picker: "B"})
  )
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
  step("the pen has another hue than the {string} well", name => {
    let hue = color => Color.ofHex(Pad.shownColor(pad.contents, color)).h
    expect(Math.abs(hue(Pad.penColor(pad.contents)) -. hue(colorOf(name))) > 2.).toBe(true)
  })
  step("the {string} well has no pressure", name =>
    expect(well(name)->Option.flatMap(well => well.pressure)).toEqual(None)
  )
  step("the {string} well has no outline", name =>
    expect(Pad.outlines(pad.contents, indexOf(name))).toBe(false)
  )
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
  let under = () => Rings.hueAt(current(), at.contents, ~gaps=pad.contents.settings.gaps)
  step("the band shows the color of the {string} well under the pen", name =>
    expect(Color.hex(Rings.hueAt(current(), at.contents, ~gaps=false))).toBe(
      Color.hex(Color.ofHex(Pad.shownColor(pad.contents, colorOf(name)))),
    )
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
  let edge = (radius, ~inside: Rings.zone, ~outside: Rings.zone) => {
    let ring = current()
    let zone = r => Rings.zoneOf(ring, Rings.add(ring.center, {x: 0., y: r}))
    expect((zone(radius -. 0.01), zone(radius +. 0.01))).toEqual((inside, outside))
  }
  step("the inner edge of the band is {number} px from the center of the circle", radius =>
    edge(radius, ~inside=Inside, ~outside=Band)
  )
  step("the outer edge of the band is {number} px from the center of the circle", radius =>
    edge(radius, ~inside=Band, ~outside=Outside)
  )
  step("the center of the circle is {string} the pen", side =>
    expect(current().center.y > at.contents.y ? "under" : "above").toBe(side)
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
      switch Around.at(shown, at.contents) {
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
  step("the {string} well shows {string}", (name, picture) =>
    expect(
      switch Tray.picture(well(name)) {
      | Dot => "a dot"
      | Square(_) => "a square"
      | Split(_) => "a color over a width"
      | Horizontal => "a horizontal line"
      | Percent(percent) => percent
      },
    ).toBe(picture)
  )
  let marks = name => Tray.marksOf(well(name), ~wet=pad.contents.wet)
  step("the {string} well shows the pressure at the top right", name =>
    expect(marks(name).pressure).toBe(true)
  )
  step("the {string} well writes {string} at the top left", (name, text) =>
    expect(marks(name).opacity).toEqual(Some(text))
  )
  step("the {string} well writes nothing at the top left", name =>
    expect(marks(name).opacity).toEqual(None)
  )
  step("the {string} well shows at {number}%", (name, percent) =>
    expect(well(name)->Option.map(Tray.opacityOf)).toEqual(Some(percent /. 100.))
  )
  step("the {string} well shows the drop {string} at the bottom left", (name, drop) =>
    expect(marks(name).drop).toEqual(Some(drop))
  )
  step("the {string} well shows no drop", name => expect(marks(name).drop).toEqual(None))
  let penMarks = () => Pad.penMarks(pad.contents)
  step("the pen cell writes {string} at the top left", text =>
    expect(penMarks().opacity).toEqual(Some(text))
  )
  step("the pen cell writes nothing at the top left", () =>
    expect(penMarks().opacity).toEqual(None)
  )
  step("the pen cell shows the pressure at the top right", () =>
    expect(penMarks().pressure).toBe(true)
  )
  step("the pen cell shows no pressure", () => expect(penMarks().pressure).toBe(false))
  step("the pen cell shows the drop {string} at the bottom left", drop =>
    expect(penMarks().drop).toEqual(Some(drop))
  )
  step("the pen cell shows a load of {number}% in its color half", percent =>
    expect(Pad.penLoad(pad.contents)->Option.map(load => Math.round(load *. 100.))).toEqual(Some(percent))
  )
  step("the pen cell shows no load", () => expect(Pad.penLoad(pad.contents)).toEqual(None))
  step("a width of {number} shows a line {number} px thick", (width, thick) =>
    expect(Tray.thickness(width)).toBeCloseTo(thick, ~digits=6)
  )
  step("a width of {number} is written {string}", (width, text) =>
    expect(Tray.short(width)).toBe(text)
  )
  step("the tools are {string}", text =>
    expect(Tray.tools->Array.map(toolName)->Array.join(", ")).toBe(text)
  )
  step("the tool {string} is in the last column of the tray", name =>
    expect(Tray.columnOf(toolOf(name))).toBe(Tray.cols - 1)
  )
  step("the tool {string} is in column {number} of the row of tools", (name, column: int) =>
    expect(Tray.columnOf(toolOf(name)) + 1).toBe(column)
  )
  step("the pen cell is in column {number} of row {number}", (column: int, row: int) =>
    expect((Tray.penColumn + 1, Tray.penRow + 1)).toEqual((column, row))
  )
  let fromLeft = (middle: Tray.spot) => middle.x -. place().x
  step("the middle of the pen cell is {number} px from the left of the tray", (x: float) =>
    expect(fromLeft(penCellMiddle())).toBe(x)
  )
  step("the middle of the tool {string} is {number} px from the left of the tray", (
    name,
    x: float,
  ) =>
    expect(
      fromLeft(
        Tray.middleOf(
          ~column=Tray.columnOf(toolOf(name)),
          ~row=Tray.toolsRow,
          ~place=place(),
          ~hand=pad.contents.settings.hand,
        ),
      ),
    ).toBe(x)
  )
  step("the {string} well is in column {number} of row {number}", (name, column: int, row: int) =>
    expect((Tray.wellColumn(indexOf(name)) + 1, Tray.wellRow(indexOf(name)) + 1)).toEqual((
      column,
      row,
    ))
  )
  step("the well {number} is in column {number} of row {number}", (
    number: int,
    column: int,
    row: int,
  ) =>
    expect((Tray.wellColumn(number - 1) + 1, Tray.wellRow(number - 1) + 1)).toEqual((column, row))
  )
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
  step("the pen cell shows the color of the {string} well at {number}%", (name, percent) => {
    let shown = Pad.penCell(pad.contents)
    expect(
      Pad.sameColor(
        pad.contents,
        shown.color,
        well(name)->Option.flatMap(well => well.color)->Option.getOr(""),
      ),
    ).toBe(true)
    expect(shown.opacity).toBe(percent /. 100.)
  })
  step("the pen cell shows the width {string}", text =>
    expect(Tray.short(Pad.penCell(pad.contents).width)).toBe(text)
  )
  step("the sign of {string} is a circle of {number} dots", (tool, count: int) => {
    expect(Tray.signOf(toolOf(tool), ~picker=pad.contents.settings.picker)).toBe("dots")
    expect(Tray.dots).toBe(count)
  })
  step("the Picker cell shows the sign {string}", sign =>
    expect(Tray.signOf(Picker, ~picker=pad.contents.settings.picker)).toBe(sign)
  )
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
  step("the row of settings is closed", () => expect(pad.contents.panel).toBe(false))
  step("the row of settings holds {string}", text => {
    expect(pad.contents.panel).toBe(true)
    expect(Pad.extrasOf(pad.contents)->Array.map(extraName)->Array.join(", ")).toBe(text)
  })
  step("the page row holds {string}", text => {
    expect(pad.contents.pageRow).toBe(true)
    expect(Tray.paneCells->Array.map(cellName)->Array.join(", ")).toBe(text)
  })
  step("the page color is set to {string}", color =>
    pad.contents.setsPage({...pad.contents.page, color})
  )
  step("the desk color is set to {string}", desk => pad.contents.setsDesk(desk))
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
  step("the page row is closed", () => expect(pad.contents.pageRow).toBe(false))
  step("the tray has {number} rows", (count: int) =>
    expect(
      Tray.size(~panel=pad.contents.panel, ~pane=pad.contents.pageRow).height /. Tray.side,
    ).toBe(Int.toFloat(count))
  )
  let onOff = on => on ? "on" : "off"
  step("the pages are {string}", state => expect(onOff(pad.contents.page.on)).toBe(state))
  step("the guides are {string}", guides => expect(pad.contents.page.guides).toBe(guides))
  step("the spacing is {number} mm", spacing => expect(pad.contents.page.spacing).toBe(spacing))
  step("the spacing is set to {number} mm", spacing =>
    pad.contents.setsPage({...pad.contents.page, spacing})
  )
  step("the pen touches the switch {string}", name => down(Extra(extraOf(name)), place()))
  step("the switch {string} shows {string}", (name, text) =>
    expect(Pad.extraSign(pad.contents, extraOf(name))->Pair.first).toBe(text)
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
