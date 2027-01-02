open Tilia

// The pad: my strokes, the selection, the view, the tray and the settings.
// Pointer events go through the gestures, and their actions change the pad.
// The host gives the settings it saved as JSON and hears each change of them,
// and it gives the theme: the pad keeps no storage, and a reload starts a
// blank page.

/** A stroke keeps its pen points only so a host can read them (`raw`), and
 * so selection and the eraser have points to test: a stroke read from a file
 * has points along its curves. `line` is what the pen drew, fitted once: a
 * stroke with no line, as a host may give one, is fitted once when it is
 * first drawn. Only a paint area has `area`: its cuts. */
type stroke = {
  id: string,
  raw: array<Ink.point>,
  order?: int,
  ink?: Ink.ink,
  brush?: Brush.t,
  /** The name of the mixing mode, of `Mix.modes`: how the line mixes with the paint and
   * the lines under it. None covers them. */
  mix?: string,
  width?: float,
  /** The width follows the pressure of the points. */
  pressure?: bool,
  /** The width of each point is its `p` times the width: the tilt of the
   * phone gave it. */
  gravity?: bool,
  /** The factor of the width at each point of `raw`, when a file or a cut keeps it: the line
   * then feels no pressure again. */
  widths?: array<float>,
  line?: Ink.line,
  area?: array<Ink.cut>,
  /** The bands of the eraser over a line: they hide its ink, and change no other pixel. */
  cuts?: array<Ink.cut>,
  /** A brush that paints draws it (`paintsWith`): it is paint, and no line. The
   * pad holds it only while the pen is down. */
  painted?: bool,
}

module View = EpureSurface.View
module Surface = EpureSurface.Surface
module Game = EpureSurface.Game
module Tiles = EpureSurface.Tiles
module Index = EpureSurface.Index
module Log = EpureSurface.Log

/** How the strokes go to another moment: a list of the host whole, or only
 * the strokes that change. */
type way = Whole(array<stroke>) | Local(array<Pile.change<stroke>>)

/** What a step laid on wet paper, to lay it again: the raw points of the
 * brush, with the brush, the settings and the zoom at their start, or the
 * points of the eraser with its width and its opacity. */
type laid =
  | Brushed({raw: array<Ink.point>, brush: Wet.brush, settings: Ink.settings, zoom: float, moist: bool})
  | Wiped({raw: array<Ink.point>, width: float, opacity: float})
  /** The fill on wet paper: its outline, with the brush and the settings at
   * the lift. */
  | Filled({outline: array<Ink.point>, brush: Wet.brush, settings: Ink.settings})
  /** With `finger`, lines became this picture. */
  | Soaked(array<Wet.raster>)
  /** A line of ink lifted paint from the paper: it lifts again, the fresh ink stays. */
  | Dissolved((Wet.t, Wet.patch) => unit)

/** A step of paint on the board: the cells that it changed, the brush on the
 * other side of the step, and the brush on this side. `palette` is the one whose
 * board it is: undo opens it. */
type boarded = {palette: int, cells: Board.patch, brush: option<Wet.brush>, now: option<Wet.brush>}

/** A step of the history: the way to its strokes, the patch of the surface that
 * it changed (the ink tiles and the paint of any brush), and the desk color
 * that the person changed, as it was. A step of paint keeps what it `laid`:
 * past the budget of undo, it keeps that alone, and no wet paint. */
type moment = {
  way: way,
  patch: option<Surface.patch>,
  desk?: string,
  laid?: laid,
  board?: boarded,
}

/** The names of the layers of paint: the wet paper, and over it the paint of the
 * brush in hand (`paintsWith`). */
let wetLayer = "wet"
let tipLayer = "brush"

/** What a brush needs to start a line: the brush of the tray, none when it is
 * full of the color of the pen, the settings of the line, with its width in pad
 * units, and the zoom. */
type lineStart = {held: option<Wet.brush>, hex: string, settings: Ink.settings, width: float, zoom: float, nib: Nib.t}

/** What the pad keeps beside its strokes. It changes in place: no view reads
 * it. `ink` holds the host's items and the ink tiles. `index` finds the
 * strokes in a zone, and `pages` counts the strokes of each page: both
 * follow the strokes when they are read. */
type kept = {
  pile: Pile.t<stroke>,
  /** The pile's list as tilia gives it: another one is the host's. */
  mutable mine: array<stroke>,
  /** The pad gives its own list now: the pile holds it already. */
  mutable writes: bool,
  ink: Surface.t,
  index: Index.t<stroke>,
  pages: Map.t<int, int>,
  pageOf: Map.t<stroke, int>,
  mutable read: int,
  mutable readTiles: int,
  mutable past: array<moment>,
  mutable future: array<moment>,
  /** The paint at the start of the history, and what the steps that went
   * past the oldest one laid on it: undo lays the paint again from there. */
  mutable base: unit => Wet.t,
  mutable before: array<laid>,
  /** The items that the backdrop gave last. */
  mutable items: option<Surface.layout>,
  /** The time of the last pointer event, in seconds. */
  mutable clock: option<float>,
  /** The game that runs. */
  mutable game: option<Game.t>,
  /** The paint of the brush in hand, in its tiles. The mounted painter gives
   * it: with none, the pen draws vector lines. */
  mutable tips: option<Tip.engine>,
}

/** What one finger does after the tap zone. */
type hand = Lifted | Moving | Sizing | Undecided | Circling | Scrolling

/** When the ink shows what it follows: a thin line goes from a text to
 * its item. */
type links = Never | Selected | Always

/** A canvas: its size in pad units, and the color around it on the screen, as
 * "#rrggbbaa". The color in it is the pad's paper, which fills both with no `around`. */
type canvas = {width: float, height: float, around?: string}

type size = {width: float, height: float}

/** A canvas has whole units, as the cells of the paper need. */
let wholeUnits = ({width, height, ?around}: canvas): canvas => {
  width: Math.max(1., Math.round(width)),
  height: Math.max(1., Math.round(height)),
  around: ?(around == Some("") ? None : around),
}

/** The frame of a picture of a rectangle of the pad: its corner in pad
 * units, the pixels for one pad unit, and its size in pixels. */
type shot = {x: float, y: float, k: float, w: int, h: int, clear: bool, angle?: float}

/** With `clear`, the picture leaves out the desk color. */
let shot = (~x, ~y, ~width, ~height, ~scale, ~clear=false, ~angle=?): option<shot> =>
  width > 0. && height > 0. && scale > 0.
    ? Some({
        x,
        y,
        k: scale,
        w: Math.ceil(width *. scale)->Float.toInt,
        h: Math.ceil(height *. scale)->Float.toInt,
        clear,
        ?angle,
      })
    : None

/** A frozen box, so tilia lays no proxy over what is in it. */
type box = {kept: kept}

/** A drop above a finger: the color it picked, or the paint of its brush.
 * `at` is the finger, in the window. */
type drop = {at: Gesture.spot, color: string}

/** The region of the preview, while the person chooses it: see `Region`. */
type region = {
  zone: Zone.t,
  /** The view before it opened. */
  origin: Gesture.view,
  frame: Zone.kind => Ink.bounds,
  ends: option<Ink.bounds> => unit,
}

/** The four palettes at one time: the number of the open one, its wells and its
 * paint, and those of the closed ones, as the settings keep them. */
type palettes = {
  number: int,
  closed: array<array<option<Tray.well>>>,
  boards: array<string>,
  wells: array<option<Tray.well>>,
  paint: string,
}

type t = {
  /** The strokes, in their order. With items, `Pad.shown` gives them where
   * they are now: a stroke keeps its points as they were written. */
  mutable strokes: array<stroke>,
  box: box,
  /** How many times the items moved ink: a view that draws it watches this
   * count. */
  mutable placed: int,
  /** The stroke the pen draws now. Its `line` holds the frozen curves. */
  mutable live: option<stroke>,
  /** The raw point where the unfrozen tail of the live stroke starts. */
  mutable tail: int,
  /** The pen points of the live stroke: tilia does not track the points, so
   * a view that draws them watches this count. */
  mutable points: int,
  /** The ids of the selected strokes: one ink group. */
  mutable selection: array<string>,
  /** The box around the selected strokes, before a move or a resize. */
  selectionBox: option<Ink.bounds>,
  /** The color, the width and the opacity that every selected stroke has,
   * or none when they differ. */
  selectionLook: option<Tray.pen>,
  /** The host sets when the lines to the items show. */
  mutable links: links,
  /** The ends of these lines, in pad units. While a finger moves the
   * selection, they show what the lift would give. */
  lines: array<(Surface.point, Surface.point)>,
  /** The pane's size in CSS pixels, as the view gives it. */
  mutable pane: size,
  /** The top left corner of the pane in the window, as the view gives it. */
  mutable paneAt: Ink.place,
  /** The middle of the delete cross on the screen, while a selection shows. */
  crossAt: option<Gesture.spot>,
  mutable view: Gesture.view,
  /** The canvas: a sheet of this size in pad units, with its corner at (0,0). Nothing
   * shows out of it, and it is the preview at a save. None for a paper with no end.
   * The host gives it at the start (Anna, 2026-12-29), and a file gives it back. */
  mutable canvas: option<canvas>,
  /** What lies around the canvas shows: not for who only looks at the drawing. */
  mutable sketches: bool,
  /** The view at the start, with no canvas: see `homeOf`. */
  firstView: Gesture.view,
  /** The smallest zoom and the largest one that the pinch reaches. */
  zooms: Gesture.zooms,
  /** The fifteen wells of the tray. A change replaces one well, so a view
   * of a well hears only its own. */
  wells: array<option<Tray.well>>,
  /** The place of the tray in the window: none until a drag puts it, and
   * the tray then is at `home`. */
  mutable trayAt: option<Ink.place>,
  /** The first place of the tray, as the view gives it. */
  mutable home: Ink.place,
  /** A finger tap on the page hid the tray. A reload shows it. */
  mutable trayHidden: bool,
  /** The chance of the outline that the option "shape" shows, taken at its touch. */
  mutable outline: float,
  /** The board of paint, under the Board. A host that loads other settings
   * replaces it whole. */
  mutable board: Board.t,
  /** The paint changes in place: a view of the board watches this count. */
  mutable painted: int,
  /** The paint of wet paper, under the ink. It changes in place: a view
   * watches `wetted`, the count of its changes. */
  paper: Wet.t,
  mutable wetted: int,
  /** The brush of the board and of wet paper: none while it holds the
   * pen's color with a full load. Read it with `wetBrush`. */
  mutable brush: option<Wet.brush>,
  /** While a stroke paints wet paper on the GPU, the brush as it shows: a
   * glimpse of the GPU's brush, which takes paint from the paper. */
  mutable glimpse: option<Wet.brush>,
  /** The pointer on the tray, and the ring when one is open. */
  mutable tray: Tray.state,
    /** The host's option `mobile`, for a phone: the tray is docked at the
   * bottom of the window, across its width, with one row of wells and the
   * board under it, in the sizes of the croquis, and the finger mode is on
   * at the start. */
  mobile: bool,
  /** The size unit of the docked tray, as the view reads it: the croquis's
   * rem over 16 px. */
  mutable unit: float,
  /** The paint options, if they show. */
  mutable paintRow: option<Tray.row>,
  /** The paper options, under the paint options. */
  mutable subRow: option<Tray.row>,
  /** The brush options show, under the paint options. */
  mutable brushRow: bool,
  /** The well whose options show, above the other options. */
  mutable wellRow: option<int>,
  /** The copy of the open palette, while it waits for its number. */
  mutable copying: Tray.copying,
  /** The palettes before each copy, reset and clearing since the palette options
   * opened, and those that undo took back: undo and redo work on them while these
   * options show (Anna, 2026-12-28). */
  mutable palettesPast: array<palettes>,
  mutable palettesFuture: array<palettes>,
  /** The paint that the copy on the board took, for a paste. */
  mutable paintKept: option<string>,
  /** The rows of wells that show: 2, 1 or 0, as the settings keep them. */
  wellRows: int,
  /** The size of the board when it shows: its last size, as the settings
   * keep it. */
  boardSize: int,
  /** With `mobile`, the handle closed the board. */
  mutable boardShut: bool,
  /** The help mode, and the cell whose help shows. */
  mutable help: bool,
  mutable helped: option<Tray.cell>,
  /** The window's size in CSS pixels, as the view gives it. */
  mutable window: Tray.size,
  /** The edges of the window that the system covers, as the view gives
   * them: the tray stays inside the rest. */
  mutable insets: Tray.insets,
  /** The finger mode, as the settings keep it, and always on a phone: one finger
   * acts on the tray as the pen. On the page, see `fingerDoes`. */
  finger: bool,
  /** The most tiles of wet paper that lines may make: see `soakBudgetOf`. */
  mutable soakBudget: int,
  /** A message for the person, that the view shows a few seconds: a switch
   * to wet left lines as ink. */
  mutable notice: option<string>,
  /** While the switch to wet runs over frames: its share done, from 0 to 1.
   * The wet option shows it, and the pad takes no stroke meanwhile. */
  mutable soaking: option<float>,
  /** The view runs a function at its next frame: with it, the switch to wet
   * takes some frames, and shows its progress. */
  mutable frames: option<(unit => unit) => unit>,
  /** With `finger`, the drop above a still finger, until it lifts, or above
   * a finger on a ring. */
  mutable fingerDrop: option<drop>,
  /** The board's box in the window, when a host lays it apart from the
   * tray. */
  mutable boardBox: option<Tray.box>,
    mutable settings: Ink.settings,
  /** "light" or "dark", as the host gives it. */
  mutable theme: string,
  /** The shader effects the host asks for: none draws the ink alone. */
  mutable effect: array<Effect.pass>,
  /** Four numbers of the host's, for its own use: every hook of the effect
   * reads them as `u_host`. They are 0 until the host sets them. A new value
   * draws a new frame, and compiles no program again. */
  mutable host: (float, float, float, float),
  /** What the host lays under the ink, if anything. Set it with `lays`. */
  mutable backdrop: option<Backdrop.t>,
  /** The page settings: the desk under everything, and the pages that a
   * pen with no backdrop lays. The host saves them with the pen file. */
  mutable page: Pages.t,
  /** The pages laid under the ink: none with the pages off, or under a
   * backdrop of the host. */
  pages: int,
  /** The ink glazes the page: it multiplies a light page and screens a dark
   * one, so a color over black print keeps the print black. */
  mutable glaze: bool,
  /** The colors the page gives, read by the view. */
  mutable tokens: Ink.tokens,
  /** The colors the page gives for a light paper in a dark theme. */
  mutable paperTokens: Ink.tokens,
  /** There is something to undo, or to redo. */
  mutable undoable: bool,
  mutable redoable: bool,
  /** The eraser is touching, at this pad point. */
  mutable erasing: option<Ink.point>,
  /** With the eraser on, the pen or the mouse hovers over the page here, in CSS pixels
   * of the pane. The view takes it away when it leaves the page. */
  mutable hovering: option<Gesture.spot>,
  mutable gesture: Gesture.state,
  mutable hand: hand,
  /** The last finger gesture was a scroll, a move or a resize: the next tap only clears the selection. */
  mutable tapClears: bool,
  /** The finger's drag so far, in pad units, while it moves or resizes the
   * selection. */
  mutable moved: Gesture.spot,
  /** A drag from empty paper: the finger's loop, in pad units. The strokes
   * it circles are selected. */
  mutable scrub: array<Ink.point>,
  /** Where the finger is now: the loop keeps a point only every few pixels. */
  mutable scrubTip: option<Ink.point>,
  /** The pad glides on after a quick scroll, down the screen at this speed in
   * CSS pixels per ms. */
  mutable glide: option<float>,
  /** What the last pen contact did, for a debug view. */
  mutable outcome: string,
  /** Safari stopped every touch of the page: the pen's hover stopped five
   * times in a row with no contact. The next contact of the pen ends it. */
  mutable touchesFrozen: bool,
  /** The host chooses the theme: the Theme switch shows only then. */
  themeSwitch: bool,
  /** The brush that paints now, by the rules of `Tip`: its lines are paint, over
   * the wet paper and under the vector lines. None for the pen's vector lines,
   * and for the wet paper of the pad. */
  paintsWith: option<Tip.kind>,
  /** The load of a brush that is full, from 0 to 1: 1, or less for a bench,
   * whose lines are too short to empty a full brush. */
  mutable fullLoad: float,
  /** The brush paints the points that came since the last frame: the painter
   * asks it before it draws. */
  brushing: unit => unit,
  /** The GPU that held the paint of the brush goes: the steps of undo that need
   * it go too. */
  forgets: unit => unit,
  /** The paint of the brush in hand goes into the wet paper, as one step. The
   * vector lines stay. Then the function runs. */
  flattens: (unit => unit) => unit,
  /** The pad takes a pointer event. */
  takes: Gesture.event => unit,
  /** A trackpad or a wheel over the page: see `Gesture.rolled`. Nothing moves while
   * the pen or a finger touches the page. */
  rolls: (~at: Gesture.spot, ~way: Gesture.spot, ~by: float) => unit,
  /** The tray takes a pointer event. */
  trays: Tray.event => unit,
  /** The window has this size now: the tray stays inside it. */
  fits: Tray.size => unit,
  /** The glide runs for that many ms. */
  glides: float => unit,
  deletes: unit => unit,
  sets: Ink.settings => unit,
  /** The drawing a file held, or a blank page: it starts a new history. The
   * `paper` is the paint of the file, which replaces all the paint: the pad
   * takes its tiles, so give them to one pad only. The `angle` of the file turns the
   * pad around the middle of the screen, with the switch "rotate" off too. */
  loads: (array<stroke>, ~paper: Wet.t=?, ~angle: float=?) => unit,
  /** A blank page, with bare paper. */
  clears: unit => unit,
  /** The host gives back the paint that `paint` read: it replaces the paint
   * of the paper and starts a new history. */
  soaks: string => unit,
  /** The tilt of the phone, in degrees, as its sensor gives it: above 0
   * when its top is up. With the gravity, a finger's line follows it. */
  tilts: float => unit,
  /** The factor of the tilt on a finger's line now: 1 with no sensor. */
  leans: unit => float,
  /** The view's timer: the finger `id` has stayed down `ms`. With `finger`,
   * a still finger picks a color on dry paper and loads the brush on wet
   * paper. */
  rests: (int, float) => unit,
  /** The picture of the drawing, with `scale` pixels for one pad unit, as
   * `snapshot` gives it: the wet page, or the first screen, with all the ink
   * when some of it is out of it. */
  image: (~scale: float) => promise<option<string>>,
  /** Lays a backdrop under the ink, or takes it away. */
  lays: option<Backdrop.t> => unit,
  /** The items that came or changed, and those that went: their ink follows.
   * The pad reads no other item. */
  changes: Surface.change => unit,
  /** A game runs, or loads: the pencil and the fingers go to it, and the tray
   * does not show. */
  mutable playing: bool,
  /** The region of the preview shows over the drawing: its bar takes the place
   * of the tray. */
  mutable region: option<region>,
  /** The game that runs lets the pen write: the tray shows. */
  mutable writing: bool,
  /** Starts a game on the content and the ink that are there, and answers
   * what stops it. A game changes only looks and the view: after the stop,
   * all is as before. A second game stops the first. `engine` makes the
   * world: `EpurePhysics.Engine.loads`. The engine loads with the first game,
   * so `game` is called a moment later. */
  plays: (Game.game<stroke>, ~engine: Game.engine) => unit => unit,
  /** The host sets the page settings, as a file holds them, or only the
   * desk color: "#rrggbbaa", or "" for the theme's ground. The pad does not
   * tell them back. */
  setsPage: Pages.t => unit,
  setsDesk: string => unit,
  /** The mounted painter draws a shot and answers its PNG as base64. */
  mutable shoots: option<shot => option<string>>,
  /** The mounted painter reads the color the screen shows at a point of the
   * window, as "#rrggbbaa": the eyedropper takes it. The lift asks for an
   * `exact` read. The disc does not: the painter may answer the last color
   * it read, and then calls `resamples` at its next frame. */
  mutable samples: option<(Gesture.spot, ~exact: bool) => option<string>>,
  /** The color under the disc of the eyedropper. */
  mutable under: option<string>,
  /** The mounted painter draws the paint and the ink of a box of whole pad
   * units, from (x, y), at the sharpness of the screen, on a clear ground.
   * With `finger`, the switch to wet soaks that picture. With `only`, the
   * picture holds the paint and these strokes alone, and with `alone`, no
   * paint. The paint comes without the dry lines over it. `fresh` says if the
   * paint of the brush in hand comes too. */
  mutable rasters: option<
    (~x: int, ~y: int, ~columns: int, ~rows: int, ~only: option<array<string>>, ~alone: bool, ~fresh: bool) => option<Wet.raster>,
  >,
  /** The disc reads the color under it again. */
  resamples: unit => unit,
  /** A picture of a rectangle of the pad, given in pad units: the paper, the
   * backdrop, the paint and the ink as on screen, with no effect. `scale` is
   * the pixels for one pad unit. The answer is a PNG as base64 with no
   * `data:` prefix, or nothing when no painter is mounted, the rectangle is
   * empty or the GPU refuses the size. With no backdrop, the ink is on a
   * transparent ground. */
  snapshot: (
    ~x: float,
    ~y: float,
    ~width: float,
    ~height: float,
    ~scale: float,
  ) => promise<option<string>>,
}

/** Strokes this close, in pad units, are one ink group. lea reads it to
 * find the groups. */
let gap = 12.

/** The delete cross sits on a frame this far outside the selection's box,
 * and its middle stays this far inside the pane, in CSS pixels. */
let crossGap = 24.
let crossInset = 24.

/** The frame stands this far outside the selection's box, in CSS pixels. */
let frameMargin = 8.

/** A touch this close to the frame's top left corner, in CSS pixels,
 * resizes the selection. */
let handleReach = 24.

/** A resize keeps at least this part of the selection's size. */
let smallest = 0.05

/** A glide starts above this speed, and stops below `slowest`, in CSS
 * pixels per ms. */
let fastest = 0.2
let slowest = 0.02

/** A glide loses speed by a factor of e in this many ms, as iOS does. */
let friction = 325.

let origin: Gesture.view = {x: 0., y: 0., zoom: 1.}

/** The defaults, with what was saved over them: an older pad may lack a
 * setting. */
let merged: (
  Ink.settings,
  Ink.settings,
) => Ink.settings = %raw(`(defaults, saved) => ({...defaults, ...saved})`)

external json: 'a => JSON.t = "%identity"
external cast: JSON.t => 'a = "%identity"

/** The settings a host saved, as JSON: a missing or wrong setting reads as
 * its default. */
let read = (saved: JSON.t): Ink.settings =>
  switch saved {
  | Object(_) =>
    let settings = merged(Ink.defaults, saved->cast)
    {
      ...settings,
      eraser: Ink.readEraser(json(settings.eraser)),
      eraserOpacity: Ink.readEraserOpacity(json(settings.eraserOpacity)),
      tool: Ink.readTool(json(settings.tool)),
      gravity: json(settings.gravity) == JSON.Boolean(true),
      rotate: json(settings.rotate) == JSON.Boolean(true),
      screenWidth: json(settings.screenWidth) == JSON.Boolean(true),
      color: Tray.isColor(settings.color) ? settings.color : Tray.text,
      palette: settings.palette >= 0 && settings.palette < Tray.numbers ? settings.palette : 0,
      palettes: Tray.readPalettes(json(settings.palettes)),
      boards: switch json(settings.boards) {
      | Array(all) =>
        all
        ->Array.slice(~start=0, ~end=Tray.numbers)
        ->Array.map(one =>
          switch one {
          | String(text) => text
          | _ => ""
          }
        )
      | _ => []
      },
      picker: Tray.pickers->Array.includes(settings.picker) ? settings.picker : "R",
      drop: Tray.drops->Array.includes(settings.drop) ? settings.drop : "half",
      mix: Mix.known(settings.mix) ? settings.mix : Mix.over,
      brushShape: Tune.known(Shape, json(settings.brushShape)->JSON.Decode.float->Option.getOr(-1.), ~default=Tune.shape),
      brushFill: Tune.known(Fill, json(settings.brushFill)->JSON.Decode.float->Option.getOr(-1.), ~default=Tune.fill),
      brushPick: Tune.known(Pick, json(settings.brushPick)->JSON.Decode.float->Option.getOr(-1.), ~default=Tune.pick),
      brushForm: Ink.readForm(json(settings.brushForm)),
      brushAngle: Ink.readAngle(json(settings.brushAngle)),
      paper: settings.paper == "wet" ? "wet" : "strokes",
      brushName: Tip.names->Array.includes(settings.brushName) ? settings.brushName : "gouache",
      brushOn: json(settings.brushOn) == JSON.Boolean(true),
      finger: json(settings.finger) == JSON.Boolean(true),
      penMet: json(settings.penMet) == JSON.Boolean(true),
      zoomChosen: json(settings.zoomChosen) == JSON.Boolean(true),
      zoomWell: json(settings.zoomWell) == JSON.Boolean(true),
      // The board was a palette once: a saved board reads as an open board.
      boardOpen: json(settings.boardOpen) == JSON.Boolean(true) || settings.picker == "B",
      rows: [0, 1, 2]->Array.includes(settings.rows) ? settings.rows : -1,
      boardSize: switch json(settings.boardSize) {
      | Number(size) if size >= 1. => Float.toInt(size)
      | _ => 0
      },
    }
  | _ => Ink.defaults
  }

/** The wells and the place of the tray that a host saved with the
 * settings: a pad saved before the tray reads as the first tray. */
let readTray = (saved: option<JSON.t>): (array<option<Tray.well>>, option<Ink.place>) =>
  switch saved {
  | Some(Object(fields)) => (
      {
        let wells = fields->Dict.get("wells")->Option.mapOr(Tray.first(), Tray.readWells)
        fields->Dict.get("picker") == Some(String("T")) ? Tray.teachers(wells) : wells
      },
      fields->Dict.get("tray")->Option.flatMap(Tray.readPlace),
    )
  | _ => (Tray.first(), None)
  }

/** Whether the tray was hidden when the host saved the settings. A pad with
 * no saved choice starts hidden: a host that loads its settings after the
 * first render then shows the tray once, with no blink. */
let readHidden = (saved: option<JSON.t>) =>
  switch saved {
  | Some(Object(fields)) => fields->Dict.get("trayHidden") != Some(Boolean(false))
  | _ => true
  }

/** The board of paint that a host saved with the settings: a pad saved
 * before the board reads as an empty board. */
let readBoard = (saved: option<JSON.t>): Board.t =>
  switch saved {
  | Some(Object(fields)) =>
    switch fields->Dict.get("board") {
    | Some(String(text)) => Board.decode(text)
    | _ => Board.make()
    }
  | _ => Board.make()
  }

let savingAll: (
  Ink.settings,
  array<option<Tray.well>>,
  option<Ink.place>,
  bool,
  option<string>,
) => JSON.t = %raw(`(settings, wells, tray, trayHidden, board) => ({...settings, boards: [...settings.boards], palettes: settings.palettes.map(one => one.map(well => (well ? {...well} : null))), wells: wells.map(well => (well ? {...well} : null)), tray: tray ? {...tray} : null, trayHidden, ...(board === undefined ? {} : {board})})`)

/** What the host saves: the settings, with the wells, the place of the
 * tray and whether it is hidden, and the paint of the board when it is
 * given. The eraser saves as the pen, as `read` reads it: a host that
 * compares what it saved with the pad then sees no change while the pen
 * erases. */
let saving = (settings: Ink.settings, wells, tray, ~hidden=false, ~board: option<Board.t>=?) =>
  savingAll(
    {...settings, tool: settings.tool == "eraser" ? "ink" : settings.tool},
    wells,
    tray,
    hidden,
    board->Option.map(Board.encode),
  )

/** The saved fields that belong to the device: what changes all the time
 * (what the pen holds now, its tool), the device's own setup (the finger
 * and zoom switches, the gravity of its sensor) and the place of the tray.
 * The other fields, what stays once the tray is set up (the wells, the
 * board, the picker, the hand, the rows, the size of the board, the drop,
 * the paper, the eraser's width and opacity), are the same on each device of a person. */
let deviceFields = [
  "color",
  "width",
  "opacity",
  "pressure",
  "gravity",
  "rotate",
  "mix",
  "brushShape",
  "brushFill",
  "brushPick",
  "brushForm",
  "brushAngle",
  "brushName",
  "brushOn",
  "screenWidth",
  "tool",
  "finger",
  "penMet",
  "zoomChosen",
  "zoomWell",
  "boardOpen",
  "tray",
  "trayHidden",
]

let fieldsWhere = (saved: JSON.t, keeps): JSON.t =>
  switch saved {
  | Object(fields) =>
    Object(fields->Dict.toArray->Array.filter(((name, _)) => keeps(name))->Dict.fromArray)
  | _ => Object(Dict.make())
  }

/** The part of what `onSettings` gives that a host keeps on the device, and
 * does not send. */
let deviceOf = (saved: JSON.t) => saved->fieldsWhere(name => deviceFields->Array.includes(name))

/** The part that a host can send to the other devices. */
let sharedOf = (saved: JSON.t) => saved->fieldsWhere(name => !(deviceFields->Array.includes(name)))

/** The two parts as one, as `make` takes it. */
let joined = (~device: JSON.t, ~shared: JSON.t): JSON.t =>
  switch (deviceOf(device), sharedOf(shared)) {
  | (Object(device), Object(shared)) =>
    Object([...shared->Dict.toArray, ...device->Dict.toArray]->Dict.fromArray)
  | (device, _) => device
  }

let spotOf = (point: Ink.point): Gesture.spot => {x: point.x, y: point.y}

let brushOf = (stroke: stroke) => stroke.brush->Option.getOr(Brush.pen)

/** The place of the stroke's mixing mode in `Mix.modes`: 0 covers what is under it, as
 * a mode that this pen does not know. */
let modeOf = (stroke: stroke) => stroke.mix->Option.mapOr(0, Mix.indexOf)

/** The stroke with this mode. It is the same when it has it already. */
let mixed = (stroke: stroke, mix: string) =>
  Mix.indexOf(mix) == modeOf(stroke) ? stroke : {...stroke, mix: ?(mix == Mix.over ? None : Some(mix))}

let widthOf = (stroke: stroke, settings: Ink.settings) => stroke.width->Option.getOr(settings.width)

/** A stroke's line: what was fitted when it was drawn, or a first fit of its
 * pen points, at zoom 1: the zoom where it was drawn is not known. */
