// The tray: the pen's palette, as a pure state machine. Fifteen wells in two
// rows and one row of tools float over the page. The second row starts with
// the pen cell, which shows what the pen holds. Under the Board, a board of
// paint sits above the wells. A well holds any of three things: a color, an
// opacity and a line. A line is a width with its options, the pressure and
// the drop. A tap gives the pen what the well holds. A hold opens the ring
// of the well. The pen cell is a well that holds the pen: a hold of
// the pen on it opens the ring of the pen, and a tap starts the eyedropper.
// The ring closes at the lift. The ring is one band: the angle of the pen
// around its center gives the hue. A crossing of its outer edge opens the
// square of lightness and strength. The center gives back the color before
// the hold, and opens the hexagons of the palette, the picker, the width,
// the opacity and the options. The picker starts the eyedropper for the
// well: the next touch of the pen picks a color from a well or the page. In
// the width and the opacity, a move up
// or right raises the value, and down or left lowers it. Each changes only its
// own thing. The options hold the pressure of a line, and its drop on wet
// paper: a tap gives them to the pen.
// The Picker cell opens a hexagon for each palette around the pen, and they
// stay open until the next touch. Every choice but the ring and the square
// has the one form of `Around`. Settings opens a row of switches, and Page in
// it opens the page row: the desk, the pages, their color and their guides. A
// swatch of that row takes the pen's color at a tap, and opens the ring of its
// own color at a hold. The view's timers send `Held` and `Again`, so the
// machine needs no clock.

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
}

/** What the pen holds now. */
type pen = {color: string, width: float, opacity: float}

/** `PressureTool` turns the pen's pressure on or off. */
type tool = Undo | Redo | Eraser | Paint | Picker | Settings | PressureTool

/** The cells of the row that Settings opens, then the switches of the page
 * row: the pages on or off, the guides, their spacing, the margin, and its
 * width. */
type extra = Hand | Zoom | Theme | Page | Sheets | Guides | Spacing | Margin | MarginWidth

/** `Page` is the page out of the tray: only the eyedropper and the ring of
 * the color button hear the pen there. `LineButton` is the line button,
 * after the pen cell, which is the color button: as in the croquis for the
 * finger. */
type cell =
  | Well(int)
  | Tool(tool)
  | Extra(extra)
  | Grip
  | Palette(string)
  | Board
  | PenCell
  | Page
  | LineButton

/** An option of the drop that a line can hold. */
type opt = Empty | Half | Full

/** A hexagon of the center of the ring: the fixed colors, the eyedropper,
 * the square, the width, the opacity, and the options. The options open the
 * pressure and the drop around them, and the drop opens its options. */
type choice = Fixed | Eyedropper | Shades | Width | Opacity | Options | Pressure | Drop | Opt(opt)

type size = {width: float, height: float}

/** The edges of the window that the system covers, in CSS pixels: on the
 * iPad, the status bar at the top. */
type insets = {top: float, right: float, bottom: float, left: float}

let noInsets = {top: 0., right: 0., bottom: 0., left: 0.}

let text = "text"

/** The color of a place of the Teacher colors: it follows the theme and
 * the page. */
let teacher = (place: int) => `teacher:${place->Int.toString}`

let side = 36.
let cols = 8
let rows = 2
let grip = 18.

/** A finger tap shows the tray this high above the finger: two rows. */
let lifted =
  2. *. side

/** A pointer that moves farther than this, in pixels, does not tap. */
let slop = 6.

/** The ms a pointer stays still before its hold counts. The pen on a well,
 * or on the pen cell, has no stroke to wait for. A finger may still drag the
 * tray. */
let holdOf = (cell: cell, kind: Gesture.kind) =>
  switch (cell, kind) {
  | (Well(_) | PenCell, Pen) => 150
  | _ => Rings.hold
  }

/** The ms between two steps of undo or redo while its cell is held. */
let again = 170

/** The room that the circle needs under the pen, in pixels. */
let room =
  Rings.start +. Rings.outer +. 20.

/** A move changes the width or the opacity one step for this many pixels. */
let opacityStep = 9.
let opacityBy = 0.1
let widthStep = Rings.double /. 4.

/** A move of the pen on the spacing changes it one step for this many
 * pixels: up widens it. */
let spacingStep = Rings.double

