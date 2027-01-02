// The tray: the pen's palette, as a pure state machine. On top, four
// buttons, as on the croquis: undo, the color, the line and the eraser.
// Under them, rows of wells, seven a row, on the tray's white, then one row
// of options at a time, the help line, and the board of paint under a
// handle. A tap on the color opens the paint options, and a hold opens the
// ring of the pen. A drag of the line sets the width and the opacity, and a
// tap opens the brush options. A well holds any of three things: a color,
// an opacity and a line. A line is a width with its options, the pressure
// and the drop. A tap gives the pen what the well holds. A hold opens the
// well options: toggles of what the well keeps, which take the pen's values.
// The question mark starts the help mode: a tap on any part of the
// tray then shows its title and what it does, and does nothing else.
// The ring is one band: the angle of the pen around its center gives the
// hue. A crossing of its outer edge opens the square of
// lightness and strength. The picker starts the eyedropper: the next touch of the pen picks
// a color from a well, the board or the page. In the width and the opacity,
// a move up or right raises the value, and down or left lowers it. The
// options hold the pressure of a line, and its drop on wet paper.
// The palettes open a hexagon for each palette around the pen, and they stay
// open until the next touch. Every choice but the ring and the square has
// the one form of `Around`. The paper and the page color are swatches: a tap
// gives them the pen's color, and a hold opens the ring of their own color.
// The view's timers send `Held`, so the machine needs no clock.
// The phone uses the same tray, docked: there is no second palette.

type spot = Gesture.spot

/** A color is "#rrggbbaa", `text` for the text color of the theme, or a
 * place of the Teacher colors. The color, the opacity and the width stand
 * alone: a well holds any of them. The pressure and the drop are options of
 * the width, so a well with no width has none. The pressure is `true` or
 * none, and the drop "empty", "half", "full" or none. */
type well = Ink.well = {
  color?: string,
  width?: float,
  opacity?: float,
  pressure?: bool,
  drop?: string,
  mix?: string,
  brush?: string,
  screenWidth?: bool,
  teacher?: bool,
}

/** What the pen holds now. */
type pen = {color: string, width: float, opacity: float}

/** Undo and the eraser are buttons of the bar. Redo and the pressure are
 * brush options, `Paint` (the filled area) and `Picker` (the palettes) are
 * paint options. */
type tool = Undo | Redo | Eraser | Paint | Picker | PressureTool

/** The switches of the options: the rows of wells, the eyedropper, the
 * page row, wet paper and the theme in the paint options; the gravity, the
 * drop, the width on the screen, the hand, the width of the eraser and the
 * finger in the brush options; the pages in the paper options. */
type extra =
  | Rows
  | Pick
  | Hand
  | Zoom
  | Theme
  | Paper
  | Palettes
  | ClearPaper
  | Sheets
  /** Two fingers turn the paper. */
  | Rotate
  | Gravity
  /** The shape of the brush: how flat it is, and its angle. */
  | Shape
  /** The mix button: how the paint mixes. */
  | Blend
  /** The paint button: vector lines, their fill, or a brush. */
  | Style
  | Fingers
  /** The help mode: the way in with no long press. */
  | Help
  /** The number of the open palette: a tap opens the palette options, and a
   * hold the menu of the numbers. */
  | Numbers
  | CopyPalette
  | ResetPalette
  | EmptyPalette
  /** On the board, while the palette options show: its paint goes to the
   * clipboard, or comes from it. */
  | CopyBoard
  | PasteBoard

/** A choice of the paper options: the kind of the guides, the margin ("none",
 * "normal" or "wide"), or the distance of the guides in mm. Each shows, and a
 * tap sets it. Refused (Anna, 2026-12-28): a sign that goes to the next one. */
type rule = Guide(string) | Edge(string) | Every(float)

/** The copy of a palette: it waits for the number to go to, then for a second
 * tap on a number whose palette is not empty. */
type copying = NoCopy | CopyWaits | CopyAsks(int)

/** The toggles of the well options: what the well keeps, and the clearing
 * of the well. */
type keep =
  | KeepColor
  | KeepLine
  | KeepOpacity
  | KeepPressure
  | KeepBrush
  /** The lock of a well of the first row on the Teacher color of its place. */
  | KeepTeacher
  | KeepZoom
  | Clears

/** `Page` is the page out of the tray: only the eyedropper and the ring of
 * the color button hear the pen there. `PenCell` is the color button and
 * `LineButton` the line button, between undo and the eraser. `Grip` is the
 * handle under the tray: a tap opens the board, makes it larger and closes
 * it, and a drag sizes it. `Bar` is the tray around its buttons: a drag
 * there moves the tray. */
type cell =
  | Well(int)
  | Tool(tool)
  | Extra(extra)
  | Keep(keep)
  | Grip
  | Bar
  | Palette(string)
  | Board
  | PenCell
  | Page
  | LineButton
  /** An empty place in a row of options, which sets two groups apart. */
  | Gap
  /** The option above the mixing modes that turns the lines into pixels. */
  | AllPixels
  /** The option beside it that dries the ink: the fresh ink goes into the paper. */
  | DryInk
  /** A mixing mode of the grid that the mix button opens: its
   * index in `Mix.modes`. */
  | Mixer(int)
  /** A style of the paint button: its index in
   * the brushes of the host. */
  | Brusher(int)
  /** The row of a curve of the brush: its title, its curve and its
   * slider. */
  | Tuner(Tune.knob)
  /** A palette, from 0, in the palette options and in the menu. */
  | Numbered(int)
  /** A choice of the guides, of the margin or of the distance. */
  | Rule(rule)
  /** The word "mm" after the distances: no option. */
  | Unit

/** A row of options under the wells. A tap on the color opens the paint
 * options, and the page in it opens the page row in their place. A tap on
 * the line opens the brush options: the two may show at once, the paint
 * options above. A hold on a well opens its options above both (Anna,
 * 2026-12-28; refused: in their place). */
type row = PaintRow | BrushRow | PaperRow | PaletteRow | WellRow(int) | TuneRow(Tune.knob)

/** An option of the drop that a line can hold. */
type opt = Empty | Half | Full

/** A hexagon of the center of the ring: the fixed colors, the eyedropper,
 * the square, the width, the opacity, and the options. The options open the
 * pressure and the drop around them, and the drop opens its options. */
type choice = Fixed | Eyedropper | Shades | Width | Opacity | Options | Pressure | Drop | Opt(opt)

type size = {width: float, height: float}

/** Where a line shows, or a box of the window. */
type box = {x: float, y: float, w: float, h: float}

/** The edges of the window that the system covers, in CSS pixels: on the
 * iPad, the status bar at the top. */
type insets = {top: float, right: float, bottom: float, left: float}

let noInsets = {top: 0., right: 0., bottom: 0., left: 0.}

let text = "text"

/** The color of a place of the Teacher colors: it follows the theme and
 * the page. */
let teacher = (place: int) => `teacher:${place->Int.toString}`

/** The wells of a row, and the icons of a row of options. */
let perRow = 7

/** The first eight wells, where the colors of the first tray lie: its
 * lines start after them. */
let tubes = 8

/** A pointer that moves farther than this, in pixels, does not tap. */
let slop = 6.

/** The ms a pointer stays still before its hold counts. The pen on a well,
 * or on the color button, has no stroke to wait for. A finger may still drag
 * the tray. */
let holdOf = (cell: cell, kind: Gesture.kind) =>
  switch (cell, kind) {
  | (Well(_) | PenCell, Pen) => 150
  | _ => Rings.hold
  }

/** A move changes the width or the opacity one step for this many pixels. */
let opacityStep = 9.
let opacityBy = 0.1

/** 28 px double the width, in four steps (Anna, 2026-12-26: 36 px was slow). */
let widthStep = 7.

/** A drag on the shape of the brush: up makes it irregular, then flat, 200 px from
 * a circle to the flattest, and a px to the right turns it by a degree. A half turn gives the same
 * brush, so the angle stays between -90 and 90. */
let shapeDrag = 200.
let shapedBy = ((form, angle), ~right, ~up) => (
  Math.max(0., Math.min(1., form +. up /. shapeDrag)),
  Float.mod(Float.mod(angle +. right +. 90., 180.) +. 180., 180.) -. 90.,
)

/** The cells of the bar, from the left: undo, the color, the line and the
 * eraser. A left hand mirrors it. The paint button and the
 * mix button lie there too (Anna, 2026-12-29). */
let bar: array<cell> = [Tool(Undo), Extra(Style), PenCell, LineButton, Extra(Blend), Tool(Eraser)]

/** The hexagons of the center, in their order. A swatch of the page row
 * holds only a color. */
let choices = (~swatch, ~bare=false) =>
  if bare {
    [Eyedropper]
  } else if swatch {
    [Fixed, Eyedropper, Shades]
  } else {
    [Fixed, Eyedropper, Shades, Width, Opacity, Options]
  }

/** The options of a line. */
let optionChoices = [Pressure, Drop]

let dropChoices = [Opt(Empty), Opt(Half)]

/** The look of every hexagon of a choice, the palettes and the center: the
 * grey of the theme, the sign in the text color, and a thin outline. The view
 * names its class after it. */
let look = "sober"

/** The drop is a toggle (Anna, 2026-12-23): "empty" is the smudge, a brush
 * with no refill, and "half" the refill at each lift. A saved "full", the
 * paint without end of before, reads as "half". */
let drops = ["empty", "half"]

let dropOf = (opt: opt) =>
  switch opt {
  | Empty => "empty"
  | Half => "half"
  | Full => "full"
  }

/** A palette of the Picker cell: the letter that the settings save, its
 * sign, and its direction around the pen for a right hand. */
type palette = {picker: string, sign: string, direction: int}

let palettes = [
  {picker: "R", sign: "ring", direction: 0},
  {picker: "H", sign: "palette", direction: 5},
]

/** The lock of the last two wells of the first row holds a line of a fixed
 * width, and no color. The last one is a wide one, on a step
 * of the dial: 1.75 before, and 6 times that is 10.5 (Anna, 2026-12-26). */
let fixedLines = [(5, 1.), (6, 10.)]

/** The palettes of the tray, each with all its wells. */
let numbers = 4

let pickers = palettes->Array.map(palette => palette.picker)

let choiceSign = (choice: choice) =>
  switch choice {
  | Fixed => "hexagon"
  | Eyedropper => "eyedropper"
  | Shades => "square"
  | Width => "wider"
  | Opacity => "more"
  | Options => "dots"
  | Pressure => "pressure"
  | Opt(Empty) => "empty"
  | Opt(Half) => "half"
  | Opt(Full) => "full"
  | Drop => "drop"
  }

/** The wells and their swatches. The tray keeps fifteen wells, and shows
 * the first fourteen, in two rows of seven: the last has no cell. */
let wells = 15

/** The wells that have a cell. */
let shown = 2 * perRow

/** The swatches hold a color as a well does: the desk, which is the paper of
 * the paint options, and the page color of the page row. They come after the
 * wells. */
let deskSwatch = wells
let pageSwatch = wells + 1

let isSwatch = (index: int) => index == deskSwatch || index == pageSwatch

/** The ring of the pen changes the pen as the ring of a swatch changes the
 * swatch. It comes after the swatches. */
let penWell =
  wells + 2

/** The eraser, for the dial of the line button: it is no well. */
let eraserWell = penWell + 1

/** The paint options, the most used first, on the strong side: the
 * eyedropper, the finger (Anna, 2026-12-26: the brush options had no room for the
 * shape), and on a phone the theme, when the host gives its switch. The fill and
 * wet paper lie in the bar, docked too, and an option shows only once
 * (Anna, 2026-12-22). The others stand apart, at the far end: the
 * switch that turns the paper (Anna, 2026-12-30: it goes on and off often, and was too far in the
 * paper options), the ring or the hexagons, the paper, the rows of wells and the number of the
 * palette. A left hand mirrors them. They
 * always fit one line of seven. */
let paintCells = (~themeSwitch, ~mobile=false): array<cell> => {
  let most = [
    Extra(Pick),
    ...themeSwitch && mobile ? [Extra(Theme)] : [],
    // A phone has no pen: the finger mode is always on, with no switch.
    ...mobile ? [] : [Extra(Fingers)],
  ]
  let once = [Extra(Rotate), Extra(Palettes), Extra(Paper), Extra(Rows), Extra(Numbers)]
  let free = perRow - Array.length(most) - Array.length(once)
  [...most, ...Array.make(~length=Math.Int.max(free, 0), Gap), ...once]
}

/** The paper options, under the paint options, in one line: the color, the pages
 * when the host lays no backdrop, the theme on a tablet when the host gives its switch, and at the end the
 * clearing of the color. The color is that of the pages while they show, and
 * of the paper else (Anna, 2026-12-28). Refused: two colors, of which one did
 * nothing with no pages. Two lines follow with the choices of the pages: the guides and
 * the margin, then the distances. */
let paperCells = (~pages, ~on, ~themeSwitch=false): array<cell> => {
  let color = Well(pages && on ? pageSwatch : deskSwatch)
  let first = [color, ...pages ? [Extra(Sheets)] : [], ...themeSwitch ? [Extra(Theme)] : []]
  [
    ...first,
    ...Array.make(~length=perRow - 1 - first->Array.length, Gap),
    Extra(ClearPaper),
    ...pages
      ? [
          ...Pages.guideKinds->Array.map(kind => Rule(Guide(kind))),
          Gap,
          ...["none", ...Pages.marginWidths]->Array.map(kind => Rule(Edge(kind))),
          ...Pages.spacings->Array.map(mm => Rule(Every(mm))),
          Unit,
        ]
      : [],
  ]
}


/** The palette options, under the paint options: the four palettes, then the
 * copy, the reset and the emptying of the open one (Anna, 2026-12-28). */
let paletteCells: array<cell> = [
  ...Array.fromInitializer(~length=numbers, index => Numbered(index)),
  Extra(CopyPalette),
  Extra(ResetPalette),
  Extra(EmptyPalette),
]

/** The brush options: redo, the pressure, the gravity, the drop when the host
 * allows wet paper, the shape of the brush and the width on the screen, then the hand at the
 * far end, since it is set once (Anna, 2026-12-26): one line of seven. The width
 * of the eraser is the hold on the eraser of the bar. The help lies beside the
 * hand (Anna, 2026-12-27). While the pen paints, the line is full: redo leaves
 * it, since a hold on undo offers it too. */
let brushCells = (~soaked=false, ~shaped=false): array<cell> => {
  let most = [
    ...soaked && shaped ? [] : [Tool(Redo)],
    Tool(PressureTool),
    Extra(Gravity),
    ...shaped ? [Extra(Shape)] : [],
    // While the pen paints, the fill of the brush lies here.
    ...soaked ? [Tool(Paint)] : [],
    Extra(Zoom),
  ]
  let free = perRow - 2 - Array.length(most)
  [...most, ...Array.make(~length=Math.Int.max(free, 0), Gap), Extra(Help), Extra(Hand)]
}

/** The well options: what the well keeps, and the clearing of the well. A
 * well keeps no drop: wet paper is the whole page's, or none. It keeps the
 * brush and its mixing mode as one option (Anna, 2026-12-24). At the far end, the lock on the Teacher color for the
 * first row, or the zoom for the second, then the clearing (Anna, 2026-12-28). */
let keepCells = (~index): array<cell> => [
  Keep(KeepColor),
  Keep(KeepLine),
  Keep(KeepOpacity),
  Keep(KeepPressure),
  Keep(KeepBrush),
  Keep(index < perRow ? KeepTeacher : KeepZoom),
  Keep(Clears),
]

/** A curve of the brush: on the phone, on wet paper, a row for each curve
 * under the other options, all the time (Anna, 2026-12-22: temporary, to
 * try them). The row is one cell: its curve in the first column, and its
 * title and slider across the six others. */
let tuneCells = (knob: Tune.knob): array<cell> => [Tuner(knob)]

// The layout.

/** The sizes of the tray, in px. Floating, on the iPad and the desktop, the
 * tray is about 0.7 of the croquis: a pen needs no large touch zones. Docked,
 * with the host's option `mobile`, it keeps the sizes and the spaces of the
 * croquis, in its units: px times the size unit, as the croquis's rem. */
type metrics = {
  /** The space around the buttons of the bar. */
  edge: float,
  /** Undo, the color and the eraser. */
  button: float,
  /** The line button. */
  line: float,
  /** The space between the color and the line. */
  gap: float,
  /** The padding of the panel under the bar: at its top, its sides and its
   * bottom. */
  top: float,
  side: float,
  bottom: float,
  /** The space between two parts of the panel, and between two rows. */
  space: float,
  /** The size of a cell of the grid under the bar: a well or an option. One
   * size and one pitch for both (Anna, 2026-12-22). */
  well: float,
  /** The height of the help line: its title and three lines. */
  help: float,
  /** The height of the handle's strip, under the board. */
  handle: float,
}