let lineOf = (stroke: stroke, settings: Ink.settings) =>
  switch stroke.line {
  | Some(line) => line
  | None => Brush.line(brushOf(stroke), stroke.raw, settings, ~zoom=1., ~width=widthOf(stroke, settings))
  }

let isArea = (stroke: stroke) => stroke.area != None

@val external freeze: 'a => 'a = "Object.freeze"

/** How the ink meets the pages of a backdrop with the glaze: the strokes are
 * laid together, then the whole ink multiplies a light page or screens a
 * dark one, once. Around the pages it covers: see `pagesIn`. None when the
 * ink is drawn straight on the canvas. */
let glazes = (pad: t): option<Effect.blend> =>
  switch (pad.backdrop, pad.glaze, pad.theme) {
  | (Some(_), true, "dark") => Some(Screen)
  | (Some(_), true, _) => Some(Multiply)
  | _ => None
  }

/** A stroke is only ever replaced whole. The pad keeps its strokes in a
 * frozen array, so tilia tracks the array and gives the strokes back as they
 * are, with no proxy over their points. */
let stores = (pad: t, strokes: array<stroke>) => pad.strokes = freeze(strokes->Array.copy)

/** What the pad keeps, with the pile on the strokes of now. The host may
 * have given a new list: then each step of the history that tells only its
 * own change becomes a whole list, since the ranks of its strokes are gone. */
let owned = (pad: t): kept => {
  let kept = pad.box.kept
  let {pile, ink} = kept
  let strokes = pad.strokes
  if strokes == [] && pile.list == [] {
    kept.mine = strokes
  } else if strokes !== kept.mine && !kept.writes {
    kept.mine = strokes
    let strokes = strokes->Array.copy
    let wholes = (moments: array<moment>) =>
      if (
        moments->Array.some(({way}) =>
          switch way {
          | Local(_) => true
          | Whole(_) => false
          }
        )
      ) {
        let copy = {
          ...pile,
          ranks: Map.fromIterator(pile.ranks->Map.entries),
          ids: Map.fromIterator(pile.ids->Map.entries),
        }
        let list = ref(pile.list)
        let last = moments->Array.length - 1
        moments
        ->Array.mapWithIndex((_, index) => {
          let moment = moments->Array.getUnsafe(last - index)
          switch moment.way {
          | Whole(whole) => {
              list := whole
              moment
            }
          | Local(changes) => {
              let next = list.contents->Array.copy
              Pile.puts(copy, next, changes)
              list := freeze(next)
              {...moment, way: Whole(list.contents)}
            }
          }
        })
        ->Array.toReversed
      } else {
        moments
      }
    kept.past = wholes(kept.past)
    kept.future = wholes(kept.future)
    Pile.adopts(pile, strokes)
    let gone =
      ink.holds->Map.keys->Array.fromIterator->Array.filter(id => Pile.find(pile, id) == None)
    if gone != [] {
      ignore(ink->Surface.remove(gone))
    }
  }
  kept
}

// Where the ink is. A stroke keeps its points as they were written, and its
// tile moves them.

let nowhere: Surface.place = {x: 0., y: 0., stretch: 1.}

let placeOf = (pad: t, stroke: stroke) =>
  pad.box.kept.ink->Surface.shown(stroke.id)->Option.getOr(nowhere)

let movedPoint = (point: Ink.point, at: Surface.place) => {
  ...point,
  x: point.x *. at.stretch +. at.x,
  y: point.y +. at.y,
}

let movedCut = (cut: Ink.cut, moves): Ink.cut => {...cut, a: moves(cut.a), b: moves(cut.b)}

/** A stroke at a place. */
let movedTo = (stroke: stroke, at: Surface.place) =>
  if at == nowhere {
    stroke
  } else {
    let moves = point => movedPoint(point, at)
    {
      ...stroke,
      raw: stroke.raw->Array.map(moves),
      line: ?(
        stroke.line->Option.map((line): Ink.line =>
          switch line {
          | Single(one) => Single(moves(one))
          | Straight(points) => Straight(points->Array.map(moves))
          | Bezier(curves) =>
            Bezier(
              curves->Array.map(c => {
                ...c,
                p0: moves(c.p0),
                c1: moves(c.c1),
                c2: moves(c.c2),
                p3: moves(c.p3),
              }),
            )
          }
        )
      ),
      area: ?stroke.area->Option.map(cuts => cuts->Array.map(cut => movedCut(cut, moves))),
      cuts: ?stroke.cuts->Option.map(cuts => cuts->Array.map(cut => movedCut(cut, moves))),
    }
  }

let shownStroke = (pad: t, stroke) => movedTo(stroke, placeOf(pad, stroke))

/** The strokes where they are now: for a file, or an export. Without items,
 * they are the pad's own. */
let shown = (pad: t) =>
  pad.box.kept.ink.holds->Map.size == 0
    ? pad.strokes
    : pad.strokes->Array.map(stroke => shownStroke(pad, stroke))

/** The ink of an item that went shows this much of its color. */
let faded = 0.35

/** A stroke with no width of its own is found as if it were this wide. */
let widest = 64.

/** The box of a stroke's ink as it was written: it holds all its ink, and may
 * be a little larger. */
let inkBox = (stroke: stroke): Ink.bounds => {
  let raw = stroke.raw->Array.reduce(Ink.empty, Ink.spread)
  if stroke.area != None {
    raw
  } else {
    let line = stroke.line->Option.mapOr(raw, Ink.lineBox)
    let half =
      stroke.width->Option.getOr(widest) /. 2. *.
        (stroke.pressure == Some(true) ? Ink.hardest : stroke.gravity == Some(true) ? Ink.uphill : 1.)
    {
      left: Math.min(raw.left, line.left) -. half,
      top: Math.min(raw.top, line.top) -. half,
      right: Math.max(raw.right, line.right) +. half,
      bottom: Math.max(raw.bottom, line.bottom) +. half,
    }
  }
}

/** The index and the pages, after the last changes of the strokes and of the
 * tiles. */
let indexed = (pad: t) => {
  let kept = owned(pad)
  let {pile, ink, index, pages, pageOf} = kept
  let placeOf = id => ink->Tiles.placeOf(id)
  let counts = (page, by) =>
    switch pages->Map.get(page)->Option.getOr(0) + by {
    | 0 => ignore(pages->Map.delete(page))
    | count => pages->Map.set(page, count)
    }
  let leaves = stroke => {
    Index.removes(index, stroke, ~placeOf)
    pageOf->Map.get(stroke)->Option.forEach(page => counts(page, -1))
    ignore(pageOf->Map.delete(stroke))
  }
  let enters = stroke => {
    let box = inkBox(stroke)
    switch ink->Tiles.holdOf(stroke.id) {
    | None => Index.adds(index, stroke, box, ~placeOf)
    | Some({tile, dx, dy, stretch}) =>
      Index.adds(
        index,
        stroke,
        {
          left: box.left *. stretch +. dx,
          top: box.top +. dy,
          right: box.right *. stretch +. dx,
          bottom: box.bottom +. dy,
        },
        ~tile,
        ~placeOf,
      )
    }
  }
  let visits = stroke =>
    switch (Pile.rankOf(pile, stroke), pageOf->Map.has(stroke)) {
    | (None, _) => leaves(stroke)
    | (Some(_), true) => ()
    | (Some(_), false) => {
        enters(stroke)
        let page = Pages.pageOf(stroke.raw)
        pageOf->Map.set(stroke, page)
        counts(page, 1)
      }
    }
  switch Pile.touched(pile, ~since=kept.read) {
  | Some(strokes) => strokes->Set.forEach(visits)
  | None => {
      pageOf->Map.keys->Array.fromIterator->Array.forEach(visits)
      pile.list->Array.forEach(visits)
    }
  }
  kept.read = Pile.count(pile)
  switch ink.log->Log.news(~since=kept.readTiles) {
  | Some(news) => {
      Set.fromArray(news->Array.flatMap(one => one.strokes))->Set.forEach(id =>
        Pile.find(pile, id)->Option.forEach(enters)
      )
      Set.fromArray(news->Array.flatMap(one => one.tiles))->Set.forEach(id =>
        Index.moves(index, id, ~at=placeOf(id))
      )
    }
  | None => pile.list->Array.forEach(enters)
  }
  kept.readTiles = Log.count(ink.log)
  kept
}

/** The strokes whose ink may meet a zone of the pad. */
let strokesIn = (pad: t, zone: Ink.bounds) => {
  let {ink, index} = indexed(pad)
  Index.search(index, zone, ~placeOf=id => ink->Tiles.placeOf(id))
}

/** Strokes in the order of the pad. */
let inOrder = (pad: t, strokes: array<stroke>) => {
  let {pile} = owned(pad)
  let rank = stroke => Pile.rankOf(pile, stroke)->Option.getOr(0.)
  strokes->Array.toSorted((a, b) => rank(a) -. rank(b))
}

let selected = (pad: t) => {
  let {pile} = owned(pad)
  inOrder(pad, pad.selection->Array.filterMap(id => Pile.find(pile, id)))
}

/** The live stroke is frozen for the same reason: the pen pushes its points
 * and its curves grow, and `points` tells of each new point. */
let living = (stroke: stroke) => freeze(stroke)

/** The point is inside the loop (ray casting): the loop closes from its
 * last point back to its first. */
let inside = (loop: array<Ink.point>, point: Ink.point) => {
  let count = loop->Array.length
  let within = ref(false)
  for index in 0 to count - 1 {
    let a = loop->Array.getUnsafe(index)
    let b = loop->Array.getUnsafe(index == 0 ? count - 1 : index - 1)
    if (
      a.y > point.y != (b.y > point.y) &&
        point.x < (b.x -. a.x) *. (point.y -. a.y) /. (b.y -. a.y) +. a.x
    ) {
      within := !within.contents
    }
  }
  within.contents
}

/** At most this many points of a stroke are tested against a loop. */
let tested = 16

/** A stroke is circled when at least half of its points are inside the
 * loop: its box must touch the loop's box, and a sample of its points is
 * tested, so a long stroke costs no more than a short one. */
let circled = (loop: array<Ink.point>, raw: array<Ink.point>, ~box=Ink.bounds(loop)) =>
  loop->Array.length >= 3 &&
  raw->Array.length > 0 &&
  Ink.near(box, Ink.bounds(raw), 0.) && {
    let count = raw->Array.length
    let sample =
      count <= tested
        ? raw
        : Array.fromInitializer(~length=tested, index =>
            raw->Array.getUnsafe(index * (count - 1) / (tested - 1))
          )
    Int.toFloat(sample->Array.filter(point => inside(loop, point))->Array.length) >=
    Int.toFloat(sample->Array.length) /. 2.
  }

/** The box around the selected strokes, before a move or a resize. */
let selectionBoxOf = (pad: t) => {
  // The frame follows the items: it reads the count of their moves.
  switch pad.placed < 0 ? [] : selected(pad) {
  | [] => None
  | selected => Some(selected->Array.flatMap(stroke => shownStroke(pad, stroke).raw)->Ink.bounds)
  }
}

/** The shift of the selection under the finger. A resize keeps the bottom
 * right corner of the box in place and its proportions: the drag counts
 * along the box's diagonal. */
let shiftOf = (pad: t): Ink.shift =>
  switch (pad.hand, pad.selectionBox) {
  | (Moving, _) => {...Ink.noShift, offset: {x: pad.moved.x, y: pad.moved.y}}
  | (Sizing, Some(box)) => {
      let w = box.right -. box.left
      let h = box.bottom -. box.top
      let diagonal = w *. w +. h *. h
      let k =
        diagonal > 0.
          ? Math.max(smallest, 1. -. (pad.moved.x *. w +. pad.moved.y *. h) /. diagonal)
          : 1.
      {...Ink.noShift, anchor: {x: box.right, y: box.bottom}, k}
    }
  | _ => Ink.noShift
  }

/** The touch is on the handle at the top left corner of the selection's
 * frame. A touch inside the box moves the selection, so a small selection
 * still moves. */
let onHandle = (pad: t, at: Gesture.spot) =>
  switch pad.selectionBox {
  | Some(box) => {
      let zoom = pad.view.zoom
      let margin = frameMargin /. zoom
      let inside = at.x >= box.left && at.x <= box.right && at.y >= box.top && at.y <= box.bottom
      !inside &&
      Math.hypot(at.x -. (box.left -. margin), at.y -. (box.top -. margin)) <= handleReach /. zoom
    }
  | None => false
  }

/** At a bottom corner of a frame around the selection's box: the right one
 * for a right hand, the left one for a left hand. The corner turns with the
 * paper, as the frame does. Its middle stays inside the pane. */
let crossOf = (pad: t) =>
  switch pad.selectionBox {
  | Some(box) => {
      let {view, pane} = pad
      let box = Ink.shiftedBox(box, shiftOf(pad))
      let gap = crossGap /. view.zoom
      let {x, y} = View.toScreen(
        view,
        {x: pad.settings.hand == "left" ? box.left -. gap : box.right +. gap, y: box.bottom +. gap},
      )
      let within = (value, low, high) => Math.max(low, Math.min(value, high))
      Some({
        Gesture.x: within(x, crossInset, pane.width -. crossInset),
        y: within(y, crossInset, pane.height -. crossInset),
      })
    }
  | _ => None
  }

/** The strokes the loop circles, in their order. */
let circles = (pad: t) => {
  // A plain copy: through tilia's proxy, each read of a point is slow, and
  // the test reads the loop once for each sampled point of each stroke.
  let loop = pad.scrub->Array.map((point): Ink.point => {x: point.x, y: point.y, p: point.p})
  let box = Ink.bounds(loop)
  let {pile, ink} = owned(pad)
  let holds = stroke => circled(loop, shownStroke(pad, stroke).raw, ~box)

  // A loop takes the parts of a cut stroke together: all of them, when it
  // circles at least half of their points.
  let partsOf = (stroke: stroke) =>
    ink
    ->Tiles.holdOf(stroke.id)
    ->Option.mapOr([stroke], hold =>
      ink.pens->Tiles.listed(hold.pen)->Array.filterMap(id => Pile.find(pile, id))
    )
  let points = strokes =>
    strokes->Array.reduce(0, (sum, stroke: stroke) => sum + stroke.raw->Array.length)
  let found = Set.make()
  let seen = Set.make()
  strokesIn(pad, box)->Array.forEach(stroke =>
    if !(seen->Set.has(stroke)) {
      let parts = partsOf(stroke)
      parts->Array.forEach(part => seen->Set.add(part))
      if 2 * points(parts->Array.filter(holds)) >= points(parts) && parts->Array.some(holds) {
        parts->Array.forEach(part => found->Set.add(part))
      }
    }
  )
  inOrder(pad, Set.values(found)->Array.fromIterator)->Array.map(stroke => stroke.id)
}

/** The loop keeps a point only this far from the last one, in CSS pixels. */
let step = 4.

/** The eyedropper finds a line this far past its edge, in CSS pixels. */
let pickReach = 4.

/** A point of the window as a point of the pad. */
let padPointOf = (pad: t, at: Gesture.spot): Ink.point => {
  let {x, y} = View.toPad(pad.view, {x: at.x -. pad.paneAt.x, y: at.y -. pad.paneAt.y})
  {x, y, p: 1.}
}

/** The topmost stroke under a point of the window: a paint area that holds
 * it, or a line that passes within its half width of it. Only the strokes
 * whose boxes meet the point are measured. */
let strokeAt = (pad: t, at: Gesture.spot) => {
  let point = padPointOf(pad, at)
  let reach = pickReach /. pad.view.zoom
  let under = (stroke: stroke) =>
    switch (stroke.area, stroke.raw) {
    | (Some(_), raw) => inside(raw, point)
    // The eraser took the ink here.
    | _ if stroke.cuts->Option.mapOr(false, cuts =>
        cuts->Array.some(cut => Ink.toSegment(point, cut.a, cut.b) < cut.width /. 2.)
      ) => false
    | (None, [one]) => Ink.distance(point, one) < widthOf(stroke, pad.settings) /. 2. +. reach
    | (None, raw) =>
      raw->Array.someWithIndex((q, index) =>
        index > 0 &&
          Ink.toSegment(point, raw->Array.getUnsafe(index - 1), q) <
          widthOf(stroke, pad.settings) /. 2. +. reach
      )
    }
  inOrder(
    pad,
    strokesIn(
      pad,
      {
        left: point.x -. reach,
        top: point.y -. reach,
        right: point.x +. reach,
        bottom: point.y +. reach,
      },
    ),
  )->Array.findLast(stroke => under(shownStroke(pad, stroke)))
}

// The eraser.

let lengthOf = (points: array<Ink.point>) =>
  points->Array.reduceWithIndex(0., (sum, point, index) =>
    index == 0 ? sum : sum +. Ink.distance(points->Array.getUnsafe(index - 1), point)
  )

/** A value at a distance along a line, between the two places around it. */
let valueAlong = (alongs: array<float>, values: array<float>, ~none: float) => {
  let n = alongs->Array.length
  along =>
    if n == 0 {
      none
    } else {
      // The last point at or before the distance, by a binary search.
      let low = ref(0)
      let high = ref(n - 1)
      while low.contents < high.contents {
        let middle = (low.contents + high.contents + 1) / 2
        if alongs->Array.getUnsafe(middle) <= along {
          low := middle
        } else {
          high := middle - 1
        }
      }
      let i = low.contents
      switch (alongs[i + 1], values[i + 1]) {
      | (Some(next), Some(later)) if next > alongs->Array.getUnsafe(i) => {
          let k = (along -. alongs->Array.getUnsafe(i)) /. (next -. alongs->Array.getUnsafe(i))
          let earlier = values->Array.getUnsafe(i)
          earlier +. (later -. earlier) *. Math.max(0., Math.min(1., k))
        }
      | _ => values->Array.getUnsafe(i)
      }
    }
}

/** A value of the raw points, one for each, at a distance along them,
 * between the two points around it. */
let alongOf = (raw: array<Ink.point>, values: array<float>, ~none: float) => {
  let alongs = []
  raw->Array.forEachWithIndex((point, index) => {
    let along = switch raw[index - 1] {
    | Some(before) if index > 0 =>
      alongs->Array.at(-1)->Option.getOr(0.) +. Math.hypot(point.x -. before.x, point.y -. before.y)
    | _ => 0.
    }
    alongs->Array.push(along)
  })
  valueAlong(alongs, values, ~none)
}

/** The half width at a distance along the stroke, when the pen drew it with
 * the pressure, or a finger with the gravity: each point keeps its factor. */
let pressedOf = (stroke: stroke, ~half, ~normal) =>
  if stroke.widths != None {
    let factor = alongOf(stroke.raw, stroke.widths->Option.getOr([]), ~none=1.)
    Some(along => half *. factor(along))
  } else if stroke.gravity == Some(true) {
    let factor = switch stroke.line {
    // The ends of the curves keep the factors: they are exact there.
    | Some(Bezier(curves)) if curves != [] =>
      let alongs = [0.]
      curves->Array.forEachWithIndex((c, index) => alongs->Array.push(alongs->Array.getUnsafe(index) +. Curve.length(c)))
      valueAlong(alongs, [(curves->Array.getUnsafe(0)).p0.p, ...curves->Array.map(c => c.p3.p)], ~none=1.)
    | _ => alongOf(stroke.raw, stroke.raw->Array.map(point => point.p), ~none=1.)
    }
    // What the eraser leaves can be thinner than a tilt makes it.
    Some(along => half *. Ink.clamp(factor(along), 0., Ink.uphill))
  } else if stroke.pressure == Some(true) {
    let pressure = alongOf(stroke.raw, Ink.felt(stroke.raw), ~none=normal)
    Some(along => Ink.pressed(half, pressure(along), ~normal))
  } else {
    None
  }

/** The factor of the width at each raw point of a line that the pressure drew. */
let widthsOf = (stroke: stroke, settings: Ink.settings) =>
  if stroke.widths != None || stroke.pressure != Some(true) {
    stroke.widths
  } else {
    Some(Ink.felt(stroke.raw)->Array.map(p => Ink.pressed(1., p, ~normal=settings.normal)))
  }

/** The curves of a line as the GPU draws them: cut where the width of the pressure or of the
 * tilt does not go straight. Only the drawing has these cuts. */
let drawnOf = (line: Ink.line, halfAt: option<float => float>) => {
  let curves = Curve.ofLine(line)
  halfAt->Option.mapOr(curves, halfAt => Curve.widened(curves, ~halfAt))
}

/** The paths of the lines that the eraser came near, each made once: a stroke never changes. */
let carved: WeakMap.t<stroke, Carve.path> = WeakMap.make()

/** A line as the circles that it sweeps, on its own curves, with the width of the pressure or
 * the tilt at the ends of each. */
let pathOf = (stroke: stroke, settings: Ink.settings) =>
  switch carved->WeakMap.get(stroke) {
  | Some(path) => path
  | None => {
      let half = widthOf(stroke, settings) /. 2.
      let pressed = pressedOf(stroke, ~half, ~normal=settings.normal)
      let halfAt = pressed->Option.getOr(_ => half)
      let timeAt = alongOf(stroke.raw, stroke.raw->Array.map(point => point.t->Option.getOr(0.)), ~none=0.)
      let timed = stroke.raw->Array.some(point => point.t != None)
      let spotAt = (point: Ink.point, along, bend): Carve.spot => {
        x: point.x,
        y: point.y,
        r: halfAt(along),
        t: ?(timed ? Some(timeAt(along)) : None),
        ?bend,
      }
      // The curves as the GPU draws them, with its widths at their ends.
      let curves = drawnOf(lineOf(stroke, settings), pressed)
      let along = ref(0.)
      let path = curves->Array.get(0)->Option.mapOr([], c => [spotAt(c.p0, 0., None)])
      curves->Array.forEach(c => {
        along := along.contents +. Curve.length(c)
        let {c1, c2} = Curve.straight(c.p0, c.p3)
        let off = Ink.distance(c1, c.c1) +. Ink.distance(c2, c.c2)
        let bend: option<Carve.bend> = off < 1e-5 ? None : Some({ax: c.c1.x, ay: c.c1.y, bx: c.c2.x, by: c.c2.y})
        path->Array.push(spotAt(c.p3, along.contents, bend))
      })
      carved->WeakMap.set(stroke, path)->ignore
      path
    }
  }

/** A line with this path: its curves keep their widths at their ends. */
let withPath = (stroke: stroke, path: Carve.path, settings: Ink.settings) => {
  let half = widthOf(stroke, settings) /. 2.
  let points = path->Array.map(({x, y, r, ?t}): Ink.point => {x, y, p: half > 0. ? r /. half : 1., ?t})
  let curveTo = (a: Ink.point, b: Ink.point, bend: option<Carve.bend>): Ink.cubic => {
    let c = Curve.straight(a, b)
    switch bend {
    | None => {...c, p0: a, p3: b}
    | Some({ax, ay, bx, by}) => {...c, p0: a, c1: {x: ax, y: ay, p: 1.}, c2: {x: bx, y: by, p: 1.}, p3: b}
    }
  }
  let line: Ink.line = switch points {
  // A dot has two points on one place.
  | [one] => Straight([one, one])
  // A part with no curve is shorter as its points.
  | points if path->Array.every(spot => spot.bend == None) => Straight(points)
  | points =>
    Bezier(
      points
      ->Array.slice(~start=1)
      ->Array.mapWithIndex((b, index) =>
        curveTo(points->Array.getUnsafe(index), b, (path->Array.getUnsafe(index + 1)).bend)
      ),
    )
  }
  {...stroke, raw: Ink.along(line), line, pressure: ?None, gravity: true, widths: ?None}
}

let carveSpot = (point: Ink.point): Carve.spot => {x: point.x, y: point.y, r: 0.}

let bandOf = ({a, b, width}: Ink.cut): Carve.band => {from: carveSpot(a), to: carveSpot(b), radius: width /. 2.}

/** The cuts with one more. The moves of the eraser along one straight way are one cut. */
let withCut = (cuts: array<Ink.cut>, cut: Ink.cut) =>
  switch cuts->Array.at(-1) {
  | Some(last)
    if last.width == cut.width &&
    last.b.x == cut.a.x &&
    last.b.y == cut.a.y &&
    Ink.toSegment(last.b, last.a, cut.b) < 0.002 *. cut.width &&
    Ink.distance(last.a, cut.b) >= Ink.distance(last.a, last.b) =>
    [...cuts->Array.slice(~start=0, ~end=-1), {...last, b: cut.b}]
  | _ => [...cuts, cut]
  }

/** The eraser, from a to b at this width: a paint area and a line remember the cut. */
let cuts = (stroke: stroke, a: Ink.point, b: Ink.point, width: float, settings: Ink.settings) => {
  let cut: Ink.cut = {a, b, width}
  switch stroke.area {
  | Some(area) =>
    let reach = width /. 2.
    if (
      inside(stroke.raw, a) ||
      inside(stroke.raw, b) ||
      stroke.raw->Array.some(point => Ink.toSegment(point, a, b) < reach)
    ) {
      {...stroke, area: [...area, cut]}
    } else {
      stroke
    }
  | None =>
    Carve.touches(pathOf(stroke, settings), bandOf(cut))
      ? {...stroke, cuts: withCut(stroke.cuts->Option.getOr([]), cut)}
      : stroke
  }
}

/** The parts of a line that still show, each a line of its own with the cuts that touch it. A
 * line that holds together stays the same stroke: see `Carve`. */
let splitLine = (stroke: stroke, settings: Ink.settings, ~pieceId) =>
  switch (stroke.area, stroke.cuts) {
  | (None, Some(cuts)) =>
    Carve.parts(pathOf(stroke, settings), cuts->Array.map(bandOf))->Option.mapOr([stroke], parts =>
      parts->Array.map(path => {
        let left = cuts->Array.filter(cut => Carve.touches(path, bandOf(cut)))
        {...withPath(stroke, path, settings), id: pieceId(), cuts: ?(left == [] ? None : Some(left))}
      })
    )
  | _ => [stroke]
  }

let flipped = (value, a, b) => value == a ? b : a

/** The family and the palette of the Teacher colors. */
let teacher = (0, 1)

let teacherPalette = () => {
  let (family, palette) = teacher
  (Palette.families->Array.getUnsafe(family)).palettes->Array.getUnsafe(palette)
}

/** The host lays images under the ink, such as the pages of a PDF. */
let holdsPdf = (pad: t) =>
  pad.backdrop->Option.mapOr(false, ({tiles, ?ground}) =>
    tiles->Array.length > 0 || ground->Option.mapOr(false, ground => ground->Array.length > 0)
  )

/** The desk color: the host's paper when it lays one, or the pen's desk.
 * "" is the theme's ground. */
let deskOf = (pad: t) => pad.backdrop->Option.mapOr(pad.page.desk, backdrop => backdrop.paper)

let themeOfColor = (color: string) => Color.isDark(color) ? "dark" : "light"

/** The theme under the lines to the items: the desk's, or the pad's over
 * images and on the theme's ground. */
let linkTheme = (pad: t) =>
  switch holdsPdf(pad) ? "" : deskOf(pad) {
  | "" => pad.theme
  | desk => themeOfColor(desk)
  }

/** The theme that the color under the tray gives it: the page color with
 * the pages on, the desk color with them off. None on the theme's ground
 * or over a PDF: the tray then follows the theme. */
let trayTheme = (pad: t) =>
  if holdsPdf(pad) {
    None
  } else if pad.page.on {
    Some(themeOfColor(pad.page.color))
  } else {
    switch deskOf(pad) {
    | "" => None
    | desk => Some(themeOfColor(desk))
    }
  }

/** A theme with the page's colors: the page gives its own colors for its
 * theme, and for a light paper in a dark theme. */
let themed = (pad: t, theme: string) =>
  if theme == pad.theme {
    (theme, pad.tokens)
  } else {
    (theme, theme == "light" ? pad.paperTokens : Ink.noTokens)
  }

/** The theme and the page's colors that the tray shows. */
let shownTheme = (pad: t) => themed(pad, trayTheme(pad)->Option.getOr(pad.theme))

/** The colors of a palette as they show on the tray: its dark colors on a
 * dark tray, and the page's own color where the page gives one. */
let colorsOf = (palette: Palette.palette, pad: t) => {
  let (theme, tokens) = shownTheme(pad)
  let colors = switch palette.dark {
  | Some(dark) if theme == "dark" => dark
  | _ => palette.colors
  }
  colors->Array.mapWithIndex((color, place) =>
    switch Ink.tokenOf(palette.name, place, tokens) {
    | "" => color
    | token => Color.ofHex(token)
    }
  )
}

/** The ink of a color as a well holds one, with no opacity. The text color
 * and a Teacher color follow the theme and the page. */
let inkOfColor = (color: string): Ink.ink =>
  switch Tray.teacherOf(color) {
  | Some(place) => {
      let palette = teacherPalette()
      let hexOf = colors => colors[place]->Option.mapOr(Ink.accent, Color.hex)
      Cell({
        palette: palette.name,
        place,
        light: hexOf(palette.colors),
        dark: hexOf(palette.dark->Option.getOr(palette.colors)),
      })
    }
  | None => color == Tray.text ? Ink.textInk : Plain(color)
  }

/** The color of the pen's ink, with no opacity. */
let inkOf = (pad: t): Ink.ink => inkOfColor(pad.settings.color)

/** What a new stroke is drawn with. */
let inkNow = (pad: t): Ink.ink => inkOf(pad)->Ink.faded(pad.settings.opacity)

let brushNow = (_pad: t) => Brush.pen

/** The zoom that divides a width: the view's with the setting
 * "screenWidth", else 1, and the width is in pad units. */
let widthZoom = (settings: Ink.settings, zoom) => settings.screenWidth ? zoom : 1.

/** A stroke with the things of a well: a color as a well holds one, a width
 * and an opacity. The width is the tray's: with "screenWidth", on the screen. It
 * keeps its own where none is given. A paint area takes
 * only the color. The stroke is the same when nothing changes. */