let tools = [Undo, Eraser, Redo, PressureTool, Paint, Picker, Settings]

/** The row that Settings opens: the hand, the width on the screen at any
 * zoom, the theme when the host gives its switch, and the page when the
 * host lays no backdrop. */
let extras = (~themeSwitch, ~pages=true) =>
  [Hand, Zoom, ...themeSwitch ? [Theme] : [], ...pages ? [Page] : []]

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

/** The options: the drop shows when the host allows wet paper. */
let optionChoices = (~wet) => wet ? [Pressure, Drop] : [Pressure]

let dropChoices = [Opt(Empty), Opt(Half), Opt(Full)]

/** The look of every hexagon of a choice, the palettes and the center: the
 * grey of the theme, the sign in the text color, and a thin outline. The view
 * names its class after it. */
let look = "sober"

let drops = ["empty", "half", "full"]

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
  {picker: "T", sign: "teacher", direction: 4},
  {picker: "R", sign: "ring", direction: 0},
  {picker: "B", sign: "palette", direction: 5},
]

let pickers = palettes->Array.map(palette => palette.picker)

/** The pen cell is the first cell of the second row, before its wells. */
let penColumn = 0
let penRow = 1

/** The row of tools is under the wells. */
let toolsRow = rows

/** The row of tools: undo, the eraser, redo, the pressure and paint, a free
 * cell, then the picker and Settings in the last column, under the last
 * well. */
let columnOf = (tool: tool) =>
  switch tool {
  | Undo => 0
  | Eraser => 1
  | Redo => 2
  | PressureTool => 3
  | Paint => 4
  | Picker => cols - 2
  | Settings => cols - 1
  }

/** The dots of the circle that Settings shows. */
let dots = 6

let signOf = (tool: tool, ~picker) =>
  switch tool {
  | Undo => "undo"
  | Redo => "redo"
  | Eraser => "eraser"
  | Paint => "paint"
  | PressureTool => "pressure"
  | Picker =>
    palettes
    ->Array.find(palette => palette.picker == picker)
    ->Option.mapOr("ring", palette => palette.sign)
  | Settings => "dots"
  }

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

/** The middle of a cell in the window, from the place of the tray. A left
 * hand mirrors the tray: the grip is on the left, and the first column on
 * the right. */
let middleOf = (~column, ~row, ~place: spot, ~hand): spot => {
  x: place.x +. (
    hand == "left"
      ? grip +. (Int.toFloat(cols - column) -. 0.5) *. side
      : (Int.toFloat(column) +. 0.5) *. side
  ),
  y: place.y +. (Int.toFloat(row) +. 0.5) *. side,
}

/** The top left corner of the board of paint: above the wells. */
let boardAt = (~place: spot, ~hand): spot => {
  x: place.x +. (hand == "left" ? grip : 0.),
  y: place.y -. Board.height,
}

let size = (~panel, ~pane=false): size => {
  width: side *. Int.toFloat(cols) +. grip,
  height: side *. Int.toFloat(rows + 1 + (panel ? 1 : 0) + (panel && pane ? 1 : 0)),
}

/** The tray inside the window less its insets, with the board above it
 * when it shows. The place is the top left corner of the wells. */
let placed = (
  at: spot,
  ~window: size,
  ~panel,
  ~pane=false,
  ~board=false,
  ~insets=noInsets,
): spot => {
  let {width, height} = size(~panel, ~pane)
  let top = insets.top +. (board ? Board.height : 0.)
  {
    x: Rings.clamp(at.x, insets.left, Math.max(insets.left, window.width -. insets.right -. width)),
    y: Rings.clamp(at.y, top, Math.max(top, window.height -. insets.bottom -. height)),
  }
}

/** The pen cell takes the place of a well. */
let wells =
  rows * cols - 1

/** The second row starts with the buttons of the pen: the pen cell is the
 * color button, and the line button follows it. */
let lineColumn = penColumn + 1

/** The first row holds the first wells, and the second row the rest, after
 * the buttons. Its last well has no cell: the tray keeps it, and does not
 * show it. */
let wellColumn = (index: int) => index < cols ? index : index - cols + lineColumn + 1
let wellRow = (index: int) => index < cols ? 0 : penRow

/** The wells that have a cell: all but the last one. */
let shown = wells - 1

/** The swatches of the page row hold a color as a well does: the desk and
 * the page. They come after the wells. */