// Anna's drawing of 2026-12-21: smaller gaps, larger wells, and lower rows
// of options with a smaller ring.
let floating = {
  edge: 8.,
  button: 38.,
  line: 48.,
  gap: 8.,
  top: 8.,
  side: 8.,
  bottom: 8.,
  space: 6.,
  well: 30.,
  help: 66.,
  handle: 18.,
}

/** Docked, on a phone, the tray is the floating one, larger: 1.4 times its
 * sizes, so it takes about the width of a 390 px phone (Anna, 2026-12-22:
 * the same tray as on the iPad, just docked). */
let dockedScale = 1.4

/** The sizes times the size unit. */
let scaled = (m: metrics, unit: float) =>
  unit == 1.
    ? m
    : {
        edge: m.edge *. unit,
        button: m.button *. unit,
        line: m.line *. unit,
        gap: m.gap *. unit,
        top: m.top *. unit,
        side: m.side *. unit,
        bottom: m.bottom *. unit,
        space: m.space *. unit,
        well: m.well *. unit,
        help: m.help *. unit,
        handle: m.handle *. unit,
      }

/** The floating tray is as wide as the board: one px of the window for each
 * px of the board. The docked tray takes the width of the window. */
let width = Board.width

/** The rows of the board that show when it first opens: a third of them
 * less. A drag on the handle gives any count up to all of them, and under
 * `leastBoard` closes it. */
let smallBoard = 32
let largeBoard = Board.rows
let leastBoard = 6

/** What the tray shows. `icons` holds the count of icons of each row of
 * options that shows. `board` counts the rows of the board that show, 0 when
 * it is closed. `unit` is the size unit of a docked tray: 1, or more on a
 * phone that lays the page out wider than its glass. */
type shape = {
  docked: bool,
  rows: int,
  icons: array<int>,
  help: bool,
  board: int,
  unit: float,
}

let closed = {docked: false, rows: 2, icons: [], help: false, board: 0, unit: 1.}

/** The tray at its place: its top left corner in the window, its width and
 * the hand. */
type layout = {shape: shape, place: spot, width: float, hand: string}

let metricsOf = (shape: shape) => shape.docked ? scaled(floating, dockedScale *. shape.unit) : floating

let lines = (count: int) => (count + perRow - 1) / perRow

/** The lines of the options: each row starts on a line of its own. */
let optionLines = (shape: shape) => shape.icons->Array.reduce(0, (sum, count) => sum + lines(count))

/** The height of a block of rows, with a space between two. */
let block = (count: int, high: float, space: float) =>
  count <= 0 ? 0. : Int.toFloat(count) *. high +. Int.toFloat(count - 1) *. space

let barHeight = (shape: shape) => {
  let m = metricsOf(shape)
  2. *. m.edge +. m.line
}

/** The parts of the panel that show: the rows of wells, the options, and the
 * help line, each with its height. */
type part = WellsPart | OptionsPart | HelpPart

let partsOf = (shape: shape) => {
  let m = metricsOf(shape)
  [
    shape.rows > 0 ? Some((WellsPart, block(shape.rows, m.well, m.space))) : None,
    optionLines(shape) > 0 ? Some((OptionsPart, block(optionLines(shape), m.well, m.space))) : None,
    shape.help ? Some((HelpPart, m.help)) : None,
  ]->Array.filterMap(part => part)
}

/** The panel under the bar: none when it holds nothing. */
let panelHeight = (shape: shape) => {
  let m = metricsOf(shape)
  switch partsOf(shape) {
  | [] => 0.
  | parts =>
    parts->Array.reduce(m.top +. m.bottom -. m.space, (sum, (_, high)) => sum +. high +. m.space)
  }
}

let boardHeight = (shape: shape, ~width) =>
  width *. Int.toFloat(shape.board) /. Int.toFloat(Board.cols)

/** Docked, the handle takes the place of the last well that shows: the
 * right one of a row, the bottom right one of two rows, the left one for a
 * left hand. That well does not show, and a drag from its cell sizes the
 * board (Anna, 2026-12-22). Refused: the handle's strip between the panel
 * and the board, and its pill alone over the top edge of the board, which a
 * finger could not drag on the phone. */
let handleWell = (shape: shape) =>
  shape.docked && shape.rows > 0
    ? Some(Math.Int.min(shape.rows * perRow, shown) - 1)
    : None

/** The handle takes the height of its strip under the floating tray.
 * Docked, it lies in a cell, and with no row of wells, in a strip between
 * the panel and the board: the board reaches the bottom of the window. */
let handleStrip = (shape: shape) => handleWell(shape) == None ? metricsOf(shape).handle : 0.

let heightOf = (shape: shape, ~width) =>
  barHeight(shape) +. panelHeight(shape) +. boardHeight(shape, ~width) +. handleStrip(shape)

/** The width of the tray: the board's when it floats, and the window's less
 * its insets when it is docked. */
let widthOf = (shape: shape, ~window: size, ~insets=noInsets) =>
  shape.docked ? Math.max(0., window.width -. insets.left -. insets.right) : width

/** The tray stays inside the window less its insets, except the bottom
 * one: it goes down to the very bottom. The docked
 * tray lies at the bottom, across the whole width. The place is its top left
 * corner. */
let placed = (at: spot, ~window: size, ~shape: shape, ~insets=noInsets): spot => {
  let wide = widthOf(shape, ~window, ~insets)
  let high = heightOf(shape, ~width=wide)
  if shape.docked {
    // Docked too, the tray reaches the very bottom, over the safe area: the
    // iPad gives 25 px there that the screen shows (Anna, 2026-12-22).
    {x: insets.left, y: Math.max(insets.top, window.height -. high)}
  } else {
    // The floating tray goes down to the very bottom, over the safe area
    // of the iPad's round corners (Anna, 2026-12-22: it stopped where the
    // rounding starts). It only stops there. Refused (Anna, 2026-12-24): a
    // tray that stuck to the bottom, with its handle in the last well.
    let low = Math.max(insets.top, window.height -. high)
    {
      x: Rings.clamp(at.x, insets.left, Math.max(insets.left, window.width -. insets.right -. wide)),
      y: Rings.clamp(at.y, insets.top, low),
    }
  }
}

/** The top of a part of the panel, if it shows. */
let topOf = (layout: layout, wanted: part) => {
  let m = metricsOf(layout.shape)
  let parts = partsOf(layout.shape)
  let rec find = (index, y) =>
    switch parts[index] {
    | None => None
    | Some((part, high)) => part == wanted ? Some(y) : find(index + 1, y +. high +. m.space)
    }
  find(0, layout.place.y +. barHeight(layout.shape) +. m.top)
}

/** A left hand mirrors the tray. */
let mirrors = (layout: layout, x) =>
  layout.hand == "left" ? 2. *. layout.place.x +. layout.width -. x : x

/** The middle of a column of seven, of things `size` wide, spread from edge
 * to edge of the panel, before a left hand mirrors it. */
let columnAt = (layout: layout, column: int, size: float) => {
  let m = metricsOf(layout.shape)
  let inner = layout.width -. 2. *. m.side
  layout.place.x +. m.side +. size /. 2. +. Int.toFloat(column) *. (inner -. size) /. Int.toFloat(perRow - 1)
}

let columnX = (layout: layout, column: int, size: float) => mirrors(layout, columnAt(layout, column, size))

let inBar = (cell: cell) => cell == Extra(Style) || cell == Extra(Blend)

/** The size of the round buttons at the sides of the bar: undo and the
 * eraser, the paint button and the mix button. Floating, a well's. */
let sideButton = (shape: shape) => metricsOf(shape).well

/** The middle of a button of the bar: undo at the left, the eraser at the
 * right, the color and the line in the middle. Undo, the color and the
 * eraser stand on the bottom line of the line button. Floating, the side
 * buttons take the columns of the wells (Anna, 2026-12-21): undo the first,
 * the paint button the second, the mix button the sixth and the eraser the last; the
 * color and the line stay together in the middle. */
let barMiddle = (layout: layout, cell: cell): spot => {
  let m = metricsOf(layout.shape)
  let {x: left, y: top} = layout.place
  let low = top +. m.edge +. m.line
  let pair = m.button +. m.gap +. m.line
  let middle = left +. layout.width /. 2.
  let side = sideButton(layout.shape)
  let column = index => Some(columnAt(layout, index, m.well))
  let edgeOr = (index, x) => (column(index)->Option.getOr(x), low -. side /. 2.)
  let (x, y) = switch cell {
  | Tool(Undo) => edgeOr(0, left +. m.edge +. m.button /. 2.)
  | Tool(Paint) | Extra(Style) => edgeOr(1, left +. m.edge +. m.button /. 2.)
  | PenCell => (middle -. pair /. 2. +. m.button /. 2., low -. m.line /. 2.)
  | LineButton => (middle +. pair /. 2. -. m.line /. 2., low -. m.line /. 2.)
  | Extra(Blend) => edgeOr(perRow - 2, left +. layout.width -. m.edge -. m.button /. 2.)
  | _ => edgeOr(perRow - 1, left +. layout.width -. m.edge -. m.button /. 2.)
  }
  {x: mirrors(layout, x), y}
}

/** Where a hold on undo shows redo: above it, or under it with no room. */
let redoPlace = (layout: layout): spot => {
  let {x, y} = barMiddle(layout, Tool(Undo))
  let far = Math.max(1.5 *. sideButton(layout.shape), 52.)
  {x, y: y -. far < sideButton(layout.shape) /. 2. ? y +. far : y -. far}
}

/** The options of the paint button and of the mix button: a rectangle of 2
 * columns right above its button, the first ones the closest to it (Anna,
 * 2026-12-29). Under the button with no room above. `box` is the rectangle.
 * Refused: arcs around the button, whose first symbols were too far from it, and a
 * grid of 4 columns with the button in its corner. `beyond` is the place of an action, in a row
 * of its own on the far side: it is not one of the options. `drying` is the action at its right.
 * Each keeps its place when the other does not show. */
type grid = {places: array<spot>, pitch: float, box: box, beyond: option<spot>, drying: option<spot>}

let gridOf = (layout: layout, cell: cell, ~count: int, ~columns=2, ~beyond=false, ~window: size): grid => {
  let center = barMiddle(layout, cell)
  let side = sideButton(layout.shape)
  let pitch = Math.max(side *. 1.1, 44.)
  let rows = (count + columns - 1) / columns
  let pad = 3.
  let (w, h) = (Int.toFloat(columns) *. pitch +. 2. *. pad, Int.toFloat(rows + (beyond ? 1 : 0)) *. pitch +. 2. *. pad)
  let far = side /. 2. +. 7.
  let up = center.y -. far -. h >= 0.
  let x = Rings.clamp(center.x, w /. 2., Math.max(w /. 2., window.width -. w /. 2.))
  let way = up ? -1. : 1.
  let rowAt = row => center.y +. way *. (far +. pad +. (Int.toFloat(row) +. 0.5) *. pitch)
  {
    pitch,
    beyond: beyond ? Some({x, y: rowAt(rows)}) : None,
    drying: None,
    box: {x: x -. w /. 2., y: up ? center.y -. far -. h : center.y +. far, w, h},
    places: Array.fromInitializer(~length=count, index => {
      let place: spot = {
        x: x +. (Int.toFloat(mod(index, columns)) -. Int.toFloat(columns - 1) /. 2.) *. pitch,
        y: rowAt(index / columns),
      }
      place
    }),
  }
}

let isOn = (grid: grid, place: spot, p: spot) =>
  Math.abs(p.x -. place.x) <= grid.pitch /. 2. && Math.abs(p.y -. place.y) <= grid.pitch /. 2.

/** The option of a rectangle under a point of the window. */
let gridAt = (grid: grid, p: spot) => {
  let index = grid.places->Array.findIndex(place => isOn(grid, place, p))
  index < 0 ? None : Some(index)
}

/** The mode under a point of the window, or an action above the modes. */
let mixAt = (grid: grid, p: spot): option<cell> =>
  switch (grid.beyond, grid.drying) {
  | (Some(place), _) if isOn(grid, place, p) => Some(AllPixels)
  | (_, Some(place)) if isOn(grid, place, p) => Some(DryInk)
  | _ => gridAt(grid, p)->Option.map(mode => Mixer(mode))
  }

/** The place of each mode of `Mix.modes`, in the order that `Mix.shown` gives. With vector
 * `lines` on the pad, the change into pixels stands above them, and with `fresh` ink, the
 * action that dries it. In a window too low for the rectangle, it takes more columns. */
let mixGridOf = (layout: layout, ~lines: bool, ~fresh=false, ~window: size) => {
  let rec fitting = columns => {
    let grid = gridOf(layout, Extra(Blend), ~count=Array.length(Mix.modes), ~columns, ~beyond=lines || fresh, ~window)
    let fits = grid.box.y >= 0. && grid.box.y +. grid.box.h <= window.height
    fits || columns >= 7 ? grid : fitting(columns + 1)
  }
  let grid = fitting(Mix.columns)
  {
    ...grid,
    beyond: lines ? grid.beyond : None,
    drying: fresh ? grid.beyond->Option.map(({x, y}): spot => {x: x +. grid.pitch, y}) : None,
    places: Mix.modes->Array.map(({name}) => grid.places->Array.getUnsafe(Mix.shown->Array.indexOf(name))),
  }
}

/** The styles of the paint button, two in a row, from the row the closest to it.
 * Each keeps its place (Anna, 2026-12-29). "smudge" is the brush in use, with no
 * paint of its own. */
let styles = ["gouache", "smudge", "pencil", "ink", "vector", "fill"]

/** The smudge lies on the side of the hand, so a left hand has the mirror. */
let styleGridOf = (layout: layout, ~window) => {
  let grid = gridOf(layout, Extra(Style), ~count=Array.length(styles), ~window)
  let {x, w} = grid.box
  layout.hand == "left"
    ? {...grid, places: grid.places->Array.map((place): spot => {...place, x: 2. *. x +. w -. place.x})}
    : grid
}

/** The menu of the palettes, which a hold on their number opens: a row of rounds
 * over the touch, or under it with no room above, inside the window. */
let numberSize = 44.
let numberPitch = 52.

let numberPlaces = (at: spot, ~window: size): array<spot> => {
  let half = numberPitch *. Int.toFloat(numbers) /. 2.
  let x = Rings.clamp(at.x, half, Math.max(half, window.width -. half))
  let y = at.y -. 64. > numberSize /. 2. ? at.y -. 64. : at.y +. 64.
  Array.fromInitializer(~length=numbers, index => {
    let place: spot = {x: x -. half +. (Int.toFloat(index) +. 0.5) *. numberPitch, y}
    place
  })
}

/** The palette of the menu under a point of the window. */
let numberAt = (at: spot, p: spot, ~window) =>
  numberPlaces(at, ~window)
  ->Array.findIndex(place => Math.abs(p.x -. place.x) <= numberPitch /. 2. && Math.abs(p.y -. place.y) <= numberPitch /. 2.)
  ->(index => index < 0 ? None : Some(index))

/** The pitch of the wells: from one column to the next, and from one row to
 * the next. */
let wellPitch = (layout: layout) => {
  let m = metricsOf(layout.shape)
  ((layout.width -. 2. *. m.side -. m.well) /. Int.toFloat(perRow - 1), m.well +. m.space)
}

/** A place of the bar between undo and the color button, or above the fill:
 * a drag there moves the tray. */
let barSpace = (layout: layout): spot => {
  let undo = barMiddle(layout, Tool(Undo))
  let color = barMiddle(layout, PenCell)
  // Floating, the fill takes that place: the space above the side buttons
  // stays free.
  let m = metricsOf(layout.shape)
  let above = layout.place.y +. (m.edge +. m.line -. sideButton(layout.shape)) /. 2.
  {x: (undo.x +. color.x) /. 2., y: above}
}

/** The middle of a cell of the grid under the bar: a well or an option,
 * on the line `line` of a part that starts at `top`, in the column
 * `column`. Every cell has one size and every line one pitch. */
let cellMiddle = (layout: layout, top: float, line: int, column: int): spot => {
  let m = metricsOf(layout.shape)
  {
    x: columnX(layout, column, m.well),
    y: top +. m.well /. 2. +. Int.toFloat(line) *. (m.well +. m.space),
  }
}

/** The middle of a well that shows: seven a row. */
let wellMiddle = (layout: layout, index: int): option<spot> => {
  index < layout.shape.rows * perRow
    ? topOf(layout, WellsPart)->Option.map(top => cellMiddle(layout, top, index / perRow, mod(index, perRow)))
    : None
}

/** The middle of the option `index` of the rows that show, counted across
 * them: seven a line, and each row on lines of its own. */