let restyled = (
  pad: t,
  stroke: stroke,
  ~color: option<string>,
  ~width: option<float>,
  ~opacity: option<float>,
) => {
  let area = isArea(stroke)
  let opacity = switch opacity {
  | Some(opacity) if !area => opacity
  | _ => stroke.ink->Option.mapOr(1., ink => Ink.alphaOf(ink, ~theme=pad.theme))
  }
  let ink = switch color->Option.map(inkOfColor)->Option.orElse(stroke.ink) {
  | None if opacity == 1. => None
  | ink => Some(ink->Option.getOr(Ink.textInk)->Ink.withOpacity(opacity))
  }
  // The width of the tray, on the paper. A width that did not change keeps every
  // digit of the stroke's own.
  let zoom = widthZoom(pad.settings, pad.view.zoom)
  let width = switch (width, stroke.width) {
  | (None, own) => own
  | (_, own) if area => own
  | (Some(width), Some(own)) if zoom != 1. && Math.abs(width /. zoom -. own) <= own *. 1e-5 => Some(own)
  | (Some(width), _) => Some(zoom == 1. ? width : Tray.sixDigits(width /. zoom))
  }
  ink == stroke.ink && width == stroke.width ? stroke : {...stroke, ?ink, ?width}
}

/** The color of a stroke as a well holds one. */
let wellColorOf = (pad: t, stroke: stroke) =>
  switch stroke.ink {
  | None | Some(Lane({lane: 0})) => Tray.text
  | Some(Cell({palette: "Teacher", place})) => Tray.teacher(place)
  | Some(ink) => `${Ink.opaque(Ink.shown(ink, ~theme=pad.theme))}ff`
  }

/** The look of a stroke as the tray shows it. The opacity is in whole
 * percents, as the tray steps it: the ink keeps it in one byte. */
let lookOf = (pad: t, stroke: stroke): Tray.pen => {
  color: wellColorOf(pad, stroke),
  width: {
    let width = widthOf(stroke, pad.settings)
    let zoom = widthZoom(pad.settings, pad.view.zoom)
    zoom == 1. ? width : Tray.sixDigits(width *. zoom)
  },
  opacity: Math.round(
    stroke.ink->Option.mapOr(1., ink => Ink.alphaOf(ink, ~theme=pad.theme)) *. 100.,
  ) /. 100.,
}

let selectionLookOf = (pad: t) =>
  switch selected(pad)->Array.map(stroke => lookOf(pad, stroke)) {
  | [] => None
  | looks => {
      let first = looks->Array.getUnsafe(0)
      looks->Array.every(look => look == first) ? Some(first) : None
    }
  }

let selects = (pad: t) => pad.selection->Array.length > 0

/** The whole look of a stroke, as a well with the three things holds it: its
 * color, its opacity, and its line, the width and the pressure. */
let lookWell = (pad: t, stroke: stroke): Tray.well => {
  let {color, width, opacity} = lookOf(pad, stroke)
  {color, width, opacity, pressure: ?(stroke.pressure == Some(true) ? Some(true) : None)}
}

/** The ring of a swatch of the page row is open: it changes no line. */
let swatchOpen = (pad: t) =>
  Tray.menuOf(pad.tray)->Option.mapOr(false, menu => Tray.isSwatch(menu.well))

/** A color of the tray as it shows, as "#rrggbbaa". */
let shownColor = (pad: t, color: string) =>
  switch Tray.teacherOf(color) {
  | Some(place) => colorsOf(teacherPalette(), pad)[place]->Option.mapOr(Ink.accent, Color.hex)
  | None =>
    if color == Tray.text {
      let (light, dark) = Ink.text
      let (theme, tokens) = shownTheme(pad)
      tokens.main == "" ? theme == "dark" ? dark : light : tokens.main
    } else {
      color
    }
  }

/** The pen's color as a well holds one. */
let penColor = (pad: t) => pad.settings.color

let sameColor = (pad: t, a: string, b: string) =>
  Ink.opaque(shownColor(pad, a)) == Ink.opaque(shownColor(pad, b))

/** The brush has a level and a drop: on wet paper, or with a host's brush
 * that has them. */
let leveled = (pad: t) => pad.settings.paper == "wet" || pad.paintsWith == Some(Ink)

/** The pen paints: on wet paper, or with a brush of the host. Else it draws
 * vector lines. */
let painting = (pad: t) => pad.settings.paper == "wet" || pad.paintsWith != None

/** The paint of the brush in hand, when a painter holds it. */
let tipsOf = (pad: t) => pad.box.kept.tips

/** The brush in hand left paint that is not in the wet paper yet. */
let freshly = (pad: t) => tipsOf(pad)->Option.mapOr(false, tips => tips.keys() != [])

/** There is ink that is not in the paper yet: it can dry. The count of the changes of the paint
 * makes a view follow it. */
let freshInk = (pad: t) =>
  pad.wetted >= 0 && tipsOf(pad)->Option.mapOr(false, tips => tips.held() == Some(Ink) && tips.keys() != [])

/** Ink has the level and the drop of the brush of wet paper: the bar shows them,
 * a still finger loads the brush, and the lift refills it. */
let inkLevels = (pad: t) => pad.paintsWith == Some(Ink)

/** The mode that the mix button shows: the one that all the selected lines have, or the
 * pen's. */
let mixShown = (pad: t) =>
  switch selected(pad)->Array.map(modeOf) {
  | [] => pad.settings.mix
  | modes => {
      let first = modes->Array.getUnsafe(0)
      modes->Array.every(mode => mode == first) ? (Mix.modes->Array.getUnsafe(first)).name : pad.settings.mix
    }
  }

/** The brush that paints, or that will when the pen paints again. */
let heldBrush = (pad: t) => pad.settings.paper == "wet" ? "gouache" : pad.settings.brushName

/** What one finger does on the page. */
type fingering =
  /** It selects, moves the selection or scrolls. */
  | Moves
  | Draws
  | Smudges

/** The finger draws on a phone, and with the finger mode until a pen comes. Then
 * the pen draws, and the finger smudges while the pen paints. With vector lines, or
 * with lines selected, it moves and selects (Anna, 2026-12-30). */
let fingerDoes = (pad: t) =>
  if pad.mobile || (pad.settings.finger && !pad.settings.penMet) {
    Draws
  } else if pad.settings.finger && painting(pad) && !selects(pad) {
    Smudges
  } else {
    Moves
  }

/** The brush of the pen while a finger smudges. */
type smudging = {brush: option<Wet.brush>, soaked: bool}

/** The brush that the style "smudge" takes: the brush in use. */
let smudgeBrush = heldBrush

/** The style of the pen, a name of `Tray.styles`. */
let styleOf = (pad: t) =>
  painting(pad) ? heldBrush(pad) : pad.settings.tool == "paint" ? "fill" : "vector"

/** The pen's color as paint. */
let penPaint = (pad: t) => Color.ofHex(shownColor(pad, penColor(pad)))

/** The brush of the board and of wet paper. */
let fullBrush = (pad: t): Wet.brush => {color: Some(penPaint(pad)), load: pad.fullLoad}

let wetBrush = (pad: t): Wet.brush => pad.brush->Option.getOr(fullBrush(pad))

/** The brush as it shows: while a stroke paints wet paper on the GPU, its
 * last glimpse. */
let shownBrush = (pad: t): Wet.brush => pad.glimpse->Option.getOr(wetBrush(pad))

/** The width of a new line in pad units: with "screenWidth", the width is
 * on the screen, so a zoom in gives a finer line. */
let lineWidth = (pad: t) => pad.settings.width /. widthZoom(pad.settings, pad.view.zoom)

/** The zoom at which the tray shows a width: the page's, or 1 with
 * "screenWidth". */
let shownZoom = (pad: t) => pad.settings.screenWidth ? 1. : pad.view.zoom

/** Where the circle of the eraser shows, in CSS pixels of the pane: under the pen that
 * erases, or that hovers with the eraser on (Anna, 2026-12-31). */
let eraserAt = (pad: t): option<Gesture.spot> =>
  switch (pad.erasing, pad.hovering, pad.tray) {
  | (Some(point), _, _) => {
      let {x, y} = Gesture.toScreen(pad.view, point)
      Some({x, y})
    }
  // The eyedropper has the pen.
  | (None, _, Dropping(_) | Sampling(_) | Dipping(_)) => None
  | (None, Some(_) as at, _) if pad.settings.tool == "eraser" && !pad.playing && pad.region == None => at
  | _ => None
  }

/** The eraser cuts once in this time, in ms, less than a frame: a cut for each event froze a
 * wide line. Refused: a cut for each fifth of its width, which moved in steps (Anna,
 * 2026-12-31). */
let cutEvery = 12.

/** The width of the eraser in pad units: it follows the line. */
/** The width of the eraser: a little less than its setting with ink, see `Tip.eraserWide`. */
let eraserSize = (pad: t) => pad.settings.eraser *. (inkLevels(pad) ? Tip.eraserWide.contents : 1.)

let eraserWidth = (pad: t) => eraserSize(pad) /. widthZoom(pad.settings, pad.view.zoom)

/** The radius of the brush on wet paper at a point's `value`: half the
 * width of the ink, with no limit. The value is the pressure; with the
 * gravity of a finger, it is the factor of the tilt, as on dry paper. */
let wetRadius = (settings: Ink.settings, value, ~zoom) => {
  let width = settings.gravity ? settings.width *. Ink.clamp(value, Ink.downhill, Ink.uphill) : Ink.width(settings, value)
  width /. widthZoom(settings, zoom) /. 2.
}

/** The brush along raw points on wet paper, from the point `laid` on: one
 * touch at the first point, then each piece once, with the pressure that
 * `Ink.felt` gives, or the tilt that each point keeps. Answers the brush at
 * the end. */
/** The rule of the wet brush: the board's, at the pen's resolution (Anna,
 * 2026-12-22), and with the smudge, a longer reach. The curves of the tray
 * no longer apply. */
let wetModel = (settings: Ink.settings) =>
  settings.drop == "empty"
    ? {...Tune.smudge, grained: settings.brushOn && settings.brushName == "pencil" && settings.paper != "wet"}
    : Tune.model

/** A brush with a shape paints: the pen turns it. */
let shaped = (pad: t) => painting(pad) && pad.settings.brushForm > 0.

/** The shape of the brush for a line that starts at this point. */
let nibOf = (settings: Ink.settings, first: Ink.point) =>
  Nib.make(~form=settings.brushForm, ~angle=settings.brushAngle, ~time=first.t)

let brushed = (paper, patch, brush, raw: array<Ink.point>, settings: Ink.settings, ~zoom, ~laid, ~moist=false, ~within=?, ~before=?) => {
  let model = wetModel(settings)
  let felt = settings.gravity ? raw->Array.map(point => point.p) : Ink.felt(raw)
  let brush = ref(brush)
  // The time of the touch lies in its first point, so an undo and a redo lay the
  // same shape again.
  let nib = raw->Array.get(0)->Option.mapOr(Nib.round, nibOf(settings, _))
  let turns = Nib.turns(raw)
  let part = (a: Gesture.spot, b, ~radii, ~nib) =>
    brush :=
      Wet.stroke(
        paper,
        patch,
        brush.contents,
        a,
        b,
        ~radii,
        ~nib,
        ~opacity=settings.opacity,
        ~mode=Mix.indexOf(settings.mix),
        ~model,
        ~dries=true,
        ~moist,
        ~within?,
        ~before?,
      )
  // While the pen turns, a piece is laid in parts, so a flat brush leaves no steps.
  let piece = (a, b) => {
    let (from, to) = (spotOf(raw->Array.getUnsafe(a)), spotOf(raw->Array.getUnsafe(b)))
    let (first, last) = (wetRadius(settings, felt->Array.getUnsafe(a), ~zoom), wetRadius(settings, felt->Array.getUnsafe(b), ~zoom))
    let (start, end) = (turns->Array.getUnsafe(a), turns->Array.getUnsafe(b))
    let count = Math.Int.min(8, Math.Int.max(1, Math.ceil(Math.abs(end -. start) /. 0.07)->Float.toInt))
    let mix = (a, b, k) => a +. (b -. a) *. Int.toFloat(k) /. Int.toFloat(count)
    for k in 1 to count {
      let at = (k): Gesture.spot => {x: mix(from.x, to.x, k), y: mix(from.y, to.y, k)}
      part(
        k == 1 ? from : at(k - 1),
        k == count ? to : at(k),
        ~radii=(mix(first, last, k - 1), mix(first, last, k)),
        ~nib=Nib.turned(nib, mix(start, end, k)),
      )
    }
  }
  if laid == 0 && raw->Array.length > 0 {
    piece(0, 0)
  }
  for index in Math.Int.max(laid, 1) to raw->Array.length - 1 {
    piece(index - 1, index)
  }
  brush.contents
}

/** The fill on wet paper inside this outline, by the brush and the
 * settings. */
let filled = (paper, patch, outline: array<Ink.point>, brush, settings: Ink.settings, ~within=?, ~before=?) =>
  Wet.fills(
    paper,
    patch,
    outline->Array.map(spotOf),
    brush,
    ~opacity=settings.opacity,
    ~mode=Mix.indexOf(settings.mix),
    ~model=Tune.model,
    ~within?,
    ~before?,
  )

/** The bytes of paint that undo keeps at most. Past them, the oldest steps
 * keep only what they laid. */
let paintBudget = 64e6

/** The bytes that undo keeps at most of the paint of the brushes of `Tip`. */
let tipsBudget = 96e6

/** A step of paint again, on this paper. A patch that holds more than this
 * step keeps no `before` for its opacity: the step keeps its own. */
let laysAgain = (paper, patch, laid: laid, ~within=?, ~alone=true) =>
  switch laid {
  | Brushed({raw, brush, settings, zoom, moist}) =>
    let before = alone ? None : Some(Dict.make())
    ignore(brushed(paper, patch, brush, raw, settings, ~zoom, ~laid=0, ~moist, ~within?, ~before?))
  | Soaked(rasters) => rasters->Array.forEach(raster => Wet.soaks(paper, patch, raster))
  | Dissolved(lifts) => lifts(paper, patch)
  | Filled({outline, brush, settings}) =>
    let before = alone ? None : Some(Dict.make())
    ignore(filled(paper, patch, outline, brush, settings, ~within?, ~before?))
  | Wiped({raw, width, opacity}) =>
    let before = alone ? None : Some(Dict.make())
    raw->Array.forEachWithIndex((b, index) => {
      let a = raw[index - 1]->Option.getOr(b)
      Wet.wipe(paper, patch, spotOf(a), spotOf(b), ~width, ~opacity, ~before?)
      if index == raw->Array.length - 1 {
        Wet.dropsBare(paper, patch)
      }
    })
  }

/** The width of the dot of the line button, in pixels: the pen's line as
 * it writes at the zoom of the page, or on the screen with "screenWidth". */
let lineDot = (pad: t) => Math.min(pad.settings.width *. shownZoom(pad), Tray.widestShown)

/** The dot of the line button with the eraser on. */
let eraserDot = (pad: t) => Math.min(eraserSize(pad) *. shownZoom(pad), Tray.widestShown)

/** The width that the preview of the line button shows, in pixels: a line
 * drawn now, at the zoom of the page or on the screen, and with the
 * gravity for a finger. */
let dialShown = (pad: t, line: Tray.line, kind: Gesture.kind) => {
  let leans = pad.finger && pad.settings.gravity && kind == Touch ? pad.leans() : 1.
  Tray.shownWidth({...line, width: line.width *. leans}, ~zoom=shownZoom(pad))
}

/** The pen's own color, width and opacity. */
let ownPen = (pad: t): Tray.pen => {
  color: penColor(pad),
  width: pad.settings.width,
  opacity: pad.settings.opacity,
}

/** The look the tray shows: the look of the selected strokes when they
 * share one, or the pen's. */
let trayPen = (pad: t): Tray.pen => pad.selectionLook->Option.getOr(ownPen(pad))

/** What the pen cell shows: the pen's own ink. With the eraser, it is the
 * ink that the pen gets back. While lines are selected, it is still the
 * pen's, not the look of the lines. */
let penCell = ownPen

/** A swatch of the page row holds its color as a well: the desk holds none
 * while it is the theme's ground. The pen holds its own as a well. */
let wellOf = (pad: t, index: int): option<Tray.well> =>
  if index == Tray.deskSwatch {
    pad.page.desk == "" ? None : Some({color: pad.page.desk})
  } else if index == Tray.pageSwatch {
    Some({color: pad.page.color})
  } else if index == Tray.penWell {
    let {color, width, opacity, pressure, drop, paper} = pad.settings
    Some({
      color,
      width,
      opacity,
      pressure: ?(pressure ? Some(true) : None),
      drop: ?(paper == "wet" ? Some(drop) : None),
    })
  } else {
    pad.wells[index]->Option.flatMap(well => well)
  }

/** A well as it shows now: during a move on the ring of the pen or on the
 * line button, the selected well shows what the lift will give it, as the
 * pen does. */
let liveWell = (pad: t, index: int): option<Tray.well> => {
  let well = Tray.shownWell(pad.tray, index, wellOf(pad, index))
  if pad.wellRow != Some(index) {
    well
  } else {
    let kept = well->Option.getOr({})
    let live = switch pad.tray {
    | Open({menu: {well: ringed, phase: Coloring({value: Some(color)}) | Squaring({value: color})}})
      if ringed == Tray.penWell =>
      Some({...kept, color: Color.hex(color)})
    | Dialing({well, line, opacity, moved: true}) if well != Tray.eraserWell =>
      Some({
        ...kept,
        width: line.width,
        opacity: ?(line.opacity != opacity ? Some(line.opacity) : kept.opacity),
      })
    | _ => well
    }
    live->Option.map(well => Tray.locked(well, index))
  }
}

/** The cells of a row of options. */
/** The paint options show over the open board: a stroke paints everywhere on it,
 * and the drop of the bar turns its smudge on. */
let boardFree = (pad: t) => pad.paintRow != None && !pad.boardShut

/** The style that the paint button shows: gouache while the pen draws lines and
 * the board is free, since the tap then turns the smudge of the board. */
let styleShown = (pad: t) => boardFree(pad) && !painting(pad) ? "gouache" : styleOf(pad)

/** The paint button shows an empty tip: the brush only smudges. */
let smudges = (pad: t) =>
  pad.settings.drop == "empty" && (painting(pad) || boardFree(pad))

let rowCells = (pad: t, row: Tray.row) =>
  switch row {
  | PaintRow => Tray.paintCells(~themeSwitch=pad.themeSwitch, ~mobile=pad.mobile)
  | BrushRow => Tray.brushCells(~soaked=painting(pad) || boardFree(pad), ~shaped=painting(pad))
  | PaperRow => Tray.paperCells(~pages=!holdsPdf(pad), ~on=pad.page.on, ~themeSwitch=pad.themeSwitch && !pad.mobile)
  | PaletteRow => Tray.paletteCells
  | WellRow(index) => Tray.keepCells(~index)
  | TuneRow(knob) => Tray.tuneCells(knob)
  }

/** The dot of a line of this width in a well, as a share of the well: on a
 * log scale between the thinnest and the widest line of the wells that
 * show. */
let dotOf = (pad: t, width: float) => {
  let (thinnest, widest) = pad.wells->Array.slice(~start=0, ~end=Tray.shown)->Tray.widthsOf->Option.getOr((width, width))
  Tray.dotShare(width, ~thinnest=Math.min(thinnest, width), ~widest=Math.max(widest, width))
}

/** The rows of the curves of the brush show: on the phone, on wet paper. */
let tunes = (_: t) => false

/** The value of a curve of the brush. */
let tuned = (pad: t, knob: Tune.knob) =>
  switch knob {
  | Shape => pad.settings.brushShape
  | Fill => pad.settings.brushFill
  | Pick => pad.settings.brushPick
  }

/** The curves of the brush, as a line for the log of the tries. */
let tuneOf = (pad: t) => {
  let {brushShape, brushFill, brushPick} = pad.settings
  `shape ${Tune.labelOf(Shape, brushShape)}, fill ${Tune.labelOf(Fill, brushFill)}, pickup ${Tune.labelOf(Pick, brushPick)}`
}

/** The rows of options that show: the well options, the brush options and the
 * paint options, then the paper or the palette options. */
let openRows = (pad: t): array<Tray.row> => [
  ...pad.wellRow->Option.mapOr([], index => [Tray.WellRow(index)]),
  // The brush options lie over the paint options (Anna, 2026-12-26).
  ...pad.brushRow ? [Tray.BrushRow] : [],
  ...pad.paintRow->Option.mapOr([], row => [row]),
  ...pad.paintRow == None ? [] : pad.subRow->Option.mapOr([], row => [row]),
  ...tunes(pad) ? Tune.knobs->Array.map(knob => Tray.TuneRow(knob)) : [],
]

/** The board of the palette holds no paint. */
let isUnpainted = (pad: t, number) => {
  // The paint changes in place: a view hears its count.
  pad.painted->ignore
  number == pad.settings.palette
    ? Board.isEmpty(pad.board)
    : pad.settings.boards[number]->Option.getOr("") == ""
}

/** The palette options show. */
let palettesShow = (pad: t) => pad.paintRow != None && pad.subRow == Some(PaletteRow)

/** The copy and the paste show on the board: it takes no paint meanwhile (Anna,
 * 2026-12-28). */
let boardMenu = (pad: t) => palettesShow(pad) && !pad.boardShut && pad.boardBox == None

/** Undo has something to take back, and redo something to give: in the palettes
 * while their options show, else in the drawing. */
let undoes = (pad: t) => palettesShow(pad) ? pad.palettesPast != [] : pad.undoable
let redoes = (pad: t) => palettesShow(pad) ? pad.palettesFuture != [] : pad.redoable

/** The palette holds no well. */
let isBare = (pad: t, number) =>
  (number == pad.settings.palette ? pad.wells : pad.settings.palettes[number]->Option.getOr([]))
  ->Array.every(well => well == None)

/** The cells of the rows of options that show, one row after the other. */
let optionCells = (pad: t) => openRows(pad)->Array.flatMap(row => rowCells(pad, row))

/** The place of an option among those that show. */
let optionIndex = (pad: t, cell: Tray.cell) =>
  switch optionCells(pad)->Array.findIndex(one => one == cell) {
  | -1 => None
  | index => Some(index)
  }

/** The options that open from a well, from the line button and from the color
 * button: the index of the first and of the last, among the cells that show. The
 * paper options open from the paper, which is an option itself. */
let linkedOptions = (pad: t): array<(Tray.cell, int, int)> => {
  let from = ref(0)
  let links = []
  openRows(pad)->Array.forEach(row => {
    let first = from.contents
    from := first + rowCells(pad, row)->Array.length
    let last = from.contents - 1
    switch (row, links->Array.at(-1)) {
    | (WellRow(index), _) => links->Array.push((Tray.Well(index), first, last))
    | (BrushRow, _) => links->Array.push((Tray.LineButton, first, last))
    | (PaintRow, _) => links->Array.push((Tray.PenCell, first, last))
    | (PaperRow, _) => links->Array.push((Tray.Extra(Paper), first, last))
    | (PaletteRow, Some((button, start, _))) =>
      links->Array.setUnsafe(links->Array.length - 1, (button, start, last))
    | _ => ()
    }
  })
  links
}

/** The pages have this choice of guides, of margin (wide is 20% of the width
 * from each edge, normal 10%) or of distance. */
let ruled = (pad: t, rule: Tray.rule) =>
  switch rule {
  | Guide(kind) => pad.page.guides == kind
  | Edge(kind) => (pad.page.margin ? pad.page.marginWidth : "none") == kind
  | Every(mm) => pad.page.spacing == mm
  }

/** A distance while the pages have no guides: it is pale, and a tap on it
 * shows the lines. */
let distanceAlone = (pad: t, rule: Tray.rule) =>
  switch rule {
  | Every(_) => pad.page.guides == "none"
  | Guide(_) | Edge(_) => false
  }

/** The sign of a switch of the options, and whether it is on: a toggle that
 * is on has a thin circle. The rows show how many of them show, and the drop
 * its level. */
let extraSign = (pad: t, extra: Tray.extra) =>
  switch extra {
  | Rows => (`rows ${pad.wellRows->Int.toString}`, false)
  | Pick => ("pick", Tray.picksFor(pad.tray, Tray.penWell))
  | Hand => (pad.settings.hand == "left" ? "left hand" : "hand", false)
  | Zoom => ("zoom", pad.settings.screenWidth)
  | Theme => ("theme", pad.theme == "dark")
  | Paper => ("paper", pad.subRow == Some(PaperRow))
  | Palettes => (`palette ${pad.settings.picker}`, false)
  | ClearPaper => ("clear paper", false)
  | Sheets => ("pages", pad.page.on)
  | Help => ("help", false)
  | Numbers => (`number ${(pad.settings.palette + 1)->Int.toString}`, pad.subRow == Some(PaletteRow))
  | CopyPalette => ("copy", pad.copying != NoCopy)
  | ResetPalette => ("reset", false)
  | EmptyPalette => ("clear", false)
  | CopyBoard => ("copy board", false)
  | PasteBoard => ("paste board", false)
  | Gravity => ("gravity", pad.settings.gravity)
  | Rotate => ("rotate", pad.settings.rotate)
  | Shape => (
      `shape ${pad.settings.brushForm->Float.toString} ${pad.settings.brushAngle->Float.toString}`,
      switch pad.tray {
      | Shaping(_) => true
      | _ => false
      },
    )
  | Blend => (`mix ${mixShown(pad)}`, false)
  | Style => (smudges(pad) ? `${styleShown(pad)} smudge` : styleShown(pad), false)
  | Fingers => ("finger", pad.finger)
  }

/** A toggle of the well options is on while the well keeps that thing. */
let wellKeeps = (pad: t, keep: Tray.keep) =>
  switch (pad.wellRow, keep) {
  | (Some(index), _) => {
      let well = wellOf(pad, index)
      switch keep {
      | KeepColor => well->Option.flatMap(well => well.color) != None
      | KeepLine => well->Option.flatMap(well => well.width) != None
      | KeepOpacity => well->Option.flatMap(well => well.opacity) != None
      | KeepPressure => well->Option.flatMap(well => well.pressure) == Some(true)
      | KeepBrush => well->Option.flatMap(well => well.mix) != None
      | KeepTeacher => well->Option.flatMap(well => well.teacher) == Some(true)
      | KeepZoom => well->Option.flatMap(well => well.screenWidth) == Some(true)
      | Clears => false
      }
    }
  | _ => false
  }

/** The pages show while the host lays no image. */
let pagesOf = (pad: t) =>
  if !holdsPdf(pad) && pad.page.on {
    // The paint counts as the lines do: a page with paint has a blank one after it.
    pad.wetted->ignore
    let painted =
      pad.paper.tiles->Dict.valuesToArray->Array.map(({row}) => Pages.pageAt((Int.toFloat(row) +. 0.5) *. Wet.side))
    [...indexed(pad).pages->Map.keys->Array.fromIterator, ...painted]
    ->Array.reduce(0, (last, page) => Math.Int.max(last, page)) + 1
  } else {
    0
  }

/** The color of the canvas: the page's with the pages on, or the paper's. "" is the
 * theme's ground. */
let paperOf = (pad: t) => holdsPdf(pad) ? "" : pad.page.on ? pad.page.color : deskOf(pad)

/** The color around the canvas on the screen: the host's, or the paper's. "" is the
 * theme's ground. */
let aroundOf = (pad: t) =>
  switch pad.canvas {
  | _ if !pad.sketches => paperOf(pad)
  | Some({around}) => around
  | _ => paperOf(pad)
  }

/** The color under a line, from the middle of its points: the canvas's, or the one
 * around it. With no canvas, the desk's. */
let colorUnder = (pad: t, points: array<Ink.point>) =>
  switch pad.canvas {
  | Some({width, height}) if points != [] =>
    let {left, top, right, bottom} = Ink.bounds(points)
    let (x, y) = ((left +. right) /. 2., (top +. bottom) /. 2.)
    x >= 0. && y >= 0. && x <= width && y <= height ? paperOf(pad) : aroundOf(pad)
  | _ => deskOf(pad)
  }

/** The theme and the page's colors a stroke shows with. The ink on a page
 * that the host declares takes the theme of that page. The ink on a page of
 * the pen takes the colors of a light page, as lea gives them, and none of
 * the page's own colors of a dark theme. */
let inkTheme = (pad: t, stroke: stroke) =>
  switch pad.backdrop->Option.flatMap(Backdrop.pageUnder(_, stroke.raw)) {
  | Some({theme}) => themed(pad, theme)
  | None if holdsPdf(pad) => (pad.theme, pad.tokens)
  | None if pad.canvas == None && pad.page.on && Pages.onPage(stroke.raw) => themed(pad, themeOfColor(pad.page.color))
  | None =>
    switch colorUnder(pad, stroke.raw) {
    | "" => (pad.theme, pad.tokens)
    | desk => themed(pad, themeOfColor(desk))
    }
  }

/** The pages that the host declares, in one text. */
let declaredKey = (pad: t) =>
  pad.backdrop
  ->Option.flatMap(({?pages}) => pages)
  ->Option.getOr([])
  ->Array.map(({x, y, width, height, theme}) =>
    `${theme} ${[x, y, width, height]->Array.map(value => value->Float.toString)->Array.join(" ")}`
  )
  ->Array.join(",")

/** What the theme of every stroke depends on: a change builds the ink
 * again. */
let inkKey = (pad: t) => {
  let under = holdsPdf(pad)
    ? `pdf|${pad.theme}`
    : `${pad.theme}|${pad.page.on ? themeOfColor(pad.page.color) : "off"}|${switch deskOf(pad) {
        | "" => "theme"
        | desk => themeOfColor(desk)
        }}${pad.canvas->Option.mapOr("", ({width, height}) => {
          let around = aroundOf(pad)
          `|${width->Float.toString} ${height->Float.toString} ${around == "" ? "theme" : themeOfColor(around)}`
        })}`
  `${under}|${declaredKey(pad)}`
}

/** On a phone, the canvas has no page: its image is what the screen shows. */
let wetCapable = (pad: t) => pad.mobile

let middleOf = (pad: t): Gesture.spot => {x: pad.pane.width /. 2., y: pad.pane.height /. 2.}

/** The view with no angle: the middle of the screen stays in its place. */
let straight = (pad: t) =>
  View.angleOf(pad.view) == 0. ? pad.view : View.about(pad.view, ~at=middleOf(pad), ~angle=0.)

/** The rectangle of the pad that the screen shows, from its top left corner. On a
 * turned pad, it is turned around that corner by the angle of the view: see
 * `View.seen` for the box around it. */
let screenOf = (pad: t): EpureSurface.Model.rect => {
  x: View.cornerOf(pad.view).x,
  y: View.cornerOf(pad.view).y,
  width: pad.pane.width /. pad.view.zoom,
  height: pad.pane.height /. pad.view.zoom,
}