let deskSwatch = wells
let pageSwatch = wells + 1

let isSwatch = (index: int) => index == deskSwatch || index == pageSwatch

/** The ring of the pen changes the pen as the ring of a well changes the
 * well. It comes after the swatches. */
let penWell =
  wells + 2

/** The page row, under the row of settings. */
let paneRow =
  rows + 2

let paneCells: array<cell> = [
  Well(deskSwatch),
  Extra(Sheets),
  Well(pageSwatch),
  Extra(Guides),
  Extra(Spacing),
  Extra(Margin),
  Extra(MarginWidth),
]

/** The first tray: the text color, the accent, red, blue and amber, then
 * three lines and a highlighter in the second row. */
let first = (): array<option<well>> => {
  let red = "#e5484dff"
  let blue = "#3e8ef7ff"
  let amber = "#f5a524ff"
  let colors = [text, Ink.accent, red, blue, amber]->Array.map(color => Some({color: color}))
  let lines = [1.5, 3., 8.]->Array.map(width => Some({width, opacity: 1.}))
  Array.fromInitializer(~length=wells, index =>
    if index < 5 {
      colors->Array.getUnsafe(index)
    } else if index >= cols && index < cols + 3 {
      lines->Array.getUnsafe(index - cols)
    } else if index == cols + 3 {
      Some({color: amber, width: 16., opacity: 0.35})
    } else {
      None
    }
  )
}

let isEmpty = (well: well) => well.color == None && well.opacity == None && well.width == None

/** After a tap on a well, the pen's pressure: the one of the well's line, and
 * the pen's own for a well with no line. */
let pressureAfter = (well: well, ~pressure) =>
  well.width == None ? pressure : well.pressure == Some(true)

/** After a tap on a well, the pen's drop on wet paper, or none on dry paper:
 * the one of the well's line, and the pen's own for a well with no line. */
let dropAfter = (well: well, ~drop: option<string>) => well.width == None ? drop : well.drop

/** A well as the tray keeps it. With no width, its pressure and its drop go.
 * With nothing left in it, it is empty. */
let kept = (well: well) =>
  if isEmpty(well) {
    None
  } else if well.width == None {
    Some({...well, pressure: ?None, drop: ?None})
  } else {
    Some(well)
  }

/** The opacity to draw a well with. The rules read `well.opacity`, since a
 * well with no opacity changes none. */
let opacityOf = (well: well) => well.opacity->Option.getOr(1.)

// What a well shows.

/** `Split` is a color over a width: the color at its opacity in the top
 * half, and the width written in the bottom half. The pen cell shows the pen
 * this way too. `Percent` is an opacity alone, as "35%". */
type picture = Dot | Square(string) | Split(string) | Horizontal | Percent(string)

let percent = (opacity: float) => Math.round(opacity *. 100.)->Float.toString

let picture = (well: option<well>) =>
  switch well {
  | Some({color, width: _}) => Split(color)
  | Some({width: _}) => Horizontal
  | Some({color}) => Square(color)
  | Some({opacity}) => Percent(`${percent(opacity)}%`)
  | _ => Dot
  }

/** The signs in the corners of a well: its opacity in percent at the top
 * left when it is under 100%, its pressure at the top right, and its drop at
 * the bottom left, shown only when the host allows wet paper. An opacity alone
 * is the picture of its well, so no corner writes it again. */
type marks = {opacity: option<string>, drop: option<string>, pressure: bool}

let marksOf = (well: option<well>, ~wet) => {
  opacity: well->Option.flatMap(well =>
    well.color == None && well.width == None
      ? None
      : well.opacity->Option.filter(opacity => opacity < 1.)->Option.map(percent)
  ),
  drop: wet ? well->Option.flatMap(well => well.drop) : None,
  pressure: well->Option.flatMap(well => well.pressure) == Some(true),
}

let thin = 1.
let thick = 14.
let finest = 0.5
let widest = 1600.

/** The thickness of the line that a width shows, in pixels. It grows with
 * the logarithm of the width, so the thinnest line shows and the widest
 * still looks like a line. */