let optionMiddle = (layout: layout, index: int): option<spot> => {
  let rec find = (row, index, line) =>
    switch layout.shape.icons[row] {
    | None => None
    | Some(count) if index >= count => find(row + 1, index - count, line + lines(count))
    | Some(_) => Some((mod(index, perRow), line + index / perRow))
    }
  switch (index >= 0 ? find(0, index, 0) : None, topOf(layout, OptionsPart)) {
  | (Some((column, line)), Some(top)) => Some(cellMiddle(layout, top, line, column))
  | _ => None
  }
}

/** The link from a button of the bar, or from a well, to its options: a ring around the button,
 * a line down from it, and a lane behind the options, all of one color (Anna,
 * 2026-12-26). Refused: a lane that grows up around its button: with both
 * open, the two buttons became one shape. */
type link = {ring: spot, radius: float, line: box, lane: box}

/** The link of a button to its options, from the index of the first one to the
 * index of the last. `at` is the index of a button that is an option itself, as
 * the paper. None when they do not show. */
let linkOf = (layout: layout, button: cell, ~at: option<int>=?, ~first: int, ~last: int): option<link> => {
  let m = metricsOf(layout.shape)
  // Two lanes leave a third of the space between two rows.
  let out = m.space /. 3.
  let middle = switch button {
  | Extra(_) => at->Option.flatMap(at => optionMiddle(layout, at))
  | Well(index) => wellMiddle(layout, index)
  | _ => Some(barMiddle(layout, button))
  }
  switch (middle, optionMiddle(layout, first), optionMiddle(layout, last)) {
  | (Some(ring), Some(from), Some(to_)) => {
      let size = switch button {
      | LineButton => m.line
      | Well(_) | Extra(_) => m.well
      | _ => m.button
      }
      let top = from.y -. m.well /. 2. -. out
      let wide = m.well /. 6.
      Some({
        ring,
        // The circle of a well is its only mark, so it is larger (Anna, 2026-12-28).
        radius: size /. 2. +. m.gap *. switch button {
        | Well(_) => 0.95
        // Its rows are near: the ring stays in its lane.
        | Extra(_) => 0.
        | _ => 0.45
        },
        line: {x: ring.x -. wide /. 2., y: ring.y, w: wide, h: top -. ring.y +. out},
        lane: {
          x: layout.place.x +. m.side /. 2.,
          y: top,
          w: layout.width -. m.side,
          h: to_.y +. m.well /. 2. +. out -. top,
        },
      })
    }
  | _ => None
  }
}

/** The slider of a row of the curves of the brush: across the six columns
 * after the first, from the left edge of the first to the right edge of the
 * last, left to right with either hand. */
let tuneTrackOf = (layout: layout) => {
  let m = metricsOf(layout.shape)
  let a = columnX(layout, 1, m.well)
  let b = columnX(layout, perRow - 1, m.well)
  (Math.min(a, b) -. m.well /. 2., Math.max(a, b) +. m.well /. 2.)
}

/** The value of a curve at this x of the slider: its place clamps to the
 * slider's ends. */
let slid = (track: (float, float), knob: Tune.knob, x: float) => {
  let (left, right) = track
  Tune.valueAt(knob, (x -. left) /. Math.max(right -. left, 1.))
}

/** A tap on the row of a curve sets the value under it on the slider, and
 * nothing on its curve. */
let tuneValue = (track: (float, float), knob: Tune.knob, x: float) => {
  let (left, right) = track
  x >= left -. 0.5 && x <= right +. 0.5 ? Some(slid(track, knob, x)) : None
}

/** The board of paint, right under the panel, as wide as the tray. */
let boardOf = (layout: layout): box => {
  let high = boardHeight(layout.shape, ~width=layout.width)
  {
    x: layout.place.x,
    y: layout.place.y +. barHeight(layout.shape) +. panelHeight(layout.shape) +. (layout.shape.docked ? handleStrip(layout.shape) : 0.),
    w: layout.width,
    h: high,
  }
}

/** The copy and the paste of the board, side by side in its middle: their size and
 * their places. */
let boardButton = (layout: layout) => Math.min(sideButton(layout.shape), Math.max(0., boardHeight(layout.shape, ~width=layout.width) -. 6.))
let boardButtonAt = (layout: layout, cell: cell): spot => {
  let {x, y, w, h} = boardOf(layout)
  let aside = 0.8 *. boardButton(layout)
  {x: x +. w /. 2. +. (cell == Extra(PasteBoard) ? aside : -.aside), y: y +. h /. 2.}
}

/** The width of the handle's zone in its strip. */
let handleWidth = (shape: shape) => 48. *. metricsOf(shape).well /. floating.well

/** The zone of the handle, where a touch takes it. Docked, the cell of the
 * well it replaces. Else its strip, under the floating tray or over the
 * docked board, at the right edge inside the side of the panel. A left hand
 * mirrors it. */
let handleZone = (layout: layout): box => {
  let board = boardOf(layout)
  let m = metricsOf(layout.shape)
  let w = handleWidth(layout.shape)
  switch handleWell(layout.shape)->Option.flatMap(index => wellMiddle(layout, index)) {
  | Some({x, y}) => {x: x -. m.well /. 2., y: y -. m.well /. 2., w: m.well, h: m.well}
  | None => {
      x: mirrors(layout, layout.place.x +. layout.width -. m.side -. w /. 2.) -. w /. 2.,
      y: layout.shape.docked ? board.y -. m.handle : board.y +. board.h,
      w,
      h: m.handle,
    }
  }
}

/** The middle of the pill of the handle: in the middle of its zone. */
let handleMiddle = (layout: layout): spot => {
  let zone = handleZone(layout)
  {Gesture.x: zone.x +. zone.w /. 2., y: zone.y +. zone.h /. 2.}
}

/** The top left corner of the board of paint, for a floating tray with two
 * rows of wells and no options. */
let boardAt = (~place: spot, ~hand as _: string, ~shape={...closed, board: smallBoard}): spot => {
  let {x, y} = boardOf({shape, place, width, hand: "right"})
  {x, y}
}

/** The help line, under the rows, as wide as the panel. */
let helpBox = (layout: layout): option<box> => {
  let m = metricsOf(layout.shape)
  topOf(layout, HelpPart)->Option.map(y => {
    x: layout.place.x +. m.side,
    y,
    w: layout.width -. 2. *. m.side,
    h: m.help,
  })
}

/** A finger tap shows the tray this high above the finger. */
let lifted = 72.

/** The rows of the board after a drag of the handle by `dy` px from `from`
 * rows, with `cell` px for each row: its edge follows the handle, down under
 * the floating tray and up when docked. Under `leastBoard` rows, it closes. */
let boardRowsAt = (from: int, dy: float, ~cell: float, ~docked: bool) => {
  let wanted = Int.toFloat(from) +. (docked ? -.dy : dy) /. cell
  let rows = Math.round(wanted)->Float.toInt->Math.Int.max(0)->Math.Int.min(largeBoard)
  rows < leastBoard ? 0 : rows
}

// The help.

/** The title of each part of the tray, and what a tap, a hold or a drag on
 * it does, in plain words for someone new. */
let helpOf = (cell: cell) =>
  switch cell {
  | Tool(Undo) => ("Undo", "Tap to take back your last change. Hold, slide to redo above it, and lift to bring the change back.")
  | PenCell => (
      "Color",
      "Press and slide onto the ring to choose the pen's color. Tap to show or hide the paint options.",
    )
  | LineButton => (
      "Line",
      "Drag up for a thicker line, down for a thinner one, right or left for a stronger or lighter one. Tap to show or hide the brush options.",
    )
  | Tool(Eraser) => (
      "Eraser",
      "Tap to rub out, and again to draw. While it is on, drag on the line button: up or down to erase wider or thinner, left to erase softly.",
    )
  | Well(index) if index == deskSwatch => (
      "Paper",
      "Tap to give the paper behind your drawing the pen's color, and again to clear it. Hold to choose another color.",
    )
  | Well(index) if index == pageSwatch => (
      "Page color",
      "Tap to give the pages the pen's color. Hold to choose another color.",
    )
  | Well(_) => (
      "Well",
      "Tap to load the color and the line of the well into the pen. Hold to change what the well keeps.",
    )
  | Grip => (
      "Handle",
      "Tap to open or close the paint board. Drag it to give the board just the size you want.",
    )
  | Bar => ("Tray", "Drag here, with the pen or a finger, to move the tray.")
  | Board => (
      "Paint board",
      "Tap a color to take it, or start on an empty place to lay paint and mix it. Open the paint options to paint anywhere.",
    )
  | Extra(Rows) => ("Rows of wells", "Tap to show two rows of wells, one row, or none.")
  | Extra(Pick) => (
      "Pick a color",
      "Tap, then touch a well, the paint board or your drawing: the pen takes the color there.",
    )
  | Tool(Picker) => (
      "Palettes",
      "Tap to choose where the colors come from: the color ring or the paint board.",
    )
  | Extra(Paper) => ("Paper", "Tap to show the paper options: its color, the pages, their lines and the margin.")
  | Extra(Palettes) => ("Ring or hexagons", "Tap to choose what a press on the color opens: the ring of colors or the hexagons.")
  | Extra(Numbers) => (
      "Palette",
      "Four palettes each hold their own wells and paint board. Tap to open their options, or hold and slide to a number.",
    )
  | Extra(CopyPalette) => ("Copy the palette", "Tap, then tap a number: all the wells go to that palette. A palette in use asks for a second tap.")
  | Extra(ResetPalette) => ("Reset the palette", "Tap to put back the wells of a new tray. Undo takes it back.")
  | Extra(EmptyPalette) => ("Empty the palette", "Tap to clear all the wells of this palette. Undo takes it back.")
  | Extra(CopyBoard) => ("Copy the paint", "Tap to copy the paint of this board, for the board of another palette.")
  | Extra(PasteBoard) => ("Paste the paint", "Tap to replace the paint of this board by the copy. Undo takes it back.")
  | Numbered(_) => ("Palette", "Tap to show the wells and the board of this palette.")
  | Extra(ClearPaper) => ("No color", "Tap to give the paper back its first color. Your drawing stays.")
  | Extra(Blend) => (
      "How the paint mixes",
      "Drag to choose how the pen, or the selected lines, mix with what is under them, or tap. Hold to turn lines into paint.",
    )
  | Tool(Paint) => ("Fill", "Tap, then draw around a shape: the pen fills it with color.")
  | Extra(Theme) => ("Dark page", "Tap to switch between a light page and a dark one.")
  | Tool(Redo) => ("Redo", "Tap to bring back what undo took away.")
  | Tool(PressureTool) => (
      "Pressure",
      "Press harder with the pen to draw a wider line. Tap to turn it on or off.",
    )
  | Extra(Gravity) => (
      "Gravity",
      "Tilt the device and a line drawn with the finger gets wider or thinner. Tap to turn it on or off.",
    )
  | Extra(Shape) => (
      "Shape of the brush",
      "Drag up for an uneven brush, then a flat one, and down for a round one. Drag left or right to turn it.",
    )
  | Extra(Style) => (
      "Paint",
      "Drag from here, or hold, to choose lines, a fill or a brush. Tap to go from lines to a fill, or from a brush to its smudge.",
    )
  | Extra(Zoom) => (
      "Same size on screen",
      "When it is on, a new line looks as thick on the screen at any zoom. Tap to turn it on or off.",
    )
  | Extra(Hand) => ("Left or right hand", "Tap to turn the tray around for the hand that holds the pen.")
  | Extra(Fingers) => (
      "Draw with the finger",
      "Tap so that your finger smudges the paint of the pen, or draws when you have no pen. Tap again so that a finger only moves and selects.",
    )
  | Extra(Sheets) => ("Pages", "Tap to show or hide pages under your drawing.")
  | Extra(Rotate) => (
      "Turn the paper",
      "Tap so that two fingers turn the paper. Tap again to put it straight and keep it so.",
    )
  | Rule(Guide("none")) => ("No guide lines", "Tap to take the lines or the squares off the pages.")
  | Rule(Guide("squares")) => ("Squares", "Tap to show squares on the pages.")
  | Rule(Guide(_)) => ("Lines", "Tap to show lines to write on.")
  | Rule(Every(_)) | Unit => ("Line spacing", "The space between two lines, in millimeters. Tap a number to choose it.")
  | Extra(Help) => (
      "Help",
      "Tap any part of the tray to read what it does. Tap the question mark to go back to drawing.",
    )
  | Rule(Edge("none")) => ("No margin", "Tap to take the margin lines off the pages.")
  | Rule(Edge("wide")) => ("Wide margin", "Tap to draw the margin lines far from the edges of the pages.")
  | Rule(Edge(_)) => ("Margin", "Tap to draw the margin lines near the edges of the pages.")
  | Keep(KeepColor) => (
      "Keep the color",
      "A circle shows that the well keeps a color. Tap to give it the pen's color, and tap again to take it away.",
    )
  | Keep(KeepLine) => (
      "Keep the line",
      "A circle shows that the well keeps a line width. Tap to give it the pen's width, and tap again to take it away.",
    )
  | Keep(KeepOpacity) => (
      "Keep the strength",
      "A circle shows that the well keeps how strong or see-through its color is. Tap to give it the pen's, and tap again to take it away.",
    )
  | Keep(KeepPressure) => (
      "Pressure",
      "A circle shows that the well's line grows wider as you press harder. Tap to turn it on or off.",
    )
  | Keep(KeepBrush) => (
      "Keep the brush",
      "A circle shows that the well keeps the brush and how its paint mixes. Tap to give it the pen's, and tap again to take it away.",
    )
  | Keep(KeepTeacher) => (
      "Teacher color",
      "A circle shows that the well is locked to its teacher color, which stays readable on any page. Tap to lock it or to free it.",
    )
  | Keep(KeepZoom) => (
      "Same size on screen",
      "A circle shows that the well's line looks as thick on the screen at any zoom. Tap to turn it on or off.",
    )
  | Keep(Clears) => ("Empty the well", "Tap to clear everything the well keeps.")
  | Mixer(mode) => {
      let {title, help} = Mix.modes->Array.getUnsafe(mode)
      (title, help)
    }
  | Tuner(Shape) => (
      "Shape of the brush",
      "The underside of the brush, from its center to its edge: where it is low it lays its paint, where it is high it mixes. Pointy at the left, flat at the right.",
    )
  | Tuner(Fill) => (
      "Fill of the brush",
      "How much the brush lays along a stroke, from full to empty after 1500 px. At the far left, the board's brush: it covers until it is half empty, and the shape and the pickup change nothing.",
    )
  | Tuner(Pick) => (
      "Pickup",
      "How much of the paper's color enters the brush at each touch along a stroke: the more as it empties.",
    )
  | Brusher(style) =>
    switch styles[style] {
    | Some("vector") => ("Lines", "Tap to draw lines that you can move and change later.")
    | Some("fill") => ("Fill", "Tap, then draw around a shape: the pen fills it with color.")
    | Some("pencil") => ("Pencil", "Tap to draw with a pencil. The paper shows through its lines.")
    | Some("ink") => ("Ink", "Tap to paint with ink. It takes the color that it crosses.")
    | Some("smudge") => ("Smudge", "Tap to smudge the paint with the brush in use. It lays no paint of its own.")
    | _ => ("Gouache", "Tap to paint with gouache. It mixes with the wet paint under it.")
    }
  | AllPixels => ("Lines to pixels", "Tap to turn the selected lines, or all your lines, into paint.")
  | DryInk => ("Dry the ink", "Tap to dry the ink on the paper. Dry ink moves less under the brush than fresh ink.")
  | Palette(_) | Page | Gap => ("", "")
  }

/** The first tray: the Teacher colors, which the person can change, then
 * three lines and a highlighter from the ninth well, where the second row of
 * the first tray started. */
let first = (): array<option<well>> => {
  let amber = "#f5a524ff"
  let lines = [1.5, 3., 8.]->Array.map(width => Some({width, opacity: 1.}))
  Array.fromInitializer(~length=wells, index =>
    if index < 5 {
      Some({color: teacher(index)})
    } else if index >= tubes && index < tubes + 3 {
      lines->Array.getUnsafe(index - tubes)
    } else if index == tubes + 3 {
      Some({color: amber, width: 16., opacity: 0.35})
    } else {
      None
    }
  )
}

/** An empty palette. */
let bare = (): array<option<well>> => Array.make(~length=wells, None)

let isEmpty = (well: well) =>
  well.color == None && well.opacity == None && well.width == None && well.mix == None

/** After a tap on a well, the pen's pressure: the one of the well's line, and
 * the pen's own for a well with no line. */
let pressureAfter = (well: well, ~pressure) =>
  well.width == None ? pressure : well.pressure == Some(true)

/** The same for the switch zoom, and whether a well turned it on: a line with no
 * zoom takes back only the zoom of a well, never the one that the person chose. */
let zoomAfter = (well: well, ~zoom, ~byWell) =>
  switch well {
  | {width: _, screenWidth: true} => (true, byWell || !zoom)
  | {width: _} if byWell => (false, false)
  | _ => (zoom, byWell)
  }