/** What the pad lays under the ink in this rectangle of the pad, when the
 * host lays no image: a paper of the host is the desk. */
let groundOf = (pad: t, ~view: Ink.bounds) =>
  if holdsPdf(pad) {
    None
  } else {
    let page = {...pad.page, desk: deskOf(pad)}
    Some(
      switch pad.canvas {
      | Some({width, height}) => Pages.groundOn(page, ~width, ~height)
      | None => Pages.groundOf(page, ~pages=pad.pages, ~view)
      },
    )
  }

/** The pages that meet this rectangle of the pad, where the ink glazes: the
 * host's images, or the pad's own pages. Around them, the ink covers. */
let pagesIn = (pad: t, ~view: Ink.bounds): array<EpureSurface.Model.rect> => {
  let meets = ({x, y, width, height}: EpureSurface.Model.rect) =>
    Rtree.touches(view, {left: x, top: y, right: x +. width, bottom: y +. height})
  let rects = switch groundOf(pad, ~view) {
  | Some({rects}) =>
    rects->Array.map(({x, y, width, height}): EpureSurface.Model.rect => {x, y, width, height})
  | None =>
    pad.backdrop->Option.mapOr([], ({tiles, ?ground}) =>
      ground
      ->Option.getOr([])
      ->Array.concat(tiles)
      ->Array.map(({x, y, width, height}): EpureSurface.Model.rect => {x, y, width, height})
    )
  }
  rects->Array.filter(meets)
}

/** The well shows its outline only while the eyedropper picks for it. */
let outlines = (pad: t, index: int) => Tray.picksFor(pad.tray, index)

/** The board of paint is part of the tray while it is open, in every kind
 * of palette: the handle opens it and closes it.
 * the handle opens it. Docked, it always lies under the tray. */
let boardOn = (pad: t) => !pad.boardShut

/** The rows of the board that show under the tray, 0 when it is closed. */
let boardRows = (pad: t) =>
  boardOn(pad) ? pad.boardSize : 0

/** What the tray shows: its rows of wells, its row of options, the help line
 * and the board. */
let trayShape = (pad: t): Tray.shape => {
  docked: pad.mobile,
  unit: pad.mobile ? pad.unit : 1.,
  rows: pad.wellRows,
  icons: openRows(pad)->Array.map(row => rowCells(pad, row)->Array.length),
  help: pad.help,
  board: boardRows(pad),
}

/** The tray inside the window less its insets, or at its bottom when it is
 * docked. */
let placedTray = (pad: t, at: Ink.place) => {
  let inside = Tray.placed({x: at.x, y: at.y}, ~window=pad.window, ~shape=trayShape(pad), ~insets=pad.insets)
  ({x: inside.x, y: inside.y}: Ink.place)
}

/** The pad takes the shared part that came from another device: the
 * device's part (the pen, its tool, the switches, the place of the tray and
 * whether it shows) stays as it is. The pad tells nothing back. */
let takesShared = (pad: t, saved: JSON.t) => {
  let (wells, _) = readTray(Some(saved))
  let now = pad.settings
  let shared = read(saved)
  Tilia.batch(() => {
    wells->Array.forEachWithIndex((well, index) => pad.wells->Array.setUnsafe(index, well))
    pad.copying = NoCopy
    pad.palettesPast = []
    pad.palettesFuture = []
    pad.board = readBoard(Some(saved))
    pad.painted = pad.painted + 1
    pad.settings = {
      ...shared,
      color: now.color,
      width: now.width,
      opacity: now.opacity,
      pressure: now.pressure,
      gravity: now.gravity,
      rotate: now.rotate,
      screenWidth: now.screenWidth,
      tool: now.tool,
      finger: now.finger,
      penMet: now.penMet,
      zoomChosen: now.zoomChosen,
      zoomWell: now.zoomWell,
      boardOpen: now.boardOpen,
      brushName: now.brushName,
      brushOn: now.brushOn,
    }
  })
}

/** The pad takes the device's part: what the pen holds, and the tray at its
 * place, kept inside the window. The wells stay as they are. The pad tells
 * nothing back. */
let takesDevice = (pad: t, saved: JSON.t) => {
  let (_, place) = readTray(Some(saved))
  let held = read(saved)
  Tilia.batch(() => {
    pad.trayAt = place->Option.map(at => placedTray(pad, at))
    pad.trayHidden = readHidden(Some(saved))
    let ends = pad.settings.rotate && !held.rotate
    pad.settings = {
      ...pad.settings,
      color: held.color,
      width: held.width,
      opacity: held.opacity,
      pressure: held.pressure,
      gravity: held.gravity,
      rotate: held.rotate,
      tool: held.tool,
      finger: held.finger,
      penMet: held.penMet || pad.settings.penMet,
      screenWidth: (pad.mobile && !held.zoomChosen) || held.screenWidth,
      zoomChosen: held.zoomChosen,
      zoomWell: held.zoomWell,
      boardOpen: held.boardOpen,
      brushName: held.brushName,
      brushOn: held.brushOn,
    }
    if !pad.mobile {
      pad.boardShut = !held.boardOpen
    }
    if ends {
      pad.view = straight(pad)
    }
  })
}

/** The tray shows. In a game where the pen writes, it always does: the fingers
 * go to the game, so no tap can show it. Docked, it always does. */
let trayShows = (pad: t) =>
  pad.region != None ? false : pad.playing ? pad.writing : pad.mobile || !pad.trayHidden

let boardShows = (pad: t) => boardOn(pad) && trayShows(pad)

/** The load of the brush that the pen cell shows as a level in its color
 * half, while the paint shows: on wet paper or under the Board. */
let penLoad = (pad: t) =>
  pad.settings.paper == "wet" || inkLevels(pad) || boardOn(pad) || pad.boardBox != None
    ? {
        let {load, ?amount} = shownBrush(pad)
        Some(load *. amount->Option.getOr(1.))
      }
    : None

/** The color that the color and line buttons show: while the paint shows,
 * the brush's, as a long press loaded it or the paper mixed it; else the
 * pen's. */
let paintShown = (pad: t) =>
  switch (penLoad(pad), shownBrush(pad).color) {
  | (Some(_), Some(color)) => Some(Color.hex(color))
  | _ => None
  }

/** The color that the color toggle of a well keeps: the paint that the
 * color button shows, once the brush took paint on wet paper or the board
 * (Anna, 2026-12-22: the well took the pen's pink while the button showed
 * yellow); else the pen's color. */
let keptColor = (pad: t) =>
  switch (pad.brush, paintShown(pad)) {
  | (Some(_), Some(paint)) => paint
  | _ => pad.settings.color
  }

/** The width of the tray: the board's when it floats, the window's when it
 * is docked. */
let trayWidth = (pad: t) => Tray.widthOf(trayShape(pad), ~window=pad.window, ~insets=pad.insets)

/** The place of the tray that a finger tap at this pad point shows: the
 * whole tray, its board and its handle with it, lies above and to the right
 * of the tap, one row of wells higher and one well to the left, so the tap
 * is one well right of its bottom left corner and one row under it. A left
 * hand mirrors it: above and to the left, one well to the right. */
let shownAt = (pad: t, spot: Gesture.spot): Ink.place => {
  let on = View.toScreen(pad.view, spot)
  let finger: Gesture.spot = {x: pad.paneAt.x +. on.x, y: pad.paneAt.y +. on.y}
  let width = trayWidth(pad)
  let shape = trayShape(pad)
  let high = Tray.heightOf(shape, ~width)
  let left = pad.settings.hand == "left"
  let (column, row) = Tray.wellPitch({shape, place: {x: 0., y: 0.}, width, hand: pad.settings.hand})
  placedTray(
    pad,
    {x: left ? finger.x -. width +. column : finger.x -. column, y: finger.y -. high -. row},
  )
}

/** Where the tray is in the window: its top left corner. */
let trayPlace = (pad: t): Ink.place => placedTray(pad, pad.trayAt->Option.getOr(pad.home))

/** The tray at its place. */
let trayLayout = (pad: t): Tray.layout => {
  let {x, y} = trayPlace(pad)
  {shape: trayShape(pad), place: {x, y}, width: trayWidth(pad), hand: pad.settings.hand}
}

/** The rectangle of the mix button. */
let mixGrid = (pad: t) =>
  Tray.mixGridOf(trayLayout(pad), ~lines=pad.strokes != [], ~fresh=freshInk(pad), ~window=pad.window)

/** The box of the canvas on the paper. */
let canvasBox = (pad: t): option<Ink.bounds> =>
  pad.canvas->Option.map(({width, height}): Ink.bounds => {left: 0., top: 0., right: width, bottom: height})

/** Nothing is drawn so near the canvas, in pad units: farther out, the person draws
 * sketches (Anna, 2026-12-29). */
let safeMargin = 24.

/** The canvas and its bare margin, for the paint. */
let sheetOf = (pad: t): option<Wet.sheet> =>
  canvasBox(pad)->Option.map(({left, top, right, bottom}): Wet.sheet => {left, top, right, bottom, margin: safeMargin})

/** The theme that the limit of the canvas is drawn for: the paper's, so it shows on a
 * light paper in a dark theme. */
let limitTheme = (pad: t) => trayTheme(pad)->Option.getOr(pad.theme)

/** The angle at which the drawing is saved: the one that the person left. A canvas is a
 * sheet, so its picture is upright, to the nearest quarter turn. */
let savedAngle = (pad: t) => {
  let angle = View.angleOf(pad.view)
  let quarter = Math.Constants.pi /. 2.
  pad.canvas == None ? angle : View.normal(Math.round(angle /. quarter) *. quarter)
}

/** The line in hand lies in the margin of the canvas alone, where nothing shows. */
let unseen = (pad: t, live: stroke) =>
  canvasBox(pad)->Option.mapOr(false, box => {
    let half = widthOf(live, pad.settings) /. 2.
    let {left, top, right, bottom} = Ink.bounds(live.raw)
    let line: Ink.bounds = {left: left -. half, top: top -. half, right: right +. half, bottom: bottom +. half}
    !Rtree.touches(box, line) &&
    line.left >= box.left -. safeMargin &&
    line.top >= box.top -. safeMargin &&
    line.right <= box.right +. safeMargin &&
    line.bottom <= box.bottom +. safeMargin
  })

/** The canvas as the frame of a preview: a frame is turned by the angle around its
 * middle, so on its side, the canvas gives its height as the width. */
let canvasFrame = (pad: t): option<Ink.bounds> =>
  pad.canvas->Option.map(({width, height}): Ink.bounds => {
    let side = Math.abs(Math.sin(savedAngle(pad))) > 0.5
    let (w, h) = side ? (height, width) : (width, height)
    let (x, y) = (width /. 2., height /. 2.)
    {left: x -. w /. 2., top: y -. h /. 2., right: x +. w /. 2., bottom: y +. h /. 2.}
  })

/** The space around a canvas at the start, in px. */
let canvasMargin = 16.

/** The view that shows the whole canvas at this angle, over the docked tray. It is not
 * larger than the first zoom, which shows the paint at its best. */
let canvasView = (pad: t, {width, height}: canvas, ~angle): Gesture.view => {
  let top = pad.insets.top +. canvasMargin
  let bottom = (pad.mobile ? Math.min(pad.pane.height, trayPlace(pad).y -. pad.paneAt.y) : pad.pane.height) -. canvasMargin
  let (c, s) = (Math.abs(Math.cos(angle)), Math.abs(Math.sin(angle)))
  let zoom = Math.min(
    Math.max(1., pad.pane.width -. 2. *. canvasMargin) /. (width *. c +. height *. s),
    Math.max(1., bottom -. top) /. (width *. s +. height *. c),
  )
  View.holding(
    ~pad={x: width /. 2., y: height /. 2.},
    ~at={x: pad.pane.width /. 2., y: (top +. bottom) /. 2.},
    ~zoom=Gesture.within(Math.min(zoom, pad.firstView.zoom), ~zooms=pad.zooms),
    ~angle,
  )
}

/** The first view: the whole canvas, or the place (0,0) at the first zoom. */
let homeOf = (pad: t) =>
  pad.canvas->Option.mapOr(pad.firstView, canvas => canvasView(pad, canvas, ~angle=0.))

/** The pane or the window took its size. While the canvas is as at the start, it stays
 * whole in view. */
let keepsWhole = (pad: t, change: unit => unit) =>
  Tilia.batch(() => {
    let whole = () => pad.canvas->Option.map(canvas => canvasView(pad, canvas, ~angle=View.angleOf(pad.view)))
    // `make` knows no pane yet: its view is the first one of a paper with no end.
    let first = pad.view == pad.firstView || whole() == Some(pad.view)
    change()
    if first {
      whole()->Option.forEach(view => pad.view = view)
    }
  })

/** The view gives the place and the size of the pane. */
let measures = (pad: t, ~at: Ink.place, size: size) =>
  keepsWhole(pad, () => {
    pad.paneAt = at
    pad.pane = size
  })

/** The middle of a cell of the tray in the window, if it shows. */
let cellMiddle = (pad: t, cell: Tray.cell): option<Gesture.spot> => {
  let layout = trayLayout(pad)
  switch cell {
  | Tool(Undo | Eraser) | PenCell | LineButton => Some(Tray.barMiddle(layout, cell))
  | cell if Tray.inBar(cell) => Some(Tray.barMiddle(layout, cell))
  | Grip => Some(Tray.handleMiddle(layout))
  | Extra(CopyBoard | PasteBoard) => boardMenu(pad) ? Some(Tray.boardButtonAt(layout, cell)) : None
  | Bar => Some(Tray.barSpace(layout))
  | Board => {
      let {x, y, w, h} = Tray.boardOf(layout)
      Some({x: x +. w /. 2., y: y +. h /. 2.})
    }
  | Well(index) if index < Tray.wells => Tray.wellMiddle(layout, index)
  | cell =>
    switch optionCells(pad)->Array.findIndex(one => one == cell) {
    | -1 => None
    | index => Tray.optionMiddle(layout, index)
    }
  }
}

/** The board's box in the window: where a host laid it, or under the rows
 * of the tray. */
let boardBoxOf = (pad: t): Tray.box =>
  switch pad.boardBox {
  | Some(box) => box
  | None => Tray.boardOf(trayLayout(pad))
  }

/** A point of the window as a point of the board. */
let onBoard = (pad: t, at: Gesture.spot): Gesture.spot => {
  let {x, y, w} = boardBoxOf(pad)
  let k = Board.width /. w
  {x: (at.x -. x) *. k, y: (at.y -. y) *. k}
}

/** The paint options show: a stroke then paints the board everywhere. With
 * them closed, a touch on paint only takes its color, and a touch that starts
 * on an empty place paints until its lift (Anna, 2026-12-26). */
let boardOpen = (pad: t) => openRows(pad)->Array.some(row => row == Tray.PaintRow)

/** A touch that starts at this point of the window may paint the board: the
 * paint options show, or no paint lies there. */
let paintsBoardAt = (pad: t, at: Gesture.spot) =>
  boardOpen(pad) || Board.at(pad.board, onBoard(pad, at)) == None

let trayContext = (pad: t): Tray.context => {
  hand: pad.settings.hand,
  gaps: pad.settings.gaps,
  window: pad.window,
  wells: [
    ...pad.wells,
    wellOf(pad, Tray.deskSwatch),
    wellOf(pad, Tray.pageSwatch),
    wellOf(pad, Tray.penWell),
  ],
  pen: trayPen(pad),
  selected: selects(pad),
  eraser: pad.settings.eraser,
  eraserOpacity: pad.settings.eraserOpacity,
  erasing: pad.settings.tool == "eraser",
  shape: (pad.settings.brushForm, pad.settings.brushAngle),
  color: index =>
    Color.ofHex(
      shownColor(
        pad,
        wellOf(pad, index)->Option.flatMap(well => well.color)->Option.getOr(trayPen(pad).color),
      ),
    ),
  finger: pad.finger,
  boardRows: boardRows(pad),
  boardCell: trayWidth(pad) /. Int.toFloat(Board.cols),
  docked: pad.mobile,
  hexagons: pad.settings.picker == "H",
  relative: pad.settings.screenWidth,
  boardBox: boardOn(pad) || pad.boardBox != None ? Some(boardBoxOf(pad)) : None,
  paintsAt: at => paintsBoardAt(pad, at),
  paintAt: at => Board.at(pad.board, onBoard(pad, at)),
  bare: pad.wellRows == 0,
  redoAt: Tray.redoPlace(trayLayout(pad)),
  help: pad.help,
  helped: pad.helped,
  brushRow: pad.brushRow,
  mixGrid: mixGrid(pad),
  styleGrid: Tray.styleGridOf(trayLayout(pad), ~window=pad.window),
  tuneTrack: Tray.tuneTrackOf(trayLayout(pad)),
  safe: trayWidth(pad) *. Tray.safeShare,
}

/** The picture the mounted painter draws of a rectangle of the pad. */
let shoot = (pad: t, ~x, ~y, ~width, ~height, ~scale, ~clear=false, ~angle=?) =>
  switch (pad.shoots, shot(~x, ~y, ~width, ~height, ~scale, ~clear, ~angle?)) {
  | (Some(shoots), Some(shot)) => shoots(shot)
  | _ => None
  }

/** A stroke cut at places in its points. The parts share the point of each
 * cut, and the curve keeps its shape. With the pressure, each point keeps the
 * width that it drew with, and loses its time: a part would else feel its
 * first points again. */
let partsOf = (stroke: stroke, parts: array<Surface.part>, settings: Ink.settings) =>
  switch parts {
  | [] => [stroke]
  | [{id}] => id == stroke.id ? [stroke] : [{...stroke, id}]
  | parts => {
      let felt = Ink.felt(stroke.raw)
      let raw =
        stroke.pressure == Some(true)
          ? stroke.raw->Array.mapWithIndex((point, index) => {
              ...point,
              p: felt->Array.getUnsafe(index),
              t: ?None,
            })
          : stroke.raw
      let last = raw->Array.length - 1
      let at = place => {
        let index = Math.Int.min(Math.floor(place)->Float.toInt, last)
        let point = raw->Array.getUnsafe(index)
        switch raw[index + 1] {
        | Some(next) if place > Int.toFloat(index) => {
            let k = place -. Int.toFloat(index)
            let between = (a, b) => a +. (b -. a) *. k
            {
              ...Ink.lerp(point, next, k),
              p: between(point.p, next.p),
              t: ?switch (point.t, next.t) {
              | (Some(a), Some(b)) => Some(between(a, b))
              | _ => None
              },
            }
          }
        | _ => point
        }
      }
      let widths = widthsOf(stroke, settings)
      // The width at each of the points of a part: see `pointsOf`.
      let widthsIn = (widths: array<float>, part: Surface.part) => {
        let at = place => {
          let index = Math.Int.min(Math.floor(place)->Float.toInt, last)
          let here = widths->Array.getUnsafe(index)
          here +. (widths[index + 1]->Option.getOr(here) -. here) *. (place -. Int.toFloat(index))
        }
        [
          at(part.from),
          ...widths->Array.filterWithIndex((_, index) =>
            Int.toFloat(index) > part.from && Int.toFloat(index) < part.to
          ),
          at(part.to),
        ]
      }
      let pointsOf = (part: Surface.part) =>
        [
          at(part.from),
          ...raw->Array.filterWithIndex((_, index) =>
            Int.toFloat(index) > part.from && Int.toFloat(index) < part.to
          ),
          at(part.to),
        ]
      let written = parts->Array.map(pointsOf)

      // A cut is at the same share of the length on the curve as on the
      // points.
      let curves = switch lineOf(stroke, settings) {
      | Bezier(curves) => curves
      | line => Curve.ofLine(line)
      }
      let lengths = written->Array.map(lengthOf)
      let whole = lengths->Array.reduce(0., (sum, one) => sum +. one)
      let total = curves->Array.reduce(0., (sum, c) => sum +. Curve.length(c))
      let left = ref(curves)
      parts->Array.mapWithIndex(({id} as part, index) => {
        let mine = if index == parts->Array.length - 1 {
          left.contents
        } else {
          let room = ref(whole > 0. ? lengths->Array.getUnsafe(index) /. whole *. total : 0.)
          let taken = []
          let rest = []
          left.contents->Array.forEach(c => {
            let length = Curve.length(c)
            if rest != [] || room.contents <= 0. {
              rest->Array.push(c)
            } else if length <= room.contents {
              taken->Array.push(c)
              room := room.contents -. length
            } else {
              let low = ref(0.)
              let high = ref(1.)
              for _ in 1 to 30 {
                let t = (low.contents +. high.contents) /. 2.
                if Curve.alongAt(c, t) < room.contents {
                  low := t
                } else {
                  high := t
                }
              }
              let (a, b) = Curve.cutAt(c, low.contents)
              taken->Array.push(a)
              rest->Array.push(b)
              room := 0.
            }
          })
          left := rest
          taken
        }
        let raw = written->Array.getUnsafe(index)
        let line: Ink.line = mine == [] ? Straight(raw) : Bezier(mine)
        {...stroke, id, raw, line, widths: ?(widths->Option.map(widths => widthsIn(widths, part)))}
      })
    }
  }

/** The parts of a cut stroke as one stroke again, end to end: after a new
 * layout they can stand apart. The first one stays in its place. */
let rejoined = (parts: array<stroke>, ~id, settings: Ink.settings) =>
  parts->Array.reduce(None, (whole: option<stroke>, part) =>
    switch whole {
    | None => Some({...part, id, line: lineOf(part, settings)})
    | Some(whole) => {
        let part = switch (whole.raw->Array.at(-1), part.raw[0]) {
        | (Some(a), Some(b)) => part->movedTo({x: a.x -. b.x, y: a.y -. b.y, stretch: 1.})
        | _ => part
        }
        let curvesOf = stroke =>
          switch lineOf(stroke, settings) {
          | Bezier(curves) => curves
          | line => Curve.ofLine(line)
          }
        Some({
          ...whole,
          raw: [...whole.raw, ...part.raw->Array.slice(~start=1)],
          widths: ?switch (whole.widths, part.widths) {
          | (Some(a), Some(b)) => Some([...a, ...b->Array.slice(~start=1)])
          | _ => None
          },
          line: Bezier([...curvesOf(whole), ...curvesOf(part)]),
          cuts: ?switch (whole.cuts, part.cuts) {
          | (Some(a), Some(b)) => Some([...a, ...b->Array.filter(cut => !(a->Array.includes(cut)))])
          | (Some(cuts), None) | (None, Some(cuts)) => Some(cuts)
          | _ => None
          },
        })
      }
    }
  )

external plain: array<Ink.point> => array<Surface.point> = "%identity"

/** The box of a stroke's ink at the pad's settings: its points and its
 * curves, and around them half its width, as wide as the pressure or the
 * gravity can make it, and one unit more for the soft edge. */
let widthBox = (pad: t, stroke: stroke): Ink.bounds => {
  let raw = stroke.raw->Array.reduce(Ink.empty, Ink.spread)
  let line = stroke.area != None ? raw : stroke.line->Option.mapOr(raw, Ink.lineBox)
  let grows = stroke.pressure == Some(true) ? Ink.hardest : stroke.gravity == Some(true) ? Ink.uphill : 1.
  let half = stroke.area != None ? 1. : widthOf(stroke, pad.settings) /. 2. *. grows +. 1.
  {
    left: Math.min(raw.left, line.left) -. half,
    top: Math.min(raw.top, line.top) -. half,
    right: Math.max(raw.right, line.right) +. half,
    bottom: Math.max(raw.bottom, line.bottom) +. half,
  }
}

/** The most tiles of paint that lines may make on a paper of this scale: about 275 MB
 * on the GPU, at 0.5 MB for a tile with one cell for a unit, 2 with 2 by 2, and
 * 4.5 with 3 by 3. */
let soakBudgetOf = scale => scale >= 3 ? 60 : 100

/** The tiles, by key, that the ink of these strokes meets. */
let tilesOfInk = (pad: t, strokes: array<stroke>) => {
  let keys = Set.make()
  strokes->Array.forEach(stroke =>
    Wet.tilesIn(widthBox(pad, stroke))->Array.forEach(((column, row)) => keys->Set.add(Wet.keyOf(column, row)))
  )
  keys->Set.values->Array.fromIterator
}

/** The pictures of the tiles that the vector strokes and the paint of the brush
 * in hand meet: the paper with them. A pencil is dry: its lines come first,
 * alone. Then the paint covers the dry lines under it. None when the painter
 * cannot give one of them. */
let rastersOf = (pad: t, strokes: array<stroke>, ~only) => {
  let (fresh, dry) = switch tipsOf(pad) {
  | Some(tips) => (tips.keys(), tips.held() == Some(Pencil))
  | None => ([], false)
  }
  strokes == [] && fresh == []
    ? None
    : pad.rasters->Option.flatMap(rasters => {
        let picture = (key, ~only, ~fresh, ~lays=?) => {
          let (column, row) = Wet.placeOfKey(key)
          rasters(~x=column * Wet.size, ~y=row * Wet.size, ~columns=Wet.size, ~rows=Wet.size, ~only, ~alone=lays != None, ~fresh)
          ->Option.map(raster => {...raster, ?lays})
        }
        let drawn = dry ? fresh : []
        let inked = tilesOfInk(pad, strokes)
        let laid = dry ? inked : [...inked, ...fresh->Array.filter(key => !(inked->Array.includes(key)))]
        let dried = laid->Array.filter(key =>
          drawn->Array.includes(key) ||
            pad.paper.tiles->Dict.get(key)->Option.mapOr(false, tile => tile.dry != None)
        )
        let made = [
          ...drawn->Array.map(key => picture(key, ~only=Some([]), ~fresh=true, ~lays=Dry)),
          ...laid->Array.map(key => picture(key, ~only, ~fresh=!dry)),
          ...dried->Array.map(key => picture(key, ~only, ~fresh=!dry, ~lays=Hides)),
        ]
        made->Array.every(Option.isSome) ? Some(made->Array.filterMap(raster => raster)) : None
      })
}

/** The paper with all its paint, for a file: the paint of the brush in hand goes
 * into copies of the tiles that it touches, and the pad stays as it is. The other
 * tiles are those of the pad, so a file does not compress them again. The list of the
 * tiles is a copy: a pad that takes another drawing does not change it. */
let wholePaper = (pad: t): Wet.t =>
  switch rastersOf(pad, [], ~only=Some([])) {
  | None => {...pad.paper, tiles: Dict.fromArray(pad.paper.tiles->Dict.toArray)}
  | Some(rasters) => {
      let touched = rasters->Array.map(({x, y}) => Wet.keyOf(x / Wet.size, y / Wet.size))
      let copy: Wet.t = {
        ...pad.paper,
        tiles: Dict.fromArray(
          pad.paper.tiles
          ->Dict.toArray
          ->Array.map(((key, tile)) => (key, touched->Array.includes(key) ? Wet.copy(tile) : tile)),
        ),
        engine: ref(pad.paper.engine.contents),
        full: ref(false),
      }
      rasters->Array.forEach(raster => Wet.soaks(copy, Dict.make(), raster))
      copy
    }
  }

/** The paint of the paper as text, for the host to keep. */
let paint = (pad: t) => Wet.encode(wholePaper(pad))

/** The share of the ink's size that the page leaves around it. */
let pageMargin = 0.05

/** The page of a drawing, in whole pad units: `page`, or the first screen,
 * when it holds all the ink. Else the box of all the ink with a margin of
 * 5%, and of the page too when there is one. */
let framed = (pad: t, ~page: option<EpureSurface.Model.rect>=?): EpureSurface.Model.rect => {
  let base = page->Option.getOr({x: 0., y: 0., width: pad.pane.width, height: pad.pane.height})
  let ink = shown(pad)->Array.reduce(None, (box: option<Ink.bounds>, stroke) => {
    let one = widthBox(pad, stroke)
    Some(
      switch box {
      | Some(box) => {
          left: Math.min(box.left, one.left),
          top: Math.min(box.top, one.top),
          right: Math.max(box.right, one.right),
          bottom: Math.max(box.bottom, one.bottom),
        }
      | None => one
      },
    )
  })
  let rect = switch ink {
  | Some(box)
    if box.left < base.x ||
    box.top < base.y ||
    box.right > base.x +. base.width ||
    box.bottom > base.y +. base.height => {
      let box = page->Option.isSome
        ? {
            Ink.left: Math.min(box.left, base.x),
            top: Math.min(box.top, base.y),
            right: Math.max(box.right, base.x +. base.width),
            bottom: Math.max(box.bottom, base.y +. base.height),
          }
        : box
      let margin = pageMargin *. Math.max(box.right -. box.left, box.bottom -. box.top)
      (
        {
          x: box.left -. margin,
          y: box.top -. margin,
          width: box.right -. box.left +. 2. *. margin,
          height: box.bottom -. box.top +. 2. *. margin,
        }: EpureSurface.Model.rect
      )
    }
  | _ => base
  }
  let left = Math.floor(rect.x)
  let top = Math.floor(rect.y)
  {
    x: left,
    y: top,
    width: Math.ceil(rect.x +. rect.width) -. left,
    height: Math.ceil(rect.y +. rect.height) -. top,
  }
}

/** The name of a variant, for the trace. */
let tagOf: 'a => string = %raw(`value => typeof value === "object" && value !== null ? value.TAG : String(value)`)

