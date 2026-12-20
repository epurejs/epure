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
  width?: float,
  /** The width follows the pressure of the points. */
  pressure?: bool,
  line?: Ink.line,
  area?: array<Ink.cut>,
}

module Surface = EpureSurface.Surface
module Game = EpureSurface.Game
module Tiles = EpureSurface.Tiles
module Index = EpureSurface.Index
module Log = EpureSurface.Log

/** How the strokes go to another moment: a list of the host whole, or only
 * the strokes that change. */
type way = Whole(array<stroke>) | Local(array<Pile.change<stroke>>)

/** A step of the history: the way to its strokes, the tiles of paint that it
 * changed, and the ink tiles that it changed, as they were. */
type moment = {way: way, paint: option<Wet.patch>, tiles: option<Surface.patch>}

/** What the pad keeps beside its strokes. It changes in place: no view reads
 * it. `ink` holds the host's items and the ink tiles. `index` finds the
 * strokes in a zone, and `pages` counts the strokes of each page: both
 * follow the strokes when they are read. */
type kept = {
  pile: Pile.t<stroke>,
  /** The pile's list as tilia gives it: another one is the host's. */
  mutable mine: array<stroke>,
  ink: Surface.t,
  index: Index.t<stroke>,
  pages: Map.t<int, int>,
  pageOf: Map.t<stroke, int>,
  mutable read: int,
  mutable readTiles: int,
  mutable past: array<moment>,
  mutable future: array<moment>,
  /** The items that the backdrop gave last. */
  mutable items: option<Surface.layout>,
  /** The time of the last pointer event, in seconds. */
  mutable clock: option<float>,
  /** The game that runs. */
  mutable game: option<Game.t>,
}

/** What one finger does after the tap zone. */
type hand = Lifted | Moving | Sizing | Undecided | Circling | Scrolling

/** When the ink shows what it follows: a thin line goes from a text to
 * its item. */
type links = Never | Selected | Always

type size = {width: float, height: float}

/** The frame of a picture of a rectangle of the pad: its corner in pad
 * units, the pixels for one pad unit, and its size in pixels. */
type shot = {x: float, y: float, k: float, w: int, h: int}

let shot = (~x, ~y, ~width, ~height, ~scale): option<shot> =>
  width > 0. && height > 0. && scale > 0.
    ? Some({
        x,
        y,
        k: scale,
        w: Math.ceil(width *. scale)->Float.toInt,
        h: Math.ceil(height *. scale)->Float.toInt,
      })
    : None

/** A frozen box, so tilia lays no proxy over what is in it. */
type box = {kept: kept}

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
  /** The board of paint, under the Board. A host that loads other settings
   * replaces it whole. */
  mutable board: Board.t,
  /** The paint changes in place: a view of the board watches this count. */
  mutable painted: int,
  /** The paint of wet paper, under the ink. It changes in place: a view
   * watches `wetted`, the count of its changes. */
  paper: Wet.t,
  mutable wetted: int,
  /** The brush on wet paper: none while it holds the pen's color with a
   * full load. Read it with `wetBrush`. */
  mutable brush: option<Wet.brush>,
  /** The pointer on the tray, and the ring of a well when one is open. */
  mutable tray: Tray.state,
  /** The row that Settings opens shows. */
  mutable panel: bool,
  /** The window's size in CSS pixels, as the view gives it. */
  mutable window: Tray.size,
  /** The edges of the window that the system covers, as the view gives
   * them: the tray stays inside the rest. */
  mutable insets: Tray.insets,
  /** The host allows wet paper: a well can then hold a drop. */
  wet: bool,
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
  /** The page row shows, under the row of settings. */
  mutable pageRow: bool,
  /** The ink glazes the page: it multiplies a light page and screens a dark
   * one, so a color over black print keeps the print black. */
  mutable glaze: bool,
  /** The colors the page gives, read by the view. */
  mutable tokens: Ink.tokens,
  /** There is something to undo, or to redo. */
  mutable undoable: bool,
  mutable redoable: bool,
  /** The eraser is touching, at this pad point. */
  mutable erasing: option<Ink.point>,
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
  /** The view glides on after a quick scroll, at this speed in pad units
   * per ms. */
  mutable glide: option<float>,
  /** What the last pen contact did, for a debug view. */
  mutable outcome: string,
  /** Safari stopped every touch of the page: the pen's hover stopped five
   * times in a row with no contact. The next contact of the pen ends it. */
  mutable touchesFrozen: bool,
  /** The host chooses the theme: the Theme switch shows only then. */
  themeSwitch: bool,
  /** The pad takes a pointer event. */
  takes: Gesture.event => unit,
  /** The tray takes a pointer event. */
  trays: Tray.event => unit,
  /** The window has this size now: the tray stays inside it. */
  fits: Tray.size => unit,
  /** The glide runs for that many ms. */
  glides: float => unit,
  deletes: unit => unit,
  sets: Ink.settings => unit,
  /** The drawing a file held, or a blank page: it starts a new history. */
  loads: array<stroke> => unit,
  /** A blank page, with bare paper. */
  clears: unit => unit,
  /** The host gives back the paint that `paint` read: it replaces the paint
   * of the paper and starts a new history. */
  soaks: string => unit,
  /** Lays a backdrop under the ink, or takes it away. */
  lays: option<Backdrop.t> => unit,
  /** The items that came or changed, and those that went: their ink follows.
   * The pad reads no other item. */
  changes: Surface.change => unit,
  /** A game runs, or loads: the pencil and the fingers go to it, and the tray
   * does not show. */
  mutable playing: bool,
  /** The game that runs lets the pen write: the tray shows. */
  mutable writing: bool,
  /** Starts a game on the content and the ink that are there, and answers
   * what stops it. A game changes only looks and the view: after the stop,
   * all is as before. A second game stops the first. The engine loads with
   * the first game, so `game` is called a moment later. */
  plays: Game.game<stroke> => unit => unit,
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
  /** The disc reads the color under it again. */
  resamples: unit => unit,
  /** A picture of a rectangle of the pad, given in pad units: the paper, the
   * backdrop, the paint and the ink as on screen, with no effect. `scale` is
   * the pixels for one pad unit. The answer is a PNG as base64 with no
   * `data:` prefix, or nothing when no painter is mounted, the rectangle is
   * empty or the GPU refuses the size. With no backdrop, the ink is on a
   * transparent ground. */
  snapshot: (~x: float, ~y: float, ~width: float, ~height: float, ~scale: float) => promise<option<string>>,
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

/** Pen points along a cut of the eraser, and the piece it leaves that goes
 * away. */
let cutStep = 1.5
let crumb = 2.

/** A glide starts above this speed, and stops below `slowest`, in CSS
 * pixels per ms. */
let fastest = 0.2
let slowest = 0.02

/** A glide loses speed by a factor of e in this many ms, as iOS does. */
let friction = 325.