/** A well with its lock: the first five wells keep the Teacher color of their
 * place, and the next two their line. A well of the second row has no lock. */
let locked = (well: well, index) =>
  if well.teacher != Some(true) {
    well
  } else if index < 5 {
    {...well, color: teacher(index)}
  } else {
    switch fixedLines->Array.find(((at, _)) => at == index) {
    | Some((_, width)) => {...well, width}
    | None => {...well, teacher: ?None}
    }
  }

/** A well as the tray keeps it. It keeps no drop: wet paper is the whole
 * page's. With no width, its pressure and its zoom go. With nothing left in it, it is
 * empty. */
let kept = (well: well) => {
  let well = {...well, drop: ?None, brush: ?(well.mix == None ? None : well.brush)}
  if isEmpty(well) {
    None
  } else if well.width == None {
    Some({...well, pressure: ?None, screenWidth: ?None})
  } else {
    Some(well)
  }
}

/** The opacity to draw a well with. The rules read `well.opacity`, since a
 * well with no opacity changes none. */
let opacityOf = (well: well) => well.opacity->Option.getOr(1.)

// What a well shows.

/** A color alone fills its well. A color with a line is a dot of its color
 * on white, and a line alone a dot of the text color on white: the dot keeps
 * the color in sight, so it never looks like a color alone. An opacity alone
 * is its sign, and a brush alone the sign of its mixing mode. An empty well
 * is dashed. */
type look = Filled(string) | Dotted(string) | Lined | Shaded(float) | Signed(string) | Dashed

let lookOf = (well: option<well>) =>
  switch well {
  | Some({color, width: _}) => Dotted(color)
  | Some({width: _}) => Lined
  | Some({color}) => Filled(color)
  | Some({opacity}) => Shaded(opacity)
  | Some({mix}) => Signed(mix)
  | _ => Dashed
  }

/** The mixing mode that a well shows in its corner, next to what else it
 * keeps. */
let badgeOf = (well: option<well>) =>
  switch (lookOf(well), well) {
  | (Signed(_), _) => None
  | (_, Some({mix})) => Some(mix)
  | _ => None
  }

/** The dot of a line, as a share of its well: it follows the logarithm of
 * the width, from `leastDot` for the thinnest line of the wells that show to
 * `mostDot` for the widest, so the dots read against each other. When they
 * show one width, its dot is halfway. */
let leastDot = 0.18
let mostDot = 0.6

let dotShare = (width: float, ~thinnest: float, ~widest: float) => {
  let log = value => Math.log2(Math.max(value, 0.001))
  let span = log(widest) -. log(thinnest)
  let k = span < 1e-9 ? 0.5 : Rings.clamp((log(width) -. log(thinnest)) /. span, 0., 1.)
  leastDot +. (mostDot -. leastDot) *. k
}

/** The thinnest and the widest lines of these wells, if one holds a line. */
let widthsOf = (wells: array<option<well>>) =>
  wells->Array.reduce(None, (found, well) =>
    switch (found, well->Option.flatMap(well => well.width)) {
    | (None, Some(width)) => Some((width, width))
    | (Some((low, high)), Some(width)) => Some((Math.min(low, width), Math.max(high, width)))
    | (found, None) => found
    }
  )

let trimmed = (value: float, digits) =>
  value->Float.toPrecision(~digits)->Float.fromString->Option.getOr(value)->Float.toString

/** A width in few characters: .0625, 1.25, 32, 800, 1.6k. */
let short = (width: float) =>
  if width >= 1000. {
    trimmed(width /. 1000., 2) ++ "k"
  } else {
    let number = trimmed(width, 3)
    number->String.startsWith("0.") ? number->String.slice(~start=1) : number
  }

// The width and the opacity.

let widthAt = (step: int) =>
  Rings.thinnest *.
  Math.pow(2., ~exp=Math.floor(Int.toFloat(step) /. 4.)) *.
  (1. +. Int.toFloat(mod(mod(step, 4) + 4, 4)) /. 4.)

/** The step nearest to a width: four steps in each octave from 0.0625, with
 * no widest one. A width of 0 is the step under the thinnest. */
let stepOf = (width: float) =>
  if width <= 0. {
    -1
  } else {
    let near =
      Math.round(4. *. Math.log2(Math.max(width, Rings.thinnest) /. Rings.thinnest))->Float.toInt
    [-2, -1, 0, 1, 2]
    ->Array.map(offset => near + offset)
    ->Array.reduce(near, (best, step) =>
      Math.abs(widthAt(step) -. width) < Math.abs(widthAt(best) -. width) ? step : best
    )
  }

/** The width some steps away from the step nearest to a width. */
let stepWidth = (width: float, steps: int) => widthAt(Math.Int.max(0, stepOf(width) + steps))

/** The width some steps away, or 0 under the thinnest step. */
let widthAfter = (width, steps) => {
  let step = stepOf(width) + steps
  step < 0 ? 0. : widthAt(step)
}

/** The opacity some steps away, in whole percents, from 0 to 1. */
let opacityAfter = (opacity, steps) =>
  Math.round(Rings.clamp(opacity +. Int.toFloat(steps) *. opacityBy, 0., 1.) *. 100.) /. 100.

let steps = (distance, size) => Math.trunc(distance /. size)->Float.toInt

/** The line of a width or of an opacity: `sets` is `Width` or `Opacity`. The
 * value is `base` while the pen is at `from`, and each step from there
 * changes it. The other of the two only shows. `right` is 1 when a move right
 * raises the value, and -1 for a left hand. The value goes down to 0, which
 * clears the line or the opacity of a well. `floor` is the
 * lowest value the lift gives: 0 for a well, and the thinnest width or 10%
 * for the pen, the selected lines and the eraser, which need a line. `top`
 * is the widest width: on wet paper, the widest brush. */
type line = {
  sets: choice,
  pen: spot,
  from: spot,
  right: float,
  base: float,
  floor: float,
  top: float,
  width: float,
  opacity: float,
}

/** The value of a line, its width or its opacity. */
let valueOf = (line: line) => line.sets == Opacity ? line.opacity : line.width

/** The line shows a value under its floor: a 0 where 0 is not allowed. The
 * view shows it in red. */
let refuses = (line: line) => valueOf(line) < line.floor

/** The line as the lift gives it: a value under the floor gives the floor. */
let given = (line: line) =>
  switch line.sets {
  | Opacity => {...line, opacity: Math.max(line.opacity, line.floor)}
  | _ => {...line, width: Math.max(line.width, line.floor)}
  }

let rightOf = (~hand) => hand == "left" ? -1. : 1.

/** The move from the start that sets the value. When the pen goes up and
 * right, or down and left, the two moves add up. When it goes up and left,
 * or down and right, only the height counts. */
let travel = (line: line, p: spot) => {
  let up = line.from.y -. p.y
  let right = (p.x -. line.from.x) *. line.right
  up *. right >= 0. ? up +. right : up
}

let valueAfter = (line: line, base, steps) =>
  line.sets == Opacity ? opacityAfter(base, steps) : widthAfter(base, steps)

// A slide puts the pen this share of a step past the end, so that rounding
// cannot take the end back.
let past = 1. +. 1e-9

/** Up and right raise the value, and down and left lower it. At an end, the
 * start slides with the pen, half up and half to the side: a move back up,
 * down or to the side changes the value at once. */
let dials = (line: line, p: spot) => {
  let size = line.sets == Opacity ? opacityStep : widthStep
  let count = steps(travel(line, p), size)
  let top = line.sets == Opacity ? 1. : line.top
  let value = Math.min(valueAfter(line, line.base, count), top)
  let half = size *. past /. 2.
  let line = if count < 0 && value <= 0. {
    {...line, base: valueAfter(line, 0., 1), from: {x: p.x +. half *. line.right, y: p.y -. half}}
  } else if count > 0 && value >= top {
    {...line, base: valueAfter(line, top, -1), from: {x: p.x -. half *. line.right, y: p.y +. half}}
  } else {
    line
  }
  line.sets == Opacity ? {...line, pen: p, opacity: value} : {...line, pen: p, width: value}
}

// The line button.

/** A move of the line button doubles the width for this many pixels up: the
 * speed of the steps (Anna, 2026-12-26; 80 px was slow on the iPad). */
let fingerOctave = 4. *. widthStep

/** A move of the line button changes the opacity 10% for this many pixels
 * to the right. */
let fingerStep = 20.

let leastFingerOpacity = 0.01

/** The safe zone of the line button, on each side: a move of the dial less
 * than this share of the tray's width to the side keeps the opacity, so a
 * drag up or down for the width does not make the ink see-through. The zone
 * is a third of the tray, a sixth on each side (Anna, 2026-12-22; 30 px was
 * too narrow). Past it, the opacity moves from its edge. */
let safeShare = 1. /. 6.

/** The safe zone of a drag that starts at this opacity: half as wide under 100%, since
 * the ink is see-through already (Anna, 2026-12-29). It keeps its size to the lift, so
 * the opacity never jumps. */
let safeAt = (safe, ~opacity) => opacity < 1. ? safe /. 2. : safe

/** The move to the side that counts for the opacity: none in the safe zone,
 * and from its edge past it. */
let sideways = (dx, ~safe) => dx > safe ? dx -. safe : dx < -.safe ? dx +. safe : 0.

/** The width after a move of the line button by `dy`: up widens and down
 * thins, with no steps and no upper limit, down to the thinnest. */
let fingerDial = (width, dy) =>
  Math.max(width *. Math.pow(2., ~exp=-.dy /. fingerOctave), Rings.thinnest)

/** A width of the dial in six digits, so a move of 80 px gives the double
 * and not a crumb less. */
let sixDigits = (width: float) =>
  width->Float.toPrecision(~digits=6)->Float.fromString->Option.getOr(width)

/** An opacity as its number shows: under 10%, with the half percents. */
let percentOf = opacity =>
  opacity < 0.1 ? Math.round(opacity *. 1000.) /. 10. : Math.round(opacity *. 100.)

/** The opacity after a move of the line button by `dx`: right raises it and left lowers it, in
 * whole percents from 10% to 100%. Under 10% the same move counts less and less, in half
 * percents down to 1%, for a soft glaze (Anna, 2027-01-02: "2.5% or even 1%"). */
let fingerOpacity = (opacity, dx) => {
  let knee = opacityBy
  let placeOf = opacity => opacity >= knee ? opacity -. knee : knee *. Math.log(opacity /. knee)
  let place = placeOf(Math.max(opacity, leastFingerOpacity)) +. dx /. fingerStep *. opacityBy
  let raw = place >= 0. ? place +. knee : knee *. Math.exp(place /. knee)
  let grain = raw < knee ? 200. : 100.
  Rings.clamp(Math.round(raw *. grain) /. grain, leastFingerOpacity, 1.)
}

/** The dial of the line button and of the width of a ring: each axis from
 * the start, the width and the opacity at once. On wet paper the width
 * stops at `line.top`. Under the thinnest, the width is 0: the lift then
 * clears the line of a well, and gives the floor to the pen. At an end of the
 * width, the start slides with the pointer, so a move back changes it at once.
 * The start of the opacity never slides: the center keeps the opacity of the
 * press, right of it raises that and left of it lowers it (Anna, 2026-12-26).
 * With `stepped`, in page units, the width keeps the four steps in each
 * octave of 28 px, so lines fall back on a few widths. */
let rec fingerDials = (line: line, ~opacity, ~stepped=false, ~safe=0., p: spot) =>
  if stepped {
    // In page units, the width keeps the steps of the dial of the ring, up
    // only, and the opacity moves as without them.
    let stepped = dials({...line, sets: Width}, {x: line.from.x, y: p.y})
    let free = fingerDials(line, ~opacity, ~safe, p)
    // At an end, the dial of the ring slides its start half up and half to the
    // side. Here only the height counts, so the height takes both halves.
    let slid = stepped.from.x != line.from.x
    let y = slid ? 2. *. stepped.from.y -. p.y : stepped.from.y
    {...free, width: stepped.width, base: stepped.base, from: {x: free.from.x, y}}
  } else {
    let raw = line.base *. Math.pow(2., ~exp=-.(p.y -. line.from.y) /. fingerOctave)
    // The start where the pointer gives this width.
    let startFor = width => p.y +. fingerOctave *. Math.log2(width /. line.base)
    let (width, y) = if raw > line.top {
      (line.top, startFor(line.top))
    } else if raw < Rings.thinnest {
      (0., startFor(Rings.thinnest) +. 1e-6)
    } else {
      (sixDigits(raw), line.from.y)
    }
    {
      ...line,
      pen: p,
      from: {x: line.from.x, y},
      width,
      opacity: fingerOpacity(opacity, sideways(p.x -. line.from.x, ~safe=safeAt(safe, ~opacity))),
    }
  }

// The ring of a well.

type phase =
  /** The ring of hues. `value` is the color the pen reached, or none before
   * the pen moves. `away` says the pen went farther than the slop from the
   * press. */
  | Coloring({ring: Rings.ring, value: option<Color.t>, away: bool})
  /** The square of lightness and strength, and the color under the pen. */
  | Squaring({square: Rings.square, value: Color.t})
  /** The fixed colors of the palette: the groups of hexagons that the pen
   * opened, the last one around the hexagon it reached. `value` is the color
   * the pen reached, or none while it is in the first hexagon. */
  | Hexagons({groups: array<Rings.group>, value: option<Color.t>})
  /** The hexagons of the center, the options around the options, or the
   * options of the drop around the drop. `on` is the choice under the pen. */
  | Choosing({form: Around.t<choice>, on: option<choice>})
  /** The width or the opacity: the line shows above the pen. The value holds
   * until the lift. */
  | Lining(line)

type menu = {
  well: int,
  /** Where the selector started, in the places of the ring. */
  origin: spot,
  /** A lift near the touch is a tap of the well, until the pen enters the
   * center. */
  taps: bool,
  /** The color before the hold: the ring opens on it, and the center gives it
   * back. */
  before: Color.t,
  /** 1 when the circle lies down from the pen, -1 when it lies up. */
  way: float,
  /** Where the selector is: the pen, or the drop above a finger. */
  at: spot,
  phase: phase,
  /** The ring of the color button: its center holds only the eyedropper. */
  bare?: bool,
  /** The ring that a press on the color button opened at once: a lift with
   * no move is a tap, and opens the paint options or closes them. */
  pressed?: bool,
  /** With `finger`, the ring is this much larger: its places are the
   * window's divided by it, so `Rings` keeps its sizes. */
  scale?: float,
  /** With `finger`, the finger in the window: the thin dot above it is the
   * selector. A pencil has none: its tip is the selector. */
  finger?: spot,
  /** The drop that shows the chosen color, in the window: at the top left
   * of the ring. */
  chosen?: spot,
  /** The side of the square, in the places of the ring: the pencil's
   * without it. */
  side?: float,
  /** With `finger` and an open square, the way from the finger to the dot, in
   * window pixels. It changes when the square moves in from the window's edge:
   * the dot goes with the square, and the color stays (Anna, 2026-12-27). */
  offset?: spot,
}

/** The ring for a finger is 1.4 times larger, since a finger hides what it
 * touches and is wider than a tip. The hexagons of a phone are 1.8 times
 * larger. */
let fingerScale = 1.4
let mobileScale = 1.8

/** On a phone, the ring is 1.5 times larger and its square is 148 px: the two
 * beside each other fit in a width of 390 px, so the finger reaches every
 * color with no faster dot (Anna, 2026-12-27). */
let phoneRing = 1.5
let phoneSide = 148. /. phoneRing

/** What stays free between a finger and the edges of the window. */
let fingerMargin = 10.

let scaleOf = (menu: menu) => menu.scale->Option.getOr(1.)

/** The drop above a finger, as the croquis draws it: 46 units of the ring
 * above the finger, and under it within 18 units of the top, at the scale of
 * the ring. */
let liftOf = (scale: float) => 46. *. scale
let dropLift = liftOf(fingerScale)

/** The middle of the drop above a finger at `at`, in the window, or under
 * it with no room above. */
let dropAbove = (at: spot, ~scale=fingerScale): spot => {
  let lift = liftOf(scale)
  {x: at.x, y: at.y -. lift < 18. *. scale ? at.y +. lift : at.y -. lift}
}

/** The selector of a ring at a pointer in the window, in the places of the
 * ring: the tip of a pencil, or the place above a finger, so the finger
 * hides nothing. */
let selectorOf = (at: spot, scale, ~touch) =>
  Rings.scale(touch ? dropAbove(at, ~scale) : at, 1. /. scale)

/** The space between the ring and the edges of the window. */
let ringMargin = 4.

/** The radius of the drop of the chosen color, in window pixels, for a ring
 * 1.4 times larger, and its gap to the outer edge of the ring. It grows with
 * the ring. */