let thickness = (width: float) =>
  Rings.clamp(
    thin +. (thick -. thin) *. Math.log(width /. finest) /. Math.log(widest /. finest),
    thin,
    thick,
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

/** A move of the line button doubles the width for this many pixels up. */
let fingerOctave = 80.

/** A move of the line button changes the opacity 10% for this many pixels
 * to the right. */
let fingerStep = 20.

let leastFingerOpacity = 0.05

/** The width after a move of the line button by `dy`: up widens and down
 * thins, with no steps and no upper limit, down to the thinnest. */
let fingerDial = (width, dy) =>
  Math.max(width *. Math.pow(2., ~exp=-.dy /. fingerOctave), Rings.thinnest)

/** A width of the dial in six digits, so a move of 80 px gives the double
 * and not a crumb less. */
let sixDigits = (width: float) =>
  width->Float.toPrecision(~digits=6)->Float.fromString->Option.getOr(width)

/** The opacity after a move of the line button by `dx`: right raises it and
 * left lowers it, in whole percents, from 5% to 100%. */
let fingerOpacity = (opacity, dx) =>
  Math.round(
    Rings.clamp(opacity +. dx /. fingerStep *. opacityBy, leastFingerOpacity, 1.) *. 100.,
  ) /. 100.

/** The dial of the line button and of the width of a ring: each axis from
 * the start, the width and the opacity at once. On wet paper the width
 * stops at `line.top`. Under the thinnest, the width is 0: the lift then
 * clears the line of a well, and gives the floor to the pen. At an end, the
 * start slides with the pointer, so a move back changes the value at once.
 * With `stepped`, in page units, the width keeps the four steps in each
 * octave of 36 px, so lines fall back on a few widths. */
let rec fingerDials = (line: line, ~opacity, ~stepped=false, p: spot) =>
  if stepped {
    // In page units, the width keeps the steps of the dial of the ring, up
    // only, and the opacity moves as without them.
    let stepped = dials({...line, sets: Width}, {x: line.from.x, y: p.y})
    let free = fingerDials(line, ~opacity, p)
    {...free, width: stepped.width, base: stepped.base, from: {x: free.from.x, y: stepped.from.y}}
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
    let shade = opacity +. (p.x -. line.from.x) /. fingerStep *. opacityBy
    let x = if shade > 1. {
      p.x -. (1. -. opacity) /. opacityBy *. fingerStep
    } else if shade < leastFingerOpacity {
      p.x -. (leastFingerOpacity -. opacity) /. opacityBy *. fingerStep
    } else {
      line.from.x
    }
    {
      ...line,
      pen: p,
      from: {x, y},
      width,
      opacity: fingerOpacity(opacity, p.x -. line.from.x),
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
  /** Where the pen touched the well, in window pixels. */
  origin: spot,
  /** A lift near the touch is a tap of the well, until the pen enters the
   * center. */
  taps: bool,
  /** The color before the hold: the ring opens on it, and the center gives it
   * back. */
  before: Color.t,
  /** 1 when the circle goes down from the pen, -1 when it goes up. */
  way: float,
  /** Where the pen is. */
  at: spot,
  phase: phase,
  /** The ring of the color button: its center holds only the eyedropper. */
  bare?: bool,
}

/** What the machine reads of the pad. `color` is the color of a well as it
 * shows, or the pen's when the well has none. `fixed` wells take no hold:
 * the Teacher colors. */
type context = {
  hand: string,
  /** The place of the tray in the window. */
  place: spot,
  gaps: bool,
  wet: bool,
  /** The board of paint is above the wells: the picker is the Board. */
  board: bool,
  window: size,
  /** The wells, the swatches, then the pen as a well. */
  wells: array<option<well>>,
  /** The look the tray shows: the pen's, or the look of the selected strokes
   * when they share one. */
  pen: pen,
  /** Strokes are selected: a change of width or opacity starts from `pen`,
   * not from the well's. */
  selected: bool,
  /** The width of the eraser. */
  eraser: float,
  /** The widest width of the pen: on wet paper, the widest brush on the
   * screen, and with no limit on dry paper. */
  widest: float,
  /** The distance of the page guides, in mm. */
  spacing: float,
  color: int => Color.t,
  fixed: int => bool,
  /** The host's option `finger`: a finger paints the board, rests on it to
   * load the brush, and does not drag the tray but by its grip. */
  finger: bool,
  /** The setting "screenWidth": the width is on the screen, and its dial has
   * no steps. In page units, the dial keeps the steps, so lines fall back on
   * a few widths. */
  relative: bool,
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

/** 1 when the circle goes down from the pen, -1 when the window has no room
 * below. */
let wayOf = (at: spot, context: context) => at.y +. room < context.window.height ? 1. : -1.

/** The center of the circle of a ring that starts at the pen. */
let centerOf = (at: spot, way): spot => {x: at.x, y: at.y +. way *. Rings.start}

/** The space between the ring and the edges of the window. */
let ringMargin = 4.

/** The ring of hues with the pen on its start, on a color. The ring stays in
 * the window: in a corner its center moves in, but no farther from the pen
 * than the band, so the pen still starts in the band. */
let ringAt = (at: spot, way, base, ~window: size): Rings.ring => {
  let reach = Rings.outer +. ringMargin
  let wished = centerOf(at, way)
  let wished: spot = {
    x: Rings.clamp(wished.x, reach, Math.max(reach, window.width -. reach)),
    y: Rings.clamp(wished.y, reach, Math.max(reach, window.height -. reach)),
  }
  let toward = Rings.sub(wished, at)
  let center = Rings.add(
    at,
    Rings.scale(Rings.unit(toward), Math.min(Rings.magnitude(toward), Rings.outer -. ringMargin)),
  )
  {center, dir: Rings.unit(Rings.sub(at, center)), base}
}

/** The color where the ring of a well with no color of its own opens: a
 * middle green, so its band shows hues and not the white of a pale pen. */
let green: Color.t = {l: 0.65, c: 0.16, h: 145.}

/** The ring of a well, with the pen on its start. */
let ringed = (well: int, at: spot, context: context, ~taps): menu => {
  let way = wayOf(at, context)
  let before =
    wellAt(context, well)
    ->Option.flatMap(well => well.color)
    ->Option.mapOr(green, _ => context.color(well))
  {
    well,
    origin: at,
    taps,
    before,
    way,
    at,
    phase: Coloring({
      ring: ringAt(at, way, before, ~window=context.window),
      value: None,
      away: false,
    }),
  }
}

/** The ring of the pen that a tap on the color button opens, in the middle
 * of the window, on the pen's color. Its start faces the button. It waits
 * for the next touch. */
let centered = (context: context): menu => {
  let center: spot = {x: context.window.width /. 2., y: context.window.height /. 2.}
  let button = middleOf(
    ~column=penColumn,
    ~row=penRow,
    ~place=context.place,
    ~hand=context.hand,
  )
  let toward = Rings.sub(button, center)
  let dir = Rings.magnitude(toward) == 0. ? {Gesture.x: 0., y: 1.} : Rings.unit(toward)
  let before = context.color(penWell)
  {
    well: penWell,
    origin: center,
    taps: false,
    before,
    way: 1.,
    at: center,
    phase: Coloring({ring: {center, dir, base: before}, value: None, away: false}),
    bare: true,
  }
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
 * opacity. On wet paper, the width stops at the widest brush. */
let lining = (menu: menu, sets, p: spot, context: context) => {
  let held = context.selected ? None : wellAt(context, menu.well)
  let width = held->Option.flatMap(well => well.width)->Option.getOr(context.pen.width)
  let opacity = held->Option.flatMap(well => well.opacity)->Option.getOr(context.pen.opacity)
  let clears = !context.selected && menu.well != penWell
  let top = context.selected ? infinity : context.widest
  let width = Math.min(width, top)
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

/** Where a line shows. */
type box = {x: float, y: float, w: float, h: float}

/** The widest line that shows, in pixels. */
let widestShown = 200.

/** The width of the line as it shows, in pixels, at the zoom of the page.
 * With the setting "screenWidth", the view gives a zoom of 1: the width is
 * on the screen, as a new stroke is drawn at any zoom. */
let shownWidth = (line: line, ~zoom: float) => Math.min(line.width *. zoom, widestShown)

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

let moves = (menu: menu, p: spot, context: context): menu => {
  let hand = context.hand
  let phase = switch menu.phase {
  | Coloring({ring, away}) =>
    switch Rings.zoneOf(ring, p) {
    | Band =>
      Coloring({
        ring,
        value: Some(Rings.hueAt(ring, p, ~gaps=context.gaps)),
        away: away || Rings.dist(p, menu.origin) > slop,
      })
    | Outside => {
        let value = Rings.hueAt(ring, p, ~gaps=context.gaps)
        Squaring({square: Rings.squareAt(value, p), value})
      }
    // The hexagons sit on the center of the ring, so they open only once the
    // pen is inside the middle hexagon, not on a hexagon around it.
    | Inside => {
        let form = centerAround(
          ring.center,
          ~swatch=isSwatch(menu.well),
          ~hand,
          ~bare=menu.bare == Some(true),
        )
        switch Around.at(form, p) {
        | Some((Center, _)) => Choosing({form, on: None})
        | _ => menu.phase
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
      Squaring({square: Rings.squareAt(menu.before, p), value: menu.before})
    | Some((Item(Options), at)) =>
      Choosing({form: formOf(at, optionChoices(~wet=context.wet), ~hand), on: None})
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
  {...menu, at: p, taps: menu.taps && !entered, phase}
}

// The machine.

type pointer = {id: int, kind: Gesture.kind, x: float, y: float}

type event =
  | Down(pointer, cell)
  | Move(pointer)
  | Up(pointer)
  | Cancel(pointer)
  /** The pointer stayed still for `holdOf` its cell. */
  | Held(int)
  /** The pointer stayed `again` ms more on undo or redo. */
  | Again(int)
  /** With `finger`, the finger stayed still on the board that many ms
   * since it touched: the view's timer sends it. */
  | Rests(int, float)
  /** The pen hovers over the page, out of the tray. */
  | Hovers(spot)

type state =
  | Idle
  | Pressing({id: int, kind: Gesture.kind, cell: cell, start: spot})
  | Carrying({id: int, last: spot})
  | Repeating({id: int, tool: tool})
  /** A ring, the square or hexagons are open. `id` is the pointer that moves
   * on them. */
  | Open({id: int, menu: menu})
  /** The pen holds the eraser: the line of its width shows where it
   * touched. */
  | Sizing({id: int, line: line})
  /** The pointer left its cell: it does nothing until it lifts. */
  | Spent({id: int})
  /** The hexagons of the palettes around `center`, where the pointer touched
   * the Picker cell. `id` is the pointer down on the cell or on a hexagon,
   * and `on` the palette under it. */
  | Picking({id: option<int>, center: spot, on: option<string>})
  /** The pen paints on the board, and was last at `last`. */
  | Painting({id: int, last: spot})
  /** The pen sets the spacing of the guides: it touched at `start`, on the
   * spacing `base`, and the move gives `value`. */
  | Spacing({id: int, start: spot, base: float, value: float})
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
  /** A tap on the color button opened the ring of the pen in the middle of
   * the window: the next touch moves on it, and a touch off it closes it. */
  | Ringing({menu: menu})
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
  /** The eraser takes this width and is chosen. */
  | Erases(float)
  /** The line of the well and the pen take this drop, or lose theirs: the
   * pen then draws ink. */
  | Wets(int, option<string>)
  /** The line of the well and the pen take the pressure, or lose it. */
  | Pressures(int, bool)
  | Acts(tool)
  | Flips(extra)
  /** The picker becomes this palette. */
  | Picks(string)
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
  /** The page guides take this distance, in mm. */
  | Spaces(float)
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

let spotOf = (pointer: pointer): spot => {x: pointer.x, y: pointer.y}

/** Pressure and a drop turn off what the well has, or turn it on. The pen
 * holds its own as a well. */
let lifts = (menu: menu, context: context) => {
  let held = wellAt(context, menu.well)
  switch menu.phase {
  | Coloring({value: Some(color), away: true})
  | Squaring({value: color})
  | Hexagons({value: Some(color)}) => [Colors(menu.well, color)]
  // A lift that stayed near the touch is a tap.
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

/** The color a well gives the eyedropper: none for a well with no color.
 * Under the Teacher colors, the first row gives its fixed colors. */
let colorAt = (context: context, index) =>
  context.fixed(index)
    ? index < 5 ? Some(teacher(index)) : None
    : wellAt(context, index)->Option.flatMap(well => well.color)

/** The point of the window is on the board of paint, under the Board. */
let onBoard = (context: context, at: spot) => {
  let corner = boardAt(~place=context.place, ~hand=context.hand)
  context.board &&
  at.x >= corner.x &&
  at.x < corner.x +. Board.width &&
  at.y >= corner.y &&
  at.y < corner.y +. Board.height
}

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
  // The ring of the color button: a touch on its band or its center moves
  // on it as the pen on the ring of the pen, and a touch off it closes it.
  | (Ringing({menu}), Down(pointer, _)) => {
      let p = spotOf(pointer)
      switch menu.phase {
      | Coloring({ring}) if Rings.zoneOf(ring, p) != Outside => {
          let menu = moves({...menu, origin: p}, p, context)
          let menu = switch menu.phase {
          | Coloring(coloring) => {...menu, phase: Coloring({...coloring, away: true})}
          | _ => menu
          }
          (Open({id: pointer.id, menu}), [])
        }
      | _ => (Spent({id: pointer.id}), [])
      }
    }
  | (_, Down(_, Page) | Hovers(_)) => (state, [])
  // The line button dials at once, so a finger does not drag the tray.
  | (Idle | Picking({id: None}), Down(pointer, LineButton)) => {
      let top = context.selected ? infinity : context.widest
      let width = Math.min(context.pen.width, top)
      let p = spotOf(pointer)
      (
        Dialing({
          id: pointer.id,
          kind: pointer.kind,
          well: penWell,
          line: {
            sets: Width,
            pen: p,
            from: p,
            right: 1.,
            base: width,
            floor: Rings.thinnest,
            top,
            width,
            opacity: context.pen.opacity,
          },
          opacity: context.pen.opacity,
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
          line: fingerDials(line, ~opacity, ~stepped=!context.relative, p),
          opacity,
          moved: moved || Rings.dist(p, line.from) > slop,
        }),
        [],
      )
    }
  // A tap opens the row of settings, as the croquis opened its sheet. A well
  // takes an opacity only when it holds one, or when the dial changed it.
  | (Dialing({id, well, line, opacity, moved}), Up(pointer)) if pointer.id == id => (
      Idle,
      {
        let line = given(line)
        if !moved {
        [Acts(Settings)]
      } else if line.width <= 0. {
        [ClearsLine(well)]
      } else {
        let holds = wellAt(context, well)->Option.flatMap(well => well.opacity) != None
        [Dials(well, line.width, line.opacity != opacity || holds ? Some(line.opacity) : None)]
      }
      },
    )
  // A tap on the pen cell, the color button, opens the ring of the pen in
  // the middle of the window.
  | (Pressing({id, cell: PenCell}), Up(pointer)) if pointer.id == id => (
      Ringing({menu: centered(context)}),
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
  | (Idle | Picking({id: None}), Down({kind: Pen} as pointer, Extra(Spacing))) => (
      Spacing({
        id: pointer.id,
        start: spotOf(pointer),
        base: context.spacing,
        value: context.spacing,
      }),
      [],
    )
  | (Spacing({id, start, base, value}), Move(pointer)) if pointer.id == id => {
      let next = Pages.spacingBy(base, steps(start.y -. pointer.y, spacingStep))
      (Spacing({id, start, base, value: next}), next == value ? [] : [Spaces(next)])
    }
  | (Spacing({id}), Up(pointer)) if pointer.id == id => (Idle, [])
  | (Spacing({id, base, value}), Cancel(pointer)) if pointer.id == id => (
      Idle,
      value == base ? [] : [Spaces(base)],
    )
  | (Idle | Picking({id: None}), Down(pointer, cell)) => (
      Pressing({id: pointer.id, kind: pointer.kind, cell, start: spotOf(pointer)}),
      [],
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
    if Rings.dist(spotOf(pointer), start) <= slop {
      (state, [])
    } else if cell == Grip || kind == Touch && !context.finger {
      (Carrying({id, last: spotOf(pointer)}), [Carries(pointer.x -. start.x, pointer.y -. start.y)])
    } else if cell == Board {
      (Painting({id, last: spotOf(pointer)}), [Begins(start), Smears(start, spotOf(pointer))])
    } else {
      (Spent({id: id}), [])
    }
  | (Carrying({id, last}), Move(pointer)) if pointer.id == id => (
      Carrying({id, last: spotOf(pointer)}),
      [Carries(pointer.x -. last.x, pointer.y -. last.y)],
    )
  | (Pressing({id, kind, cell, start}), Held(held)) if held == id =>
    switch cell {
    | Well(index) if !context.fixed(index) => (
        Open({id, menu: ringed(index, start, context, ~taps=true)}),
        [],
      )
    | PenCell if kind == Pen => (Open({id, menu: ringed(penWell, start, context, ~taps=false)}), [])
    | Tool(Eraser) if kind == Pen => {
        let width = context.eraser
        (
          Sizing({
            id,
            line: {
              sets: Width,
              pen: start,
              from: start,
              right: rightOf(~hand=context.hand),
              base: width,
              floor: Rings.thinnest,
              top: infinity,
              width,
              opacity: 1.,
            },
          }),
          [],
        )
      }
    | Tool((Undo | Redo) as tool) => (Repeating({id, tool}), [Acts(tool)])
    | _ => (state, [])
    }
  | (Repeating({id, tool}), Again(held)) if held == id => (state, [Acts(tool)])
  | (Painting({id, last}), Move(pointer)) if pointer.id == id => (
      Painting({id, last: spotOf(pointer)}),
      [Smears(last, spotOf(pointer))],
    )
  // With `finger`, a finger that rests on the board loads the brush, the
  // longer the more, until it moves. Its lift is no tap.
  | (Pressing({id, kind: Touch, cell: Board, start}), Rests(rested, ms))
    if rested == id && context.finger && ms > Gesture.loadsAfter => (
      Charging({id, start}),
      [Charges(start, ms -. Gesture.loadsAfter)],
    )
  | (Charging({id, start}), Rests(rested, ms)) if rested == id => (
      state,
      [Charges(start, ms -. Gesture.loadsAfter)],
    )
  | (Charging({id, start}), Move(pointer)) if pointer.id == id =>
    Rings.dist(spotOf(pointer), start) <= slop
      ? (state, [])
      : (Painting({id, last: spotOf(pointer)}), [Begins(start), Smears(start, spotOf(pointer))])
  | (Charging({id}), Up(pointer) | Cancel(pointer)) if pointer.id == id => (Idle, [])
  | (Painting({id, last}), Up(pointer)) if pointer.id == id => {
      let p = spotOf(pointer)
      (Idle, p == last ? [Lifts(p)] : [Smears(last, p), Lifts(p)])
    }
  // With "screenWidth", the width of a ring is the dial of the line button.
  | (Open({id, menu}), Move(pointer)) if pointer.id == id =>
    switch moves(menu, spotOf(pointer), context) {
    | {phase: Lining({sets: Width} as line)} if context.relative => (
        Dialing({id, kind: Pen, well: menu.well, line, opacity: line.opacity, moved: true}),
        [],
      )
    | menu => (Open({id, menu}), [])
    }
  | (Open({id, menu}), Up(pointer)) if pointer.id == id => (Idle, lifts(menu, context))
  | (Sizing({id, line}), Move(pointer)) if pointer.id == id => (
      Sizing({id, line: dials(line, spotOf(pointer))}),
      [],
    )
  | (Sizing({id, line}), Up(pointer)) if pointer.id == id => (Idle, [Erases(given(line).width)])
  | (Pressing({id, kind, cell, start}), Up(pointer)) if pointer.id == id => (
      Idle,
      switch cell {
      | Well(index) => [Takes(index)]
      | Tool(tool) => [Acts(tool)]
      | Extra(extra) => [Flips(extra)]
      | Board => [Dabs(start, kind)]
      | Grip | Palette(_) | PenCell | Page | LineButton => []
      },
    )
  | (Carrying({id}) | Repeating({id}) | Spent({id}), Up(pointer)) if pointer.id == id => (Idle, [])
  | (
      Pressing({id})
      | Carrying({id})
      | Repeating({id})
      | Open({id})
      | Sizing({id})
      | Spent({id})
      | Picking({id: Some(id)})
      | Painting({id})
      | Dialing({id}),
      Cancel(pointer),
    ) if pointer.id == id => (Idle, [])
  | _ => (state, [])
  }

/** The line of a width, if one shows: the width or the opacity of a well,
 * or the eraser. */
let lineOf = (state: state) =>
  switch state {
  | Open({menu: {phase: Lining(line)}}) | Sizing({line}) | Dialing({line}) => Some(line)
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
  | Dialing({line, opacity, moved: true}) => {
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
  | Open({menu}) | Ringing({menu}) => Some(menu)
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
    saved->Array.slice(~start=0, ~end=wells)->Array.map(readWell)
  | _ => first()
  }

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