let origin: Gesture.view = {x: 0., y: 0., zoom: 1.}

/** The defaults, with what was saved over them: an older pad may lack a
 * setting. */
let merged: (Ink.settings, Ink.settings) => Ink.settings = %raw(`(defaults, saved) => ({...defaults, ...saved})`)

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
      tool: Ink.readTool(json(settings.tool)),
      color: Tray.isColor(settings.color) ? settings.color : Tray.text,
      picker: Tray.pickers->Array.includes(settings.picker) ? settings.picker : "R",
      drop: Tray.drops->Array.includes(settings.drop) ? settings.drop : "half",
      paper: settings.paper == "wet" ? "wet" : "strokes",
    }
  | _ => Ink.defaults
  }

/** Saved wet paper stays wet only while a well holds a drop. */
let driedUnlessDrop = (settings: Ink.settings, wells: array<option<Tray.well>>): Ink.settings =>
  settings.paper == "wet" && !(wells->Array.some(well => well->Option.flatMap(well => well.drop) != None))
    ? {...settings, paper: "strokes"}
    : settings

/** The wells and the place of the tray that a host saved with the
 * settings: a pad saved before the tray reads as the first tray. */
let readTray = (saved: option<JSON.t>): (array<option<Tray.well>>, option<Ink.place>) =>
  switch saved {
  | Some(Object(fields)) => (
      fields->Dict.get("wells")->Option.mapOr(Tray.first(), Tray.readWells),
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

let savingAll: (Ink.settings, array<option<Tray.well>>, option<Ink.place>, bool, option<string>) => JSON.t = %raw(`(settings, wells, tray, trayHidden, board) => ({...settings, wells: wells.map(well => (well ? {...well} : null)), tray: tray ? {...tray} : null, trayHidden, ...(board === undefined ? {} : {board})})`)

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

/** The saved fields that belong to the device: what the pen holds now, and
 * the place of the tray. The other fields (the wells, the board, the picker,
 * the hand) are the same on each device of a person. */
let deviceFields = [
  "color",
  "width",
  "opacity",
  "pressure",
  "drop",
  "tool",
  "paper",
  "eraser",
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

let widthOf = (stroke: stroke, settings: Ink.settings) => stroke.width->Option.getOr(settings.width)

/** A stroke's line: what was fitted when it was drawn, or a first fit of its
 * pen points, at zoom 1: the zoom where it was drawn is not known. */
let lineOf = (stroke: stroke, settings: Ink.settings) =>
  switch stroke.line {
  | Some(line) => line
  | None => Brush.line(brushOf(stroke), stroke.raw, settings, ~zoom=1.)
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
  } else if strokes !== kept.mine {
    kept.mine = strokes
    let strokes = strokes->Array.copy
    let wholes = (moments: array<moment>) =>
      if moments->Array.some(({way}) =>
        switch way {
        | Local(_) => true
        | Whole(_) => false
        }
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
              curves->Array.map(c => {...c, p0: moves(c.p0), c1: moves(c.c1), c2: moves(c.c2), p3: moves(c.p3)}),
            )
          }
        )
      ),
      area: ?(
        stroke.area->Option.map(cuts =>
          cuts->Array.map((cut): Ink.cut => {...cut, a: moves(cut.a), b: moves(cut.b)})
        )
      ),
    }
  }

let shownStroke = (pad: t, stroke) => movedTo(stroke, placeOf(pad, stroke))

/** The strokes where they are now: for a file, or an export. Without items,
 * they are the pad's own. */
let shown = (pad: t) =>
  pad.box.kept.ink.holds->Map.size == 0 ? pad.strokes : pad.strokes->Array.map(stroke => shownStroke(pad, stroke))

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
      stroke.width->Option.getOr(widest) /. 2. *. (stroke.pressure == Some(true) ? Ink.hardest : 1.)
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
          : Array.fromInitializer(~length=tested, index => raw->Array.getUnsafe(index * (count - 1) / (tested - 1)))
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
      !inside && Math.hypot(at.x -. (box.left -. margin), at.y -. (box.top -. margin)) <= handleReach /. zoom
    }
  | None => false
  }

/** At a bottom corner of a frame around the selection's box: the right one
 * for a right hand, the left one for a left hand. Its middle stays inside
 * the pane. */
let crossOf = (pad: t) =>
  switch pad.selectionBox {
  | Some(box) => {
      let {view, pane} = pad
      let box = Ink.shiftedBox(box, shiftOf(pad))
      let x =
        pad.settings.hand == "left"
          ? (box.left -. view.x) *. view.zoom -. crossGap
          : (box.right -. view.x) *. view.zoom +. crossGap
      let y = (box.bottom -. view.y) *. view.zoom +. crossGap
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
  let points = strokes => strokes->Array.reduce(0, (sum, stroke: stroke) => sum + stroke.raw->Array.length)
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
  x: pad.view.x +. (at.x -. pad.paneAt.x) /. pad.view.zoom,
  y: pad.view.y +. (at.y -. pad.paneAt.y) /. pad.view.zoom,
  p: 1.,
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
    | (None, [one]) => Ink.distance(point, one) < widthOf(stroke, pad.settings) /. 2. +. reach
    | (None, raw) =>
      raw->Array.someWithIndex((q, index) =>
        index > 0 &&
          Ink.toSegment(point, raw->Array.getUnsafe(index - 1), q) < widthOf(stroke, pad.settings) /. 2. +. reach
      )
    }
  inOrder(
    pad,
    strokesIn(
      pad,
      {left: point.x -. reach, top: point.y -. reach, right: point.x +. reach, bottom: point.y +. reach},
    ),
  )->Array.findLast(stroke => under(shownStroke(pad, stroke)))
}

// The eraser.

/** The two segments come closer than `reach`, by their boxes. */
let segmentsNear = (p0: Ink.point, p1: Ink.point, a: Ink.point, b: Ink.point, reach) =>
  Math.max(Math.min(p0.x, p1.x) -. Math.max(a.x, b.x), Math.min(a.x, b.x) -. Math.max(p0.x, p1.x)) < reach &&
  Math.max(Math.min(p0.y, p1.y) -. Math.max(a.y, b.y), Math.min(a.y, b.y) -. Math.max(p0.y, p1.y)) < reach

let lengthOf = (points: array<Ink.point>) =>
  points->Array.reduceWithIndex(0., (sum, point, index) =>
    index == 0 ? sum : sum +. Ink.distance(points->Array.getUnsafe(index - 1), point)
  )

/** The eraser, from a to b at this width: a paint area remembers the cut, a
 * line keeps the pieces outside the band, each with its own curves. */