let chosenRadius = 28.
let chosenGap = 2.
let chosenOf = (scale: float) => chosenRadius *. scale /. fingerScale

/** The drop of the chosen color for a ring at `center` with the outer
 * radius `outer`, in the window: at its top left, touching it, or at its top
 * right, then under it, when the window has no room. */
let chosenAt = (center: spot, outer, ~window: size, ~scale=fingerScale): spot => {
  let radius = chosenOf(scale)
  let reach = outer +. chosenGap +. radius
  let k = reach /. Math.sqrt(2.)
  let room = radius +. ringMargin
  let fits = (p: spot) =>
    p.x >= room && p.y >= room && p.x <= window.width -. room && p.y <= window.height -. room
  let ways = [(-1., -1.), (1., -1.), (-1., 1.), (1., 1.)]->Array.map(((x, y)) => Rings.add(center, {x: x *. k, y: y *. k}))
  switch ways->Array.find(fits) {
  | Some(p) => p
  | None => {
      let p = ways->Array.getUnsafe(0)
      {x: Rings.clamp(p.x, room, window.width -. room), y: Rings.clamp(p.y, room, window.height -. room)}
    }
  }
}

/** The menu with the drop of the chosen color at the top left of its ring,
 * for the pencil and the finger. A finger at a pointer in the window has its
 * selector above it. */
let marked = (menu: menu, at: spot, ~touch, ~center: spot, ~window: size) => {
  let scale = scaleOf(menu)
  let chosen = chosenAt(Rings.scale(center, scale), Rings.outer *. scale, ~window, ~scale)
  let menu = {...menu, chosen}
  touch ? {...menu, finger: at} : menu
}

/** What the machine reads of the pad. `color` is the color of a well as it
 * shows, or the pen's when the well has none. `fixed` wells take no hold:
 * the Teacher colors. */
type context = {
  hand: string,
  gaps: bool,
  window: size,
  /** The wells, the swatches, then the pen as a well. */
  wells: array<option<well>>,
  /** The look the tray shows: the pen's, or the look of the selected strokes
   * when they share one. */
  pen: pen,
  /** Strokes are selected: a change of width or opacity starts from `pen`,
   * not from the well's. */
  selected: bool,
  /** The width of the eraser, and its opacity. */
  eraser: float,
  eraserOpacity: float,
  /** The eraser is the tool: a touch on the color or the line button turns
   * it off first. */
  erasing: bool,
  /** The form of the brush, from 0 to 1, and its angle, in degrees. */
  shape: (float, float),
  color: int => Color.t,
  /** The finger mode: a finger draws, and acts on the tray as the pen.
   * Off, a finger on the tray only moves it. The host's option `finger`
   * turns it on. A finger paints the board, and rests on it to load the
   * brush. */
  finger: bool,
  /** The rows of the board that show under the tray, 0 when it is closed,
   * and the px of a row. */
  boardRows: int,
  boardCell: float,
  /** The tray is docked at the bottom of the window: it never moves, and the
   * handle lies on the top of the board. */
  docked: bool,
  /** The kind of palette is the hexagons: a press on the color button opens
   * the hexagons of the fixed colors in place of the ring. */
  hexagons: bool,
  /** The setting "screenWidth": the width is on the screen, and its dial has
   * no steps. In page units, the dial keeps the steps, so lines fall back on
   * a few widths. */
  relative: bool,
  /** The board's box in the window, when it shows: under the rows of the
   * tray, or under the drawing in the phone view. */
  boardBox: option<box>,
  /** A touch that starts at this point of the window may paint the board:
   * the paint options show, or the place is empty. */
  paintsAt: spot => bool,
  /** The paint of the board at this point of the window. */
  paintAt: spot => option<Color.t>,
  /** No row of wells shows: docked, a drag up or down from the eraser sizes
   * the board, as the handle (Anna, 2026-12-26). */
  bare: bool,
  /** Where a hold on undo shows redo. */
  redoAt: spot,
  /** The help mode: a tap on any part of the tray shows its help, and does
   * nothing else. */
  help: bool,
  /** In the help mode, the part whose help shows: a tap on it again leaves
   * the help mode. */
  helped: option<cell>,
  /** The brush options show. */
  brushRow: bool,
  /** The rectangle of the mixing modes, where it opens. */
  mixGrid: grid,
  /** The rectangle of the styles, where it opens. */
  styleGrid: grid,
  /** The slider of the curves of the brush: its left and right x. */
  tuneTrack: (float, float),
  /** The safe zone of the line button on each side, in pixels: a sixth of
   * the tray's width, before `safeAt`. */
  safe: float,
}

let wellAt = (context: context, index) => context.wells[index]->Option.flatMap(well => well)

/** A direction of the six hexagons from the top, for the hand that writes:
 * a left hand mirrors it. */
let mirrored = (direction, ~hand) => hand == "left" ? mod(6 - direction, 6) : direction

/** The direction of a choice around the pen for a right hand. The width sits
 * at the top, since up widens. The options sit at the top left, where a
 * right hand reaches best. The pressure and the drop open past the options,
 * and the options of the drop past the drop, away from the side the pen came
 * from. */
let directionOf = (choice: choice) =>
  switch choice {
  | Width | Drop | Opt(Half) => 0
  | Opacity | Opt(Full) => 1
  | Eyedropper => 2
  | Shades => 3
  | Fixed => 4
  | Options | Pressure | Opt(Empty) => 5
  }

let formOf = (center: spot, choices, ~hand): Around.t<choice> => {
  center,
  items: choices->Array.map(choice => (choice, mirrored(directionOf(choice), ~hand))),
}

/** The hexagons of the center around the pen. */
let centerAround = (center: spot, ~swatch, ~hand, ~bare=false) =>
  formOf(center, choices(~swatch, ~bare), ~hand)

/** The hexagons of the palettes around the pen. */
let palettesAround = (center: spot, ~hand): Around.t<palette> => {
  center,
  items: palettes->Array.map(palette => (palette, mirrored(palette.direction, ~hand))),
}

/** The fixed colors around a group: the color of each direction fills its
 * hexagon. */
let colorsAround = (group: Rings.group): Around.t<Color.t> => {
  center: group.at,
  items: Array.fromInitializer(~length=6, direction => (
    Rings.compassColor(group, direction),
    direction,
  )),
}

/** The ring of hues for a selector at `at`: always right above it, with the base
 * hue at the selector, halfway out. So a press is always the same, and a small
 * move of the thumb or the pencil tunes the color, wherever the tray is (Anna,
 * 2026-12-27). Near an edge of the window, the ring moves only as far as it must.
 * It shows whole, and with `lift`, the way from the finger to the dot, the finger
 * reaches the whole square from the center, for each hue: a light yellow becomes a
 * black purple in one move. The base hue stays the nearest to the selector.
 *
 * Accepted: a hue has no fixed place, and the center both shows the color and
 * opens the square. Refused, after trials: a ring with red at 3 o'clock, a flat
 * band, and a ring at one place of the window. See `making-of/color-picker.md`. */
let ringAt = (at: spot, base, ~window: size, ~scale=1., ~side=Rings.side, ~lift=?): Rings.ring => {
  let shows = Rings.outer +. ringMargin /. scale
  let whole = (shows, window.width -. shows, shows, window.height -. shows)
  let (x0, x1, y0, y1) = switch lift {
  | None => whole
  | Some(lift) => {
      let margin = fingerMargin /. scale
      // The places of the dot while the finger stays in the window. Higher, the dot
      // goes under the finger.
      let low: spot = {x: margin, y: 18.}
      let high: spot = {x: window.width -. margin, y: window.height -. margin -. lift}
      let root = Rings.rooted(base)
      let count = 72
      Array.fromInitializer(~length=count, index => Int.toFloat(index) /. Int.toFloat(count))
      ->Array.reduce(whole, ((x0, x1, y0, y1), turn) => {
        let color = Rings.around(root, turn)
        let share = Rings.share(color)
        (
          Math.max(x0, low.x +. Rings.inner +. share *. side),
          Math.min(x1, high.x -. Rings.inner -. (1. -. share) *. side),
          Math.max(y0, low.y +. Rings.inner +. (1. -. color.l) *. side),
          Math.min(y1, high.y -. Rings.inner -. color.l *. side),
        )
      })
    }
  }
  let inside = (value, low, high) => low > high ? (low +. high) /. 2. : Rings.clamp(value, low, high)
  let center: spot = {x: inside(at.x, x0, x1), y: inside(at.y -. Rings.start, y0, y1)}
  let way = Rings.sub(at, center)
  {center, base, way: Rings.magnitude(way) < 1. ? {x: 0., y: 1.} : Rings.unit(way)}
}

/** 1 when the center of a ring lies down from the selector, -1 when it lies
 * up. */
let wayOf = (at: spot, ring: Rings.ring) => ring.center.y >= at.y ? 1. : -1.

/** The color where the ring of a well with no color of its own opens: a
 * middle green, so its band shows hues and not the white of a pale pen. */
let green: Color.t = {l: 0.65, c: 0.16, h: 145.}

/** The context in the places of a ring of this scale. */
let spaced = (context: context, scale) => {
  let {width, height} = context.window
  {...context, window: {width: width /. scale, height: height /. scale}}
}

/** The scale of the hexagons, and the context in their places. */
let hexagonSpace = (context: context, ~touch) => {
  let scale = switch (context.finger, touch) {
  | (false, false) => 1.
  | (false, true) => mobileScale
  | (true, _) => context.docked ? mobileScale : fingerScale
  }
  (scale, spaced(context, scale))
}

/** The scale of a ring, the side of its square, and the context in its places.
 * In pen mode, a finger on the color button gets the ring of a phone. In a
 * window too small for the ring and the square beside each other, a finger's
 * ring shrinks. */
let ringSpace = (context: context, ~touch) => {
  let (scale, side) = switch (context.finger, touch) {
  | (false, false) => (1., Rings.side)
  | (true, _) if !context.docked => (fingerScale, Rings.side)
  | _ => (phoneRing, phoneSide)
  }
  let {width, height} = context.window
  let whole = 2. *. Rings.outer +. side
  let scale = touch
    ? Math.max(
        0.5,
        Math.min(
          scale,
          Math.min(
            (width -. 2. *. fingerMargin) /. whole,
            (height -. fingerMargin) /. (whole +. liftOf(1.) +. 18.),
          ),
        ),
      )
    : scale
  (scale, side, spaced(context, scale))
}

/** The ring of a well, with the selector on its start: the pen, or the
 * drop above a finger. */
let ringed = (well: int, pointer: spot, context: context, ~taps, ~touch): menu => {
  let window = context.window
  let (scale, side, context) = ringSpace(context, ~touch)
  let before =
    wellAt(context, well)
    ->Option.flatMap(well => well.color)
    ->Option.mapOr(green, _ => context.color(well))
  let at = selectorOf(pointer, scale, ~touch)
  let ring = ringAt(at, before, ~window=context.window, ~scale, ~side, ~lift=?(touch ? Some(liftOf(1.)) : None))
  {
    well,
    origin: at,
    taps,
    before,
    way: wayOf(at, ring),
    at,
    phase: Coloring({ring, value: None, away: false}),
    side,
    scale: ?(scale == 1. ? None : Some(scale)),
  }->marked(pointer, ~touch, ~center=ring.center, ~window)
}

/** The ring of the pen that a press on the color button opens at once, with
 * the selector on the pen's color, halfway out, as the ring of a well. The selector is the pen's tip, or the dot above a finger. A
 * lift with no move is a tap. */
/** The hexagons of the fixed colors that a press on the color button opens
 * under the hexagons kind of palette, around the press, with the selector on
 * the color before it. A lift with no move is a tap. */
let pressedHexagons = (pointer: spot, context: context, ~touch): menu => {
  let window = context.window
  let (scale, context) = hexagonSpace(context, ~touch)
  let at = selectorOf(pointer, scale, ~touch)
  let before = context.color(penWell)
  {
    well: penWell,
    origin: at,
    taps: true,
    before,
    way: 1.,
    at,
    phase: Hexagons({groups: [{at, level: 0, color: before}], value: None}),
    pressed: true,
    scale: ?(scale == 1. ? None : Some(scale)),
  }->marked(pointer, ~touch, ~center=at, ~window)
}

let pressedRing = (pointer: spot, context: context, ~touch): menu => {
  let window = context.window
  let (scale, side, context) = ringSpace(context, ~touch)
  let before = context.color(penWell)
  let at = selectorOf(pointer, scale, ~touch)
  let ring = ringAt(at, before, ~window=context.window, ~scale, ~side, ~lift=?(touch ? Some(liftOf(1.)) : None))
  {
    well: penWell,
    origin: at,
    taps: true,
    before,
    way: wayOf(at, ring),
    at,
    phase: Coloring({ring, value: None, away: false}),
    side,
    pressed: true,
    scale: ?(scale == 1. ? None : Some(scale)),
  }->marked(pointer, ~touch, ~center=ring.center, ~window)
}

/** The hexagons that show around the pen, if a choice is open. */
let choicesOf = (menu: menu) =>
  switch menu.phase {
  | Choosing({form}) => Some(form)
  | _ => None
  }

/** The width and the opacity start each from the well's, or else from the
 * pen's. With a selection, they start from the look the tray shows. Only a
 * well takes a 0: the pen and the selected lines keep a width and an
 * opacity. The width keeps no limit, on wet paper too. */
let lining = (menu: menu, sets, p: spot, context: context) => {
  let held = context.selected ? None : wellAt(context, menu.well)
  let width = held->Option.flatMap(well => well.width)->Option.getOr(context.pen.width)
  let opacity = held->Option.flatMap(well => well.opacity)->Option.getOr(context.pen.opacity)
  let clears = !context.selected && menu.well != penWell
  let top = infinity
  Lining({
    sets,
    pen: p,
    from: p,
    right: rightOf(~hand=context.hand),
    base: sets == Opacity ? opacity : width,
    floor: clears ? 0. : sets == Opacity ? Rings.leastOpacity : Rings.thinnest,
    top,
    width,
    opacity,
  })
}


/** The widest dot of the line button, in pixels: the button holds it. */
let widestShown = 200.

/** The width of the line as it shows, in pixels, at the zoom of the page,
 * with no limit: a wide line is a circle as wide as the window or more.
 * With the setting "screenWidth", the view gives a zoom of 1: the width is
 * on the screen, as a new stroke is drawn at any zoom. */
let shownWidth = (line: line, ~zoom: float) => line.width *. zoom

/** The gap between the pen and the box of its line. */
let lift = 24.

/** The box of a line sits above the pen, so the pen does not hide it. With
 * no room above, it sits on the side away from the hand. */
let lineBox = (line: line, ~window: size, ~hand, ~zoom) => {
  let shown = shownWidth(line, ~zoom)
  let w = Math.max(132., shown +. 60.)
  let h = Math.max(62., shown +. 44.)
  let pen = line.pen
  let above = pen.y -. lift -. h
  above >= 0.
    ? {x: Rings.clamp(pen.x -. w /. 2., 0., window.width -. w), y: above, w, h}
    : {
        x: hand == "left" ? pen.x +. lift : pen.x -. lift -. w,
        y: Rings.clamp(pen.y -. h /. 2., 0., window.height -. h),
        w,
        h,
      }
}

/** The gap between the pointer and the preview of the line button. */
let previewGap = 36.

/** The preview of the dial: a dot as wide as a line drawn now, at the top
 * left of the pointer, or at its top right for a left hand, inside the
 * window. */
let previewBox = (line: line, ~shown, ~hand="right", ~window: size={width: infinity, height: infinity}) => {
  x: hand == "left"
    ? Math.min(line.pen.x +. previewGap, window.width -. 4. -. shown)
    : Math.max(4., line.pen.x -. previewGap -. shown),
  y: Math.max(4., line.pen.y -. previewGap -. shown),
  w: shown,
  h: shown,
}

/** The values of the dial, in small numbers: the width, and the opacity when
 * the line has one under 100%. With `relative`, the width is on the screen and has no
 * steps, so its number says nothing about the line on the paper: it does not
 * show (Anna, 2026-12-26). */
let valuesOf = (line: line, ~relative, ~opacity=true) => {
  let {width, opacity: share} = given(line)
  let percent = percentOf(share)
  let shade = opacity && percent < 100. ? Some(`${percent->Float.toString}%`) : None
  switch (relative, shade) {
  | (true, shade) => shade
  | (false, Some(shade)) => Some(`${short(width)} · ${shade}`)
  | (false, None) => Some(short(width))
  }
}

/** The middle of these numbers: over the preview, or under it with no room, in
 * the window. */
let valuesAt = (box: box, ~window: size): spot => {
  let above = box.y -. 12.
  {
    x: Rings.clamp(box.x +. box.w /. 2., 36., Math.max(36., window.width -. 36.)),
    y: above >= 10. ? above : Math.min(box.y +. box.h +. 14., window.height -. 10.),
  }
}