/** A value as compact JSON, with no functions, for the trace. */
let traceOf: 'a => string = %raw(`value => {
  try { return JSON.stringify(value, (key, x) => typeof x === "function" ? undefined : x) ?? String(value) }
  catch { return String(value) }
}`)

let make = (
  ~settings: option<JSON.t>=?,
  ~onSettings: JSON.t => unit=_ => (),
  ~onTheme: option<string => unit>=?,
  ~onTap: option<Gesture.spot => bool>=?,
  // Each change of a curve of the brush, as a line: the phone page logs it
  // on its server, for the tries.
  ~onTune: option<string => unit>=?,
  // Each step of the tray and of the gestures, as a line: the phone page
  // logs it on its server, to find what a device did. Temporary.
  ~onTrace: option<string => unit>=?,
  ~mobile: bool=false,
  ~page: option<Pages.t>=?,
  ~pages: bool=false,
  ~onPage: Pages.t => unit=_ => (),
  ~paint: option<string>=?,
  // The first zoom, by default `Gesture.startOf`, and the smallest one with the largest one (morse,
  // 2026-12-28: a phone slowed down on a drawing of ten screens).
  ~start: option<float>=?,
  ~zoom as zooms: Gesture.zooms=Gesture.anyZoom,
  // The most tiles of wet paper, of 256 by 256 pad units. Past them, the
  // brush paints only where the paper is wet.
  ~tiles as mostTiles: option<int>=?,
  // The cells of paint for a pad unit: the pixels of the screen.
  ~scale: int=Wet.ofScreen(),
  // The canvas: see the field.
  ~canvas: option<canvas>=?,
): t => {
  let firstView = {...origin, zoom: Gesture.within(start->Option.getOr(Gesture.startOf(zooms)), ~zooms)}
  let (wells, trayAt) = readTray(settings)
  let board = readBoard(settings)
  // A phone paints with 3 lanes: 24 were too slow there (Anna, 2026-12-29).
  let papered = () => {
    let paper = Wet.make(~scale, ~lanes=mobile ? Tune.phoneLanes : Tune.lanes, ~most=?mostTiles)
    paint->Option.forEach(text => Wet.opens(paper, Wet.decode(text)))
    paper
  }
  let paper = papered()
  // While a line or the eraser changes the wet paper: the tiles as they were
  // before it, and what it lays, for undo to lay it again.
  let soaked: ref<option<Wet.patch>> = ref(None)
  let wiping: ref<option<laid>> = ref(None)
  // The brush of the line in hand, and how many of its points it read.
  let hand: ref<option<(Surface.brush<lineStart, Ink.point>, lineStart)>> = ref(None)
  let laidPoints = ref(0)
  // The tilt of the phone that the sensor gave last, and whether the event
  // that the gestures read is a finger's.
  let tilt: ref<option<float>> = ref(None)
  let fingerDraws = ref(false)
  // With `finger`: the brush when a still finger started to load it.
  let restBase: ref<option<Wet.brush>> = ref(None)
  // While a finger smudges: the brush of the pen, and whether its paint went
  // into the wet paper for it, as a step of its own.
  let smudging: ref<option<smudging>> = ref(None)
  // The brush as it showed when a rest took its touch back: the rest starts
  // from that level, and does not jump back to the brush before the touch
  // (Anna, 2026-12-23: a still pen spends paint, and the brush was full
  // again when the rest started to empty it).
  let takenFrom: ref<option<Wet.brush>> = ref(None)
  // What the rest does, from its start to the lift: the pointer that roams
  // and rests again goes on the same way.
  let restRule: ref<option<Gesture.rest>> = ref(None)
  // What the pen held before a touch on a well gave it the well: a hold
  // gives it back (Anna, 2026-12-24).
  let wellFrom: ref<option<(Ink.settings, option<Wet.brush>)>> = ref(None)
  // A step as one line: what came, the state before and after, and the
  // actions. Only with `onTrace`.
  let traces = (name, event, before, after, actions) =>
    onTrace->Option.forEach(logs =>
      logs(
        `${name} ${traceOf(event)} ${tagOf(before)}>${tagOf(after)} ${actions
          ->Array.map(traceOf)
          ->Array.join(" ")}`,
      )
    )
  // The touch on the paper rested, and filled or emptied the brush: its
  // lift keeps the level (Anna, 2026-12-23). A finger rolls as it lifts, and
  // the small line it then drew filled the brush again.
  let rested = ref(false)
  // The eraser rubs the board along a stroke.
  let rubs = ref(false)
  // A stroke read from a file takes its order number as its id: an id made
  // here never equals one.
  let count = ref(0)
  let fresh = () => {
    count := count.contents + 1
    `s${count.contents->Int.toString}`
  }
  // Order numbers leave room between two strokes for the pieces a cut leaves,
  // so a piece stays below the strokes drawn after its stroke.
  let spacing = 16
  let orders = ref(0)
  let nextOrder = () => {
    orders := orders.contents + spacing
    orders.contents
  }
  let kept: kept = {
    pile: Pile.make(~idOf=stroke => stroke.id),
    mine: [],
    writes: false,
    ink: Surface.make(),
    index: Index.make(),
    pages: Map.make(),
    pageOf: Map.make(),
    read: 0,
    readTiles: 0,
    past: [],
    future: [],
    base: papered,
    before: [],
    items: None,
    clock: None,
    game: None,
    tips: None,
  }
  let hasItems = () => kept.ink.items->Map.size > 0
  let freezer = ref(Ink.freezer(~zoom=1.))
  let watch = ref(Freeze.start)
  let watches = (pad: t, next: Freeze.t) => {
    watch := next
    let frozen = Freeze.frozen(next)
    if pad.touchesFrozen != frozen {
      pad.touchesFrozen = frozen
    }
  }
  // What the eraser cut, since it touched, and the ink tiles as they were.
  let erased: ref<option<(array<Pile.change<stroke>>, option<Surface.patch>)>> = ref(None)
  // Where the eraser cut last: its circle goes on at each event.
  let rubbed: ref<option<Ink.point>> = ref(None)
  // While the pen moves on the tray with a selection, the selected strokes
  // show what the lift would give: the way they changed, and what they show.
  let pending: ref<option<array<Pile.change<stroke>>>> = ref(None)
  let showing: ref<option<Tray.reach>> = ref(None)
  // A step of undo of the board opens the palette of that board. Set below.
  let opensFor: ref<(t, int) => unit> = ref((_, _) => ())
  let tells = (pad: t) =>
    onSettings(
      saving(pad.settings, pad.wells, pad.trayAt, ~hidden=pad.trayHidden, ~board=pad.board),
    )
  let keepsHistory = (pad: t) => {
    pad.undoable = kept.past->Array.length > 0
    pad.redoable = kept.future->Array.length > 0
  }
  let wets = (pad: t) => pad.wetted = pad.wetted + 1
  // Changes only these strokes. The views that draw them hear it.
  let changing = (pad: t, changes: array<Pile.change<stroke>>) => {
    let {pile} = owned(pad)
    if changes != [] {
      Pile.changes(pile, changes)
      // A view that follows the strokes reads them before `mine` is set: it
      // must not take them for a list of the host.
      kept.writes = true
      pad.strokes = Pile.frozen(pile)
      kept.mine = pad.strokes
      kept.writes = false
    }
  }
  // The oldest steps go, and what they laid stays in the base.
  let drops = count =>
    if count > 0 {
      kept.past
      ->Array.slice(~start=0, ~end=count)
      ->Array.forEach(old => old.laid->Option.forEach(laid => kept.before->Array.push(laid)))
      kept.past = kept.past->Array.slice(~start=count)
    }
  // Undo keeps the wet paint of the newest steps, up to the budget: the older
  // steps keep only what they laid.
  let trims = () => {
    let dissolves = (laid: laid) =>
      switch laid {
      | Dissolved(_) => true
      | _ => false
      }
    let lifts = (moment: moment) => moment.laid->Option.mapOr(false, dissolves)
    let firstLift = kept.before->Array.some(dissolves) ? 0 : kept.past->Array.findIndex(lifts)
    let total = ref(0.)
    let keeps = (moment: moment) =>
      if moment.laid != None && !lifts(moment) && Surface.changed(moment.patch, wetLayer) {
        total := total.contents +. Surface.bytes(moment.patch, wetLayer)
        total.contents > paintBudget && !(firstLift >= 0 && kept.past->Array.at(-1)->Option.mapOr(false, last => last === moment))
          ? {...moment, patch: Surface.sheds(moment.patch, wetLayer)}
          : moment
      } else {
        moment
      }
    let newestFirst = moments => moments->Array.toReversed->Array.map(keeps)->Array.toReversed
    // A step with no paint lays all the paint again at its undo. With lifts of ink in it, that took 3 s on a Mac, and
    // an iPad took the GPU away (Anna, 2027-01-02). So no step after a lift loses its
    // paint: the oldest steps go in its place.
    let wet = ref(0.)
    let full = firstLift < 0 ? -1 : kept.past->Array.findLastIndexWithIndex((moment, index) => {
      wet := wet.contents +. (lifts(moment) ? 0. : Surface.bytes(moment.patch, wetLayer))
      index >= firstLift && wet.contents > paintBudget
    })
    drops(Math.Int.min(full + 1, kept.past->Array.length - 1))
    kept.past = newestFirst(kept.past)
    kept.future = newestFirst(kept.future)
    // No step paints the lines of a brush again: past the budget of its paint,
    // the oldest steps go.
    let total = ref(0.)
    let first = kept.past->Array.findLastIndex(moment => {
      total :=
        total.contents +.
        Surface.bytes(moment.patch, tipLayer) +.
        (lifts(moment) ? Surface.bytes(moment.patch, wetLayer) : 0.)
      total.contents > tipsBudget
    })
    drops(Math.Int.min(first + 1, kept.past->Array.length - 1))
  }
  // A new step: the oldest of 201 goes, and what it laid stays in the base.
  let keeps = (pad: t, moment: moment) => {
    kept.past = [...kept.past, moment]
    drops(kept.past->Array.length - 200)
    kept.future = []
    trims()
    keepsHistory(pad)
  }
  let remembers = (pad: t, ~patch: option<Surface.patch>=?, ~laid=?, changes: array<Pile.change<stroke>>) =>
    keeps(pad, {way: Local(Pile.reversed(changes)), patch, ?laid})
  let paging = (pad: t, page: Pages.t) => {
    pad.page = page
    onPage(page)
  }
  // The person gave the desk a new color: a step of undo. Changes of the
  // desk in a row are one step, which keeps the color before the first.
  let desks = (pad: t, desk: string) => {
    switch kept.past->Array.at(-1) {
    | Some({desk: ?Some(_), way: Local([]), patch: None}) if kept.future == [] => ()
    | _ => keeps(pad, {way: Local([]), patch: None, desk: pad.page.desk})
    }
    paging(pad, {...pad.page, desk})
  }
  // A step back or forth: the strokes, the paint and the ink tiles of the
  // step take their place, and the step answers what they replaced.
  let goesTo = (pad: t, moment: moment) => {
    let {ink} = owned(pad)
    let desk = moment.desk->Option.map(desk => {
      let before = pad.page.desk
      paging(pad, {...pad.page, desk})
      before
    })
    let way = switch moment.way {
    | Local(changes) => {
        changing(pad, changes)
        Local(Pile.reversed(changes))
      }
    | Whole(list) => {
        let before = Pile.frozen(kept.pile)
        pad.strokes = list
        ignore(owned(pad))
        Whole(before)
      }
    }
    let patch = moment.patch->Option.map(patch => ink->Surface.swap(patch))
    if patch->Option.mapOr(false, patch => patch.tiles != None) {
      pad.placed = pad.placed + 1
    }
    if patch->Option.mapOr(false, patch => patch.paints != []) {
      wets(pad)
    }
    // The board gives its paint back, and the brush the paint it held, unless
    // the person filled the brush since (Anna, 2026-12-24).
    let board = moment.board->Option.map(({palette, cells, brush, now}) => {
      opensFor.contents(pad, palette)
      let cells = Board.swaps(pad.board, cells)
      if pad.brush == now {
        pad.brush = brush
      }
      pad.painted = pad.painted + 1
      tells(pad)
      {palette, cells, brush: now, now: brush}
    })
    if board == None {
      pad.selection = []
    }
    {way, patch, ?desk, laid: ?moment.laid, ?board}
  }
  // All the paint again, from the base and what the steps of the past laid.
  let paintsAgain = (pad: t) => {
    Wet.clears(pad.paper)
    // No copy of a tile for undo: the scratch patch already holds each key.
    let scratch = Dict.make()
    kept.base().tiles->Dict.forEachWithKey((tile, key) => {
      Wet.changes(tile)
      pad.paper.tiles->Dict.set(key, tile)
      scratch->Dict.set(key, None)
    })
    let laid = kept.past->Array.filterMap(moment => moment.laid)
    [...kept.before, ...laid]->Array.forEach(one =>
      laysAgain(pad.paper, scratch, one, ~within=?sheetOf(pad), ~alone=false)
    )
    wets(pad)
  }
  // A tile of the wet paper as it was before the line or the eraser in hand, if that changed it.
  let wasWet = key => soaked.contents->Option.flatMap(patch => patch->Dict.get(key))
  // What changed in the wet paper, for the surface.
  let rec wetChange = (pad: t, patch: Wet.patch): EpureSurface.Paint.change => {
    swaps: () => wetChange(pad, Wet.swaps(pad.paper, patch)),
    bytes: () => Wet.weightOf(patch),
  }
  let rec tipChange = (tips: Tip.engine, patch): EpureSurface.Paint.change => {
    swaps: () => tipChange(tips, tips.swaps(patch)),
    bytes: () => tips.bytes(patch),
  }
  // The wet paper that a line of ink lifts from, with the patch of its step.
  let liftsOf = (paper: Wet.t, patch: unit => Wet.patch, ~before, ~share): option<Tip.lifts> =>
    paper.engine.contents->Option.map((engine): Tip.lifts => {
      share,
      at: key =>
        paper.tiles
        ->Dict.get(key)
        ->Option.filter(tile => tile.scale == paper.scale.contents)
        ->Option.map(tile => Wet.gpuOf(engine, tile).handle),
      was: key =>
        switch before(key) {
        | Some(Some(tile)) => Some(Wet.gpuOf(engine, tile).handle)
        | _ => None
        },
      opens: key => {
        let (column, row) = Wet.placeOfKey(key)
        let wide = Wet.wideOf(paper.scale.contents)
        let (x, y) = (column * wide, row * wide)
        Wet.gpuParts(paper, engine, patch(), x, y, x + wide - 1, y + wide - 1, ~existing=true)
        ->Array.get(0)
        ->Option.map(part => part.handle)
      },
    })
  // The lift of the line in hand, to do it again: see `Dissolved`.
  let lifting: ref<option<laid>> = ref(None)
  // What a line of ink took from the wet paper: the blocks that it touched. The copies of the
  // whole tiles go at once. With them, some smudges filled the GPU of an iPad (Anna, 2027-01-02).
  let packsLift = (pad: t, tips: Tip.engine, patch: Wet.patch) =>
    liftsOf(pad.paper, () => patch->Dict.mapValues(_ => None), ~before=key => patch->Dict.get(key), ~share=0.)
    ->Option.flatMap(lifts => tips.packs(patch->Dict.keysToArray, lifts))
    ->Option.map(change => {
      patch->Dict.valuesToArray->Array.forEach(tile =>
        tile->Option.forEach(tile => tile.gpu->Option.forEach(gpu => gpu.engine.frees(gpu.handle)))
      )
      change
    })
  // The layers of paint. The wet paper opens a patch at its first change.
  let opened = (pad: t) =>
    switch soaked.contents {
    | Some(patch) => patch
    | None => {
        let patch = Dict.make()
        soaked := Some(patch)
        pad.paper.full := false
        patch
      }
    }
  let tellsFull = (pad: t) =>
    if pad.paper.full.contents {
      pad.paper.full := false
      pad.notice = Some("The paper is full. The brush paints only where the paper is wet. Undo or erase to get room.")
    }
  let layers = (pad: t): array<Surface.layer> => [
    {
      name: wetLayer,
      wipes: (a, b, ~width) => {
        let opacity = pad.settings.eraserOpacity
        Wet.wipe(pad.paper, opened(pad), {x: a.x, y: a.y}, {x: b.x, y: b.y}, ~width, ~opacity)
        let b: Ink.point = {x: b.x, y: b.y, p: 1.}
        wiping :=
          switch wiping.contents {
          | Some(Wiped({raw, width, opacity})) => Some(Wiped({raw: [...raw, b], width, opacity}))
          | _ => Some(Wiped({raw: [b], width, opacity}))
          }
      },
      ends: () => {
        let lifter = lifting.contents == None ? None : kept.tips
        lifter->Option.forEach(tips => tips.rests())
        let patch = soaked.contents->Option.filter(patch => Dict.keysToArray(patch) != [])
        let packed = switch (lifter, patch) {
        | (Some(tips), Some(patch)) => packsLift(pad, tips, patch)
        | _ => None
        }
        soaked := None
        tellsFull(pad)
        // A tile that the eraser left bare goes.
        if wiping.contents != None {
          patch->Option.forEach(patch => Wet.dropsBare(pad.paper, patch))
        }
        packed == None ? patch->Option.map(patch => wetChange(pad, patch)) : packed
      },
      clears: () => {
        Wet.clears(pad.paper)
        None
      },
    },
    {
      name: tipLayer,
      wipes: (a, b, ~width) =>
        kept.tips->Option.forEach(tips =>
          tips.wipes(
            {x: a.x, y: a.y},
            {x: b.x, y: b.y},
            Math.max(width /. 2., 1.),
            pad.settings.eraserOpacity,
            // The wet paper was wiped first: its patch has the tiles as they were.
            key =>
              switch (pad.paper.engine.contents, wasWet(key)) {
              | (Some(engine), Some(Some(tile))) => Some(Wet.gpuOf(engine, tile).handle)
              | _ => None
              },
          )
        ),
      ends: () => {
        let change = kept.tips->Option.flatMap(tips => tips.ends()->Option.map(patch => tipChange(tips, patch)))
        tellsFull(pad)
        change
      },
      clears: () => kept.tips->Option.flatMap(tips => tips.clears()->Option.map(patch => tipChange(tips, patch))),
    },
  ]
  let surfaceOf = (pad: t) => {
    if kept.ink.paints == [] {
      kept.ink.paints = layers(pad)
    }
    kept.ink
  }
  // A step that kept no wet paint: its undo lays all the paint again,
  // and its redo lays its own paint again, on the paper as it was before it.
  let lost = (moment: moment) => moment.laid != None && !Surface.changed(moment.patch, wetLayer)
  let undo = (pad: t) => {
    ignore(owned(pad))
    kept.past
    ->Array.at(-1)
    ->Option.forEach(moment => {
      kept.past = kept.past->Array.slice(~start=0, ~end=kept.past->Array.length - 1)
      let back = goesTo(pad, moment)
      if lost(moment) {
        paintsAgain(pad)
      }
      kept.future = [...kept.future, back]
      trims()
      keepsHistory(pad)
    })
  }
  let redo = (pad: t) => {
    ignore(owned(pad))
    kept.future
    ->Array.at(-1)
    ->Option.forEach(moment => {
      kept.future = kept.future->Array.slice(~start=0, ~end=kept.future->Array.length - 1)
      let back = goesTo(pad, moment)
      let back = switch moment.laid {
      | Some(laid) if lost(moment) => {
          let patch = Dict.make()
          laysAgain(pad.paper, patch, laid, ~within=?sheetOf(pad))
          wets(pad)
          let wet = Some({Surface.tiles: None, paints: [(wetLayer, wetChange(pad, patch))]})
          {...back, patch: Surface.join(wet, back.patch)}
        }
      | _ => back
      }
      kept.past = [...kept.past, back]
      trims()
      keepsHistory(pad)
    })
  }
  // The history starts again, from the paint the paper holds now.
  let restarts = (pad: t, ~base=?) => {
    kept.past = []
    kept.future = []
    // The next steps start from the strokes of now: else the undo of paint
    // gives back the strokes of before.
    ignore(owned(pad))
    kept.base = switch base {
    | Some(base) => base
    | None => {
        let copied = (tiles: Dict.t<Wet.tile>) => tiles->Dict.mapValues(Wet.copy)
        let tiles = copied(pad.paper.tiles)
        () => {...pad.paper, tiles: copied(tiles), engine: ref(None), full: ref(false)}
      }
    }
    kept.before = []
    keepsHistory(pad)
  }
  let seconds = (point: option<Ink.point>) =>
    point->Option.flatMap(point => point.t)->Option.mapOr(Float.Constants.nan, t => t /. 1000.)
  // The lift gives the ink to its tiles: the strokes to lay, one for each part.
  let tiled = (pad: t, stroke: stroke) =>
    if hasItems() {
      let (parts, patch) = kept.ink->Surface.write(
        {
          id: stroke.id,
          points: plain(stroke.raw),
          down: seconds(stroke.raw[0]),
          up: seconds(stroke.raw->Array.at(-1)),
        },
        ~zoom=pad.view.zoom,
        ~whole=isArea(stroke),
      )
      (partsOf(stroke, parts, pad.settings), Some(patch))
    } else {
      ([stroke], None)
    }
  // Strokes that moved, as the surface takes them. The parts of a cut stroke
  // that moved together are one stroke again.
  let regrouped = (pad: t, strokes: array<(stroke, stroke)>) => {
    let {ink} = kept
    let gone = strokes->Array.map(((before, _)) => before.id)
    let ids = Set.fromArray(gone)
    let groups = Map.make()
    strokes->Array.forEach(((before, after)) => {
      let pen = switch ink->Tiles.holdOf(before.id) {
      | Some({pen}) if ink.pens->Tiles.listed(pen)->Array.every(id => ids->Set.has(id)) => pen
      | _ => before.id
      }
      groups->Map.set(pen, [...groups->Map.get(pen)->Option.getOr([]), (before, after)])
    })
    // A part is never erased out of the middle of a stroke that is joined.
    let whole = (parts: array<(stroke, stroke)>) =>
      parts->Array.everyWithIndex(((one, _), index) =>
        index == 0 ||
          switch (
            parts->Array.get(index - 1)->Option.flatMap(((before, _)) => before.raw->Array.at(-1)),
            one.raw[0],
          ) {
          | (Some(a), Some(b)) => Math.hypot(a.x -. b.x, a.y -. b.y) < 0.01
          | _ => false
          }
      )
    let made =
      groups
      ->Map.entries
      ->Array.fromIterator
      ->Array.flatMap(((pen, parts)) =>
        switch parts {
        | [(before, after)] => [([before], after)]
        | parts if whole(parts) =>
          rejoined(parts->Array.map(((_, after)) => after), ~id=pen, pad.settings)->Option.mapOr(
            [],
            one => [(parts->Array.map(((before, _)) => before), one)],
          )
        | parts => parts->Array.map(((before, after)) => ([before], after))
        }
      )
    // They keep their own pauses, and the last one ends now.
    let times = made->Array.map(((before, _)) => {
      let holds = before->Array.filterMap(stroke => ink->Tiles.holdOf(stroke.id))
      holds[0]->Option.mapOr((Float.Constants.nan, Float.Constants.nan), hold => (
        hold.down,
        hold.up,
      ))
    })
    let now = kept.clock->Option.getOr(-1e9)
    let last =
      times->Array.reduce(Float.Constants.negativeInfinity, (last, (_, up)) =>
        Float.isNaN(up) ? last : Math.max(last, up)
      )
    let then = time => Float.isNaN(time) ? now : now -. (last -. time)
    let pens = made->Array.mapWithIndex(((_, stroke), index): Surface.pen => {
      let (down, up) = times->Array.getUnsafe(index)
      {id: stroke.id, points: plain(stroke.raw), down: then(down), up: then(up)}
    })
    let areas = Set.fromArray(
      made->Array.filterMap(((_, stroke)) => isArea(stroke) ? Some(stroke.id) : None),
    )
    (made, pens, gone, id => areas->Set.has(id))
  }
  // Strokes that moved go to the tiles of their new place, and are cut again.
  // The answer says what each stroke becomes.
  let retiled = (pad: t, strokes: array<(stroke, stroke)>) => {
    let (made, pens, gone, whole) = regrouped(pad, strokes)
    let (parts, patch) = kept.ink->Surface.again(pens, ~gone, ~zoom=pad.view.zoom, ~whole)
    let becomes = Map.make()
    made->Array.forEachWithIndex(((before, stroke), index) =>
      before->Array.forEachWithIndex((one, place) =>
        becomes->Map.set(
          one,
          place == 0 ? partsOf(stroke, parts->Array.getUnsafe(index), pad.settings) : [],
        )
      )
    )
    (becomes, patch)
  }
  // The lines from the ink to its items. A move of the selection runs the same
  // rules as its drop.
  let linesOf = (pad: t) =>
    if pad.links == Never || pad.links == Selected && pad.selection == [] || pad.placed < 0 {
      freeze([])
    } else {
      let {ink} = owned(pad)
      let lines = ids => {
        let tiles = switch pad.links {
        | Always => ink->Tiles.madeTiles
        | _ =>
          Set.fromArray(
            ids->Array.filterMap(id => ink->Tiles.holdOf(id)->Option.map(hold => hold.tile)),
          )
          ->Set.values
          ->Array.fromIterator
          ->Array.filterMap(id => ink.tiles->Map.get(id))
        }
        tiles->Array.filterMap(tile => ink->Tiles.linkOf(tile))
      }
      let shift = shiftOf(pad)
      freeze(
        if shift == Ink.noShift || !hasItems() {
          lines(pad.selection)
        } else {
          let moved = selected(pad)->Array.map(stroke => {
            let place = placeOf(pad, stroke)
            let raw = stroke.raw->Array.map(point => Ink.shifted(movedPoint(point, place), shift))
            (stroke, {...stroke, raw})
          })
          let (_, pens, gone, whole) = regrouped(pad, moved)
          ink->Surface.preview(pens, ~gone, ~zoom=pad.view.zoom, ~whole, parts =>
            lines(parts->Array.flat->Array.map(part => part.id))
          )
        },
      )
    }
  // With `finger`, lines become the pixels of the paper, with no change on
  // the screen, as one step: its undo gives the strokes back. With no
  // painter, the strokes stay.
  // The strokes among those asked that soak. A stroke whose tiles are all wet already costs nothing, and always
  // soaks. The others soak while the budget has room, the nearest the
  // middle of the screen first; the rest stay ink. `only` names the
  // strokes that soak when they are not all, and the count that stay ink.
  // The host's limit of wet tiles counts too.
  let soakedOf = (pad: t, asked: array<stroke>) => {
    let wet = Set.fromArray(pad.paper.tiles->Dict.keysToArray)
    let room = pad.soakBudget - wet->Set.size
    let {x: cx, y: cy} = View.toPad(pad.view, middleOf(pad))
    let far = stroke => {
      let box = widthBox(pad, stroke)
      Math.hypot((box.left +. box.right) /. 2. -. cx, (box.top +. box.bottom) /. 2. -. cy)
    }
    let taken = Set.make()
    let soaked = Set.make()
    let left = Wet.roomOf(pad.paper)->Option.getOr(Int.Constants.maxValue)
    let bare = keys => keys->Array.filter(key => !(pad.paper.tiles->Dict.has(key)))->Array.length
    asked
    ->Array.map(stroke => (stroke, far(stroke)))
    ->Array.toSorted(((_, a), (_, b)) => a -. b)
    ->Array.forEach(((stroke, _)) => {
      let more = tilesOfInk(pad, [stroke])->Array.filter(key => !(wet->Set.has(key)) && !(taken->Set.has(key)))
      if taken->Set.size + more->Array.length <= room && bare([...taken->Set.values->Array.fromIterator, ...more]) <= left {
        more->Array.forEach(key => taken->Set.add(key))
        soaked->Set.add(stroke.id)
      }
    })
    let strokes = asked->Array.filter(stroke => soaked->Set.has(stroke.id))
    let kept = asked->Array.length - strokes->Array.length
    let only = strokes->Array.length == pad.strokes->Array.length ? None : Some(strokes->Array.map(stroke => stroke.id))
    (strokes, only, kept)
  }
  // The tiles take their pictures, and the strokes go, as one step.
  let soaksWith = (pad: t, strokes: array<stroke>, rasters: option<array<Wet.raster>>) =>
    rasters->Option.forEach(rasters => {
      let {pile, ink} = owned(pad)
      let held = strokes->Array.filter(stroke => ink->Tiles.holdOf(stroke.id) != None)
      let tiles = held == [] ? None : Some(ink->Surface.remove(held->Array.map(stroke => stroke.id)))
      let patch = Dict.make()
      rasters->Array.forEach(raster => Wet.soaks(pad.paper, patch, raster))
      let wet = Some({Surface.tiles: None, paints: [(wetLayer, wetChange(pad, patch))]})
      let paint = Surface.join(wet, surfaceOf(pad)->Surface.clearsPaint(tipLayer))
      let changes = Pile.replacing(pile, strokes, _ => [])
      changing(pad, changes)
      pad.selection = []
      keeps(
        pad,
        {way: Local(Pile.reversed(changes)), patch: Surface.join(tiles, paint), laid: Soaked(rasters)},
      )
      wets(pad)
    })
  // The strokes soak into the tiles that their ink meets. With the view's
  // frames, it takes three: the wet option shows the progress, the pictures
  // of the tiles are drawn, then the tiles take them.
  let soaks = (pad: t, asked, ~then) => {
    let (strokes, only, kept) = soakedOf(pad, asked)
    pad.notice = kept == 0
      ? None
      : Some(
          `The device holds no more wet paper. ${kept->Int.toString} ${kept == 1 ? "line stays" : "lines stay"} ink.`,
        )
    switch pad.frames {
    | Some(frame) if strokes != [] || freshly(pad) => {
        pad.soaking = Some(0.)
        frame(() => {
          let rasters = rastersOf(pad, strokes, ~only)
          pad.soaking = Some(0.5)
          frame(() => {
            soaksWith(pad, strokes, rasters)
            pad.soaking = None
            then()
          })
        })
      }
    | _ => {
        soaksWith(pad, strokes, rastersOf(pad, strokes, ~only))
        then()
      }
    }
  }
  // The paint of another brush goes into the wet paper first: the tiles hold the
  // paint of one brush. Only an undo past a change of brush brings it back.
  let settles = (pad: t) =>
    kept.tips->Option.forEach(tips =>
      if tips.keys() != [] && (smudging.contents != None || tips.held() != pad.paintsWith) {
        soaksWith(pad, [], rastersOf(pad, [], ~only=Some([])))
      }
    )
  // The switch to wet turns no line into paint (Anna, 2026-12-24): the vector
  // lines stay above the paint, until the person makes pixels of them.
  let setting = (pad: t, settings: Ink.settings) => {
    // The refill goes off with a clean brush.
    if settings.drop == "empty" && pad.settings.drop != "empty" {
      pad.brush = Some({color: None, load: 0.})
    }
    pad.settings = settings
    tells(pad)
  }
  let meetsPen = (pad: t) =>
    if !pad.settings.penMet {
      setting(pad, {...pad.settings, penMet: true})
    }
  // The selected vector lines, or all of them with none selected, become
  // pixels, then the function runs. The paint of the brush in hand soaks with
  // them: it lies under the vector lines.
  let pixels = (pad: t, ~then) => {
    let chosen = selected(pad)
    let lines = chosen == [] ? pad.strokes : chosen
    if lines != [] {
      soaks(pad, lines, ~then=() => {
        tells(pad)
        then()
      })
    }
  }
  // The lines that this stroke of the eraser cut: at the lift, those that fell apart become
  // several.
  let cutLines: Set.t<string> = Set.make()
  let joinsErased = (pad: t, changes, tiles) =>
    if changes != [] {
      changing(pad, changes)
      erased :=
        erased.contents->Option.map(((before, patch)) => (
          Pile.joined(before, changes),
          Surface.join(patch, tiles),
        ))
    }
  let splits = (pad: t) => {
    let {pile, ink} = owned(pad)
    let split = []
    let strokes = cutLines->Set.values->Array.fromIterator->Array.filterMap(id => Pile.find(pile, id))
    cutLines->Set.clear
    let changes = Pile.replacing(pile, inOrder(pad, strokes), stroke =>
      switch ink->Surface.shown(stroke.id) {
      | None => stroke->splitLine(pad.settings, ~pieceId=fresh)
      | Some(at) => {
          let now = movedTo(stroke, at)
          switch now->splitLine(pad.settings, ~pieceId=fresh) {
          | [one] if one === now => [stroke]
          | pieces => {
              split->Array.push((stroke.id, pieces->Array.map(piece => (piece.id, plain(piece.raw)))))
              pieces
            }
          }
        }
      }
    )
    joinsErased(pad, changes, split == [] ? None : Some(ink->Surface.split(split)))
  }
  let erasesLines = (pad: t, a: Ink.point, b: Ink.point, ~width) => {
    let reach = width /. 2.
    let {pile, ink} = owned(pad)
    let near = strokesIn(
      pad,
      {
        left: Math.min(a.x, b.x) -. reach,
        top: Math.min(a.y, b.y) -. reach,
        right: Math.max(a.x, b.x) +. reach,
        bottom: Math.max(a.y, b.y) +. reach,
      },
    )
    let changes = Pile.replacing(pile, inOrder(pad, near), stroke => {
      // The eraser comes to where the stroke was written: its item moves and stretches both.
      let back = switch ink->Surface.shown(stroke.id) {
      | None => point => point
      | Some(at) => (point: Ink.point) => {...point, x: (point.x -. at.x) /. at.stretch, y: point.y -. at.y}
      }
      let (a, b) = (back(a), back(b))
      let after = cuts(stroke, a, b, width, pad.settings)
      if after !== stroke {
        cutLines->Set.add(stroke.id)
      }
      [after]
    })
    joinsErased(pad, changes, None)
  }
  // The eraser of gouache, of the pencil and of the vector pen takes all.
  let erases = (pad: t, a: Ink.point, b: Ink.point) => {
    let width = eraserWidth(pad)
    erasesLines(pad, a, b, ~width)
    if painting(pad) {
      surfaceOf(pad)->Surface.wipes({x: a.x, y: a.y}, {x: b.x, y: b.y}, ~width)
      wets(pad)
    }
  }
  let isWet = (pad: t) => pad.settings.paper == "wet"
  // The finger starts to smudge: with the smudge of gouache, whatever the pen paints
  // with, since only wet paper holds the paint of all the brushes. The tray keeps
  // showing the brush of the pen, which gets its paint back at the lift.
  let startsSmudge = (pad: t) => {
    let before = kept.past->Array.at(-1)
    smudging := Some({brush: pad.brush, soaked: false})
    settles(pad)
    smudging := Some({brush: pad.brush, soaked: kept.past->Array.at(-1) !== before})
    pad.glimpse = Some(shownBrush(pad))
    pad.brush = Some({color: None, load: 0.})
  }
  let endsSmudge = (pad: t) => {
    smudging.contents->Option.forEach(({brush}) => pad.brush = brush)
    smudging := None
    pad.glimpse = None
  }
  // The stroke in hand paints on the wet paper.
  let paintsWet = (pad: t) => isWet(pad) || smudging.contents != None
  // The pen up on wet paper: with the refill on, the brush takes the pen's
  // color and a full load; off, it is clean, so the next smudge starts with
  // none of the paint of the last (Anna, 2026-12-26). The lift of a rest keeps
  // what the rest loaded. Refused: a smudge that stays dirty, as dirty fingers;
  // a refill with the color the brush held at the lift.
  let refills = (pad: t) =>
    if !rested.contents {
      pad.brush = pad.settings.drop == "empty" ? Some({color: None, load: 0.}) : None
    }
  // With the gravity, a finger's line takes the width of the tilt: each
  // point keeps its factor as its `p`, swayed from the point before. With
  // no sensor, the factor is 1.
  let graved = (pad: t) => pad.settings.gravity && fingerDraws.contents
  let tilted = (point: Ink.point, ~before: option<Ink.point>): Ink.point => {
    let next = tilt.contents->Option.mapOr(1., Ink.byTilt)
    let p = switch (before, before->Option.flatMap(one => one.t), point.t) {
    | (Some(last), Some(then), Some(now)) => Ink.swayed(last.p, next, now -. then)
    | _ => next
    }
    {...point, p}
  }
  let freshAt = (pad: t, at: Gesture.spot) =>
    kept.tips->Option.flatMap(tips =>
      tips.at(spotOf(padPointOf(pad, at)))->Option.map(((r, g, b)) => Color.ofBytes(r, g, b))
    )
  // The paint under a point of the window, for a rest on wet paper: the vector
  // lines and the paint of ink lie over it.
  let paintAt = (pad: t, at: Gesture.spot) =>
    switch inkLevels(pad) ? strokeAt(pad, at) : None {
    | Some(stroke) => Some(Color.ofHex(shownColor(pad, wellColorOf(pad, stroke))))
    | None =>
      switch inkLevels(pad) ? freshAt(pad, at) : None {
      | Some(color) => Some(color)
      | None => Wet.at(pad.paper, spotOf(padPointOf(pad, at)))->Option.map(Pair.first)
      }
    }
  // The level that ink had at the end of its last line: a line that goes on from
  // it keeps the paint of the tip.
  let left: ref<option<float>> = ref(None)
  // The brushes, with the acts of the surface. The vector pen freezes the curves
  // of its line.
  let vector = (pad: t): Surface.brush<lineStart, Ink.point> => {
    atOnce: true,
    begins: ({zoom}) => freezer := Ink.freezer(~zoom),
    goes: (raw, ~lifted) =>
      pad.live->Option.forEach(live =>
        if !isArea(live) {
          Brush.freezes(brushOf(live), freezer.contents, raw, pad.settings, ~lifted)
          pad.tail = freezer.contents.tail
          laidPoints := raw->Array.length
        }
      ),
  }
  // Gouache, by the rule of the board. Until the first pressure is settled the
  // brush lays nothing. Then the pressures that `Ink.felt` gives to the points
  // already laid do not change, so undo can lay all the points again at once.
  let gouache = (pad: t): Surface.brush<lineStart, Ink.point> => {
    let start = ref(None)
    {
      atOnce: true,
      begins: given => start := Some(given),
      goes: (raw, ~lifted) =>
        start.contents->Option.forEach(({settings, zoom}) =>
          // A line with the tilt waits for no pressure.
          if lifted || settings.gravity || Ink.settled(raw) {
            pad.brush = Some(
              brushed(pad.paper, opened(pad), wetBrush(pad), raw, settings, ~zoom, ~laid=laidPoints.contents, ~moist=smudging.contents != None, ~within=?sheetOf(pad)),
            )
            laidPoints := raw->Array.length
            // The GPU keeps the brush during the line: it comes back at the lift.
            if lifted {
              pad.brush = pad.brush->Option.map(brush => Wet.settled(pad.paper, brush))
            } else if smudging.contents == None {
              pad.glimpse = pad.brush->Option.map(brush => Wet.glimpsed(pad.paper, brush))
            }
            wets(pad)
          }
        ),
    }
  }
  // Ink and the pencil, on the GPU. With the pressure, a line waits until
  // its first pressure is known: Safari's first value is too hard, and paint
  // that is laid does not get thinner, so a gentle line started with a blob
  // (Anna, 2026-12-24).
  // The limit of wet tiles counts the tiles of the brush in hand with those of the
  // paper: they become one paper.
  let roomsFor = (pad: t, tips: Tip.engine, key, ~most) => {
    let {tiles} = pad.paper
    if tiles->Dict.has(key) {
      true
    } else {
      let fresh = tips.keys()
      let more = fresh->Array.filter(key => !(tiles->Dict.has(key)))->Array.length
      let fits = fresh->Array.includes(key) || tiles->Dict.keysToArray->Array.length + more < most
      if !fits {
        pad.paper.full := true
      }
      fits
    }
  }
  // The lift of a finished line, to do it again.
  let dissolves = (start: Tip.start, packed) => Dissolved(
    (paper, patch) =>
      kept.tips->Option.forEach(tips =>
        tips.lifts(
          {
            ...start,
            lifts: ?liftsOf(
              paper,
              () => patch,
              ~before=key => patch->Dict.get(key),
              ~share=start.lifts->Option.mapOr(0., one => one.share),
            ),
          },
          packed,
        )
      ),
  )
  let tipped = (pad: t, tips: Tip.engine, kind: Tip.kind): Surface.brush<lineStart, Ink.point> => {
    let levels = kind == Ink
    let start = ref(None)
    let began: ref<option<Tip.start>> = ref(None)
    {
      atOnce: false,
      begins: ({held, hex, settings, nib} as given) => {
        start := Some(given)
        let held = levels ? held : None
        let load = held->Option.mapOr(pad.fullLoad, brush => brush.load)
        let share = Tip.lifted.contents
        let tipStart: Tip.start = {
          kind,
          nib,
          mode: Mix.indexOf(settings.mix),
          density: Tip.densityOf(
            held->Option.flatMap(brush => brush.color)->Option.getOr(levels ? penPaint(pad) : Color.ofHex(hex)),
          ),
          load,
          opacity: Tip.opacityOf(hex),
          force: settings.opacity *. Tip.smudgeForce.contents,
          keeps: switch (left.contents, held) {
          | (Some(left), Some(_)) => Math.abs(load -. left) < 1e-6
          | _ => false
          },
          allows: ?(pad.paper.most->Option.map(most => key => roomsFor(pad, tips, key, ~most))),
          lifts: ?(levels ? liftsOf(pad.paper, () => opened(pad), ~before=wasWet, ~share) : None),
        }
        lifting := None
        began := Some(tipStart)
        tips.begins(tipStart)
      },
      goes: (raw, ~lifted) =>
        start.contents->Option.forEach(({settings, width}) =>
          if lifted || !settings.pressure || Ink.settled(raw) {
            laidPoints := raw->Array.length
            let (points, steady) = Tip.pieces(
              Tip.pointsOf(raw, {...settings, width}, ~scale=pad.paper.scale.contents, ~tips=?Tip.ruleOf(kind).tips),
            )
            let packed = Tip.packed(points)
            tips.goes(packed, lifted ? points->Array.length : steady)
            if lifted && levels {
              lifting := began.contents->Option.map(start => dissolves(start, packed))
            }
            if levels && !lifted {
              // The buttons show the level along the line.
              pad.glimpse = Some({...wetBrush(pad), load: tips.level()})
            }
          }
        ),
    }
  }
  // The points that came since the last frame. The painter asks for them before
  // it draws.
  let brushing = (pad: t, ~lifted=false) =>
    switch (hand.contents, pad.live) {
    | (Some((brush, _)), Some(live)) if lifted || live.raw->Array.length != laidPoints.contents =>
      brush.goes(live.raw, ~lifted)
    | _ => ()
    }
  // The eraser of ink is a smudge that removes, to lift light (Anna, 2027-01-02: "smudge + ink
  // remover"). It lifts old paint and takes fresh ink as the smudge does, at each pass, and the
  // ink in its tip never comes back. Its opacity says how strong it is. It takes no vector line.
  // Refused: a band that took its share once for a line, which felt like an eraser.
  let damp: ref<option<(array<Ink.point>, Ink.settings, Tip.start)>> = ref(None)
  let damps = (pad: t, ~lifted=false) =>
    switch (damp.contents, kept.tips) {
    | (Some((raw, settings, start)), Some(tips)) if lifted || !settings.pressure || Ink.settled(raw) => {
        let (points, steady) = Tip.pieces(Tip.pointsOf(raw, settings, ~scale=pad.paper.scale.contents))
        let packed = Tip.packed(points)
        tips.goes(packed, lifted ? points->Array.length : steady)
        if lifted {
          lifting := Some(dissolves(start, packed))
        }
        wets(pad)
      }
    | _ => ()
    }
  let startsDamp = (pad: t, point: Ink.point) =>
    kept.tips->Option.forEach(tips => {
      settles(pad)
      let settings = {
        ...pad.settings,
        width: eraserWidth(pad),
        gravity: false,
        pressure: pad.settings.pressure && !graved(pad),
        brushAngle: pad.settings.brushAngle -. View.degrees(pad.view),
      }
      // The surface gives its layers to the first line.
      ignore(surfaceOf(pad))
      let start: Tip.start = {
        kind: Ink,
        nib: nibOf(settings, point),
        mode: 0,
        density: [0., 0., 0.],
        load: 0.,
        opacity: 1.,
        keeps: false,
        allows: ?(pad.paper.most->Option.map(most => key => roomsFor(pad, tips, key, ~most))),
        lifts: ?liftsOf(pad.paper, () => opened(pad), ~before=wasWet, ~share=Tip.lifted.contents),
        takes: {share: pad.settings.eraserOpacity, fresh: Tip.eraserForce.contents},
      }
      lifting := None
      tips.begins(start)
      damp := Some(([point], settings, start))
    })
  let rec applies = (pad: t, action: Gesture.action) => {
    let byFinger = fingerDraws.contents && fingerDoes(pad) == Smudges
    // The smudge of the pencil moves its dry lines as a finger does, with the width and
    // the opacity of the pen (Anna, 2026-12-30).
    let smudges =
      byFinger ||
      (pad.settings.drop == "empty" && pad.settings.tool != "eraser" && pad.paintsWith == Some(Pencil))
    switch action {
    // While the switch to wet runs, the pad takes no stroke.
    | Starts(_) if pad.soaking != None => pad.outcome = "no ink: the paper soaks"
    // With a selection, the touch of the pen clears it, and the pen draws
    // nothing until its next touch.
    | Starts(_) if selects(pad) => {
        pad.selection = []
        pad.outcome = "no ink: selection"
      }
    | Starts(point) if pad.settings.tool == "eraser" && !smudges => {
        pad.erasing = Some(point)
        rubbed := Some(point)
        erased := Some(([], None))
        wiping := None
        inkLevels(pad) ? startsDamp(pad, point) : erases(pad, point, point)
      }
    | Starts(point) => {
        if smudges {
          startsSmudge(pad)
        }
        let brush = switch (pad.paintsWith, kept.tips) {
        | _ if smudges => Some(gouache(pad))
        | _ if isWet(pad) => pad.settings.tool == "ink" ? Some(gouache(pad)) : None
        | (Some(kind), Some(tips)) => Some(tipped(pad, tips, kind))
        | _ => None
        }
        let painted = brush != None
        if painted && !smudges {
          settles(pad)
        }
        laidPoints := 0
        wiping := None
        pad.tail = 0
        pad.points = 1
        let gravity = graved(pad) && !byFinger
        // As on dry paper, a finger with the gravity takes the tilt, and the
        // pressure only without it.
        // The hand holds a flat brush by the screen: the paper turns under it.
        let settings = {
          ...pad.settings,
          gravity,
          pressure: pad.settings.pressure && !gravity && !byFinger,
          screenWidth: byFinger || pad.settings.screenWidth,
          brushAngle: pad.settings.brushAngle -. View.degrees(pad.view),
          drop: smudges ? "empty" : pad.settings.drop,
          width: byFinger ? Tune.fingerWidth : pad.settings.width,
          opacity: byFinger ? Tune.fingerOpacity(heldBrush(pad)) *. pad.settings.opacity : pad.settings.opacity,
        }
        let start = {
          held: pad.brush,
          hex: switch inkNow(pad) {
          | Plain(hex) => hex
          | Cell({light}) | Lane({light}) => light
          },
          settings,
          width: lineWidth(pad),
          zoom: pad.view.zoom,
          nib: nibOf(settings, point),
        }
        // The vector pen begins its curves here: the line then holds them.
        let brush = brush->Option.getOr(vector(pad))
        hand := Some((brush, start))
        brush.begins(start)
        pad.live = Some(
          living({
            id: fresh(),
            order: nextOrder(),
            raw: [gravity ? tilted(point, ~before=None) : point],
            ink: inkNow(pad),
            brush: brushNow(pad),
            mix: ?(painted || pad.settings.mix == Mix.over ? None : Some(pad.settings.mix)),
            width: lineWidth(pad),
            pressure: ?(pad.settings.pressure && !gravity ? Some(true) : None),
            gravity: ?(gravity ? Some(true) : None),
            line: Bezier(freezer.contents.curves),
            area: ?(pad.settings.tool == "paint" && !smudges ? Some([]) : None),
            painted: ?(painted ? Some(true) : None),
          }),
        )
        if painted {
          if brush.atOnce {
            brushing(pad)
          }
          wets(pad)
        }
      }
    | Extends(point) =>
      switch pad.erasing {
      // The pencil gives four events for a frame: the small moves of one frame are one cut.
      | Some(_) if inkLevels(pad) => {
          pad.erasing = Some(point)
          rubbed := Some(point)
          damp.contents->Option.forEach(((raw, _, _)) => {
            switch raw->Array.at(-1) {
            | Some(last) if last.x == point.x && last.y == point.y => ()
            | _ => raw->Array.push(point)
            }
            damps(pad)
          })
        }
      | Some(_) => {
          pad.erasing = Some(point)
          let last = rubbed.contents->Option.getOr(point)
          let waits = switch (last.t, point.t) {
          | (Some(before), Some(now)) =>
            now -. before < cutEvery && Ink.distance(last, point) < 0.2 *. eraserWidth(pad)
          | _ => false
          }
          if !waits {
            erases(pad, last, point)
            rubbed := Some(point)
          }
        }
      | None =>
        pad.live->Option.forEach(live => {
          let before = live.raw->Array.at(-1)
          // Gouache lays a dot where the pen rests: it takes each point.
          let still = switch before {
          | Some(last) => last.x == point.x && last.y == point.y
          | None => false
          }
          if !still || (live.painted == Some(true) && paintsWet(pad)) {
            live.raw->Array.push(live.gravity == Some(true) ? tilted(point, ~before) : point)
            pad.points = live.raw->Array.length
            if hand.contents->Option.mapOr(false, ((brush, _)) => brush.atOnce) {
              brushing(pad)
            } else {
              // The painter asks for the points at its next frame.
              wets(pad)
            }
          }
        })
      }
    | Ends if pad.erasing != None => {
        switch (pad.erasing, rubbed.contents) {
        | _ if damp.contents != None => damps(pad, ~lifted=true)
        | (Some(point), Some(last)) if point !== last && !inkLevels(pad) => erases(pad, last, point)
        | _ => ()
        }
        damp := None
        rubbed := None
        splits(pad)
        pad.outcome = "no ink: eraser"
        pad.erasing = None
        let paint = surfaceOf(pad)->Surface.ends
        if paint != None {
          wets(pad)
        }
        let laid = Surface.changed(paint, wetLayer) ? lifting.contents->Option.orElse(wiping.contents) : None
        wiping := None
        lifting := None
        erased.contents->Option.forEach(((changes, tiles)) => {
          let patch = Surface.join(tiles, paint)
          if changes != [] || patch != None {
            remembers(pad, ~patch?, ~laid?, changes)
          }
        })
        erased := None
      }
    // On wet paper, the fill paints the shape with the brush (Anna,
    // 2026-12-22): wet paint, one step of undo.
    | Ends if isWet(pad) && pad.live->Option.mapOr(false, isArea) =>
      pad.live->Option.forEach(live => {
        let outline = live.raw->Array.copy
        pad.live = None
        pad.tail = 0
        pad.points = 0
        settles(pad)
        let brush = wetBrush(pad)
        let settings = pad.settings
        ignore(filled(pad.paper, opened(pad), outline, brush, settings, ~within=?sheetOf(pad)))
        pad.outcome = "painted: wet fill"
        wets(pad)
        refills(pad)
        surfaceOf(pad)
        ->Surface.ends
        ->Option.forEach(patch => remembers(pad, ~patch, ~laid=Filled({outline, brush, settings}), []))
      })
    // The line of a brush is paint: the pad keeps no stroke of it.
    | Ends if pad.live->Option.mapOr(false, live => live.painted == Some(true)) => {
        let live = pad.live
        brushing(pad, ~lifted=true)
        let patch = surfaceOf(pad)->Surface.ends
        let wet = paintsWet(pad)
        let laid = switch hand.contents {
        | Some((_, {held, settings, zoom})) if wet =>
          Some(
            Brushed({
              raw: live->Option.mapOr([], live => live.raw->Array.copy),
              brush: held->Option.getOr(fullBrush(pad)),
              settings,
              zoom,
              moist: smudging.contents != None,
            }),
          )
        // Only a line that changed the wet paper has a lift to do again.
        | _ => Surface.changed(patch, wetLayer) ? lifting.contents : None
        }
        lifting := None
        hand := None
        pad.live = None
        pad.tail = 0
        pad.points = 0
        pad.glimpse = None
        pad.outcome = wet ? "painted: wet paper" : "painted: a brush"
        patch->Option.forEach(patch => remembers(pad, ~patch, ~laid?, []))
        wets(pad)
        let smudged = smudging.contents != None
        endsSmudge(pad)
        // With no refill, the lift cleans the brush.
        if !smudged && (wet || inkLevels(pad)) {
          refills(pad)
        }
        if !smudged && inkLevels(pad) {
          let level = kept.tips->Option.map(tips => tips.level())
          left :=
            pad.brush
            // The tip of a clean brush keeps no paint of its line (Anna, 2026-12-26):
            // the next smudge laid it.
            ->Option.filter(brush => brush.color != None)
            ->Option.map(brush => {
              let load = Math.min(brush.load, level->Option.getOr(brush.load))
              pad.brush = Some({...brush, load})
              load
            })
        }
      }
    // A line in the margin of the canvas shows nothing: the pad keeps nothing of it.
    | Ends if pad.live->Option.mapOr(false, live => unseen(pad, live)) => {
        hand := None
        pad.live = None
        pad.tail = 0
        pad.points = 0
        pad.outcome = "nothing: in the margin of the canvas"
      }
    | Ends =>
      pad.live->Option.forEach(live => {
        let raw = live.raw->Array.copy
        let line: Ink.line = switch (isArea(live), raw) {
        | (true, _) => Straight(raw)
        | (false, [one]) => Single(one)
        | (false, raw) if Brush.short(raw, ~width=widthOf(live, pad.settings)) => Straight(raw)
        | _ => {
            Brush.freezes(brushOf(live), freezer.contents, raw, pad.settings, ~lifted=true)
            Bezier(freezer.contents.curves)
          }
        }
        hand := None
        pad.live = None
        pad.tail = 0
        pad.points = 0
        pad.outcome = isArea(live) ? "added: paint area" : "added"
        let {pile} = owned(pad)
        // In a game, ink on a body that moves goes on the content that the
        // body shows, at rest. The points beside the body are lost.
        let onBody =
          kept.game
          ->Option.flatMap(game => game.onBody(plain(raw)))
          ->Option.map(spots =>
            spots->Array.filterMapWithIndex(
              (spot, index) => spot->Option.map(({x, y}) => {...raw->Array.getUnsafe(index), x, y}),
            )
          )
        let written = switch onBody {
        | Some(raw) if raw != [] =>
          let line = isArea(live)
            ? Ink.Straight(raw)
            : lineOf({...live, raw, line: ?None}, pad.settings)
          {...live, raw, line}
        | _ => {...live, raw, line}
        }
        let (strokes, tiles) = tiled(pad, written)
        let changes = [Pile.onTop(pile, strokes)]
        changing(pad, changes)
        remembers(pad, ~patch=?tiles, changes)
        if onBody->Option.mapOr(false, raw => raw != []) {
          kept.game->Option.forEach(game => game.sticks(strokes->Array.map(({id}) => id)))
        }
      })
    // The host may take a tap, at its point of the pad: the tray then stays
    // as it is. After a scroll, a move or a resize, a tap only clears the
    // selection: who moved the ink does not want a new color. Else a tap
    // shows a hidden tray and keeps the selection, after a loop too. With the
    // tray shown, a tap hides it and clears the selection, wherever it lands.
    // It selects nothing: a loop selects. While a pointer holds the tray, a tap,
    // as of a palm, does nothing: a hidden tray gets no lift, and its ring stayed
    // open (Anna, 2026-12-27).
    | Taps(_) if !pad.trayHidden && Tray.isHeld(pad.tray) => ()
    | Taps(spot) if onTap->Option.mapOr(false, takes => takes(spot)) => ()
    | Taps(spot) => {
        if pad.tapClears {
          pad.selection = []
        } else if pad.trayHidden {
          pad.trayAt = Some(shownAt(pad, spot))
          pad.trayHidden = false
        } else {
          pad.selection = []
          pad.trayHidden = true
        }
        pad.tapClears = false
        tells(pad)
      }
    // While something is selected, a drag from the handle at the top left
    // corner of its frame resizes it, and any other drag moves it. Any other
    // drag, on ink or not, records its path until it chooses: a scroll
    // starts from there, and a loop keeps the path from where the finger
    // touched. A touch never selects a stroke.
    | Grabs(at) =>
      pad.hand = if onHandle(pad, at) {
        Sizing
      } else if pad.selection->Array.length > 0 {
        Moving
      } else {
        pad.scrub = [{x: at.x, y: at.y, p: 1.}]
        pad.scrubTip = None
        Undecided
      }
    | Decides(Scroll) if pad.hand == Undecided => {
        pad.hand = Scrolling
        pad.scrub = []
        pad.scrubTip = None
      }
    | Decides(Loop) if pad.hand == Undecided => pad.hand = Circling
    | Decides(_) => ()
    // A scroll goes up and down the screen, on a turned pad too.
    | Drags(delta) if pad.hand == Scrolling =>
      pad.view = View.moved(pad.view, {x: 0., y: View.wayToScreen(pad.view, delta).y})
    | Drags(delta) if pad.hand == Circling || pad.hand == Undecided =>
      switch pad.scrub->Array.at(-1) {
      | Some(last) => {
          // The finger draws a loop: what it circles is selected when it lifts.
          let tip = pad.scrubTip->Option.getOr(last)
          let next: Ink.point = {x: tip.x +. delta.x, y: tip.y +. delta.y, p: 1.}
          pad.scrubTip = Some(next)
          if Ink.distance(next, last) >= step /. pad.view.zoom {
            pad.scrub = [...pad.scrub, next]
          }
        }
      | None => ()
      }
    | Drags(_) if pad.hand == Lifted => ()
    | Drags(delta) => pad.moved = {x: pad.moved.x +. delta.x, y: pad.moved.y +. delta.y}
    | Drops(speed) if pad.hand == Scrolling => {
        pad.tapClears = true
        pad.hand = Lifted
        pad.scrub = []
        if Math.abs(speed.y) > fastest {
          pad.glide = Some(speed.y)
        }
      }
    | Drops(_) if pad.hand != Moving && pad.hand != Sizing => {
        pad.tapClears = false
        let circled = pad.hand == Circling
        pad.hand = Lifted
        if circled && pad.scrub->Array.length > 0 {
          pad.scrubTip->Option.forEach(tip => pad.scrub = [...pad.scrub, tip])
          pad.selection = circles(pad)
        }
        pad.scrub = []
        pad.scrubTip = None
      }
    | Drops(_) => {
        pad.tapClears = true
        let shift = shiftOf(pad)
        let sizing = pad.hand == Sizing
        pad.hand = Lifted
        pad.moved = {x: 0., y: 0.}
        if shift.k != 1. || shift.offset.x != 0. || shift.offset.y != 0. {
          let {pile, ink} = owned(pad)
          let shiftedCuts = cuts =>
            cuts->Array.map((cut): Ink.cut => {
              ...movedCut(cut, point => Ink.shifted(point, shift)),
              width: cut.width *. shift.k,
            })
          let before = selected(pad)
          let after = before->Array.map(stroke => {
            let stroke = shownStroke(pad, stroke)
            {
              ...stroke,
              raw: stroke.raw->Array.map(point => Ink.shifted(point, shift)),
              line: Ink.shiftedLine(lineOf(stroke, pad.settings), shift),
              width: ?(
                sizing
                  ? Some(Tray.stepWidth(widthOf(stroke, pad.settings) *. shift.k, 0))
                  : stroke.width
              ),
              area: ?stroke.area->Option.map(shiftedCuts),
              cuts: ?stroke.cuts->Option.map(shiftedCuts),
            }
          })
          let pairs =
            before->Array.mapWithIndex((stroke, index) => (stroke, after->Array.getUnsafe(index)))
          let (becomes, tiles) = if (
            hasItems() || before->Array.some(stroke => ink->Tiles.holdOf(stroke.id) != None)
          ) {
            let (becomes, patch) = retiled(pad, pairs)
            (becomes, Some(patch))
          } else {
            (Map.fromArray(pairs->Array.map(((before, after)) => (before, [after]))), None)
          }
          let changes = Pile.replacing(pile, before, stroke =>
            becomes->Map.get(stroke)->Option.getOr([stroke])
          )
          changing(pad, changes)
          if tiles != None {
            pad.selection =
              before->Array.flatMap(stroke =>
                becomes->Map.get(stroke)->Option.getOr([])->Array.map(stroke => stroke.id)
              )
          }
          remembers(pad, ~patch=?tiles, changes)
        }
      }
    | Views(view) => pad.view = view
    // With `finger`: the stroke goes, and its paint with it. The eraser
    // keeps what it cut.
    | TakesBack if pad.erasing != None => applies(pad, Ends)
    | TakesBack => {
        if pad.live->Option.mapOr(false, live => live.painted == Some(true)) {
          if isWet(pad) && smudging.contents == None {
            takenFrom := Some(shownBrush(pad))
            hand.contents->Option.forEach(((_, {held})) => pad.brush = Some(held->Option.getOr(fullBrush(pad))))
          }
          surfaceOf(pad)->Surface.takesBack
          // The paint of the pen's brush comes back out of the wet paper.
          if smudging.contents->Option.mapOr(false, ({soaked}) => soaked) {
            undo(pad)
            kept.future = []
            keepsHistory(pad)
          }
          endsSmudge(pad)
          wets(pad)
        }
        hand := None
        pad.glimpse = None
        pad.live = None
        pad.tail = 0
        pad.points = 0
        pad.outcome = "no ink: taken back"
      }
    // A still finger on dry paper gives the pen the color of the topmost
    // line under it, or of the paint, as the screen shows it. Bare paper
    // gives nothing.
    | Picks(spot) => {
        let at: Gesture.spot = {x: pad.paneAt.x +. spot.x, y: pad.paneAt.y +. spot.y}
        let color = switch strokeAt(pad, at) {
        | Some(stroke) => Some(wellColorOf(pad, stroke))
        | None =>
          switch freshAt(pad, at) {
          | Some(color) => Some(color)
          | None => Wet.at(pad.paper, spotOf(padPointOf(pad, at)))->Option.map(Pair.first)
          }->Option.map(paint =>
            pad.samples
            ->Option.flatMap(samples => samples(at, ~exact=true))
            ->Option.getOr(Color.hex(paint))
          )
        }
        color->Option.forEach(color => {
          let shown = shownColor(pad, color)
          setting(pad, {...pad.settings, color, tool: pad.settings.tool == "eraser" ? "ink" : pad.settings.tool})
          pad.brush = Some({color: Some(Color.ofHex(shown)), load: 1.})
          pad.fingerDrop = Some({at, color: shown})
        })
      }
    // After a rest, the pointer roams and draws nothing, as a picker (Anna,
    // 2026-12-23): on paint, the pen and the brush take its color, and the
    // brush keeps its level. Its next rest goes on from there.
    | Roams(spot) => {
        let at: Gesture.spot = {x: pad.paneAt.x +. spot.x, y: pad.paneAt.y +. spot.y}
        let brush = switch paintAt(pad, at) {
        | Some(paint) => {
            let color = Color.hex(paint)
            if color != pad.settings.color {
              setting(pad, {...pad.settings, color})
            }
            ({color: Some(paint), load: wetBrush(pad).load}: Wet.brush)
          }
        | None => wetBrush(pad)
        }
        pad.brush = Some(brush)
        restBase := Some(brush)
        pad.fingerDrop = brush.color->Option.map(color => ({at, color: Color.hex(color)}: drop))
      }
    // A still finger on wet paper loads the brush with the paint under it
    // alone, or on bare paper with the pen's color.
    | Loads(spot, ms) => {
        let at: Gesture.spot = {x: pad.paneAt.x +. spot.x, y: pad.paneAt.y +. spot.y}
        let base = switch restBase.contents {
        | Some(base) => base
        | None => {
            let base = takenFrom.contents->Option.getOr(wetBrush(pad))
            restBase := Some(base)
            base
          }
        }
        let under = paintAt(pad, at)
        let paint = under->Option.getOr(penPaint(pad))
        rested := true
        restRule := Some(Filling)
        // Paint that the brush lifts is the pen's color from then on: the
        // refill gives it again (Anna, 2026-12-23). The fill keeps the drop:
        // with the smudge, the brush stays dirty and does not refill (Anna,
        // 2026-12-23). Refused: a fill that put the refill on.
        let color = under->Option.mapOr(pad.settings.color, Color.hex)
        if color != pad.settings.color {
          setting(pad, {...pad.settings, color})
        }
        pad.brush = Some(Board.loaded(base, paint, ms))
        pad.fingerDrop = Some({at, color: Color.hex(paint)})
      }
    // A still finger with paint in the brush empties it, as fast as a load.
    | Empties(spot, ms) => {
        let at: Gesture.spot = {x: pad.paneAt.x +. spot.x, y: pad.paneAt.y +. spot.y}
        let base = switch restBase.contents {
        | Some(base) => base
        | None => {
            let base = takenFrom.contents->Option.getOr(wetBrush(pad))
            restBase := Some(base)
            base
          }
        }
        let brush = Board.emptied(base, ms)
        rested := true
        restRule := Some(Emptying)
        pad.brush = Some(brush)
        pad.fingerDrop = brush.load > 0.
          ? brush.color->Option.map(color => ({at, color: Color.hex(color)}: drop))
          : None
      }
    }
  }
  // A locked well keeps the Teacher color of its place.
  let setsWell = (pad: t, index, well: option<Tray.well>) => {
    pad.wells->Array.setUnsafe(index, well->Option.map(well => Tray.locked(well, index)))
    tells(pad)
  }
  let restyling = (pad: t, well: Tray.well) =>
    Pile.replacing(owned(pad).pile, selected(pad), stroke => [
      restyled(pad, stroke, ~color=well.color, ~width=well.width, ~opacity=well.opacity),
    ])
  // The selected strokes are as they were before the pen moved on the tray.
  let settles = (pad: t) => {
    pending.contents->Option.forEach(changes => changing(pad, Pile.reversed(changes)))
    pending := None
    showing := None
  }
  let partOf = (reach: Tray.reach): Tray.well =>
    switch reach {
    | Tint(color) => {color: Color.hex(color)}
    | Wide(width) => {width: width}
    | Clear(opacity) => {opacity: opacity}
    | Dialed(width, opacity) => {width, ?opacity}
    }
  // The selected strokes take the color, the width and the opacity of a well,
  // as one step of the history, from where they were before the pen moved.
  let restyles = (pad: t, well: Tray.well) => {
    settles(pad)
    let changes = restyling(pad, well)
    changing(pad, changes)
    if changes != [] {
      remembers(pad, changes)
    }
  }
  // While the pen moves on the tray, the selected strokes show what the lift
  // would give. When nothing would, they are as before.
  let shows = (pad: t) =>
    switch (Tray.reached(pad.tray), selects(pad) && !swatchOpen(pad)) {
    | (Some(reach), true) if showing.contents != Some(reach) => {
        settles(pad)
        let changes = restyling(pad, partOf(reach))
        changing(pad, changes)
        pending := Some(changes)
        showing := Some(reach)
      }
    | (Some(_), true) => ()
    | _ => settles(pad)
    }
  // A pen that starts to paint takes no fill: the fill of the vector lines goes
  // off (Anna, 2026-12-25). The brush options still give it on wet paper.
  let unfilled = (pad: t, settings: Ink.settings): Ink.settings =>
    !painting(pad) && settings.tool == "paint" ? {...settings, tool: "ink"} : settings
  // The pen on wet paper with a drop, or on dry paper with none. Without the
  // host's wet paper, a drop changes nothing.
  let wetted = (pad: t, settings: Ink.settings, drop: option<string>): Ink.settings =>
    switch drop {
    | Some(drop) => {...unfilled(pad, settings), paper: "wet", drop}
    | None => {...settings, paper: "strokes"}
    }
  // The pen takes what a well holds, and keeps the rest. A tap also gives
  // the pen the pressure of the well's line. The paper stays as it is: wet
  // paper is the whole page's.
  let loads = (pad: t, well: Tray.well, ~tap=false) => {
    let settings = pad.settings
    let taken = {
      ...settings,
      color: well.color->Option.getOr(settings.color),
      // A color or a brush brings the pen back; a width alone keeps the eraser.
      tool: (well.color != None || well.brush != None) && settings.tool == "eraser" ? "ink" : settings.tool,
      width: well.width->Option.getOr(settings.width),
      opacity: well.opacity->Option.getOr(settings.opacity),
      mix: well.mix->Option.getOr(settings.mix),
    }
    // A color chosen with the smudge puts the refill on (Anna, 2026-12-23).
    let taken = well.color != None ? {...taken, drop: "half"} : taken
    let (screenWidth, zoomWell) = Tray.zoomAfter(well, ~zoom=settings.screenWidth, ~byWell=settings.zoomWell)
    let taken = tap ? {...taken, screenWidth, zoomWell} : taken
    setting(
      pad,
      tap ? {...taken, pressure: Tray.pressureAfter(well, ~pressure=settings.pressure)} : taken,
    )
    well.color->Option.forEach(color =>
      pad.brush = Some({color: Some(Color.ofHex(shownColor(pad, color))), load: 1.})
    )
  }
  // With a selection, the selected strokes take the color, the width and the
  // opacity of a well, and the pen takes only the color.
  let takesWell = (pad: t, well: Tray.well, ~tap=false) =>
    if selects(pad) && !Tray.isEmpty(well) {
      restyles(pad, well)
      well.color->Option.forEach(color => loads(pad, {color: color}))
    } else {
      loads(pad, well, ~tap)
    }
  let next = (all: array<string>, now: string) =>
    all->Array.getUnsafe(mod(all->Array.indexOf(now) + 1, all->Array.length))
  let places = (pad: t, at: Ink.place) => pad.trayAt = Some(placedTray(pad, at))
  // The tray changed its size: it stays inside the window.
  let refits = (pad: t) => pad.trayAt->Option.forEach(at => places(pad, at))
  let paints = (pad: t) => pad.painted = pad.painted + 1
  // The cells of the board and the brush, at the start of a touch that paints.
  let boardBefore = ref(None)
  // The drop as it was when the paint options freed the board.
  let dropBefore = ref("half")
  // A touch that changed the board is one step of undo.
  let keepsPaint = (pad: t) => {
    boardBefore.contents->Option.forEach(((before, brush)) => {
      let cells = Board.changedSince(pad.board, before)
      if cells != [] {
        keeps(pad, {way: Local([]), patch: None, board: {palette: pad.settings.palette, cells, brush, now: pad.brush}})
      }
    })
    boardBefore := None
  }
  let startsPaint = (pad: t) => {
    keepsPaint(pad)
    boardBefore := Some((pad.board.cells->Array.copy, pad.brush))
  }
  let erasing = (pad: t) => pad.settings.tool == "eraser"
  let swatches = (pad: t, index, color: string) =>
    index == Tray.deskSwatch ? desks(pad, color) : paging(pad, {...pad.page, color})
  // The eyedropper gives its target a color, or the whole look of a line, as
  // a well with the three things gives it. A swatch takes only the color
  // as it shows. A well takes it, and the pen takes it too, as after its ring.
  // With a selection, the well keeps its own, and the selected lines take it:
  // the pen then takes only the color.
  let picks = (pad: t, target, look: Tray.well) =>
    if Tray.isSwatch(target) {
      look.color->Option.forEach(color =>
        swatches(pad, target, `${Ink.opaque(shownColor(pad, color))}ff`)
      )
    } else {
      if !selects(pad) && target != Tray.penWell {
        let held = wellOf(pad, target)->Option.getOr({})
        setsWell(
          pad,
          target,
          Some(
            look.width == None
              ? {...held, color: ?look.color}
              : {
                  ...held,
                  color: ?look.color,
                  width: ?look.width,
                  opacity: ?look.opacity,
                  pressure: ?look.pressure,
                },
          ),
        )
      }
      takesWell(pad, look, ~tap=look.width != None)
    }
  // A well changes: with nothing left, it is empty.
  let changesWell = (pad: t, index, change: Tray.well => Tray.well) =>
    setsWell(pad, index, Tray.kept(change(wellOf(pad, index)->Option.getOr({}))))
  // An option needs a line, so a well with no line takes the pen's width.
  let lined = (pad: t, well: Tray.well): Tray.well => {
    ...well,
    width: well.width->Option.getOr(pad.settings.width),
  }
  // The refill goes on, and a clean brush fills.
  let refills = (pad: t) =>
    if pad.settings.drop == "empty" {
      pad.brush = None
      setting(pad, {...pad.settings, drop: "half"})
    }
  // The pen takes a brush. With `paints` false it draws vector lines, and the
  // brush waits for the next time that it paints: a tap on a well never changes
  // the paper. Nor does it dry the ink (Anna, 2027-01-02): the paint of the brush
  // before goes into the wet paper at the first line of another brush that paints, or
  // with the dry icon. The vector lines stay as they are, above the paint (Anna,
  // 2026-12-24).
  let chooses = (pad: t, brush: string, ~paints) =>
    if (
      pad.soaking == None &&
      Tip.names->Array.includes(brush) &&
      (brush != heldBrush(pad) || paints != painting(pad))
    ) {
      if paints && !painting(pad) && pad.settings.tool == "paint" {
        setting(pad, unfilled(pad, pad.settings))
      }
      let ends = () => {
        pad.glimpse = None
        setting(
          pad,
          {
            ...pad.settings,
            brushName: brush,
            brushOn: paints && brush != "gouache",
            paper: paints && brush == "gouache" ? "wet" : "strokes",
          },
        )
      }
      // The lines of the pencil are dry.
      if freshly(pad) && !freshInk(pad) {
        soaks(pad, [], ~then=ends)
      } else {
        ends()
      }
    }
  // The pen draws vector lines, fills, or paints with this brush.
  let takesStyle = (pad: t, style: string) =>
    switch style {
    | "vector" | "fill" => {
        setting(pad, {...pad.settings, tool: style == "fill" ? "paint" : "ink"})
        chooses(pad, heldBrush(pad), ~paints=false)
      }
    | brush => {
        if pad.settings.tool == "eraser" {
          setting(pad, {...pad.settings, tool: "ink"})
        }
        chooses(pad, brush, ~paints=true)
      }
    }
  // While a well is selected, what the person changes on the pen goes into
  // the well at once, and turns its toggle on: the color, the line, the
  // opacity, the pressure and the drop. The toggles then take back what she
  // did not want.
  let feedsWell = (pad: t, (row, settings): (option<int>, Ink.settings)) =>
    switch (row, pad.wellRow) {
    | (Some(index), Some(still)) if index == still && settings != pad.settings => {
        let now = pad.settings
        changesWell(pad, index, well => {
          let well = now.color != settings.color ? {...well, color: now.color} : well
          let well = now.width != settings.width ? {...well, width: now.width} : well
          let well = now.opacity != settings.opacity ? {...well, opacity: now.opacity} : well
          let well =
            now.screenWidth != settings.screenWidth && index >= Tray.perRow
              ? now.screenWidth ? {...lined(pad, well), screenWidth: true} : {...well, screenWidth: ?None}
              : well
          let well = now.mix != settings.mix ? {...well, mix: now.mix, brush: styleOf(pad)} : well
          now.pressure != settings.pressure
            ? now.pressure ? {...lined(pad, well), pressure: true} : {...well, pressure: ?None}
            : well
        })
      }
    | _ => ()
    }
  // The device keeps whether the board of the floating tray is open.
  let keepsBoard = (pad: t) =>
    if !pad.mobile && pad.settings.boardOpen == pad.boardShut {
      setting(pad, {...pad.settings, boardOpen: !pad.boardShut})
    }
  // All the wells change at once.
  let fillsWells = (pad: t, wells: array<option<Tray.well>>) =>
    Array.fromInitializer(~length=Tray.wells, index => index)->Array.forEach(index =>
      pad.wells->Array.setUnsafe(index, wells[index]->Option.flatMap(well => well))
    )
  // A palette opens: the wells of the one before go to the settings, and with
  // `copies` they stay in the tray too, as the wells of the new one. Each palette has
  // its own board (Anna, 2026-12-28), which a copy of the wells leaves as it is.
  let givesBoard = (pad: t, paint) => {
    pad.board = Board.decode(paint)
    paints(pad)
  }
  let opensPalette = (pad: t, number, ~copies=false) => {
    let {palette, palettes, boards} = pad.settings
    if number != palette {
      keepsPaint(pad)
      let paint = boards[number]->Option.getOr("")
      let boards = Array.fromInitializer(~length=Tray.numbers, index =>
        index == palette ? Board.encode(pad.board) : index == number ? "" : boards[index]->Option.getOr("")
      )
      givesBoard(pad, paint)
      let next = palettes[number]->Option.getOr([])
      let all = Array.fromInitializer(~length=Tray.numbers, index =>
        index == palette
          ? pad.wells->Array.copy
          : index == number
          ? []
          : palettes[index]->Option.getOr([])
      )
      if !copies {
        fillsWells(pad, next)
      }
      pad.wellRow = None
      setting(pad, {...pad.settings, palette: number, palettes: all, boards})
      refits(pad)
    }
  }
  opensFor := ((pad, number) => opensPalette(pad, number))
  let palettesOf = (pad: t): palettes => {
    number: pad.settings.palette,
    closed: pad.settings.palettes,
    boards: pad.settings.boards,
    paint: Board.encode(pad.board),
    wells: pad.wells->Array.copy,
  }
  // A copy, a reset or a clearing of a palette is one step of its own undo.
  let marksPalettes = (pad: t) => {
    pad.palettesPast = [...pad.palettesPast, palettesOf(pad)]
    pad.palettesFuture = []
  }
  let restoresPalettes = (pad: t, {number, closed, boards, wells, paint}: palettes) => {
    givesBoard(pad, paint)
    fillsWells(pad, wells)
    pad.wellRow = None
    pad.copying = NoCopy
    setting(pad, {...pad.settings, palette: number, palettes: closed, boards})
    refits(pad)
  }
  let undoesPalettes = (pad: t) =>
    pad.palettesPast->Array.at(-1)->Option.forEach(before => {
      let now = palettesOf(pad)
      pad.palettesPast = pad.palettesPast->Array.slice(~start=0, ~end=-1)
      pad.palettesFuture = [...pad.palettesFuture, now]
      restoresPalettes(pad, before)
    })
  let redoesPalettes = (pad: t) =>
    pad.palettesFuture->Array.at(-1)->Option.forEach(after => {
      let now = palettesOf(pad)
      pad.palettesFuture = pad.palettesFuture->Array.slice(~start=0, ~end=-1)
      pad.palettesPast = [...pad.palettesPast, now]
      restoresPalettes(pad, after)
    })
  let replaces = (pad: t, wells) => {
    marksPalettes(pad)
    fillsWells(pad, wells)
    tells(pad)
  }
  let leavesPalettes = (pad: t) => {
    pad.copying = NoCopy
    pad.palettesPast = []
    pad.palettesFuture = []
  }
  // The board became free, or is no longer: the smudge that the person turned on
  // for it goes with the paint options (Anna, 2026-12-28). A smudge of before, for
  // the page, stays while the pen paints.
  let frees = (pad: t) =>
    if boardFree(pad) {
      dropBefore := pad.settings.drop
    } else if pad.settings.drop == "empty" && (!painting(pad) || dropBefore.contents != "empty") {
      pad.brush = None
      setting(pad, {...pad.settings, drop: "half"})
    }
  let opensSub = (pad: t, row: Tray.row) => {
    pad.subRow = pad.subRow == Some(row) ? None : Some(row)
    leavesPalettes(pad)
    refits(pad)
  }
  let rec appliesTray = (pad: t, action: Tray.action) => {
    // A tap on a well closes the well options, and the rows under them show
    // again.
    switch (action, pad.wellRow) {
    | (Takes(index) | Touches(index), Some(_)) if index < Tray.wells => {
        pad.wellRow = None
        refits(pad)
      }
    | _ => ()
    }
    switch action {
    | Touches(index) => {
        wellFrom := Some((pad.settings, pad.brush))
        appliesTray(pad, Takes(index))
      }
    | Restores =>
      wellFrom.contents->Option.forEach(((settings, brush)) => {
        setting(pad, settings)
        pad.brush = brush
      })
    | Copies(target, color) => picks(pad, target, {color: color})
    // On a line, the eyedropper reads the line, and off the lines, the color
    // the screen shows. With no color read, nothing changes.
    | Samples(target, at) =>
      switch strokeAt(pad, at) {
      | Some(stroke) => picks(pad, target, lookWell(pad, stroke))
      | None =>
        pad.samples
        ->Option.flatMap(samples => samples(at, ~exact=true))
        ->Option.forEach(color => picks(pad, target, {color: color}))
      }
    // On the board, the eyedropper takes the paint, and an empty place gives
    // nothing.
    | Dips(target, at) =>
      Board.at(pad.board, onBoard(pad, at))->Option.forEach(color =>
        picks(pad, target, {color: Color.hex(color)})
      )
    // A swatch takes the pen's color at a tap, and the color of its ring at
    // the lift. The pen keeps its own. A tap on the paper that has the pen's
    // color already clears it: the desk is then the theme's ground.
    | Takes(index) if Tray.isSwatch(index) => {
        let color = `${Ink.opaque(shownColor(pad, penColor(pad)))}ff`
        index == Tray.deskSwatch && pad.page.desk == color
          ? desks(pad, "")
          : swatches(pad, index, color)
      }
    | Colors(index, color) if Tray.isSwatch(index) => swatches(pad, index, Color.hex(color))
    // The dial of a well sets the well, and the pen or the selected lines.
    // The line button is the dial of the pen: it sets no well.
    | Dials(index, width, opacity) => {
        if !selects(pad) && index != Tray.penWell {
          changesWell(pad, index, well => {
            ...well,
            width,
            opacity: ?opacity->Option.orElse(well.opacity),
          })
        }
        takesWell(pad, {width, ?opacity})
      }
    | Takes(index) =>
      switch wellOf(pad, index) {
      | Some(well) => takesWell(pad, well, ~tap=true)
      | None => setsWell(pad, index, Some({color: penColor(pad)}))
      }
    // With a selection, the well keeps what it holds. The ring of the pen
    // changes no well.
    | Colors(index, color) => {
        let color = Color.hex(color)
        if !selects(pad) && index != Tray.penWell {
          changesWell(pad, index, well => {...well, color})
        }
        takesWell(pad, {color: color})
      }
    | Widths(index, width) => {
        if !selects(pad) && index != Tray.penWell {
          changesWell(pad, index, well => {...well, width})
        }
        takesWell(pad, {width: width})
      }
    | Opacities(index, opacity) => {
        if !selects(pad) && index != Tray.penWell {
          changesWell(pad, index, well => {...well, opacity})
        }
        takesWell(pad, {opacity: opacity})
      }
    | ClearsLine(index) => changesWell(pad, index, well => {...well, width: ?None})
    | ClearsOpacity(index) => changesWell(pad, index, well => {...well, opacity: ?None})
    | ClearsColor(index) => changesWell(pad, index, well => {...well, color: ?None})
    | Erases(eraser, eraserOpacity) => setting(pad, {...pad.settings, eraser, eraserOpacity})
    // A well keeps no drop: the drop goes to the pen only.
    | Wets(_, drop) => setting(pad, wetted(pad, pad.settings, drop))
    | Pressures(index, on) => {
        if index != Tray.penWell {
          changesWell(pad, index, well =>
            on ? {...lined(pad, well), pressure: true} : {...well, pressure: ?None}
          )
        }
        setting(pad, {...pad.settings, pressure: on})
      }
    // While the palette options show, undo and redo work on the palettes.
    | Acts(Undo) if palettesShow(pad) => undoesPalettes(pad)
    | Acts(Redo) if palettesShow(pad) => redoesPalettes(pad)
    | Acts(Undo | Redo) if pad.soaking != None => ()
    | (Flips(Blend) | Brushes(_) | Pixels | Dries) if pad.soaking != None => ()
    // The person makes pixels to paint on them: the pen then paints, with its
    // last brush (Anna, 2026-12-24).
    // The ink dries, as at a change of brush, and the pen stays the same (Anna, 2027-01-02).
    | Dries =>
      if freshInk(pad) {
        soaks(pad, [], ~then=() => tells(pad))
      }
    | Pixels =>
      pixels(pad, ~then=() =>
        if !painting(pad) {
          refills(pad)
          chooses(pad, heldBrush(pad), ~paints=true)
        }
      )
    | Acts(Undo) => {
        // A touch that the system cancelled left its paint too.
        keepsPaint(pad)
        undo(pad)
      }
    | Acts(Redo) => redo(pad)
    | Acts(Eraser) =>
      setting(pad, {...pad.settings, tool: pad.settings.tool == "eraser" ? "ink" : "eraser"})
    | Acts(Paint) =>
      setting(pad, {...pad.settings, tool: pad.settings.tool == "paint" ? "ink" : "paint"})
    | Acts(Picker) => ()
    | Acts(PressureTool) => setting(pad, {...pad.settings, pressure: !pad.settings.pressure})
    | Picks(picker) => {
        setting(pad, {...pad.settings, picker})
        refits(pad)
      }
    // The mode goes to the selected lines, or to the pen for its next line.
    | Mixes(mode) => {
        let {name} = Mix.modes->Array.getUnsafe(mode)
        if selects(pad) {
          settles(pad)
          let changes = Pile.replacing(owned(pad).pile, selected(pad), stroke => [mixed(stroke, name)])
          changing(pad, changes)
          if changes != [] {
            remembers(pad, changes)
          }
        } else {
          setting(pad, {...pad.settings, mix: name})
        }
      }
    | Brushes(index) =>
      Tray.styles[index]->Option.forEach(style =>
        switch style {
        // The brush in use smudges.
        | "smudge" => {
            if pad.settings.tool == "eraser" {
              setting(pad, {...pad.settings, tool: "ink"})
            }
            chooses(pad, smudgeBrush(pad), ~paints=true)
            pad.brush = Some({color: None, load: 0.})
            setting(pad, {...pad.settings, drop: "empty"})
          }
        | brush => {
            if brush != "vector" && brush != "fill" {
              refills(pad)
            }
            takesStyle(pad, brush)
            // As the other changes of the pen, it goes into the well whose
            // options show.
            pad.wellRow->Option.forEach(index =>
              changesWell(pad, index, well => {...well, mix: pad.settings.mix, brush})
            )
          }
        }
      )
    | Settles(index) =>
      wellOf(pad, index)
      ->Option.flatMap(well => well.brush)
      ->Option.forEach(brush =>
        if styleOf(pad) != brush {
          takesStyle(pad, brush)
        }
      )
    | Tuned => onTune->Option.forEach(logs => logs(tuneOf(pad)))
    | Tunes(knob, value) => {
        setting(
          pad,
          switch knob {
          | Shape => {...pad.settings, brushShape: value}
          | Fill => {...pad.settings, brushFill: value}
          | Pick => {...pad.settings, brushPick: value}
          },
        )
      }
    // A tap on the color opens the paint options or closes them, and a tap on
    // the line the brush options: the two may show at once. The page row
    // belongs to the paint options. The well options stay above the brush options.
    | Toggles(row) => {
        switch row {
        | PaintRow | PaperRow | PaletteRow => {
            // Over the well options, a tap on the color closes both (Anna, 2026-12-28).
            pad.paintRow = pad.paintRow == None && pad.wellRow == None ? Some(PaintRow) : None
            pad.wellRow = None
            leavesPalettes(pad)
            frees(pad)
          }
        // The help closes with the brush options, where its sign lies.
        | BrushRow => {
            pad.brushRow = !pad.brushRow
            if !pad.brushRow {
              pad.help = false
              pad.helped = None
            }
          }
        | WellRow(_) | TuneRow(_) => ()
        }
        refits(pad)
      }
    // The paper and the palette open their options under the paint
    // options, one at a time, and a second tap closes them.
    | Flips(Paper) => opensSub(pad, PaperRow)
    | Flips(Numbers) => opensSub(pad, PaletteRow)
    // A second tap on the copy stops it.
    | Flips(CopyPalette) => pad.copying = pad.copying == NoCopy ? CopyWaits : NoCopy
    | Flips(ResetPalette) => replaces(pad, Tray.first())
    | Flips(EmptyPalette) => replaces(pad, Tray.bare())
    // The copy goes to a number: a palette in use asks for a second tap.
    | Opens(number) =>
      switch pad.copying {
      | NoCopy => opensPalette(pad, number)
      | _ if number == pad.settings.palette => pad.copying = NoCopy
      | copying if copying == CopyAsks(number) || isBare(pad, number) => {
          pad.copying = NoCopy
          marksPalettes(pad)
          opensPalette(pad, number, ~copies=true)
        }
      | _ => pad.copying = CopyAsks(number)
      }
    | Flips(CopyBoard) => pad.paintKept = Some(Board.encode(pad.board))
    | Flips(PasteBoard) =>
      pad.paintKept->Option.forEach(paint => {
        marksPalettes(pad)
        givesBoard(pad, paint)
        tells(pad)
      })
    // From the ring to the hexagons, and back: nothing else to set.
    | Flips(Palettes) => {
        let at = Tray.pickers->Array.indexOf(pad.settings.picker)
        setting(pad, {...pad.settings, picker: Tray.pickers->Array.getUnsafe(mod(at + 1, Array.length(Tray.pickers)))})
        refits(pad)
      }
    | Flips(ClearPaper) if pad.page.on && !holdsPdf(pad) => paging(pad, {...pad.page, color: Pages.defaults.color})
    | Flips(ClearPaper) => desks(pad, "")
    | OpensWell(index) => {
        pad.wellRow = Some(index)
        refits(pad)
      }
    // The toggles change the well only, never the pen. A toggle that is off
    // gives the well the pen's value. One that is on gives the well the
    // pen's value again when it differs, and takes the well's away when they
    // are the same. The pressure turns over, and the drop as the others.
    | Keeps(keep) =>
      switch pad.wellRow {
      | Some(index) => {
          let settings = pad.settings
          let held = wellOf(pad, index)->Option.getOr({})
          switch keep {
          | Clears => setsWell(pad, index, None)
          | KeepColor =>
            changesWell(pad, index, well =>
              well.color == Some(keptColor(pad)) ? {...well, color: ?None} : {...well, color: keptColor(pad)}
            )
          | KeepLine =>
            changesWell(pad, index, well =>
              well.width == Some(settings.width) ? {...well, width: ?None} : {...well, width: settings.width}
            )
          | KeepOpacity =>
            changesWell(pad, index, well =>
              well.opacity == Some(settings.opacity)
                ? {...well, opacity: ?None}
                : {...well, opacity: settings.opacity}
            )
          | KeepPressure => {
              let on = held.pressure != Some(true)
              changesWell(pad, index, well =>
                on ? {...lined(pad, well), pressure: true} : {...well, pressure: ?None}
              )
            }
          | KeepZoom => {
              let on = held.screenWidth != Some(true)
              changesWell(pad, index, well =>
                on ? {...lined(pad, well), screenWidth: true} : {...well, screenWidth: ?None}
              )
            }
          // A well that is free again keeps the Teacher color.
          | KeepTeacher =>
            setsWell(pad, index, Some({...held, teacher: ?(held.teacher == Some(true) ? None : Some(true))}))
          // The brush and its mixing mode are one option.
          | KeepBrush =>
            changesWell(pad, index, well =>
              well.mix == Some(settings.mix) && well.brush == Some(styleOf(pad))
                ? {...well, mix: ?None, brush: ?None}
                : {...well, mix: settings.mix, brush: styleOf(pad)}
            )
          }
        }
      | None => ()
      }
    // A drag on the handle gives the board its rows: none closes it.
    // A drag on the handle gives the board its size, and none closes it: it
    // keeps its last size for the next tap.
    | SizesBoard(rows) => {
        // The host hears the size at the lift, not at each move.
        if rows > 0 && rows != pad.boardSize {
          pad.settings = {...pad.settings, boardSize: rows}
        }
        if pad.boardShut != (rows == 0) {
          pad.boardShut = rows == 0
          frees(pad)
        }
        keepsBoard(pad)
        refits(pad)
      }
    | SizedBoard => tells(pad)
    | Flips(Fingers) =>
      setting(pad, {...pad.settings, finger: !pad.settings.finger})
    // A tap on the handle opens the board at its last size, or closes it.
    | Handles => {
        pad.boardShut = !pad.boardShut
        frees(pad)
        keepsBoard(pad)
        refits(pad)
      }
    | Helps(cell) => {
        pad.help = true
        pad.helped = Some(cell)
        refits(pad)
      }
    | LeavesHelp => {
        pad.help = false
        pad.helped = None
        refits(pad)
      }
    | Flips(Rows) => {
        setting(pad, {...pad.settings, rows: pad.wellRows == 2 ? 1 : pad.wellRows == 1 ? 0 : 2})
        // The options of a well go with its row.
        if pad.wellRow->Option.mapOr(false, index => index >= pad.wellRows * Tray.perRow) {
          pad.wellRow = None
        }
        refits(pad)
      }
    // A tap on the paint button goes from the vector lines to their fill, and back.
    // With the eraser on, it only brings the pen back (Anna, 2026-12-30).
    | Flips(Style) if erasing(pad) => setting(pad, {...pad.settings, tool: "ink"})
    | Flips(Style) if !painting(pad) && !boardFree(pad) =>
      setting(pad, {...pad.settings, tool: pad.settings.tool == "paint" ? "ink" : "paint"})
    // With a brush, it goes from the refill to the smudge, and back (Anna, 2026-12-23).
    // The refill fills the brush at once, and the smudge cleans it.
    | Flips(Style) => {
        let drop = next(Tray.drops, pad.settings.drop)
        pad.brush = drop == "empty" ? Some({color: None, load: 0.}) : None
        setting(pad, {...pad.settings, drop})
      }
    | Flips(Pick) => ()
    | Flips(Sheets) => paging(pad, {...pad.page, on: !pad.page.on})
    // A tap on the choice in use changes nothing.
    | Rules(rule) if ruled(pad, rule) && !distanceAlone(pad, rule) => ()
    | Rules(Guide(guides)) => paging(pad, {...pad.page, guides})
    | Rules(Edge("none")) => paging(pad, {...pad.page, margin: false})
    | Rules(Edge(marginWidth)) => paging(pad, {...pad.page, margin: true, marginWidth})
    // A distance with no guides shows the lines.
    | Rules(Every(spacing)) =>
      paging(pad, {...pad.page, spacing, guides: pad.page.guides == "none" ? "lines" : pad.page.guides})
    | Flips(Help) => {
        pad.help = true
        pad.helped = Some(Extra(Help))
        refits(pad)
      }
    | Flips(Shape) => ()
    // The whole drag shows one outline.
    | Outlines => pad.outline = Date.now()
    | Shapes((brushForm, brushAngle)) => setting(pad, {...pad.settings, brushForm, brushAngle})
    | Flips(Zoom) =>
      setting(pad, {...pad.settings, screenWidth: !pad.settings.screenWidth, zoomChosen: true, zoomWell: false})
    | Flips(Gravity) => setting(pad, {...pad.settings, gravity: !pad.settings.gravity})
    | Flips(Rotate) => {
        setting(pad, {...pad.settings, rotate: !pad.settings.rotate})
        if !pad.settings.rotate {
          pad.view = straight(pad)
        }
      }
    // The mix button opens its modes: the tray does it.
    | Flips(Blend) => ()
    | Flips(Hand) =>
      setting(pad, {...pad.settings, hand: flipped(pad.settings.hand, "right", "left")})
    | Flips(Theme) => onTheme->Option.forEach(tell => tell(flipped(pad.theme, "light", "dark")))
    // A drag changes only the place. The host hears it at the lift.
    | Carries(dx, dy) => {
        let at = trayPlace(pad)
        places(pad, {x: at.x +. dx, y: at.y +. dy})
      }
    // A tap on paint takes its color for the pen and fills the brush with it,
    // with the paint options open too (Anna, 2026-12-24), and with them closed
    // with the eraser. Else the eraser rubs, and the brush lays one touch: an empty brush on an empty place fills with
    // the pen's color. The host hears the paint with the settings.
    | Dabs(at, kind) => {
        let p = onBoard(pad, at)
        switch (Board.at(pad.board, p), kind) {
        | (_, Touch) if !pad.finger => ()
        | (Some(color), _) if !erasing(pad) || !paintsBoardAt(pad, at) => takesWell(pad, {color: Color.hex(color)})
        | _ if erasing(pad) => {
            startsPaint(pad)
            Board.rub(pad.board, p, p, pad.settings.eraser)
            keepsPaint(pad)
            paints(pad)
            tells(pad)
          }
        | _ if wetBrush(pad).load > 0. => {
            startsPaint(pad)
            pad.brush = Some(Board.dab(pad.board, wetBrush(pad), p))
            keepsPaint(pad)
            paints(pad)
            tells(pad)
          }
        // A tap on the board puts the refill on (Anna, 2026-12-23).
        | _ => {
            pad.brush = None
            if pad.settings.drop == "empty" {
              setting(pad, {...pad.settings, drop: "half"})
            }
          }
        }
      }
    // A stroke lays the paint of the brush and spends its load. Only a tap
    // picks a color: a drag only mixes.
    | Begins(at) => {
        let p = onBoard(pad, at)
        startsPaint(pad)
        rubs := erasing(pad)
        if !rubs.contents {
          pad.brush = Some(Board.dab(pad.board, wetBrush(pad), p))
        }
        paints(pad)
      }
    | Smears(a, b) => {
        let (a, b) = (onBoard(pad, a), onBoard(pad, b))
        if rubs.contents {
          Board.rub(pad.board, a, b, pad.settings.eraser)
        } else {
          pad.brush = Some(Board.smear(pad.board, wetBrush(pad), a, b, ~dries=true))
        }
        paints(pad)
      }
    // With `finger`, a rest on paint loads the brush with it, and on an empty
    // place with the pen's color: the new paint mixes with the paint that
    // the brush still has, each by its amount.
    | Charges(at, ms) => {
        let base = switch restBase.contents {
        | Some(base) => base
        | None => {
            let base = wetBrush(pad)
            restBase := Some(base)
            base
          }
        }
        // The brush at the start of the rest decides (Anna, 2026-12-22):
        // under 30% it fills, over 70% it empties as fast, between it
        // stays.
        switch Board.restOf(base) {
        | Gesture.Keeping => ()
        | Filling => {
          let paint = Board.at(pad.board, onBoard(pad, at))->Option.getOr(penPaint(pad))
          pad.brush = Some(Board.soak(base, paint, ms))
          pad.fingerDrop = Some({at, color: Color.hex(paint)})
        }
        | Emptying => {
          let brush = Board.emptied(base, ms)
          pad.brush = Some(brush)
          pad.fingerDrop = brush.load > 0.
            ? brush.color->Option.map(color => ({at, color: Color.hex(color)}: drop))
            : None
        }
        }
      }
    // The board ignores the drop: only a tap fills the brush, and the lift
    // keeps its load, as in the croquis.
    // With the smudge, the lift cleans the brush, as on wet paper.
    | Lifts(_) => {
        if !rubs.contents && pad.settings.drop == "empty" && boardFree(pad) {
          pad.brush = Some({color: None, load: 0.})
        }
        rubs := false
        keepsPaint(pad)
        tells(pad)
      }
    }
  }
  // The color the disc of the eyedropper shows: over the board, its paint,
  // over a line, the line's, and elsewhere the color the screen shows.
  let underOf = (pad: t, at: Gesture.spot) =>
    if Tray.onBoard(trayContext(pad), at) {
      Board.at(pad.board, onBoard(pad, at))->Option.map(Color.hex)
    } else {
      switch strokeAt(pad, at) {
      | Some(stroke) => Some(`${Ink.opaque(shownColor(pad, wellColorOf(pad, stroke)))}ff`)
      | None => pad.samples->Option.flatMap(samples => samples(at, ~exact=false))
      }
    }
  let tray = (pad: t, event: Tray.event) => {
    let event = switch event {
    // Under its copy and its paste, the board takes no paint.
    | Tray.Down(pointer, Board) if boardMenu(pad) && !pad.help => Tray.Down(pointer, Page)
    | _ => event
    }
    switch event {
    | Tray.Down({kind: Pen} as pointer, _) => {
        watches(pad, Freeze.start)
        if pointer.mouse == Some(false) {
          meetsPen(pad)
        }
      }
    | _ => ()
    }
    let carried = switch pad.tray {
    | Carrying(_) => true
    | _ => false
    }
    let disc = Tray.discOf(pad.tray)
    let charges = (state: Tray.state) =>
      switch state {
      | Charging(_) => true
      | _ => false
      }
    let dropped = Tray.fingerOn(pad.tray) != None || charges(pad.tray)
    let (next, actions) = Tray.step(pad.tray, event, trayContext(pad))
    // A move that changes nothing is no line.
    switch event {
    | Move(_) | Hovers(_) if actions == [] && tagOf(next) == tagOf(pad.tray) => ()
    | _ => traces("tray", event, pad.tray, next, actions)
    }
    pad.tray = next
    actions->Array.forEach(action => {
      let before = (pad.wellRow, pad.settings)
      appliesTray(pad, action)
      feedsWell(pad, before)
    })
    if next == Idle {
      restBase := None
    }
    // With `finger`, the drop above the finger shows the color of the ring
    // under it, or the paint that a rest on the board loads.
    switch Tray.fingerOn(next) {
    | Some((at, color)) => pad.fingerDrop = Some({at, color: Color.hex(color)})
    | None if dropped && !charges(next) => pad.fingerDrop = None
    | None => ()
    }
    shows(pad)
    if carried && next == Idle {
      tells(pad)
    }
    switch Tray.discOf(next) {
    | Some(at) if disc != Some(at) => pad.under = underOf(pad, at)
    | Some(_) => ()
    | None => pad.under = None
    }
  }
  // While the eyedropper is on, the pen on the page goes to the tray, and
  // draws nothing. A hover of the pencil moves the disc: a mouse does not
  // hover. Safari may give a contact with no down, or no up: a move with
  // pressure starts it, and a move with none ends it, as in the gestures.
  let drops = (pad: t, event: Gesture.event) => {
    let window = (pointer: Gesture.pointer): Tray.pointer => {
      id: pointer.id,
      kind: Pen,
      x: pad.paneAt.x +. pointer.x,
      y: pad.paneAt.y +. pointer.y,
    }
    switch (pad.tray, event) {
    | (Dropping(_), Down({kind: Pen} as pointer)) => tray(pad, Down(window(pointer), Page))
    | (Dropping(_), Move({kind: Pen} as pointer)) if Gesture.touches(pointer) =>
      tray(pad, Down(window(pointer), Page))
    | (Dropping(_), Move(pointer)) if Freeze.isPen(pointer) => {
        let {x, y} = window(pointer)
        tray(pad, Hovers({x, y}))
      }
    | (Sampling({id}), Move(pointer)) if pointer.id == id =>
      tray(pad, Gesture.touches(pointer) ? Move(window(pointer)) : Up(window(pointer)))
    | (Sampling({id}), Up(pointer)) if pointer.id == id => tray(pad, Up(window(pointer)))
    | (Sampling({id}), Cancel(pointer)) if pointer.id == id => tray(pad, Cancel(window(pointer)))
    | _ => ()
    }
  }
  // The eyedropper hears the pen on the page; the fingers still scroll,
  // zoom and select.
  let dropperHears = (pad: t, event: Gesture.event) =>
    switch (pad.tray, event) {
    | (
        Dropping(_) | Sampling(_) | Dipping(_),
        Down({kind: Pen}) | Move({kind: Pen}) | Up({kind: Pen}) | Cancel({kind: Pen}),
      ) => true
    | _ => false
    }
  // What the hand does now ends, with no ink and no selection.
  let letsGo = (pad: t) => {
    pad.tray = Idle
    shows(pad)
    pad.under = None
    pad.live = None
    pad.tail = 0
    pad.points = 0
    pad.selection = []
    pad.scrub = []
    pad.scrubTip = None
    pad.gesture = Idle
    pad.hand = Lifted
    pad.moved = {x: 0., y: 0.}
    pad.glide = None
    pad.erasing = None
  }
  // The contact of the pen during a game, and if it writes. The fingers that
  // the game has.
  let penAt: ref<option<(int, bool)>> = ref(None)
  let touching: Map.t<int, Gesture.pointer> = Map.make()
  // During a game, tells if the pad takes the event: the pen writes. The game
  // gets the other events. While the pen writes, a hand lies on the page: the
  // game loses its fingers, and hears no new one.
  let penWrites = (pad: t, event: Gesture.event) =>
    switch kept.game {
    | None => false
    | Some(game) => {
        let pointer = switch event {
        | Down(pointer) | Move(pointer) | Up(pointer) | Cancel(pointer) => pointer
        }
        let starts = switch event {
        | Down(_) => true
        | Move(pointer) => Gesture.touches(pointer)
        | _ => false
        }
        let ends = switch event {
        | Up(_) | Cancel(_) => true
        | _ => false
        }
        if pointer.kind == Pen {
          if starts && penAt.contents->Option.mapOr(true, ((id, _)) => id != pointer.id) {
            let writes = game.writes->Option.mapOr(false, writes => writes(pointer))
            penAt := Some((pointer.id, writes))
            if writes {
              if !isWet(pad) && pad.settings.tool != "eraser" {
                game.pins((View.toPad(pad.view, Gesture.spotOf(pointer)) :> EpureSurface.Model.point))
              }
              touching
              ->Map.values
              ->Array.fromIterator
              ->Array.forEach(finger => game.touch(Cancel(finger)))
              touching->Map.clear
            }
          }
          let writes = penAt.contents->Option.mapOr(false, ((_, writes)) => writes)
          // Safari may give no up: a move with no pressure ends the contact.
          let ends = ends || (writes && !starts)
          if !writes {
            game.touch(event)
          }
          if ends {
            penAt := None
          }
          writes
        } else {
          let rests = penAt.contents->Option.mapOr(false, ((_, writes)) => writes)
          if starts {
            if !rests {
              touching->Map.set(pointer.id, pointer)
              game.touch(event)
            }
          } else if touching->Map.has(pointer.id) {
            game.touch(event)
            if ends {
              ignore(touching->Map.delete(pointer.id))
            }
          }
          false
        }
      }
    }
  let stopsGame = ref(() => ())
  let plays = (pad: t, game: Game.game<stroke>, ~engine: Game.engine) => {
    stopsGame.contents()
    let over = ref(false)
    let stop = () =>
      if !over.contents {
        over := true
        stopsGame := (() => ())
        batch(() => {
          let game = kept.game
          kept.game = None
          pad.playing = false
          pad.writing = false
          penAt := None
          touching->Map.clear
          game->Option.forEach(game => game.stop())
        })
      }
    stopsGame := stop
    batch(() => {
      letsGo(pad)
      // What falls goes down the pad: a game plays on a straight one.
      pad.view = straight(pad)
      pad.playing = true
    })
    let {ink} = kept
    let traced = ref((pad.strokes, -1, []))
    let traces = () => {
      let (strokes, placed, before) = traced.contents
      if strokes === pad.strokes && placed == pad.placed {
        before
      } else {
        let traces = pad.strokes->Array.map((stroke): Game.trace => {
          let at = placeOf(pad, stroke)
          {
            id: stroke.id,
            key: [at.x, at.y, at.stretch]->Array.map(n => Float.toString(n))->Array.join(" "),
            points: () => plain(stroke.raw->Array.map(point => movedPoint(point, at))),
            width: widthOf(stroke, pad.settings),
          }
        })
        traced := (pad.strokes, pad.placed, traces)
        traces
      }
    }
    let host: Game.host<stroke> = {
      items: () => ink.items->Map.values->Array.fromIterator,
      item: id => ink.items->Map.get(id),
      ink: id =>
        pad.strokes->Array.filter(stroke =>
          ink
          ->Tiles.holdOf(stroke.id)
          ->Option.flatMap(hold => ink.tiles->Map.get(hold.tile))
          ->Option.flatMap(Tiles.followed) == Some(id)
        ),
      backdrop: () => pad.backdrop,
      view: () => (pad.view :> Game.view),
      sees: view => pad.view = Gesture.limited((view :> Gesture.view), ~pane=(pad.pane.width, pad.pane.height), ~zooms=pad.zooms),
      pane: () => (pad.pane :> Game.size),
      inkIn: ({x, y, width, height}) =>
        strokesIn(pad, {left: x, top: y, right: x +. width, bottom: y +. height})->Array.map(({
          id,
        }) => id),
      traces,
    }
    let starts = async () =>
      try {
        let world = await engine()
        if !over.contents {
          let game = Game.start(host, world, game)
          kept.game = Some(game)
          pad.writing = game.writes != None
        }
      } catch {
      | error => {
          Console.error2("pen: the game does not start", error)
          stop()
        }
      }
    ignore(starts())
    stop
  }
  carve(({derived}) => {
    strokes: freeze([]),
    box: freeze({kept: kept}),
    placed: 0,
    live: None,
    tail: 0,
    points: 0,
    selection: [],
    selectionBox: derived(selectionBoxOf),
    selectionLook: derived(selectionLookOf),
    links: Selected,
    lines: derived(linesOf),
    pane: {width: 1000., height: 800.},
    paneAt: {x: 0., y: 0.},
    crossAt: derived(crossOf),
    view: firstView,
    canvas: canvas->Option.map(wholeUnits),
    sketches: true,
    firstView,
    zooms,
    wells,
    trayAt,
    home: {x: 16., y: 16.},
    trayHidden: readHidden(settings),
    outline: 1.,
    board: freeze(board),
    painted: 0,
    paper: freeze(paper),
    wetted: 0,
    brush: None,
    glimpse: None,
    tray: Idle,
    mobile,
    unit: 1.,
    paintRow: None,
    subRow: None,
    brushRow: false,
    wellRow: None,
    copying: NoCopy,
    palettesPast: [],
    palettesFuture: [],
    paintKept: None,
    wellRows: derived(pad => pad.settings.rows < 0 ? pad.mobile ? 0 : 2 : pad.settings.rows),
    boardSize: derived(pad => pad.settings.boardSize > 0 ? pad.settings.boardSize : Tray.smallBoard),
    // A phone opens the board at the start, a floating tray as the device
    // kept it.
    boardShut: !mobile && !(settings->Option.mapOr(false, saved => read(saved).boardOpen)),
    help: false,
    helped: None,
    window: {width: 1024., height: 768.},
    insets: Tray.noInsets,
    // A phone has no pen: its finger mode is always on.
    finger: derived(pad => pad.mobile || pad.settings.finger),
    notice: None,
    soakBudget: soakBudgetOf(scale),
    soaking: None,
    frames: None,
    fingerDrop: None,
    boardBox: None,
    rasters: None,
    settings: {
      let saved = settings
      let settings = settings->Option.mapOr(Ink.defaults, read)
      // A phone starts on wet paper, until its settings keep a paper (Anna,
      // 2026-12-26).
      let keepsPaper = switch saved {
      | Some(Object(fields)) => fields->Dict.get("paper") != None
      | _ => false
      }
      let settings = mobile && !keepsPaper ? {...settings, paper: "wet"} : settings
      // With `mobile`, a line keeps its width on the screen, unless the person
      // chose otherwise.
      mobile
        ? {...settings, screenWidth: settings.screenWidth || !settings.zoomChosen}
        : settings
    },
    theme: "light",
    effect: [],
    host: (0., 0., 0., 0.),
    backdrop: None,
    page: page->Option.getOr({...Pages.defaults, on: pages}),
    pages: derived(pagesOf),
    glaze: false,
    tokens: Ink.noTokens,
    paperTokens: Ink.noTokens,
    undoable: false,
    redoable: false,
    erasing: None,
    hovering: None,
    outcome: "",
    touchesFrozen: false,
    gesture: Idle,
    hand: Lifted,
    tapClears: false,
    glide: None,
    moved: {x: 0., y: 0.},
    scrub: [],
    scrubTip: None,
    themeSwitch: onTheme != None,
    paintsWith: derived(pad =>
      pad.settings.brushOn && pad.settings.paper != "wet" ? Tip.kindOf(pad.settings.brushName) : None
    ),
    fullLoad: 1.,
    brushing: derived(pad => () => batch(() => brushing(pad))),
    forgets: derived(pad =>
      () =>
        if [...kept.past, ...kept.future]->Array.some(moment => Surface.changed(moment.patch, tipLayer)) {
          restarts(pad)
        }
    ),
    flattens: derived(pad => then => batch(() => soaks(pad, [], ~then))),
    takes: derived(pad =>
      event =>
        batch(
          () => {
            switch event {
            | Gesture.Down(_) if !pad.playing => {
                pad.glide = None
                // A touch on the page closes the hexagons of the palettes.
                switch pad.tray {
                | Picking({id: None}) | Brushing({id: None}) | Mixing({id: None}) | Numbering({id: None}) | Redoing({id: None}) => pad.tray = Idle
                | _ => ()
                }
              }
            | _ => ()
            }
            // No page can ask if a tablet has a pen: its first touch tells it.
            // The finger then leaves the drawing to the pen (Anna, 2026-12-30).
            switch event {
            | Down({kind: Pen, mouse: false}) => meetsPen(pad)
            | _ => ()
            }
            switch event {
            | Down({t}) | Move({t}) | Up({t}) | Cancel({t}) => kept.clock = Some(t /. 1000.)
            | _ => ()
            }
            watches(pad, Freeze.hears(watch.contents, event))
            switch event {
            | Move({kind: Pen} as pointer) if pad.settings.tool == "eraser" && !Gesture.touches(pointer) =>
              pad.hovering = Some({x: pointer.x, y: pointer.y})
            | _ if pad.hovering != None => pad.hovering = None
            | _ => ()
            }
            if pad.playing && !penWrites(pad, event) {
              ()
            } else if dropperHears(pad, event) {
              drops(pad, event)
            } else {
              fingerDraws :=
                switch event {
                | Down(pointer) | Move(pointer) | Up(pointer) | Cancel(pointer) => pointer.kind == Touch
                }
              let (next, actions) = Gesture.step(pad.gesture, event, pad.view, ~finger=fingerDoes(pad) == Draws, ~rubs=fingerDoes(pad) == Smudges, ~zooms=pad.zooms, ~turns=pad.settings.rotate)
              if (
                tagOf(next) != tagOf(pad.gesture) ||
                  actions->Array.some(action =>
                    switch action {
                    | Gesture.Extends(_) => false
                    | _ => true
                    }
                  )
              ) {
                traces("page", event, pad.gesture, next, actions)
              }
              pad.gesture = next
              actions->Array.forEach(action => applies(pad, action))
              if next == Idle {
                pad.fingerDrop = None
                restBase := None
                takenFrom := None
                restRule := None
                rested := false
              }
              if penAt.contents == None {
                kept.game->Option.forEach(game => game.unpins())
              }
            }
          },
        )
    ),
    trays: derived(pad => event => batch(() => tray(pad, event))),
    fits: derived(pad =>
      window =>
        batch(
          () => {
            keepsWhole(pad, () => pad.window = window)
            pad.trayAt->Option.forEach(at => places(pad, at))
          },
        )
    ),
    rolls: derived(pad =>
      (~at, ~way, ~by) =>
        if pad.gesture == Idle && !pad.playing {
          batch(
            () => {
              pad.glide = None
              pad.view = Gesture.rolled(pad.view, ~at, ~way, ~by, ~zooms=pad.zooms)
            },
          )
        }
    ),
    glides: derived(pad =>
      ms =>
        batch(
          () =>
            pad.glide->Option.forEach(
              speed => {
                let view = View.moved(pad.view, {x: 0., y: speed *. ms})
                let slower = speed *. Math.exp(-.ms /. friction)
                pad.glide = Math.abs(slower) < slowest ? None : Some(slower)
                pad.view = view
              },
            ),
        )
    ),
    deletes: derived(pad =>
      () =>
        batch(
          () => {
            let {pile, ink} = owned(pad)
            let gone = selected(pad)
            let held = gone->Array.filter(stroke => ink->Tiles.holdOf(stroke.id) != None)
            let tiles =
              held == [] ? None : Some(ink->Surface.remove(held->Array.map(stroke => stroke.id)))
            let changes = Pile.replacing(pile, gone, _ => [])
            changing(pad, changes)
            pad.selection = []
            remembers(pad, ~patch=?tiles, changes)
          },
        )
    ),
    sets: derived(pad =>
      (settings: Ink.settings) => {
        // A host that still asks for the board as a palette opens the board,
        // under the ring. The board of the floating tray follows the setting.
        let settings =
          settings.picker == "B" ? {...settings, picker: "R", boardOpen: true} : settings
        if !pad.mobile && settings.boardOpen != pad.settings.boardOpen {
          pad.boardShut = !settings.boardOpen
        }
        // The switch that goes off puts the pad straight. Else the angle stays, since it
        // is part of the drawing: a file may be turned with the switch off.
        let ends = pad.settings.rotate && !settings.rotate
        pad.settings = settings
        if ends {
          pad.view = straight(pad)
        }
        tells(pad)
      }
    ),
    loads: derived(pad =>
      (strokes, ~paper=?, ~angle=?) =>
        batch(
          () => {
            orders :=
              strokes->Array.reduce(
                0,
                (most, stroke) => Math.Int.max(most, stroke.order->Option.getOr(0)),
              )
            pad.selection = []
            pad.live = None
            pad.points = 0
            switch paper {
            | Some(paper) =>
              ignore(surfaceOf(pad)->Surface.ends)
              surfaceOf(pad)->Surface.clears
              Wet.opens(pad.paper, paper)
              wets(pad)
            | None => kept.ink->Surface.clears
            }
            stores(pad, strokes)
            angle->Option.forEach(angle => pad.view = View.about(pad.view, ~at=middleOf(pad), ~angle))
            // The last one: undo lays the paint again from here.
            restarts(pad)
          },
        )
    ),
    // A frozen backdrop keeps its images as they are, with no proxy: the GPU
    // reads no proxy.
    lays: derived(pad =>
      backdrop =>
        batch(
          () => {
            pad.backdrop = backdrop->Option.map(freeze)
            switch backdrop {
            | Some({items}) if kept.items !== Some(items) => {
                kept.items = Some(items)
                let ids = Set.fromArray(items->Array.map(item => item.id))
                let removed =
                  kept.ink.items
                  ->Map.keys
                  ->Array.fromIterator
                  ->Array.filter(id => !(ids->Set.has(id)))
                ignore(kept.ink->Surface.lay({set: items, removed}))
                pad.placed = pad.placed + 1
              }
            | _ => ()
            }
          },
        )
    ),
    changes: derived(pad =>
      change =>
        batch(
          () => {
            ignore(kept.ink->Surface.lay(change))
            pad.placed = pad.placed + 1
          },
        )
    ),
    playing: false,
    region: None,
    writing: false,
    plays: derived(pad => (game, ~engine) => plays(pad, game, ~engine)),
    setsPage: derived(pad => page => pad.page = page),
    setsDesk: derived(pad => desk => pad.page = {...pad.page, desk}),
    shoots: None,
    samples: None,
    under: None,
    resamples: derived(pad =>
      () => batch(() => Tray.discOf(pad.tray)->Option.forEach(at => pad.under = underOf(pad, at)))
    ),
    snapshot: derived(pad =>
      (~x, ~y, ~width, ~height, ~scale) =>
        Promise.resolve(shoot(pad, ~x, ~y, ~width, ~height, ~scale))
    ),
    tilts: derived(_ => beta => tilt := Some(beta)),
    leans: derived(_ => () => tilt.contents->Option.mapOr(1., Ink.byTilt)),
    rests: derived(pad =>
      (id, ms) =>
        batch(
          () =>
            // The pen rests too, on wet paper (Anna, 2026-12-23).
            if pad.settings.tool != "eraser" {
              fingerDraws :=
                switch pad.gesture {
                | Drawing(_) => true
                | _ => false
                }
              // The brush at the start of the rest decides: over 70% it
              // empties, else it fills.
              let brush = restBase.contents->Option.getOr(shownBrush(pad))
              let (next, actions) = Gesture.rests(
                pad.gesture,
                ~id,
                ~ms,
                ~wet=isWet(pad) || inkLevels(pad),
                ~rest=restRule.contents->Option.getOr(Board.paperRestOf(brush)),
              )
              if actions != [] {
                traces("rest", ms, pad.gesture, next, actions)
              }
              pad.gesture = next
              actions->Array.forEach(action => applies(pad, action))
            },
        )
    ),
    image: derived(pad =>
      (~scale) => {
        // A pad that can turn wet gives what the screen shows; another, all its ink.
        let screen = wetCapable(pad)
        Promise.resolve(
          switch canvasFrame(pad) {
          | Some(frame) =>
            let angle = savedAngle(pad)
            let {x, y} = Frame.cornerOf(frame, ~angle)
            shoot(pad, ~x, ~y, ~width=frame.right -. frame.left, ~height=frame.bottom -. frame.top, ~scale, ~angle)
          | None =>
            let {x, y, width, height} = screen ? screenOf(pad) : framed(pad)
            shoot(pad, ~x, ~y, ~width, ~height, ~scale, ~angle=?(screen ? pad.view.angle : None))
          },
        )
      }
    ),
    soaks: derived(pad =>
      text =>
        batch(
          () => {
            let given = Wet.decode(text)
            ignore(surfaceOf(pad)->Surface.ends)
            ignore(surfaceOf(pad)->Surface.clearsPaint(wetLayer))
            ignore(surfaceOf(pad)->Surface.clearsPaint(tipLayer))
            Wet.opens(pad.paper, given)
            restarts(pad, ~base=() => {
              let base = Wet.make(~scale=pad.paper.scale.contents)
              Wet.opens(base, Wet.decode(text))
              base
            })
            wets(pad)
          },
        )
    ),
    clears: derived(pad =>
      () =>
        batch(
          () => {
            surfaceOf(pad)->Surface.clears
            stores(pad, [])
            hand := None
            left := None
            wets(pad)
            pad.live = None
            pad.tail = 0
            pad.points = 0
            pad.selection = []
            pad.scrub = []
            pad.scrubTip = None
            pad.gesture = Idle
            pad.erasing = None
            restarts(pad)
          },
        )
    ),
  })
}