let cuts = (stroke: stroke, a: Ink.point, b: Ink.point, width: float, settings: Ink.settings, ~pieceId, ~zoom) =>
  switch stroke.area {
  | Some(area) =>
    let reach = width /. 2.
    if (
      inside(stroke.raw, a) || inside(stroke.raw, b) ||
      stroke.raw->Array.some(point => Ink.toSegment(point, a, b) < reach)
    ) {
      [{...stroke, area: [...area, {a, b, width}]}]
    } else {
      [stroke]
    }
  | None => {
      let reach = (width +. widthOf(stroke, settings)) /. 2.
      let near =
        stroke.raw->Array.someWithIndex((q, index) =>
          index > 0 && segmentsNear(stroke.raw->Array.getUnsafe(index - 1), q, a, b, reach)
        )
      if !near {
        [stroke]
      } else {
        let pieces = []
        let piece = ref([])
        let hit = ref(false)
        let flush = () => {
          if piece.contents->Array.length > 0 {
            pieces->Array.push(piece.contents)
          }
          piece := []
        }
        stroke.raw->Array.forEachWithIndex((q, index) =>
          if index == 0 {
            if Ink.toSegment(q, a, b) < reach {
              hit := true
            } else {
              piece.contents->Array.push(q)
            }
          } else {
            let from = stroke.raw->Array.getUnsafe(index - 1)
            let parts = Math.Int.max(1, Math.Int.ceil(Ink.distance(from, q) /. cutStep))
            for k in 1 to parts {
              let point = Ink.lerp(from, q, Int.toFloat(k) /. Int.toFloat(parts))
              if Ink.toSegment(point, a, b) < reach {
                hit := true
                flush()
              } else {
                piece.contents->Array.push(point)
              }
            }
          }
        )
        if !hit.contents {
          [stroke]
        } else {
          flush()
          pieces
          ->Array.filter(points => lengthOf(points) >= crumb)
          ->Array.map(points => {
            ...stroke,
            id: pieceId(),
            raw: points,
            line: Brush.line(brushOf(stroke), points, settings, ~zoom),
          })
        }
      }
    }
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

/** A theme with the page's colors: the page gives its own colors only for
 * its theme. */
let themed = (pad: t, theme: string) => theme == pad.theme ? (theme, pad.tokens) : (theme, Ink.noTokens)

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

/** A stroke with the things of a well: a color as a well holds one, a width
 * and an opacity. It keeps its own where none is given. A paint area takes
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
  let width = width == None || area ? stroke.width : width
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
  width: widthOf(stroke, pad.settings),
  opacity: Math.round(stroke.ink->Option.mapOr(1., ink => Ink.alphaOf(ink, ~theme=pad.theme)) *. 100.) /. 100.,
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
let swatchOpen = (pad: t) => Tray.menuOf(pad.tray)->Option.mapOr(false, menu => Tray.isSwatch(menu.well))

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

/** The pen's color as paint. */
let penPaint = (pad: t) => Color.ofHex(shownColor(pad, penColor(pad)))

/** The brush on wet paper. */
let wetBrush = (pad: t): Wet.brush => pad.brush->Option.getOr({color: Some(penPaint(pad)), load: 1.})

/** The paint of the paper as text, for the host to keep. */
let paint = (pad: t) => Wet.encode(pad.paper)

/** The radius of the brush on wet paper where the pen pressed with
 * `pressure`: half the width of the ink. */
let wetRadius = (settings: Ink.settings, pressure) => Math.max(Ink.width(settings, pressure) /. 2., 0.5)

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

/** Under the Teacher picker, the first row shows the fixed Teacher colors
 * in place of its wells. */
let fixed = (pad: t, index: int) => pad.settings.picker == "T" && index < Tray.cols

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

/** The signs of the pen cell: those of a well that holds the pen. */
let penMarks = (pad: t) => Tray.marksOf(wellOf(pad, Tray.penWell), ~wet=pad.wet)

/** The cells of the row that Settings opens. */
let extrasOf = (pad: t) => Tray.extras(~themeSwitch=pad.themeSwitch, ~pages=!holdsPdf(pad))

/** The sign of a cell of the row of settings or of the page row, and
 * whether it is on. The spacing shows its distance in mm, and is on while
 * the pen moves on it. */
let extraSign = (pad: t, extra: Tray.extra) =>
  switch extra {
  | Hand => (pad.settings.hand == "left" ? "L" : "R", false)
  | Theme => ("theme", pad.theme == "dark")
  | Page => ("page", pad.pageRow)
  | Sheets => ("pages", pad.page.on)
  | Guides => (pad.page.guides == "none" ? "no guides" : pad.page.guides, false)
  | Spacing => (
      pad.page.spacing->Float.toString,
      switch pad.tray {
      | Spacing(_) => true
      | _ => false
      },
    )
  | Margin => ("margin", pad.page.margin)
  | MarginWidth => (`margin ${pad.page.marginWidth}`, false)
  }

/** The pages show while the host lays no image. */
let pagesOf = (pad: t) =>
  if !holdsPdf(pad) && pad.page.on {
    indexed(pad).pages->Map.keys->Array.fromIterator->Array.reduce(0, (last, page) => Math.Int.max(last, page)) + 1
  } else {
    0
  }

/** The theme and the page's colors a stroke shows with. The ink on a page
 * that the host declares takes the theme of that page. The ink on a page of
 * the pen takes the colors of a light page, as lea gives them, and none of
 * the page's own colors of a dark theme. */
let inkTheme = (pad: t, stroke: stroke) =>
  switch pad.backdrop->Option.flatMap(Backdrop.pageUnder(_, stroke.raw)) {
  | Some({theme}) => themed(pad, theme)
  | None if holdsPdf(pad) => (pad.theme, pad.tokens)
  | None if pad.page.on && Pages.onPage(stroke.raw) => themed(pad, themeOfColor(pad.page.color))
  | None =>
    switch deskOf(pad) {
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
        }}`
  `${under}|${declaredKey(pad)}`
}

/** What the pad lays under the ink in this rectangle of the pad, when the
 * host lays no image: a paper of the host is the desk. */
let groundOf = (pad: t, ~view: Ink.bounds) =>
  holdsPdf(pad)
    ? None
    : {
        Some(Pages.groundOf({...pad.page, desk: deskOf(pad)}, ~pages=pad.pages, ~view))
      }

/** The pages that meet this rectangle of the pad, where the ink glazes: the
 * host's images, or the pad's own pages. Around them, the ink covers. */
let pagesIn = (pad: t, ~view: Ink.bounds): array<EpureSurface.Model.rect> => {
  let meets = ({x, y, width, height}: EpureSurface.Model.rect) =>
    Rtree.touches(view, {left: x, top: y, right: x +. width, bottom: y +. height})
  let rects = switch groundOf(pad, ~view) {
  | Some({rects}) => rects->Array.map(({x, y, width, height}): EpureSurface.Model.rect => {x, y, width, height})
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

/** The board of paint is part of the tray while the picker is the Board. */
let boardOn = (pad: t) => pad.settings.picker == "B"

/** The pad takes the shared part that came from another device: the pen, its
 * tool, the place of the tray and whether it shows stay as they are. The pad
 * tells nothing back. */
let takesShared = (pad: t, saved: JSON.t) => {
  let (wells, _) = readTray(Some(saved))
  let now = pad.settings
  Tilia.batch(() => {
    wells->Array.forEachWithIndex((well, index) => pad.wells->Array.setUnsafe(index, well))
    pad.board = readBoard(Some(saved))
    pad.painted = pad.painted + 1
    pad.settings = {
      ...read(saved),
      color: now.color,
      width: now.width,
      opacity: now.opacity,
      pressure: now.pressure,
      drop: now.drop,
      tool: now.tool,
      paper: now.paper,
      eraser: now.eraser,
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
    pad.trayAt = place->Option.map(at => {
      let inside = Tray.placed({x: at.x, y: at.y}, ~window=pad.window, ~panel=pad.panel)
      ({x: inside.x, y: inside.y}: Ink.place)
    })
    pad.trayHidden = readHidden(Some(saved))
    pad.settings = {
      ...pad.settings,
      color: held.color,
      width: held.width,
      opacity: held.opacity,
      pressure: held.pressure,
      drop: held.drop,
      tool: held.tool,
      paper: held.paper,
      eraser: held.eraser,
    }
  })
}

/** The tray shows. In a game where the pen writes, it always does: the fingers
 * go to the game, so no tap can show it. */
let trayShows = (pad: t) => pad.playing ? pad.writing : !pad.trayHidden

let boardShows = (pad: t) => boardOn(pad) && trayShows(pad)

/** The place of the tray that a finger tap at this pad point shows: two
 * rows above the finger, with the pen cell over it. */
let shownAt = (pad: t, spot: Gesture.spot): Ink.place => {
  let finger: Gesture.spot = {
    x: pad.paneAt.x +. (spot.x -. pad.view.x) *. pad.view.zoom,
    y: pad.paneAt.y +. (spot.y -. pad.view.y) *. pad.view.zoom,
  }
  let over = Tray.middleOf(~column=Tray.penColumn, ~row=Tray.penRow, ~place={x: 0., y: 0.}, ~hand=pad.settings.hand).x
  let {height} = Tray.size(~panel=pad.panel, ~pane=pad.pageRow)
  let inside = Tray.placed(
    {x: finger.x -. over, y: finger.y -. height -. Tray.lifted},
    ~window=pad.window,
    ~panel=pad.panel,
    ~pane=pad.pageRow,
    ~board=boardOn(pad),
    ~insets=pad.insets,
  )
  {x: inside.x, y: inside.y}
}

/** Where the tray is in the window: the top left corner of its wells. */
let trayPlace = (pad: t): Ink.place => {
  let at = pad.trayAt->Option.getOr(pad.home)
  let inside = Tray.placed({x: at.x, y: at.y}, ~window=pad.window, ~panel=pad.panel, ~pane=pad.pageRow, ~board=boardOn(pad), ~insets=pad.insets)
  {x: inside.x, y: inside.y}
}

/** A point of the window as a point of the board. */
let onBoard = (pad: t, at: Gesture.spot): Gesture.spot => {
  let {x, y} = trayPlace(pad)
  let corner = Tray.boardAt(~place={x, y}, ~hand=pad.settings.hand)
  {x: at.x -. corner.x, y: at.y -. corner.y}
}

let trayContext = (pad: t): Tray.context => {
  hand: pad.settings.hand,
  place: {
    let {x, y} = trayPlace(pad)
    {x, y}
  },
  gaps: pad.settings.gaps,
  wet: pad.wet,
  board: boardOn(pad),
  window: pad.window,
  wells: [...pad.wells, wellOf(pad, Tray.deskSwatch), wellOf(pad, Tray.pageSwatch), wellOf(pad, Tray.penWell)],
  pen: trayPen(pad),
  selected: selects(pad),
  eraser: pad.settings.eraser,
  spacing: pad.page.spacing,
  color: index =>
    Color.ofHex(
      shownColor(pad, wellOf(pad, index)->Option.flatMap(well => well.color)->Option.getOr(trayPen(pad).color)),
    ),
  fixed: index => fixed(pad, index),
}

/** The picture the mounted painter draws of a rectangle of the pad. */
let shoot = (pad: t, ~x, ~y, ~width, ~height, ~scale) =>
  switch (pad.shoots, shot(~x, ~y, ~width, ~height, ~scale)) {
  | (Some(shoots), Some(shot)) => shoots(shot)
  | _ => None
  }

/** A stroke cut at places in its points. The parts share the point of each
 * cut, and the curve keeps its shape. With the pressure, each point keeps the
 * pressure that it drew with, and loses its time: a part would else feel its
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
              t: ?(
                switch (point.t, next.t) {
                | (Some(a), Some(b)) => Some(between(a, b))
                | _ => None
                }
              ),
            }
          }
        | _ => point
        }
      }
      let pointsOf = (part: Surface.part) => [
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
      parts->Array.mapWithIndex(({id}, index) => {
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
        {...stroke, id, raw, line}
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
          line: Bezier([...curvesOf(whole), ...curvesOf(part)]),
        })
      }
    }
  )

external plain: array<Ink.point> => array<Surface.point> = "%identity"

let make = (
  ~settings: option<JSON.t>=?,
  ~onSettings: JSON.t => unit=_ => (),
  ~onTheme: option<string => unit>=?,
  ~onTap: option<Gesture.spot => bool>=?,
  ~wet: bool=false,
  ~page: option<Pages.t>=?,
  ~pages: bool=false,
  ~onPage: Pages.t => unit=_ => (),
  ~paint: option<string>=?,
): t => {
  let (wells, trayAt) = readTray(settings)
  let board = readBoard(settings)
  let paper = paint->Option.mapOr(Wet.make(), Wet.decode)
  // While a gesture changes the paint: the tiles as they were before it.
  let soaked: ref<option<Wet.patch>> = ref(None)
  // While the pen paints wet paper: its raw points, and how many of them
  // the brush has laid.
  let wetting: ref<option<(array<Ink.point>, int)>> = ref(None)
  // The paint the brush holds along a stroke on the board, or none while
  // the eraser rubs.
  let brush: ref<option<Color.t>> = ref(None)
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
    ink: Surface.make(),
    index: Index.make(),
    pages: Map.make(),
    pageOf: Map.make(),
    read: 0,
    readTiles: 0,
    past: [],
    future: [],
    items: None,
    clock: None,
    game: None,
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
  // While the pen moves on the tray with a selection, the selected strokes
  // show what the lift would give: the way they changed, and what they show.
  let pending: ref<option<array<Pile.change<stroke>>>> = ref(None)
  let showing: ref<option<Tray.reach>> = ref(None)
  let tells = (pad: t) =>
    onSettings(saving(pad.settings, pad.wells, pad.trayAt, ~hidden=pad.trayHidden, ~board=pad.board))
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
      pad.strokes = Pile.frozen(pile)
      kept.mine = pad.strokes
    }
  }
  let remembers = (pad: t, ~paint=?, ~tiles=?, changes: array<Pile.change<stroke>>) => {
    kept.past = [...kept.past, {way: Local(Pile.reversed(changes)), paint, tiles}]
    if kept.past->Array.length > 200 {
      kept.past = kept.past->Array.slice(~start=1)
    }
    kept.future = []
    keepsHistory(pad)
  }
  // A step back or forth: the strokes, the paint and the ink tiles of the
  // step take their place, and the step answers what they replaced.
  let goesTo = (pad: t, moment: moment) => {
    let {ink} = owned(pad)
    let paint = moment.paint->Option.map(patch => Wet.swaps(pad.paper, patch))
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
    let tiles = moment.tiles->Option.map(patch => ink->Surface.swap(patch))
    if tiles != None {
      pad.placed = pad.placed + 1
    }
    if paint->Option.isSome {
      wets(pad)
    }
    pad.selection = []
    {way, paint, tiles}
  }
  let undo = (pad: t) => {
    ignore(owned(pad))
    kept.past
    ->Array.at(-1)
    ->Option.forEach(moment => {
      kept.past = kept.past->Array.slice(~start=0, ~end=kept.past->Array.length - 1)
      let back = goesTo(pad, moment)
      kept.future = [...kept.future, back]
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
      kept.past = [...kept.past, back]
      keepsHistory(pad)
    })
  }
  // The history starts again.
  let restarts = (pad: t) => {
    kept.past = []
    kept.future = []
    keepsHistory(pad)
  }
  let seconds = (point: option<Ink.point>) =>
    point->Option.flatMap(point => point.t)->Option.mapOr(Float.Constants.nan, t => t /. 1000.)
  // The lift gives the ink to its tiles: the strokes to lay, one for each part.
  let tiled = (pad: t, stroke: stroke) =>
    if hasItems() {
      let (parts, patch) =
        kept.ink->Surface.write(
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
          switch (parts->Array.get(index - 1)->Option.flatMap(((before, _)) => before.raw->Array.at(-1)), one.raw[0]) {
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
          rejoined(parts->Array.map(((_, after)) => after), ~id=pen, pad.settings)->Option.mapOr([], one => [
            (parts->Array.map(((before, _)) => before), one),
          ])
        | parts => parts->Array.map(((before, after)) => ([before], after))
        }
      )
    // They keep their own pauses, and the last one ends now.
    let times = made->Array.map(((before, _)) => {
      let holds = before->Array.filterMap(stroke => ink->Tiles.holdOf(stroke.id))
      holds[0]->Option.mapOr((Float.Constants.nan, Float.Constants.nan), hold => (hold.down, hold.up))
    })
    let now = kept.clock->Option.getOr(-1e9)
    let last = times->Array.reduce(Float.Constants.negativeInfinity, (last, (_, up)) =>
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
    if pad.links == Never || (pad.links == Selected && pad.selection == []) || pad.placed < 0 {
      freeze([])
    } else {
      let {ink} = owned(pad)
      let lines = ids => {
        let tiles = switch pad.links {
        | Always => ink->Tiles.madeTiles
        | _ =>
          Set.fromArray(ids->Array.filterMap(id => ink->Tiles.holdOf(id)->Option.map(hold => hold.tile)))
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
  let paging = (pad: t, page: Pages.t) => {
    pad.page = page
    onPage(page)
  }
  let setting = (pad: t, settings: Ink.settings) => {
    // The choice of the empty drop empties the brush at once.
    if settings.drop == "empty" && pad.settings.drop != "empty" {
      pad.brush = Some({color: None, load: 0.})
    }
    pad.settings = settings
    tells(pad)
  }
  let erases = (pad: t, a: Ink.point, b: Ink.point) => {
    let pieceId = () => fresh()
    let reach = pad.settings.eraser /. 2.
    let {pile, ink} = owned(pad)
    let split = []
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
      let cutting = (stroke, a, b) =>
        cuts(stroke, a, b, pad.settings.eraser, pad.settings, ~pieceId, ~zoom=pad.view.zoom)
      switch ink->Surface.shown(stroke.id) {
      | None => cutting(stroke, a, b)
      // Paint never stretches: the eraser comes to it.
      | Some(at) if isArea(stroke) =>
        let back = (point: Ink.point) => {...point, x: point.x -. at.x, y: point.y -. at.y}
        cutting(stroke, back(a), back(b))
      | Some(at) => {
          let now = movedTo(stroke, at)
          switch cutting(now, a, b) {
          | [one] if one === now => [stroke]
          | pieces => {
              split->Array.push((stroke.id, pieces->Array.map(piece => (piece.id, plain(piece.raw)))))
              pieces
            }
          }
        }
      }
    })
    if changes != [] {
      let tiles = split == [] ? None : Some(ink->Surface.split(split))
      changing(pad, changes)
      erased :=
        erased.contents->Option.map(((before, patch)) => (
          Pile.joined(before, changes),
          switch (patch, tiles) {
          | (Some(a), Some(b)) => Some(Surface.joined(a, b))
          | (None, patch) | (patch, None) => patch
          },
        ))
    }
    soaked.contents->Option.forEach(patch => {
      Wet.wipe(pad.paper, patch, spotOf(a), spotOf(b), ~width=pad.settings.eraser)
      wets(pad)
    })
  }
  let isWet = (pad: t) => pad.settings.paper == "wet"
  let brushes = (pad: t, (a: Ink.point, pa), (b: Ink.point, pb)) =>
    soaked.contents->Option.forEach(patch => {
      pad.brush = Some(
        Wet.stroke(
          pad.paper,
          patch,
          wetBrush(pad),
          spotOf(a),
          spotOf(b),
          ~radii=(wetRadius(pad.settings, pa), wetRadius(pad.settings, pb)),
          ~strength=Wet.lay *. pad.settings.opacity,
          ~dries=pad.settings.drop != "full",
        ),
      )
      wets(pad)
    })
  // Until the first pressure is settled the brush lays nothing. Then the
  // pressures that `Ink.felt` gives to the points already laid do not
  // change.
  let paints = (pad: t, raw: array<Ink.point>, laid: int) => {
    let felt = Ink.felt(raw)
    let at = index => (raw->Array.getUnsafe(index), felt->Array.getUnsafe(index))
    if laid == 0 && raw->Array.length > 0 {
      brushes(pad, at(0), at(0))
    }
    for index in Math.Int.max(laid, 1) to raw->Array.length - 1 {
      brushes(pad, at(index - 1), at(index))
    }
    raw->Array.length
  }
  let wetsWith = (pad: t, raw: array<Ink.point>, laid: int, ~lifted) =>
    wetting := Some((raw, lifted || Ink.settled(raw) ? paints(pad, raw, laid) : laid))
  // How the brush refills at the pen up: empty, never; half and full, with
  // the pen's color and a full load.
  let drops = (pad: t) =>
    if pad.settings.drop != "empty" {
      pad.brush = None
    }
  // The paint the gesture changed, if it changed any: the patch goes to the
  // history.
  let changedPaint = () => {
    let patch = soaked.contents->Option.flatMap(patch => Dict.keysToArray(patch)->Array.length == 0 ? None : Some(patch))
    soaked := None
    patch
  }
  let applies = (pad: t, action: Gesture.action) =>
    switch action {
    // With a selection, the touch of the pen clears it, and the pen draws
    // nothing until its next touch.
    | Starts(_) if selects(pad) => {
        pad.selection = []
        pad.outcome = "no ink: selection"
      }
    | Starts(point) if pad.settings.tool == "eraser" => {
        pad.erasing = Some(point)
        erased := Some(([], None))
        soaked := (isWet(pad) ? Some(Dict.make()) : None)
        erases(pad, point, point)
      }
    | Starts(point) if isWet(pad) && pad.settings.tool == "ink" => {
        soaked := Some(Dict.make())
        wetsWith(pad, [point], 0, ~lifted=false)
      }
    | Starts(point) => {
        freezer := Ink.freezer(~zoom=pad.view.zoom)
        pad.tail = 0
        pad.points = 1
        pad.live = Some(
          living({
            id: fresh(),
            order: nextOrder(),
            raw: [point],
            ink: inkNow(pad),
            brush: brushNow(pad),
            width: pad.settings.width,
            pressure: ?(pad.settings.pressure ? Some(true) : None),
            line: Bezier(freezer.contents.curves),
            area: ?(pad.settings.tool == "paint" ? Some([]) : None),
          }),
        )
      }
    | Extends(point) =>
      switch (pad.erasing, wetting.contents) {
      | (_, Some((raw, laid))) => wetsWith(pad, [...raw, point], laid, ~lifted=false)
      | (Some(last), _) => {
          erases(pad, last, point)
          pad.erasing = Some(point)
        }
      | (None, None) =>
        pad.live->Option.forEach(live =>
          switch live.raw->Array.at(-1) {
          | Some(last) if last.x == point.x && last.y == point.y => ()
          | _ => {
              live.raw->Array.push(point)
              pad.points = live.raw->Array.length
              if !isArea(live) {
                Brush.freezes(brushOf(live), freezer.contents, live.raw, pad.settings, ~lifted=false)
                pad.tail = freezer.contents.tail
              }
            }
          }
        )
      }
    | Ends if wetting.contents != None => {
        pad.outcome = "painted: wet paper"
        wetting.contents->Option.forEach(((raw, laid)) => wetsWith(pad, raw, laid, ~lifted=true))
        wetting := None
        drops(pad)
        changedPaint()->Option.forEach(paint => remembers(pad, ~paint, []))
      }
    | Ends if pad.erasing != None => {
        pad.outcome = "no ink: eraser"
        pad.erasing = None
        let paint = changedPaint()
        erased.contents->Option.forEach(((changes, tiles)) =>
          if changes != [] || paint->Option.isSome {
            remembers(pad, ~paint?, ~tiles?, changes)
          }
        )
        erased := None
      }
    | Ends =>
      pad.live->Option.forEach(live => {
        let raw = live.raw->Array.copy
        let line: Ink.line = switch (isArea(live), raw) {
        | (true, _) => Straight(raw)
        | (false, [one]) => Single(one)
        | _ => {
            Brush.freezes(brushOf(live), freezer.contents, raw, pad.settings, ~lifted=true)
            Bezier(freezer.contents.curves)
          }
        }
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
            spots->Array.filterMapWithIndex((spot, index) =>
              spot->Option.map(({x, y}) => {...raw->Array.getUnsafe(index), x, y})
            )
          )
        let written = switch onBody {
        | Some(raw) if raw != [] =>
          let line = isArea(live) ? Ink.Straight(raw) : lineOf({...live, raw, line: ?None}, pad.settings)
          {...live, raw, line}
        | _ => {...live, raw, line}
        }
        let (strokes, tiles) = tiled(pad, written)
        let changes = [Pile.onTop(pile, strokes)]
        changing(pad, changes)
        remembers(pad, ~tiles?, changes)
        if onBody->Option.mapOr(false, raw => raw != []) {
          kept.game->Option.forEach(game => game.sticks(strokes->Array.map(({id}) => id)))
        }
      })
    // The host may take a tap, at its point of the pad: the tray then stays
    // as it is. After a scroll, a move or a resize, a tap only clears the
    // selection: who moved the ink does not want a new color. Else a tap
    // shows a hidden tray and keeps the selection, after a loop too. With the
    // tray shown, a tap hides it and clears the selection, wherever it lands.
    // It selects nothing: a loop selects.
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
    | Drags(delta) if pad.hand == Scrolling => pad.view = {...pad.view, y: pad.view.y -. delta.y}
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
          pad.glide = Some(-.speed.y /. pad.view.zoom)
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
              area: ?(
                stroke.area->Option.map(area =>
                  area->Array.map(
                    (cut): Ink.cut => {
                      a: Ink.shifted(cut.a, shift),
                      b: Ink.shifted(cut.b, shift),
                      width: cut.width *. shift.k,
                    },
                  )
                )
              ),
            }
          })
          let pairs = before->Array.mapWithIndex((stroke, index) => (stroke, after->Array.getUnsafe(index)))
          let (becomes, tiles) = if hasItems() || before->Array.some(stroke => ink->Tiles.holdOf(stroke.id) != None) {
            let (becomes, patch) = retiled(pad, pairs)
            (becomes, Some(patch))
          } else {
            (Map.fromArray(pairs->Array.map(((before, after)) => (before, [after]))), None)
          }
          let changes = Pile.replacing(pile, before, stroke => becomes->Map.get(stroke)->Option.getOr([stroke]))
          changing(pad, changes)
          if tiles != None {
            pad.selection = before->Array.flatMap(stroke =>
              becomes->Map.get(stroke)->Option.getOr([])->Array.map(stroke => stroke.id)
            )
          }
          remembers(pad, ~tiles?, changes)
        }
      }
    | Views(view) => pad.view = view
    }
  let setsWell = (pad: t, index, well: option<Tray.well>) => {
    pad.wells->Array.setUnsafe(index, well)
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
  // The pen on wet paper with a drop, or on dry paper with none. Without the
  // host's wet paper, a drop changes nothing.
  let wetted = (pad: t, settings: Ink.settings, drop: option<string>): Ink.settings =>
    switch drop {
    | Some(drop) if pad.wet => {...settings, paper: "wet", drop}
    | Some(_) => settings
    | None => {...settings, paper: "strokes"}
    }
  // The pen takes what a well holds, and keeps the rest. A tap also gives
  // the pen the pressure and the drop of the well's line.
  let loads = (pad: t, well: Tray.well, ~tap=false) => {
    let settings = pad.settings
    let taken = {
      ...settings,
      color: well.color->Option.getOr(settings.color),
      tool: well.color != None && settings.tool == "eraser" ? "ink" : settings.tool,
      width: well.width->Option.getOr(settings.width),
      opacity: well.opacity->Option.getOr(settings.opacity),
    }
    let drop = settings.paper == "wet" ? Some(settings.drop) : None
    setting(
      pad,
      tap
        ? wetted(
            pad,
            {...taken, pressure: Tray.pressureAfter(well, ~pressure=settings.pressure)},
            Tray.dropAfter(well, ~drop),
          )
        : taken,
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
  let places = (pad: t, at: Ink.place) => {
    let inside = Tray.placed({x: at.x, y: at.y}, ~window=pad.window, ~panel=pad.panel, ~pane=pad.pageRow, ~board=boardOn(pad), ~insets=pad.insets)
    pad.trayAt = Some({x: inside.x, y: inside.y})
  }
  let paints = (pad: t) => pad.painted = pad.painted + 1
  let erasing = (pad: t) => pad.settings.tool == "eraser"
  let swatches = (pad: t, index, color: string) =>
    paging(pad, index == Tray.deskSwatch ? {...pad.page, desk: color} : {...pad.page, color})
  // The eyedropper gives its target a color, or the whole look of a line, as
  // a well with the three things gives it. A swatch takes only the color
  // as it shows. A well takes it, and the pen takes it too, as after its ring.
  // With a selection, the well keeps its own, and the selected lines take it:
  // the pen then takes only the color.
  let picks = (pad: t, target, look: Tray.well) =>
    if Tray.isSwatch(target) {
      look.color->Option.forEach(color => swatches(pad, target, `${Ink.opaque(shownColor(pad, color))}ff`))
    } else {
      if !selects(pad) && target != Tray.penWell {
        let held = wellOf(pad, target)->Option.getOr({})
        setsWell(
          pad,
          target,
          Some(
            look.width == None
              ? {...held, color: ?look.color}
              : {...held, color: ?look.color, width: ?look.width, opacity: ?look.opacity, pressure: ?look.pressure},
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
  let appliesTray = (pad: t, action: Tray.action) =>
    switch action {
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
      Board.at(pad.board, onBoard(pad, at))->Option.forEach(color => picks(pad, target, {color: Color.hex(color)}))
    // A swatch takes the pen's color at a tap, and the color of its ring at
    // the lift. The pen keeps its own.
    | Takes(index) if Tray.isSwatch(index) => swatches(pad, index, `${Ink.opaque(shownColor(pad, penColor(pad)))}ff`)
    | Colors(index, color) if Tray.isSwatch(index) => swatches(pad, index, Color.hex(color))
    | Takes(index) if fixed(pad, index) =>
      if index < 5 {
        takesWell(pad, {color: Tray.teacher(index)})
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
    | Erases(eraser) => setting(pad, {...pad.settings, eraser, tool: "eraser"})
    | Wets(index, drop) => {
        if index != Tray.penWell {
          changesWell(pad, index, well => drop == None ? {...well, drop: ?None} : {...lined(pad, well), ?drop})
        }
        setting(pad, wetted(pad, pad.settings, drop))
      }
    | Pressures(index, on) => {
        if index != Tray.penWell {
          changesWell(pad, index, well => on ? {...lined(pad, well), pressure: true} : {...well, pressure: ?None})
        }
        setting(pad, {...pad.settings, pressure: on})
      }
    | Acts(Undo) => undo(pad)
    | Acts(Redo) => redo(pad)
    | Acts(Eraser) => setting(pad, {...pad.settings, tool: pad.settings.tool == "eraser" ? "ink" : "eraser"})
    | Acts(Paint) => setting(pad, {...pad.settings, tool: pad.settings.tool == "paint" ? "ink" : "paint"})
    | Acts(Picker) => ()
    | Picks(picker) => setting(pad, {...pad.settings, picker})
    | Acts(Settings) => {
        pad.panel = !pad.panel
        pad.pageRow = false
        pad.trayAt->Option.forEach(at => places(pad, at))
      }
    | Flips(Page) => {
        pad.pageRow = !pad.pageRow
        pad.trayAt->Option.forEach(at => places(pad, at))
      }
    | Flips(Sheets) => paging(pad, {...pad.page, on: !pad.page.on})
    | Flips(Guides) => paging(pad, {...pad.page, guides: next(Pages.guideKinds, pad.page.guides)})
    | Flips(Spacing) => ()
    | Spaces(spacing) => paging(pad, {...pad.page, spacing})
    | Flips(Margin) => paging(pad, {...pad.page, margin: !pad.page.margin})
    | Flips(MarginWidth) => paging(pad, {...pad.page, marginWidth: next(Pages.marginWidths, pad.page.marginWidth)})
    | Flips(Hand) => setting(pad, {...pad.settings, hand: flipped(pad.settings.hand, "right", "left")})
    | Flips(Theme) => onTheme->Option.forEach(tell => tell(flipped(pad.theme, "light", "dark")))
    // A drag changes only the place. The host hears it at the lift.
    | Carries(dx, dy) => {
        let at = trayPlace(pad)
        places(pad, {x: at.x +. dx, y: at.y +. dy})
      }
    // A tap of the eraser rubs. A tap on paint takes its color. A tap of the
    // pen on an empty place lays one touch of its color. The host hears the
    // paint with the settings.
    | Dabs(at, kind) => {
        let p = onBoard(pad, at)
        switch (Board.at(pad.board, p), kind) {
        | (_, Pen) if erasing(pad) => {
            Board.rub(pad.board, p, p, pad.settings.eraser)
            paints(pad)
            tells(pad)
          }
        | (Some(color), _) => takesWell(pad, {color: Color.hex(color)})
        | (None, Pen) => {
            Board.dab(pad.board, penPaint(pad), p)->ignore
            paints(pad)
            tells(pad)
          }
        | (None, Touch) => ()
        }
      }
    // A stroke that starts on paint takes that paint, and one that starts
    // on an empty place takes the pen's color.
    | Begins(at) => {
        let p = onBoard(pad, at)
        brush := switch (erasing(pad), Board.at(pad.board, p)) {
          | (true, _) => None
          | (false, Some(under)) => Some(Board.dab(pad.board, under, p))
          | (false, None) => Some(Board.dab(pad.board, penPaint(pad), p))
          }
        paints(pad)
      }
    | Smears(a, b) => {
        let (a, b) = (onBoard(pad, a), onBoard(pad, b))
        switch brush.contents {
        | Some(color) => brush := Some(Board.smear(pad.board, color, a, b))
        | None => Board.rub(pad.board, a, b, pad.settings.eraser)
        }
        paints(pad)
      }
    // The lift takes the paint under the pen, or off the board the paint of
    // the brush.
    | Lifts(at) => {
        switch brush.contents {
        | Some(color) =>
          takesWell(pad, {color: Color.hex(Board.at(pad.board, onBoard(pad, at))->Option.getOr(color))})
        | None => tells(pad)
        }
        brush := None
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
    switch event {
    | Tray.Down({kind: Pen}, _) => watches(pad, Freeze.start)
    | _ => ()
    }
    let carried = switch pad.tray {
    | Carrying(_) => true
    | _ => false
    }
    let disc = Tray.discOf(pad.tray)
    let (next, actions) = Tray.step(pad.tray, event, trayContext(pad))
    pad.tray = next
    actions->Array.forEach(action => appliesTray(pad, action))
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
    | (Dropping(_) | Sampling(_) | Dipping(_), Down({kind: Pen}) | Move({kind: Pen}) | Up({kind: Pen}) | Cancel({kind: Pen})) =>
      true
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
                let {view} = pad
                game.pins({x: view.x +. pointer.x /. view.zoom, y: view.y +. pointer.y /. view.zoom})
              }
              touching->Map.values->Array.fromIterator->Array.forEach(finger => game.touch(Cancel(finger)))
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
  let plays = (pad: t, game: Game.game<stroke>) => {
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
      sees: view => pad.view = (view :> Gesture.view),
      pane: () => (pad.pane :> Game.size),
      inkIn: ({x, y, width, height}) =>
        strokesIn(pad, {left: x, top: y, right: x +. width, bottom: y +. height})->Array.map(({id}) => id),
      traces,
    }
    let starts = async () =>
      try {
        let world = await Game.loads()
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
    view: origin,
    wells,
    trayAt,
    home: {x: 16., y: 16.},
    trayHidden: readHidden(settings),
    board: freeze(board),
    painted: 0,
    paper: freeze(paper),
    wetted: 0,
    brush: None,
    tray: Idle,
    panel: false,
    window: {width: 1024., height: 768.},
    insets: Tray.noInsets,
    wet,
    settings: settings->Option.mapOr(Ink.defaults, saved => driedUnlessDrop(read(saved), wells)),
    theme: "light",
    effect: [],
    host: (0., 0., 0., 0.),
    backdrop: None,
    page: page->Option.getOr({...Pages.defaults, on: pages}),
    pages: derived(pagesOf),
    pageRow: false,
    glaze: false,
    tokens: Ink.noTokens,
    undoable: false,
    redoable: false,
    erasing: None,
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
    takes: derived(pad =>
      event =>
        batch(() => {
          switch event {
          | Gesture.Down(_) if !pad.playing => {
              pad.glide = None
              // A touch on the page closes the hexagons of the palettes.
              switch pad.tray {
              | Picking({id: None}) => pad.tray = Idle
              | _ => ()
              }
            }
          | _ => ()
          }
          switch event {
          | Down({t}) | Move({t}) | Up({t}) | Cancel({t}) => kept.clock = Some(t /. 1000.)
          | _ => ()
          }
          watches(pad, Freeze.hears(watch.contents, event))
          if pad.playing && !penWrites(pad, event) {
            ()
          } else if dropperHears(pad, event) {
            drops(pad, event)
          } else {
            let (next, actions) = Gesture.step(pad.gesture, event, pad.view)
            pad.gesture = next
            actions->Array.forEach(action => applies(pad, action))
            if penAt.contents == None {
              kept.game->Option.forEach(game => game.unpins())
            }
          }
        })
    ),
    trays: derived(pad => event => batch(() => tray(pad, event))),
    fits: derived(pad =>
      window =>
        batch(() => {
          pad.window = window
          pad.trayAt->Option.forEach(at => places(pad, at))
        })
    ),
    glides: derived(pad =>
      ms =>
        batch(
          () =>
            pad.glide->Option.forEach(
              speed => {
                let view = {...pad.view, y: pad.view.y +. speed *. ms}
                let slower = speed *. Math.exp(-.ms /. friction)
                pad.glide = Math.abs(slower *. view.zoom) < slowest ? None : Some(slower)
                pad.view = view
              },
            ),
        )
    ),
    deletes: derived(pad =>
      () =>
        batch(() => {
          let {pile, ink} = owned(pad)
          let gone = selected(pad)
          let held = gone->Array.filter(stroke => ink->Tiles.holdOf(stroke.id) != None)
          let tiles = held == [] ? None : Some(ink->Surface.remove(held->Array.map(stroke => stroke.id)))
          let changes = Pile.replacing(pile, gone, _ => [])
          changing(pad, changes)
          pad.selection = []
          remembers(pad, ~tiles?, changes)
        })
    ),
    sets: derived(pad =>
      settings => {
        pad.settings = settings
        tells(pad)
      }
    ),
    loads: derived(pad =>
      strokes =>
        batch(() => {
          restarts(pad)
          orders :=
            strokes->Array.reduce(0, (most, stroke) => Math.Int.max(most, stroke.order->Option.getOr(0)))
          pad.selection = []
          pad.live = None
          pad.points = 0
          kept.ink->Surface.clears
          stores(pad, strokes)
        })
    ),
    // A frozen backdrop keeps its images as they are, with no proxy: the GPU
    // reads no proxy.
    lays: derived(pad =>
      backdrop =>
        batch(() => {
          pad.backdrop = backdrop->Option.map(freeze)
          switch backdrop {
          | Some({items}) if kept.items !== Some(items) => {
              kept.items = Some(items)
              let ids = Set.fromArray(items->Array.map(item => item.id))
              let removed = kept.ink.items->Map.keys->Array.fromIterator->Array.filter(id => !(ids->Set.has(id)))
              ignore(kept.ink->Surface.lay({set: items, removed}))
              pad.placed = pad.placed + 1
            }
          | _ => ()
          }
        })
    ),
    changes: derived(pad =>
      change =>
        batch(() => {
          ignore(kept.ink->Surface.lay(change))
          pad.placed = pad.placed + 1
        })
    ),
    playing: false,
    writing: false,
    plays: derived(pad => game => plays(pad, game)),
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
    soaks: derived(pad =>
      text =>
        batch(() => {
          let given = Wet.decode(text)
          Wet.clears(pad.paper)
          given.tiles->Dict.forEachWithKey((tile, key) => pad.paper.tiles->Dict.set(key, tile))
          restarts(pad)
          wets(pad)
        })
    ),
    clears: derived(pad =>
      () =>
        batch(() => {
          kept.ink->Surface.clears
          stores(pad, [])
          Wet.clears(pad.paper)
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
        })
    ),
  })
}