/** The square of lightness and strength that opens at the selector `p`. Under a
 * finger, it lies whole in the window, above the finger's lowest place. When it
 * moves in, the dot moves with it, so the color never changes: see `moves`. */
let squareFor = (menu: menu, color: Color.t, p: spot, context: context) => {
  let square = Rings.squareAt(color, p, ~side=?menu.side)
  if menu.finger == None {
    square
  } else {
    let scale = scaleOf(menu)
    let margin = fingerMargin /. scale
    let {width, height} = context.window
    square->Rings.squareWithin(
      ~low={x: margin, y: 18.},
      ~high={
        x: width /. scale -. margin,
        y: height /. scale -. margin -. liftOf(1.),
      },
    )
  }
}

/** The selector of a menu for a finger or a pencil at `at` in the window. Once
 * the square is open, the dot keeps its place from the finger. */
let selectorIn = (menu: menu, at: spot) =>
  switch menu.offset {
  | Some(offset) => Rings.scale(Rings.add(at, offset), 1. /. scaleOf(menu))
  | None => selectorOf(at, scaleOf(menu), ~touch=menu.finger != None)
  }

/** The drop of the chosen color over the left end of a square, or under it with
 * no room, in the window. */
let chosenOver = (square: Rings.square, ~scale, ~window: size): spot => {
  let radius = chosenOf(scale)
  let room = radius +. ringMargin
  let above = square.corner.y *. scale -. chosenGap -. radius
  {
    x: Rings.clamp(square.corner.x *. scale +. radius, room, window.width -. room),
    y: above >= room ? above : (square.corner.y +. square.side) *. scale +. chosenGap +. radius,
  }
}

let moves = (menu: menu, p: spot, context: context): menu => {
  let hand = context.hand
  let phase = switch menu.phase {
  | Coloring({ring, value, away}) => {
      switch Rings.zoneOf(ring, p) {
      | Band =>
        Coloring({
          ring,
          value: Some(Rings.hueAt(ring, p, ~gaps=context.gaps)),
          away: away || Rings.dist(p, menu.origin) > slop,
        })
      // The center and the outer edge open the square.
      | zone =>
        // A ring may open with the selector out of the band: the square waits
        // until the selector was on it.
        if value == None &&
        Rings.zoneOf(ring, menu.origin) != Band &&
        Rings.zoneOf(ring, menu.at) != Band {
          menu.phase
        } else {
          let from = zone == Inside ? Rings.entry(ring, menu.at, p) : p
          let value = Rings.hueAt(ring, from, ~gaps=context.gaps)
          Squaring({square: squareFor(menu, value, p, context), value})
        }
      }
    }
  | Squaring({square}) => Squaring({square, value: Rings.squareColor(square, p)})
  | Hexagons({groups}) => {
      let (groups, color) = Rings.compass(groups, p)
      let first = groups->Array.getUnsafe(0)
      let kept =
        groups->Array.length == 1 &&
          switch Around.at(colorsAround(first), p) {
          | Some((Center, _)) => true
          | _ => false
          }
      Hexagons({groups, value: kept ? None : Some(color)})
    }
  | Choosing({form}) =>
    switch Around.at(form, p) {
    | Some((Item((Width | Opacity) as sets), _)) => lining(menu, sets, p, context)
    | Some((Item(Fixed), at)) =>
      Hexagons({groups: [{at, level: 0, color: menu.before}], value: None})
    | Some((Item(Shades), _)) =>
      Squaring({square: squareFor(menu, menu.before, p, context), value: menu.before})
    | Some((Item(Options), at)) =>
      Choosing({form: formOf(at, optionChoices, ~hand), on: None})
    | Some((Item(Drop), at)) => Choosing({form: formOf(at, dropChoices, ~hand), on: None})
    | Some((Item(on), _)) => Choosing({form, on: Some(on)})
    | _ => Choosing({form, on: None})
    }
  | Lining(line) => Lining(dials(line, p))
  }
  let entered = switch (menu.phase, phase) {
  | (Coloring(_), Choosing(_)) => true
  | _ => false
  }
  // A press on the color button that moves is no tap.
  let moved = menu.pressed == Some(true) && Rings.dist(p, menu.origin) > slop
  // A square may open where the drop was: the drop goes over it.
  let chosen = switch (menu.phase, phase) {
  | (Squaring(_), _) => menu.chosen
  | (_, Squaring({square})) if menu.chosen != None =>
    Some(chosenOver(square, ~scale=scaleOf(menu), ~window=context.window))
  | _ => menu.chosen
  }
  // The square opens with the dot on the color that the dot reached.
  let (at, offset) = switch (menu.phase, phase, menu.finger) {
  | (Squaring(_), _, _) => (p, menu.offset)
  | (_, Squaring({square, value}), Some(finger)) => {
      let at = Rings.placeIn(square, value)
      (at, Some(Rings.sub(Rings.scale(at, scaleOf(menu)), finger)))
    }
  | _ => (p, None)
  }
  {...menu, at, taps: menu.taps && !entered && !moved, phase, ?chosen, ?offset}
}

// The machine.

type pointer = {id: int, kind: Gesture.kind, x: float, y: float, mouse?: bool}

type event =
  | Down(pointer, cell)
  | Move(pointer)
  | Up(pointer)
  | Cancel(pointer)
  /** The pointer stayed still for `holdOf` its cell. */
  | Held(int)
  /** With `finger`, the finger stayed still on the board that many ms
   * since it touched: the view's timer sends it. */
  | Rests(int, float)
  /** The pen hovers over the page, out of the tray. */
  | Hovers(spot)

type state =
  | Idle
  | Pressing({id: int, kind: Gesture.kind, cell: cell, start: spot})
  /** A pointer slides on the slider of a curve of the brush. */
  | Tuning({id: int, knob: Tune.knob})
  | Carrying({id: int, last: spot})
  /** A hold on undo shows redo above it. `id` is the pointer that
   * slides to it, and `on` says it is there: the lift then does it. */
  | Redoing({id: option<int>, on: bool})
  /** With the paint options closed, the pointer slides over the paint of the board from
   * `start`, now at `at`: the lift takes `color`, the last paint met. */
  | Plucking({id: int, kind: Gesture.kind, at: spot, color: option<Color.t>})
  /** A ring, the square or hexagons are open. `id` is the pointer that moves
   * on them. */
  | Open({id: int, menu: menu})
  /** The pointer left its cell: it does nothing until it lifts. */
  | Spent({id: int})
  /** The hexagons of the palettes around `center`, where the pointer touched
   * the Picker cell. `id` is the pointer down on the cell or on a hexagon,
   * and `on` the palette under it. */
  | Picking({id: option<int>, center: spot, on: option<string>})
  /** The pen paints on the board, and was last at `last`. */
  | Painting({id: int, last: spot})
  /** A drag shapes the brush: it touched at `start`, on the shape `base`. */
  | Shaping({id: int, start: spot, base: (float, float)})
  /** The eyedropper waits for the next touch of the pen. `target` is the
   * well that takes the color, a swatch, or `penWell` for the pen alone.
   * `disc` is where the pen hovers over the page. */
  | Dropping({target: int, disc: option<spot>})
  /** The pen of the eyedropper touches a well: the lift copies its color. A
   * well with no color clears the color of the target. */
  | Copying({id: int, target: int, from: int})
  /** The pen of the eyedropper touches the page, and is at `at`: the lift
   * takes what the page shows there. */
  | Sampling({id: int, target: int, at: spot})
  /** The pen of the eyedropper touches the board, and is at `at`: the lift
   * takes the paint there. */
  | Dipping({id: int, target: int, at: spot})
  /** With `finger`, a still finger loads the brush on the board, at `start`. */
  | Charging({id: int, start: spot})
  /** The pointer turns the line button, or the width of the ring of `well`:
   * `line` holds the width and the opacity it gives, `opacity` the opacity
   * at the start. `moved` says it went farther than the slop: a lift on the
   * line button before is a tap. */
  | Dialing({
      id: int,
      kind: Gesture.kind,
      well: int,
      line: line,
      opacity: float,
      moved: bool,
    })
  /** In the help mode, the pointer is down on a cell: the lift shows its
   * help, and a long press leaves the help mode. `takes`: the pointer may give
   * a well to the pen, as a finger does not in pen mode. */
  | Asking({id: int, cell: cell, start: spot, takes: bool})
  /** The pointer drags the handle from `start`: the board had `from` rows,
   * and now `rows`. */
  | Resizing({id: int, start: spot, from: int, rows: int})
  /** The grid of the mixing modes is open. `id` is the pointer that slides
   * on it, and `on` the mode under it, or the change into pixels. */
  | Mixing({id: option<int>, on: option<cell>})
  /** The rectangle of the styles is open. `id` is the pointer that slides on
   * it, and `on` the style under it. */
  | Brushing({id: option<int>, on: option<int>})
  /** The menu of the palettes is open, the same way. */
  | Numbering({id: option<int>, at: spot, on: option<int>})

type action =
  /** A tap: the pen takes what the well holds, or an empty well takes the
   * pen's color. */
  | Takes(int)
  /** The well and the pen take a color. */
  | Colors(int, Color.t)
  /** The well and the pen take a width. */
  | Widths(int, float)
  /** The well and the pen take an opacity. */
  | Opacities(int, float)
  /** A width of 0: the well loses its line, the width with its options. */
  | ClearsLine(int)
  /** An opacity of 0: the well loses its opacity. */
  | ClearsOpacity(int)
  /** The eyedropper on a well with no color: the well loses its color. */
  | ClearsColor(int)
  /** The eraser takes this width and this opacity. */
  | Erases(float, float)
  /** The line of the well and the pen take this drop, or lose theirs: the
   * pen then draws ink. */
  | Wets(int, option<string>)
  /** The line of the well and the pen take the pressure, or lose it. */
  | Pressures(int, bool)
  | Acts(tool)
  | Flips(extra)
  /** The picker becomes this palette. */
  | Picks(string)
  /** The brush takes this mixing mode, by its index in `Mix.modes`. */
  | Mixes(int)
  /** The selected vector lines become pixels, or all of them with none
   * selected. */
  | Pixels
  /** The fresh ink goes into the paper. */
  | Dries
  /** The pen takes this style, by its index in `styles`. */
  | Brushes(int)
  /** This palette opens, or takes the copy that waits. */
  | Opens(int)
  /** The pages take this choice of guides, of margin or of distance. */
  | Rules(rule)
  /** The touch on a well ends with no hold: the pen takes the brush of the
   * well. Not at the touch: a switch of brushes soaks the lines, and a hold
   * could not take it back. */
  | Settles(int)
  /** A curve of the brush takes this value. */
  | Tunes(Tune.knob, float)
  /** A slide on a curve ended: the phone page logs the curves. */
  | Tuned
  /** The tray moves by this much, in pixels. */
  | Carries(float, float)
  /** A tap on the board, by the pen or a finger. */
  | Dabs(spot, Gesture.kind)
  /** The pen starts a stroke on the board. */
  | Begins(spot)
  /** The stroke on the board goes from one point to the next. */
  | Smears(spot, spot)
  /** The pen lifts from a stroke on the board. */
  | Lifts(spot)
  /** With `finger`, a finger rests on the board: the brush takes the paint
   * at this point, or the pen's color, for that many ms of load. */
  | Charges(spot, float)
  /** A touch on the shape: the brush that the option shows takes a new outline. */
  | Outlines
  /** The brush takes this form and this angle. */
  | Shapes((float, float))
  /** The eyedropper gives a well, a swatch or the pen this color of a well. */
  | Copies(int, string)
  /** The eyedropper gives a well, a swatch or the pen what the page shows at
   * this point of the window. */
  | Samples(int, spot)
  /** The eyedropper gives a well, a swatch or the pen the paint of the board
   * at this point of the window. */
  | Dips(int, spot)
  /** The dial gives the well, and the pen or the selected lines, this width
   * and this opacity, if it changed. The line button is the dial of the pen:
   * no well takes them. */
  | Dials(int, float, option<float>)
  /** A tap on the color opens the paint options or closes them, and a tap
   * on the line the brush options. */
  | Toggles(row)
  /** A touch on a well gives it to the pen at once: the pen keeps what it
   * held before, for a hold. */
  | Touches(int)
  /** The pen gets back what it held before the touch on a well. */
  | Restores
  /** A hold on a well opens its options. */
  | OpensWell(int)
  /** A toggle of the well options: the well whose options show keeps the
   * pen's value, or loses its own. */
  | Keeps(keep)
  /** A tap on the handle opens the board at its last size, or closes it. */
  | Handles
  /** A drag on the handle gives the board this many rows: 0 closes it. */
  | SizesBoard(int)
  /** The drag on the handle ends: the host hears the size once. */
  | SizedBoard
  /** In the help mode, a tap shows the help of a cell. */
  | Helps(cell)
  /** In the help mode, a long press leaves it. */
  | LeavesHelp

let spotOf = (pointer: pointer): spot => {x: pointer.x, y: pointer.y}

/** How far a finger slides on a well or a button while it holds it, in pixels
 * (Anna, 2026-12-24: on the phone, a finger slid past 6 px; 2026-12-25: on
 * the buttons too, where the slide lost the tap and the hold). */
let wellSlop = 16.

/** How far a pointer moves from its touch on a cell before it drags, in
 * pixels. */
let slopOf = (cell, ~kind=Gesture.Pen) =>
  switch (cell, kind) {
  | (Well(_) | Tool(_) | Extra(_) | Keep(_) | Rule(_), Touch) => wellSlop
  // A drag of the pen on the shape turns it at once. No other option has a
  // drag, so a pen that rolls keeps its tap and its hold.
  | (Extra(Shape), Pen) => slop
  | (Tool(_) | Extra(_) | Keep(_) | Rule(_), Pen) => wellSlop
  | _ => slop
  }

/** The well that the touch gives to the pen at once, before the lift: one
 * that holds something. An empty well, a swatch, or a well
 * with a selection waits for the lift. */
let takenAtTouch = (cell, context: context) =>
  switch cell {
  | Well(index)
    if !isSwatch(index) &&
    !context.selected &&
    wellAt(context, index)->Option.mapOr(false, well => !isEmpty(well)) =>
    Some(index)
  | _ => None
  }

/** The brush of a well that the touch gave to the pen, if it keeps one. */
let settlesOf = (cell, context: context) =>
  switch takenAtTouch(cell, context) {
  | Some(index)
    if wellAt(context, index)->Option.flatMap(well => well.brush) != None => [Settles(index)]
  | _ => []
  }

/** Pressure and a drop turn off what the well has, or turn it on. The pen
 * holds its own as a well. */
let lifts = (menu: menu, context: context) => {
  let held = wellAt(context, menu.well)
  switch menu.phase {
  | Coloring({value: Some(color), away: true})
  | Squaring({value: color})
  | Hexagons({value: Some(color)}) => [Colors(menu.well, color)]
  // A lift that stayed near the touch is a tap.
  | Coloring(_) if menu.taps && menu.pressed == Some(true) => [Toggles(PaintRow)]
  | Coloring(_) => menu.taps ? [Takes(menu.well)] : []
  | Hexagons(_) => []
  | Choosing({on: Some(Opt(opt))}) => {
      let drop = dropOf(opt)
      [Wets(menu.well, held->Option.flatMap(well => well.drop) == Some(drop) ? None : Some(drop))]
    }
  | Choosing({on: Some(Pressure)}) => [
      Pressures(menu.well, held->Option.flatMap(well => well.pressure) != Some(true)),
    ]
  | Choosing(_) => []
  | Lining(line) =>
    switch given(line) {
    | {sets: Opacity, opacity} =>
      opacity <= 0. ? [ClearsOpacity(menu.well)] : [Opacities(menu.well, opacity)]
    | {width} => width <= 0. ? [ClearsLine(menu.well)] : [Widths(menu.well, width)]
    }
  }
}

/** The color a well gives the eyedropper: none for a well with no color. */
let colorAt = (context: context, index) =>
  wellAt(context, index)->Option.flatMap(well => well.color)

/** The point of the window is on the board of paint. */
let onBoard = (context: context, at: spot) =>
  switch context.boardBox {
  | Some({x, y, w, h}) => at.x >= x && at.x < x +. w && at.y >= y && at.y < y +. h
  | None => false
  }

/** How far from the middle of an offer a pointer still is on it. */
let redoReach = 30.

/** The place on the board that a sliding pointer picks: the tip of a pencil,
 * or a point above a finger, which hides what it touches. It is nearer than on
 * a ring: the board lies at the bottom of a phone. */
let pluckLift = 44.
let pluckAt = (at: spot, ~kind: Gesture.kind): spot => kind == Touch ? {x: at.x, y: at.y -. pluckLift} : at

/** The size of the drop that shows a picked color, as a scale of `chosenOf`:
 * as large as the drop of a finger's ring. */
let pluckScale = fingerScale

let rec step = (state: state, event: event, context: context): (state, array<action>) =>
  switch (state, event) {
  // The eyedropper. A touch of the pen on a well, on the board or on the page
  // picks, and a second tap on the pen cell ends it with no change. Any other
  // touch on the tray ends it, and acts as usual. A finger on the pen cell
  // does nothing.
  | (Dropping({target}), Down({kind: Pen} as pointer, Page)) => (
      Sampling({id: pointer.id, target, at: spotOf(pointer)}),
      [],
    )
  | (Dropping({target}), Down({kind: Pen} as pointer, Board)) => (
      Dipping({id: pointer.id, target, at: spotOf(pointer)}),
      [],
    )
  | (Dropping({target}), Down({kind: Pen} as pointer, Well(from))) => (
      Copying({id: pointer.id, target, from}),
      [],
    )
  | (Dropping(_), Down({kind: Pen} as pointer, PenCell)) => (Spent({id: pointer.id}), [])
  | (Dropping(_), Down({kind: Touch}, PenCell)) => (state, [])
  | (Dropping(_), Down(_, cell)) if cell != Page => step(Idle, event, context)
  | (Dropping(dropping), Hovers(at)) => (Dropping({...dropping, disc: Some(at)}), [])
  // A move that the tray hears is a hover over the tray: the disc shows over
  // the board, and hides over the rest of the tray.
  | (Dropping(dropping), Move(pointer)) => (
      Dropping({
        ...dropping,
        disc: onBoard(context, spotOf(pointer)) ? Some(spotOf(pointer)) : None,
      }),
      [],
    )
  | (Sampling({id, target}), Move(pointer)) if pointer.id == id => (
      Sampling({id, target, at: spotOf(pointer)}),
      [],
    )
  | (Sampling({id, target}), Up(pointer)) if pointer.id == id => (
      Idle,
      [Samples(target, spotOf(pointer))],
    )
  | (Dipping({id, target}), Move(pointer)) if pointer.id == id => (
      Dipping({id, target, at: spotOf(pointer)}),
      [],
    )
  | (Dipping({id, target}), Up(pointer)) if pointer.id == id => (
      Idle,
      [Dips(target, spotOf(pointer))],
    )
  // The pen, a swatch and the selected lines always have a color, so a well
  // with none gives them nothing.
  | (Copying({id, target, from}), Up(pointer)) if pointer.id == id => (
      Idle,
      switch colorAt(context, from) {
      | Some(color) => [Copies(target, color)]
      | None if target == penWell || isSwatch(target) || context.selected => []
      | None => [ClearsColor(target)]
      },
    )
  | (Sampling({id, target}) | Copying({id, target}) | Dipping({id, target}), Cancel(pointer))
    if pointer.id == id => (Dropping({target, disc: None}), [])
  | (_, Down(_, Page) | Hovers(_)) => (state, [])
  // In pen mode, a finger on any part of the tray only moves it, and acts on
  // nothing, but on the four buttons of the bar, undo, the color, the line
  // and the eraser, and on the handle of the board. It taps the question
  // mark too, and in the help mode it taps as the pen does: the help changes nothing of
  // the pen (Anna, 2026-12-27).
  | (Idle | Picking({id: None}), Down({kind: Touch} as pointer, cell))
    if !context.finger &&
    (!context.help || cell == Bar) &&
    cell != Grip &&
    cell != Extra(Style) &&
    cell != Extra(Help) &&
    !(bar->Array.some(one => one == cell)) => (
      Pressing({id: pointer.id, kind: Touch, cell: Bar, start: spotOf(pointer)}),
      [],
    )
  // The grid of the mixing modes: a slide onto a mode and a lift, or a tap
  // on a mode, chooses it. The change into pixels goes the same way. A touch elsewhere closes it.
  | (Mixing({id: Some(id)}), Move(pointer)) if pointer.id == id => (
      Mixing({id: Some(id), on: mixAt(context.mixGrid, spotOf(pointer))}),
      [],
    )
  | (Mixing({id: Some(id), on}), Up(pointer)) if pointer.id == id =>
    switch on {
    | Some(Mixer(mode)) => (Idle, [Mixes(mode)])
    | Some(AllPixels) => (Idle, [Pixels])
    | Some(DryInk) => (Idle, [Dries])
    | _ => (Mixing({id: None, on: None}), [])
    }
  | (Mixing({id: None}), Down(pointer, (Mixer(_) | AllPixels | DryInk) as cell)) => (
      Mixing({id: Some(pointer.id), on: Some(cell)}),
      [],
    )
  | (Mixing({id: None}), Down(_)) => step(Idle, event, context)
  | (Mixing({id: Some(id)}), Cancel(pointer)) if pointer.id == id => (Idle, [])
  // The styles, the same way.
  | (Brushing({id: Some(id)}), Move(pointer)) if pointer.id == id => (
      Brushing({id: Some(id), on: gridAt(context.styleGrid, spotOf(pointer))}),
      [],
    )
  | (Brushing({id: Some(id), on}), Up(pointer)) if pointer.id == id =>
    switch on {
    | Some(style) => (Idle, [Brushes(style)])
    | None => (Brushing({id: None, on: None}), [])
    }
  | (Brushing({id: None}), Down(pointer, Brusher(style))) => (
      Brushing({id: Some(pointer.id), on: Some(style)}),
      [],
    )
  | (Brushing({id: None}), Down(_)) => step(Idle, event, context)
  | (Brushing({id: Some(id)}), Cancel(pointer)) if pointer.id == id => (Idle, [])
  // The menu of the palettes, the same way.
  | (Numbering({id: Some(id), at}), Move(pointer)) if pointer.id == id => (
      Numbering({id: Some(id), at, on: numberAt(at, spotOf(pointer), ~window=context.window)}),
      [],
    )
  | (Numbering({id: Some(id), at, on}), Up(pointer)) if pointer.id == id =>
    switch on {
    | Some(number) => (Idle, [Opens(number)])
    | None => (Numbering({id: None, at, on: None}), [])
    }
  | (Numbering({id: None, at}), Down(pointer, Numbered(number))) => (
      Numbering({id: Some(pointer.id), at, on: Some(number)}),
      [],
    )
  | (Numbering({id: None}), Down(_)) => step(Idle, event, context)
  | (Numbering({id: Some(id)}), Cancel(pointer)) if pointer.id == id => (Idle, [])
  // Redo above undo, the same way: a slide onto it and a lift, or a tap.
  | (Redoing({id: Some(id)}), Move(pointer)) if pointer.id == id => (
      Redoing({id: Some(id), on: Rings.dist(spotOf(pointer), context.redoAt) <= redoReach}),
      [],
    )
  | (Redoing({id: Some(id), on}), Up(pointer)) if pointer.id == id =>
    on ? (Idle, [Acts(Redo)]) : (Redoing({id: None, on: false}), [])
  | (Redoing({id: None}), Down(pointer, Tool(Redo)))
    if Rings.dist(spotOf(pointer), context.redoAt) <= redoReach => (
      Redoing({id: Some(pointer.id), on: true}),
      [],
    )
  | (Redoing({id: None}), Down(_)) => step(Idle, event, context)
  | (Redoing({id: Some(id)}), Cancel(pointer)) if pointer.id == id => (Idle, [])
  // In the help mode, a tap on any cell shows its help and does nothing
  // else, but on a well, which the pen takes too (Anna, 2026-12-27). A long press
  // leaves the help mode.
  | (Idle | Picking({id: None}), Down(pointer, cell)) if context.help => (
      Asking({
        id: pointer.id,
        cell,
        start: spotOf(pointer),
        takes: pointer.kind == Pen || context.finger,
      }),
      [],
    )
  // The question mark leaves the help mode at any time.
  | (Asking({id, cell: Extra(Help)}), Up(pointer)) if pointer.id == id => (Idle, [LeavesHelp])
  // The line button closes its options at its second tap, and the help with
  // them (Anna, 2026-12-27).
  | (Asking({id, cell: LineButton}), Up(pointer))
    if pointer.id == id && context.helped == Some(LineButton) && context.brushRow => (
      Idle,
      [Toggles(BrushRow)],
    )
  // A tap on the part whose help shows leaves the help mode (Anna,
  // 2026-12-22).
  | (Asking({id, cell}), Up(pointer)) if pointer.id == id && context.helped == Some(cell) => (
      Idle,
      [LeavesHelp],
    )
  | (Asking({id, cell, takes}), Up(pointer)) if pointer.id == id => (
      Idle,
      switch takenAtTouch(cell, context) {
      | Some(index) if takes => [Helps(cell), Takes(index), ...settlesOf(cell, context)]
      | _ => [Helps(cell)]
      },
    )
  | (Asking({id}), Held(held)) if held == id => (Spent({id: id}), [LeavesHelp])
  // Nothing has a drag in the help mode, so a finger may slide as on a well.
  | (Asking({id, start}), Move(pointer)) if pointer.id == id && Rings.dist(spotOf(pointer), start) > wellSlop => (
      Spent({id: id}),
      [],
    )
  // With the eraser on, a touch on the color button turns it off, then opens
  // the ring (Anna, 2026-12-23). Refused: a touch that only turned the eraser
  // off.
  | (Idle | Picking({id: None}), Down(_, PenCell)) if context.erasing => {
      let (next, actions) = step(state, event, {...context, erasing: false})
      (next, [Acts(Eraser), ...actions])
    }
  // A press on the color button opens the ring of the pen at once.
  | (Idle | Picking({id: None}), Down(pointer, PenCell)) => (
      Open({
        id: pointer.id,
        menu: (context.hexagons ? pressedHexagons : pressedRing)(
          spotOf(pointer),
          context,
          ~touch=pointer.kind == Touch,
        ),
      }),
      [],
    )
  // The line button dials at once, as the color button opens its ring. With the
  // eraser on, it dials the eraser (Anna, 2026-12-26).
  | (Idle | Picking({id: None}), Down(pointer, LineButton)) => {
      let top = infinity
      let (well, width, opacity) = context.erasing
        ? (eraserWell, context.eraser, context.eraserOpacity)
        : (penWell, context.pen.width, context.pen.opacity)
      let p = spotOf(pointer)
      (
        Dialing({
          id: pointer.id,
          kind: pointer.kind,
          well,
          line: {
            sets: Width,
            pen: p,
            from: p,
            right: 1.,
            base: width,
            floor: Rings.thinnest,
            top,
            width,
            opacity,
          },
          opacity,
          moved: false,
        }),
        [],
      )
    }
  | (Dialing({id, kind, well, line, opacity, moved}), Move(pointer)) if pointer.id == id => {
      let p = spotOf(pointer)
      (
        Dialing({
          id,
          kind,
          well,
          line: fingerDials(line, ~opacity, ~stepped=!context.relative, ~safe=context.safe, p),
          opacity,
          moved: moved || Rings.dist(p, line.from) > slop,
        }),
        [],
      )
    }
  // A tap opens the brush options, or closes them. A well takes an opacity only when it holds
  // one, or when the dial changed it.
  | (Dialing({id, well, line, opacity, moved}), Up(pointer)) if pointer.id == id => (
      Idle,
      {
        let line = given(line)
        if !moved {
        // With the eraser on, a tap brings the pen back with its options.
        well == eraserWell ? [Acts(Eraser), Toggles(BrushRow)] : [Toggles(BrushRow)]
      } else if well == eraserWell {
        [Erases(line.width, line.opacity)]
      } else if line.width <= 0. {
        [ClearsLine(well)]
      } else {
        let holds = wellAt(context, well)->Option.flatMap(well => well.opacity) != None
        [Dials(well, line.width, line.opacity != opacity || holds ? Some(line.opacity) : None)]
      }
      },
    )
  // The eyedropper of the paint options picks for the pen.
  | (Pressing({id, cell: Extra(Pick)}), Up(pointer)) if pointer.id == id => (
      Dropping({target: penWell, disc: None}),
      [],
    )
  | (Open({id, menu: {well, phase: Choosing({on: Some(Eyedropper)})}}), Up(pointer))
    if pointer.id == id => (Dropping({target: well, disc: None}), [])
  | (Idle, Down(pointer, Tool(Picker))) => (
      Picking({id: Some(pointer.id), center: spotOf(pointer), on: None}),
      [],
    )
  | (Picking({id: None, center}), Down(pointer, Palette(picker))) => (
      Picking({id: Some(pointer.id), center, on: Some(picker)}),
      [],
    )
  | (Picking({id: None}), Down(pointer, Tool(Picker))) => (Spent({id: pointer.id}), [])
  | (Shaping({id, start, base}), Move(pointer)) if pointer.id == id => (
      state,
      [Shapes(shapedBy(base, ~right=pointer.x -. start.x, ~up=start.y -. pointer.y))],
    )
  | (Shaping({id}), Up(pointer)) if pointer.id == id => (Idle, [])
  | (Shaping({id, base}), Cancel(pointer)) if pointer.id == id => (Idle, [Shapes(base)])
  | (Idle | Picking({id: None}), Down(pointer, cell)) => (
      Pressing({id: pointer.id, kind: pointer.kind, cell, start: spotOf(pointer)}),
      switch takenAtTouch(cell, context) {
      | _ if cell == Extra(Shape) => [Outlines]
      | Some(index) => [Touches(index)]
      | None => []
      },
    )
  | (Picking({id: Some(id), center}), Move(pointer)) if pointer.id == id => (
      Picking({
        id: Some(id),
        center,
        on: palettesAround(center, ~hand=context.hand)
        ->Around.itemAt(spotOf(pointer))
        ->Option.map(palette => palette.picker),
      }),
      [],
    )
  | (Picking({id: Some(id), center, on}), Up(pointer)) if pointer.id == id =>
    switch on {
    | Some(picker) => (Idle, [Picks(picker)])
    | None => (Picking({id: None, center, on: None}), [])
    }
  | (Pressing({id, kind, cell, start}), Move(pointer)) if pointer.id == id =>
    if Rings.dist(spotOf(pointer), start) <= slopOf(cell, ~kind) {
      (state, [])
    } else if cell == Extra(Shape) && (kind == Pen || context.docked) {
      step(Shaping({id, start, base: context.shape}), event, context)
    } else if cell == Extra(Style) {
      // A drag from the paint button opens its styles at once, and the lift chooses
      // (Anna, 2026-12-29). A long press opens them too.
      step(Brushing({id: Some(id), on: None}), event, context)
    } else if cell == Extra(Blend) {
      // A drag from the mix button opens its modes the same way (Anna, 2026-12-30).
      step(Mixing({id: Some(id), on: None}), event, context)
    } else if cell == Grip {
      // A drag on the handle sizes the board.
      step(Resizing({id, start, from: context.boardRows, rows: context.boardRows}), event, context)
    } else if (
      cell == Tool(Eraser) &&
      context.docked &&
      context.bare &&
      Math.abs(pointer.y -. start.y) > Math.abs(pointer.x -. start.x)
    ) {
      step(Resizing({id, start, from: context.boardRows, rows: context.boardRows}), event, context)
    } else if cell == Bar && context.docked {
      (Spent({id: id}), [])
    } else if cell == Bar {
      (Carrying({id, last: spotOf(pointer)}), [Carries(pointer.x -. start.x, pointer.y -. start.y)])
    } else if cell == Board && !context.paintsAt(start) {
      // The paint options are closed over this paint: the pointer picks a color, and the
      // paint stays as it is (Anna, 2026-12-26).
      step(Plucking({id, kind, at: start, color: context.paintAt(start)}), event, context)
    } else if cell == Board {
      (Painting({id, last: spotOf(pointer)}), [Begins(start), Smears(start, spotOf(pointer))])
    } else if Tune.knobs->Array.some(knob => cell == Tuner(knob)) {
      switch cell {
      | Tuner(knob) => (
          Tuning({id, knob}),
          [Tunes(knob, slid(context.tuneTrack, knob, pointer.x))],
        )
      | _ => (Spent({id: id}), [])
      }
    } else {
      // A finger that slides off a well keeps what the touch gave.
      (Spent({id: id}), settlesOf(cell, context))
    }
  | (Resizing({id, start, from, rows}), Move(pointer)) if pointer.id == id => {
      let next = boardRowsAt(from, pointer.y -. start.y, ~cell=context.boardCell, ~docked=context.docked)
      (Resizing({id, start, from, rows: next}), next == rows ? [] : [SizesBoard(next)])
    }
  | (Resizing({id, from, rows}), Up(pointer)) if pointer.id == id => (
      Idle,
      rows == from ? [] : [SizedBoard],
    )
  | (Resizing({id, from, rows}), Cancel(pointer)) if pointer.id == id => (
      Idle,
      rows == from ? [] : [SizesBoard(from), SizedBoard],
    )
  | (Carrying({id, last}), Move(pointer)) if pointer.id == id => (
      Carrying({id, last: spotOf(pointer)}),
      [Carries(pointer.x -. last.x, pointer.y -. last.y)],
    )
  | (Pressing({id, kind, cell, start}), Held(held)) if held == id =>
    switch cell {
    // A hold on a well opens its options, and gives the pen back what it
    // held before the touch: a touch on a well chooses it. A swatch opens
    // its ring.
    | Well(index) if isSwatch(index) => (
        Open({id, menu: ringed(index, start, context, ~taps=true, ~touch=kind == Touch)}),
        [],
      )
    | Well(index) => (
        Spent({id: id}),
        takenAtTouch(cell, context) == None ? [OpensWell(index)] : [Restores, OpensWell(index)],
      )
    // Refused (Anna, 2026-12-26): a hold that turns the width of the eraser.
    // With the eraser on, the line button does.
    // Refused (Anna, 2026-12-26): a hold that repeats undo.
    | Tool(Undo) => (Redoing({id: Some(id), on: false}), [])
    // A hold on the mix button opens its modes, as a tap and a drag do, with the change
    // into pixels above them (Anna, 2027-01-01). Refused: a hold that offered only the
    // pixels, since a person who holds the button looks for the modes.
    | Extra(Blend) => (Mixing({id: Some(id), on: None}), [])
    // A long press opens the styles, as a drag does (Anna, 2026-12-29).
    | Extra(Style) => (Brushing({id: Some(id), on: None}), [])
    | Extra(Numbers) => (Numbering({id: Some(id), at: start, on: None}), [])
    | _ => (state, [])
    }
  | (Plucking({id, kind, color}), Move(pointer)) if pointer.id == id => {
      let at = spotOf(pointer)
      let found = context.paintAt(pluckAt(at, ~kind))
      (Plucking({id, kind, at, color: found->Option.orElse(color)}), [])
    }
  | (Plucking({id, color}), Up(pointer)) if pointer.id == id => (
      Idle,
      color->Option.mapOr([], color => [Copies(penWell, Color.hex(color))]),
    )
  | (Plucking({id}), Cancel(pointer)) if pointer.id == id => (Idle, [])
  | (Painting({id, last}), Move(pointer)) if pointer.id == id => (
      Painting({id, last: spotOf(pointer)}),
      [Smears(last, spotOf(pointer))],
    )
  // With `finger`, a finger that rests on the board loads the brush, the
  // longer the more, until it moves. Its lift is no tap.
  | (Pressing({id, kind: Touch, cell: Board, start}), Rests(rested, ms))
    if rested == id && context.finger && context.paintsAt(start) && ms > Board.chargesAfter => (
      Charging({id, start}),
      [Charges(start, ms -. Board.chargesAfter)],
    )
  | (Charging({id, start}), Rests(rested, ms)) if rested == id => (
      state,
      [Charges(start, ms -. Board.chargesAfter)],
    )
  | (Charging({id, start}), Move(pointer)) if pointer.id == id =>
    Rings.dist(spotOf(pointer), start) <= slopOf(Board)
      ? (state, [])
      : (Painting({id, last: spotOf(pointer)}), [Begins(start), Smears(start, spotOf(pointer))])
  | (Charging({id}), Up(pointer) | Cancel(pointer)) if pointer.id == id => (Idle, [])
  | (Painting({id, last}), Up(pointer)) if pointer.id == id => {
      let p = spotOf(pointer)
      (Idle, p == last ? [Lifts(p)] : [Smears(last, p), Lifts(p)])
    }
  // With "screenWidth", the width of a ring is the dial of the line button.
  // A ring for a finger reads the places of the window divided by its
  // scale, at the drop above the finger. The dial reads the window's.
  | (Open({id, menu}), Move(pointer)) if pointer.id == id =>
    switch moves(
      menu.finger == None ? menu : {...menu, finger: spotOf(pointer)},
      selectorIn(menu, spotOf(pointer)),
      context,
    ) {
    | {phase: Lining({sets: Width} as line)} if context.relative => {
        let p = spotOf(pointer)
        (
          Dialing({
            id,
            kind: Pen,
            well: menu.well,
            line: {...line, pen: p, from: p},
            opacity: line.opacity,
            moved: true,
          }),
          [],
        )
      }
    | menu => (Open({id, menu}), [])
    }
  | (Open({id, menu}), Up(pointer)) if pointer.id == id => (Idle, lifts(menu, context))
  // A tap on the mix button opens its modes.
  | (Pressing({id, cell: Extra(Blend)}), Up(pointer)) if pointer.id == id => (
      Mixing({id: None, on: None}),
      [],
    )
  | (Pressing({id, kind, cell, start}), Up(pointer)) if pointer.id == id => (
      Idle,
      switch cell {
      | Well(index) => takenAtTouch(cell, context) == None ? [Takes(index)] : settlesOf(cell, context)
      | Tool(tool) => [Acts(tool)]
      | Extra(extra) => [Flips(extra)]
      | Keep(keep) => [Keeps(keep)]
      | Numbered(number) => [Opens(number)]
      | Rule(rule) => [Rules(rule)]
      | Board => [Dabs(start, kind)]
      | Grip => [Handles]
      | Mixer(mode) => [Mixes(mode)]
      | Tuner(knob) =>
        switch tuneValue(context.tuneTrack, knob, pointer.x) {
        | Some(value) => [Tunes(knob, value), Tuned]
        | None => []
        }
      | Bar | Palette(_) | PenCell | Page | LineButton | Gap | Unit | AllPixels | DryInk | Brusher(_) => []
      },
    )
  | (Tuning({id, knob}), Move(pointer)) if pointer.id == id => (
      state,
      [Tunes(knob, slid(context.tuneTrack, knob, pointer.x))],
    )
  | (Tuning({id, knob}), Up(pointer)) if pointer.id == id => (
      Idle,
      [Tunes(knob, slid(context.tuneTrack, knob, pointer.x)), Tuned],
    )
  | (Tuning({id}), Cancel(pointer)) if pointer.id == id => (Idle, [Tuned])
  | (Carrying({id}) | Spent({id}), Up(pointer)) if pointer.id == id => (Idle, [])
  | (
      Pressing({id})
      | Carrying({id})
      | Open({id})
      | Spent({id})
      | Picking({id: Some(id)})
      | Painting({id})
      | Dialing({id})
      | Asking({id}),
      Cancel(pointer),
    ) if pointer.id == id => (Idle, [])
  | _ => (state, [])
  }

/** The line of a width, if one shows: the width or the opacity of a well,
 * or the eraser. */
let lineOf = (state: state) =>
  switch state {
  | Open({menu: {phase: Lining(line)}}) | Dialing({line}) => Some(line)
  | _ => None
  }

/** What the lift gives a well while the pen moves: a color, a width or an
 * opacity. */
type reach = Tint(Color.t) | Wide(float) | Clear(float) | Dialed(float, option<float>)

/** What the lift would give now, if the pen moved on the ring, the square,
 * the hexagons, the width or the opacity: at a refused 0, the floor. */
let reached = (state: state) =>
  switch state {
  | Open({
      menu: {
        phase:
          Coloring({value: Some(color), away: true})
          | Squaring({value: color})
          | Hexagons({value: Some(color)}),
      },
    }) =>
    Some(Tint(color))
  | Open({menu: {phase: Lining(line)}}) => {
      let {sets, width, opacity} = given(line)
      Some(sets == Opacity ? Clear(opacity) : Wide(width))
    }
  | Dialing({well, line, opacity, moved: true}) if well != eraserWell => {
      let line = given(line)
      Some(Dialed(line.width, line.opacity != opacity ? Some(line.opacity) : None))
    }
  | _ => None
  }

/** The line of the line button while it turns, and the kind of its pointer. */
let dialOf = (state: state) =>
  switch state {
  | Dialing({line, kind}) => Some((line, kind))
  | _ => None
  }

/** The open ring, square or hexagons, if one is. */
let menuOf = (state: state) =>
  switch state {
  | Open({menu}) => Some(menu)
  | _ => None
  }

/** A pointer is down on the tray, or on what the tray opened. */
let isHeld = (state: state) =>
  switch state {
  | Idle | Dropping(_) | Picking({id: None}) | Redoing({id: None}) => false
  | _ => true
  }

/** The color that an open ring, square or hexagons give now. */
let givenColor = (menu: menu) =>
  switch menu.phase {
  | Coloring({value: Some(color)}) | Squaring({value: color}) | Hexagons({value: Some(color)}) => color
  | _ => menu.before
  }

/** With the pencil on an open ring or its square, the drop of the chosen
 * color: its middle in the window, its radius and its color. The tip is the
 * selector, so no dot shows. */
let pencilDrop = (state: state) =>
  switch state {
  | Open({menu: {phase: Coloring(_) | Squaring(_), chosen: ?Some(chosen)} as menu}) if menu.finger == None =>
    Some((chosen, chosenOf(scaleOf(menu)), givenColor(menu)))
  | _ => None
  }

/** With `finger`, the finger on an open ring, in the window, and the color
 * it gives now: the dot above the finger reads it, and the drop at the top
 * left of the ring shows it. */
let fingerOn = (state: state) =>
  switch state {
  | Open({menu}) if menu.finger != None => Some((menu.finger->Option.getOr(menu.at), givenColor(menu)))
  | Plucking({at, color: Some(color)}) => Some((at, color))
  | _ => None
  }

/** The thin dot of the selector above a finger is black, or white on a
 * dark color. */
let dotIsWhite = (color: Color.t) => color.l < 0.5

/** The radius of the thin dot, in window pixels, and its stroke. */
let dotRadius = 3.
let dotStroke = 1.

/** With a finger on an open ring, the dot of the selector, the drop of the
 * chosen color and its radius, in the window. */
let fingerMarks = (state: state, ~window: size={width: infinity, height: infinity}) =>
  switch state {
  | Plucking({at, kind}) => {
      let dot = pluckAt(at, ~kind)
      Some((dot, chosenAt(dot, 8., ~window, ~scale=pluckScale), chosenOf(pluckScale)))
    }
  | Open({menu: {finger: ?Some(finger), chosen: ?Some(chosen)} as menu}) => {
      let scale = scaleOf(menu)
      let dot = Rings.scale(selectorIn(menu, finger), scale)
      Some((dot, chosen, chosenOf(scale)))
    }
  | _ => None
  }

/** The color of the hexagon under the pen, when the pen entered the center
 * of the ring: the color before the hold. */
let underPen = (menu: menu): option<Color.t> =>
  switch menu.phase {
  | Choosing({form}) if Around.places(form)->Array.some(((choice, _)) => choice == Eyedropper) =>
    Some(menu.before)
  | _ => None
  }

/** The center of the ring, cut on its diagonal: where it is, the color
 * before the hold, and the selected color. None off the ring. */
let swatch = (menu: menu): option<(spot, Color.t, Color.t)> =>
  switch menu.phase {
  | Coloring({ring, value}) => Some((ring.center, menu.before, value->Option.getOr(ring.base)))
  | _ => None
  }

/** What a well shows: while the pen moves on its ring or its square, the
 * color the pen reached. The well takes that color only at the lift. With a
 * selection, the selected strokes show it, and the well keeps its own. */
let shownWell = (state: state, index, well: option<well>, ~selected=false) =>
  switch state {
  | Open({menu: {well: ringed, phase: Coloring({value: Some(color)}) | Squaring({value: color})}})
    if ringed == index && !selected =>
    Some({...well->Option.getOr({}), color: Color.hex(color)})
  | _ => well
  }

/** The well, the swatch or the pen that the eyedropper gives its color to,
 * while it is on. */
let targetOf = (state: state) =>
  switch state {
  | Dropping({target}) | Copying({target}) | Sampling({target}) | Dipping({target}) => Some(target)
  | _ => None
  }

/** The eyedropper is on for this well, swatch or pen: its cell shows it. */
let picksFor = (state: state, index) => targetOf(state) == Some(index)

/** Where the disc of the eyedropper is: where the pen hovers, or touches
 * the page or the board. */
let discOf = (state: state) =>
  switch state {
  | Dropping({disc}) => disc
  | Sampling({at}) | Dipping({at}) => Some(at)
  | _ => None
  }

/** The hexagons of the palettes, if they are open. */
let palettesOf = (state: state, ~hand) =>
  switch state {
  | Picking({center}) => Some(palettesAround(center, ~hand))
  | _ => None
  }

/** The rectangle of the mixing modes is open, with the option under the pointer. */
let mixingOf = (state: state) =>
  switch state {
  | Mixing({on}) => Some(on)
  | _ => None
  }

/** The menu of the palettes is open: the touch under it, and the palette under
 * the pointer. */
let numberingOf = (state: state) =>
  switch state {
  | Numbering({at, on}) => Some((at, on))
  | _ => None
  }

/** The rectangle of the styles is open, with the style under the pointer. */
let brushingOf = (state: state) =>
  switch state {
  | Brushing({on}) => Some(on)
  | _ => None
  }

/** Redo shows above undo, and whether the pointer is on it. */
let redoing = (state: state) =>
  switch state {
  | Redoing({on}) => Some(on)
  | _ => None
  }

/** The palette under the pointer, while the hexagons are open. */
let paletteOn = (state: state) =>
  switch state {
  | Picking({on}) => on
  | _ => None
  }

// Saved wells.

let teacherOf = (color: string) =>
  color->String.startsWith("teacher:")
    ? color
      ->String.slice(~start=8)
      ->Int.fromString
      ->Option.flatMap(place => place >= 0 && place < 5 ? Some(place) : None)
    : None

/** A color as a well or the pen holds one. */
let isColor = (value: string) => value == text || Ink.hex(value) || teacherOf(value) != None

/** A saved well, of any shape: a wrong part reads as none, and so do a
 * pressure and a drop with no width. */
let readWell = (value: JSON.t): option<well> =>
  switch value {
  | Object(fields) => {
      let color = switch fields->Dict.get("color") {
      | Some(String(color)) if isColor(color) => Some(color)
      | _ => None
      }
      let number = (name, low, high) =>
        switch fields->Dict.get(name) {
        | Some(Number(value)) if value >= low && value <= high => Some(value)
        | _ => None
        }
      let width = number("width", Rings.thinnest, infinity)
      // A pressure saved off reads as none.
      let pressure = switch fields->Dict.get("pressure") {
      | Some(Boolean(true)) => Some(true)
      | _ => None
      }
      let drop = switch fields->Dict.get("drop") {
      | Some(String(drop)) if drops->Array.includes(drop) => Some(drop)
      | _ => None
      }
      kept({
        ?color,
        ?width,
        // A well keeps its opacity in whole percents, above 0.
        opacity: ?number("opacity", 0.01, 1.),
        ?pressure,
        ?drop,
        mix: ?switch fields->Dict.get("mix") {
        | Some(String(mix)) if Mix.known(mix) => Some(mix)
        | _ => None
        },
        // The host may not have this brush: the well keeps its name.
        brush: ?switch fields->Dict.get("brush") {
        | Some(String(brush)) if brush != "" => Some(brush)
        | _ => None
        },
        screenWidth: ?(fields->Dict.get("screenWidth") == Some(Boolean(true)) ? Some(true) : None),
        teacher: ?(fields->Dict.get("teacher") == Some(Boolean(true)) ? Some(true) : None),
      })
    }
  | _ => None
  }

/** Saved wells, of any shape: a tray saved with sixteen wells, before the
 * pen cell took the place of the last, keeps its first fifteen. Anything but
 * a list of fifteen or sixteen reads as the first tray. */
let readWells = (value: JSON.t): array<option<well>> =>
  switch value {
  | Array(saved) if saved->Array.length == wells || saved->Array.length == wells + 1 =>
    saved
    ->Array.slice(~start=0, ~end=wells)
    ->Array.mapWithIndex((saved, index) => readWell(saved)->Option.map(well => locked(well, index)))
  | _ => first()
  }

/** The saved wells of the closed palettes: anything but a list of wells reads as
 * an empty palette. */
let readPalettes = (value: JSON.t): array<array<option<well>>> =>
  switch value {
  | Array(saved) =>
    saved
    ->Array.slice(~start=0, ~end=numbers)
    ->Array.map(one =>
      switch one {
      | Array(cells) if cells->Array.length == wells => readWells(one)
      | _ => []
      }
    )
  | _ => []
  }

/** The wells of a tray saved with the Teacher palette, which locked the first
 * row: each of these wells has its lock now. */
let teachers = (all: array<option<well>>) =>
  all->Array.mapWithIndex((well, index) =>
    index < perRow ? Some(locked({teacher: true}, index)) : well
  )

/** A saved place, or none: the view then puts the tray in its first corner. */
let readPlace = (value: JSON.t): option<Ink.place> =>
  switch value {
  | Object(fields) =>
    switch (fields->Dict.get("x"), fields->Dict.get("y")) {
    | (Some(Number(x)), Some(Number(y))) => Some({x, y})
    | _ => None
    }
  | _ => None
  }
