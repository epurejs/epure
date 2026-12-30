// The ink as the GPU draws it. The finished lines lie in one table of
// curves, each stroke in a range of curves; the vertex shader cuts each curve
// into pieces. The paint areas lie in a mesh of triangles, drawn before the
// lines. A change of the strokes writes only the strokes that came: a stroke
// that went leaves a hole in the table, and the next curves that fit take it.
// A frame draws the ink in the order of the strokes, not of the table. The
// pad's index finds the strokes that meet the view or a point. The live
// stroke has a table of its own: its frozen curves are written once each,
// and its tail is written again at each pen move.

module Tiles = EpureSurface.Tiles
module Log = EpureSurface.Log

/** A stroke in the tables: its row, its range of curves and the widest half
 * width in it. A paint area has no curves. */
type entry = {
  stroke: Pad.stroke,
  mutable rank: float,
  row: int,
  first: int,
  count: int,
  widest: float,
  area: option<Area.t>,
  /** Its stage, when a line mixes: see `stages`. */
  mutable stage: int,
}

/** The stages of the lines so far: for each cell of a grid, the first stage of the next
 * line there. `least` and `most` are the first stage of the next line anywhere, and the
 * one after all the lines. */
type staging = {
  next: Map.t<float, int>,
  mutable least: int,
  mutable most: int,
  /** The lines that came on top since, with no stage yet. */
  mutable waits: array<entry>,
  mutable top: float,
  /** A line left, or came under another: the stages start again. */
  mutable again: bool,
}

type t = {
  lines: Lines.t,
  mutable areas: Ribbon.mesh,
  entries: Map.t<Pad.stroke, entry>,
  /** The entry of each row of the stroke table, and the rows that are free. */
  rows: array<option<entry>>,
  freeRows: array<int>,
  /** The ranges of curves that are free. */
  mutable holes: array<(int, int)>,
  /** The row of each tile that holds a stroke, and the rows that are free. */
  tileRows: Map.t<string, int>,
  freeTiles: array<int>,
  mutable tileCount: int,
  /** The paint areas, and those that went: their triangles stay in the mesh
   * until they are more than the others. */
  paint: Set.t<entry>,
  mutable wasted: int,
  /** The lines whose curves a new setting changes: those drawn with the
   * pressure, and those with no width or no fitted line of their own. */
  pressed: Set.t<entry>,
  loose: Set.t<entry>,
  mutable settings: option<Ink.settings>,
  /** How many times the tables changed. */
  mutable changes: int,
  /** The strokes the pen wrote while the tables lived: only their points
   * keep the time they were written, on the clock of this page. */
  fresh: Set.t<string>,
  /** How many times all the strokes were read: the host gave a new list. */
  mutable builds: int,
  /** The changes of the strokes and of the tiles that were read. */
  mutable read: int,
  mutable readTiles: int,
  staging: staging,
}

let make = () => {
  lines: Lines.make(),
  areas: Ribbon.make(~vertices=1024, ~indices=3072),
  entries: Map.make(),
  rows: [],
  freeRows: [],
  holes: [],
  tileRows: Map.make(),
  freeTiles: [],
  tileCount: 1,
  paint: Set.make(),
  wasted: 0,
  pressed: Set.make(),
  loose: Set.make(),
  settings: None,
  changes: 0,
  fresh: Set.make(),
  builds: 0,
  read: 0,
  readTiles: 0,
  staging: {next: Map.make(), least: 0, most: 0, waits: [], top: -1., again: true},
}

/** A time long before any stroke of this page. */
let never = -1e6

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

/** The time the pen wrote the point at a distance along the raw points, in
 * seconds, from the pointer's time stamps. */
let bornOf = (raw: array<Ink.point>) =>
  alongOf(raw, raw->Array.map(point => point.t->Option.mapOr(never, t => t /. 1000.)), ~none=never)

/** The half width at a distance along the stroke, when the pen drew it with
 * the pressure, or a finger with the gravity: each point keeps its factor. */
let pressedOf = (stroke: Pad.stroke, ~half, ~normal) =>
  if stroke.gravity == Some(true) {
    let factor = alongOf(stroke.raw, stroke.raw->Array.map(point => point.p), ~none=1.)
    Some(along => half *. Ink.clamp(factor(along), Ink.downhill, Ink.uphill))
  } else if stroke.pressure == Some(true) {
    let pressure = alongOf(stroke.raw, Ink.felt(stroke.raw), ~none=normal)
    Some(along => Ink.pressed(half, pressure(along), ~normal))
  } else {
    None
  }

let halfOf = (stroke: Pad.stroke, look: Ribbon.look, ~normal) => pressedOf(stroke, ~half=look.half, ~normal)

let drewWithPressure = (stroke: Pad.stroke) => stroke.pressure == Some(true) && stroke.area == None

/** The newest stroke is nearest: depths fall from 1 by a millionth. */
let depthOf = rank => 1. -. (rank +. 1.) *. 1e-6

/** A stroke's look, at its depth. */
type looks = (Pad.stroke, ~depth: float) => Ribbon.look

let spots = (points: array<Ink.point>) => points->Array.map((p): Gesture.spot => {x: p.x, y: p.y})

let grown = (box: Ink.bounds, by): Ink.bounds => {
  left: box.left -. by,
  top: box.top -. by,
  right: box.right +. by,
  bottom: box.bottom +. by,
}

/** The widest half width of curves: a half width goes straight from one end
 * of a curve to the other, so the widest lies at an end. */
let widestOf = (curves: array<Ink.cubic>, ~halfAt: float => float) => {
  let (widest, _) = curves->Array.reduce((0., 0.), ((widest, along), c) => {
    let next = along +. Curve.length(c)
    (Math.max(widest, Math.max(halfAt(along), halfAt(next))), next)
  })
  widest
}

/** A stroke of lines as the GPU draws it: its curves, and the box of its ink
 * with its widest half width. */
let inkBoxOf = (stroke: Pad.stroke, line: Ink.line, ~settings: Ink.settings) => {
  let half = Pad.widthOf(stroke, settings) /. 2.
  let curves = Curve.ofLine(line)
  let halfAt = pressedOf(stroke, ~half, ~normal=settings.normal)->Option.getOr(_ => half)
  (curves, grown(Ink.lineBox(Bezier(curves)), widestOf(curves, ~halfAt)))
}

/** The widest half width of a range of curves: a half width goes straight
 * from one end of a curve to the other. */
let widestIn = (lines: Lines.t, (first, count)) => {
  let most = ref(0.)
  for curve in first to first + count - 1 {
    most := Math.max(most.contents, Math.max(Lines.valueOf(lines, curve, 8), Lines.valueOf(lines, curve, 9)))
  }
  most.contents
}

// The room in the tables.

/** Only the last holes are tried: a change never reads them all. */
let tried = 64

let lastHoles = (ribbons: t) => Math.Int.max(0, ribbons.holes->Array.length - tried)

/** Where `count` curves go: a hole that holds them, or the end. */
let roomFor = (ribbons: t, count) => {
  let from = lastHoles(ribbons)
  switch ribbons.holes->Array.slice(~start=from)->Array.findIndex(((_, room)) => room >= count) {
  | -1 => ribbons.lines.curves.count
  | found => {
      let (first, room) = ribbons.holes->Array.getUnsafe(from + found)
      ribbons.holes->Array.splice(
        ~start=from + found,
        ~remove=1,
        ~insert=room > count ? [(first + count, room - count)] : [],
      )
      first
    }
  }
}

/** A range is free: it joins the holes beside it. */
let frees = (ribbons: t, (first, count)) =>
  if count > 0 {
    Lines.frees(ribbons.lines, (first, count))
    let from = lastHoles(ribbons)
    let (start, end) = (ref(first), ref(first + count))
    let kept =
      ribbons.holes
      ->Array.slice(~start=from)
      ->Array.filter(((hole, room)) =>
        if hole + room == start.contents {
          start := hole
          false
        } else if hole == end.contents {
          end := hole + room
          false
        } else {
          true
        }
      )
    ribbons.holes->Array.splice(~start=from, ~remove=tried, ~insert=kept)
    if end.contents == ribbons.lines.curves.count {
      Lines.truncates(ribbons.lines, start.contents)
    } else {
      ribbons.holes->Array.push((start.contents, end.contents - start.contents))
    }
  }

/** The row of a tile on the GPU, written when a stroke first needs it. */
let tileRow = (ribbons: t, ink: Tiles.t, id) =>
  switch (ribbons.tileRows->Map.get(id), ink.tiles->Map.get(id)) {
  | (Some(row), _) => row
  | (None, None) => 0
  | (None, Some(tile)) => {
      let row = switch ribbons.freeTiles->Array.pop {
      | Some(row) => row
      | None => {
          ribbons.tileCount = ribbons.tileCount + 1
          ribbons.tileCount - 1
        }
      }
      ribbons.tileRows->Map.set(id, row)
      Lines.setsTile(ribbons.lines, row, ~x=tile.x, ~y=tile.y, ~shows=tile.orphan ? Pad.faded : 1.)
      row
    }
  }

let holds = (ribbons: t, ink: Tiles.t, entry: entry) =>
  switch ink->Tiles.holdOf(entry.stroke.id) {
  | Some({tile, dx, dy, stretch}) =>
    Lines.holds(ribbons.lines, entry.row, ~tile=tileRow(ribbons, ink, tile), ~dx, ~dy, ~stretch)
  | None => Lines.holds(ribbons.lines, entry.row, ~tile=0, ~dx=0., ~dy=0., ~stretch=1.)
  }

/** The row that the next stroke takes: the live stroke has its number. */
let nextRow = (ribbons: t) => ribbons.freeRows->Array.at(-1)->Option.getOr(ribbons.rows->Array.length)

let drops = (ribbons: t, stroke: Pad.stroke) =>
  ribbons.entries
  ->Map.get(stroke)
  ->Option.forEach(entry => {
    ignore(ribbons.entries->Map.delete(stroke))
    ribbons.rows->Array.setUnsafe(entry.row, None)
    ribbons.freeRows->Array.push(entry.row)
    frees(ribbons, (entry.first, entry.count))
    if ribbons.paint->Set.delete(entry) {
      ribbons.wasted = ribbons.wasted + 1
    }
    ignore(ribbons.pressed->Set.delete(entry))
    ignore(ribbons.loose->Set.delete(entry))
    ribbons.staging.again = true
    ribbons.changes = ribbons.changes + 1
  })

let adds = (ribbons: t, ink: Tiles.t, stroke: Pad.stroke, ~rank, ~settings: Ink.settings, ~looks: looks) => {
  let look = looks(stroke, ~depth=depthOf(rank))
  let lines = ribbons.lines
  let row = switch ribbons.freeRows->Array.pop {
  | Some(row) => row
  | None => {
      ribbons.rows->Array.push(None)
      ribbons.rows->Array.length - 1
    }
  }
  let (entry, total) = switch stroke.area {
  | Some(cuts) => (
      {
        stroke,
        rank,
        row,
        first: 0,
        count: 0,
        widest: 0.,
        area: Some(Area.adds(ribbons.areas, spots(stroke.raw), cuts, look)),
        stage: 0,
      },
      0.,
    )
  | None => {
      let curves = Curve.ofLine(Pad.lineOf(stroke, settings))
      let count = curves->Array.length
      let first = roomFor(ribbons, count)
      let total = Lines.adds(
        lines,
        curves,
        ~stroke=row,
        ~at=first,
        ~halfAt=halfOf(stroke, look, ~normal=settings.normal)->Option.getOr(_ => look.half),
        ~bornAt=ribbons.fresh->Set.has(stroke.id) ? bornOf(stroke.raw) : _ => never,
      )
      ({stroke, rank, row, first, count, widest: widestIn(lines, (first, count)), area: None, stage: 0}, total)
    }
  }
  Lines.sets(lines, row, ~color=look.color, ~depth=look.depth, ~seed=Int.toFloat(row), ~total)
  ribbons.rows->Array.setUnsafe(row, Some(entry))
  ribbons.entries->Map.set(stroke, entry)
  if entry.area != None {
    ribbons.paint->Set.add(entry)
  } else {
    if drewWithPressure(stroke) {
      ribbons.pressed->Set.add(entry)
    }
    if stroke.width == None || stroke.line == None {
      ribbons.loose->Set.add(entry)
    }
  }
  if ink->Tiles.holdOf(stroke.id) != None {
    holds(ribbons, ink, entry)
  }
  let staging = ribbons.staging
  if rank < staging.top {
    staging.again = true
  } else if !staging.again {
    staging.waits->Array.push(entry)
  }
  staging.top = Math.max(staging.top, rank)
  ribbons.changes = ribbons.changes + 1
}

/** The mesh holds only the paint areas that are there. */
let packs = (ribbons: t, ~looks: looks) => {
  ribbons.areas = Ribbon.make(~vertices=1024, ~indices=3072)
  ribbons.wasted = 0
  let paint = Set.values(ribbons.paint)->Array.fromIterator
  ribbons.paint->Set.clear
  paint->Array.forEach(old => {
    let {stroke, rank, row} = old
    let look = looks(stroke, ~depth=depthOf(rank))
    let entry = {
      ...old,
      area: stroke.area->Option.map(cuts => Area.adds(ribbons.areas, spots(stroke.raw), cuts, look)),
    }
    Lines.setsColor(ribbons.lines, row, look.color)
    ribbons.rows->Array.setUnsafe(row, Some(entry))
    ribbons.entries->Map.set(stroke, entry)
    ribbons.paint->Set.add(entry)
  })
  ribbons.changes = ribbons.changes + 1
}

/** Follows the strokes and the tiles of the pad. It reads only what changed:
 * all the strokes only after the host gave a new list. A new setting writes
 * again only the lines that depend on it. */
let syncs = (ribbons: t, pad: Pad.t, ~looks: looks) => {
  let {pile, ink} = Pad.owned(pad)
  let settings = pad.settings
  let visits = stroke =>
    switch (Pile.rankOf(pile, stroke), ribbons.entries->Map.get(stroke)) {
    | (None, _) => drops(ribbons, stroke)
    | (Some(rank), None) => adds(ribbons, ink, stroke, ~rank, ~settings, ~looks)
    | (Some(rank), Some(entry)) =>
      if entry.rank != rank {
        entry.rank = rank
        ribbons.staging.again = true
        Lines.setsDepth(ribbons.lines, entry.row, depthOf(rank))
        ribbons.changes = ribbons.changes + 1
      }
    }
  switch Pile.touched(pile, ~since=ribbons.read) {
  | Some(strokes) => strokes->Set.forEach(visits)
  | None => {
      ribbons.entries->Map.keys->Array.fromIterator->Array.forEach(visits)
      pile.list->Array.forEach(visits)
      ribbons.builds = ribbons.builds + 1
    }
  }
  ribbons.read = Pile.count(pile)
  let placed = entry => {
    ribbons.staging.again = true
    holds(ribbons, ink, entry)
  }
  let places = id =>
    ribbons.tileRows
    ->Map.get(id)
    ->Option.forEach(row =>
      switch ink.tiles->Map.get(id) {
      | Some(tile) =>
        Lines.setsTile(ribbons.lines, row, ~x=tile.x, ~y=tile.y, ~shows=tile.orphan ? Pad.faded : 1.)
      | None => {
          ignore(ribbons.tileRows->Map.delete(id))
          ribbons.freeTiles->Array.push(row)
        }
      }
    )
  switch ink.log->Log.news(~since=ribbons.readTiles) {
  | Some([]) => ()
  | Some(news) => {
      let strokes = Set.fromArray(news->Array.flatMap(one => one.strokes))
      let tiles = Set.fromArray(news->Array.flatMap(one => one.tiles))
      strokes->Set.forEach(id =>
        Pile.find(pile, id)->Option.flatMap(stroke => ribbons.entries->Map.get(stroke))->Option.forEach(placed)
      )
      tiles->Set.forEach(places)
      ribbons.changes = ribbons.changes + 1
    }
  | None => {
      ribbons.tileRows->Map.keys->Array.fromIterator->Array.forEach(places)
      ribbons.entries->Map.values->Array.fromIterator->Array.forEach(placed)
      ribbons.changes = ribbons.changes + 1
    }
  }
  ribbons.readTiles = Log.count(ink.log)
  let rewrites = (entries: Set.t<entry>) =>
    Set.values(entries)
    ->Array.fromIterator
    ->Array.forEach(entry => {
      drops(ribbons, entry.stroke)
      adds(ribbons, ink, entry.stroke, ~rank=entry.rank, ~settings, ~looks)
    })
  switch ribbons.settings {
  | Some(before) if before !== settings => {
      if before.normal != settings.normal {
        rewrites(ribbons.pressed)
      }
      rewrites(ribbons.loose)
    }
  | _ => ()
  }
  ribbons.settings = Some(settings)
  if ribbons.wasted > 32 && ribbons.wasted > ribbons.paint->Set.size {
    packs(ribbons, ~looks)
  }
}

/** The theme changed: each stroke with another color gets it. The curves
 * stay. */
let recolors = (ribbons: t, ~looks: looks) => {
  let repaints = ref(false)
  ribbons.entries->Map.forEach(entry => {
    let {color} = looks(entry.stroke, ~depth=depthOf(entry.rank))
    if color != Lines.colorOf(ribbons.lines, entry.row) {
      Lines.setsColor(ribbons.lines, entry.row, color)
      if entry.area != None {
        repaints := true
      }
    }
  })
  if repaints.contents {
    packs(ribbons, ~looks)
  }
}

/** Two ranges that stay are drawn as one when fewer curves than this lie
 * between them: the GPU clips a few curves out of view faster than it takes
 * one more call. */
let gap = 64

/** A range of curves to draw, and the widest half width in it. */
type drawn = {first: int, count: int, widest: float}

/** The widest half width between two ranges, when all that lies there can be
 * drawn with them: strokes of the ranks between, that `fits` takes. A hole, or
 * a stroke of another rank, cannot. */
let bridge = (ribbons: t, ~from, ~to, ~low, ~high, ~fits: entry => bool) => {
  let widest = ref(Some(0.))
  let at = ref(from)
  while at.contents < to && widest.contents != None {
    let entry = ribbons.rows->Array.get(Lines.strokeOf(ribbons.lines, at.contents))->Option.flatMap(one => one)
    switch entry {
    | Some(entry) if entry.rank >= low && entry.rank <= high && fits(entry) => {
        widest := widest.contents->Option.map(most => Math.max(most, entry.widest))
        at := entry.first + entry.count
      }
    | _ => widest := None
    }
  }
  at.contents == to ? widest.contents : None
}

/** The entries of these strokes, in order. The pieces of one stroke have one
 * depth, so the order of their ids keeps the same piece on top. */
let entriesOf = (ribbons: t, strokes: array<Pad.stroke>) =>
  strokes
  ->Array.filterMap(stroke => ribbons.entries->Map.get(stroke))
  ->Array.toSorted((a, b) => a.rank == b.rank ? String.compare(a.stroke.id, b.stroke.id) : a.rank -. b.rank)

let whole = ({first, count, widest}: entry): drawn => {first, count, widest}

/** The ranges of curves of these entries, which are in order. They join when they touch, or
 * when only strokes that `fits` takes lie in a short gap between them. */
let ranges = (ribbons: t, entries: array<entry>, ~fits) => {
  let made = []
  let last = ref(0.)
  entries->Array.forEach(entry => {
    let joined = switch made->Array.at(-1) {
    | Some({first, count, widest}) if entry.first >= first + count && entry.first - first - count < gap =>
      bridge(ribbons, ~from=first + count, ~to=entry.first, ~low=last.contents, ~high=entry.rank, ~fits)->Option.map(
        between => {
          first,
          count: entry.first + entry.count - first,
          widest: Math.max(widest, Math.max(between, entry.widest)),
        },
      )
    | _ => None
    }
    switch joined {
    | Some(range) => made->Array.setUnsafe(made->Array.length - 1, range)
    | None => made->Array.push(whole(entry))
    }
    last := entry.rank
  })
  made
}

/** The ranges of curves a frame draws: those of `seen` that stay, then those
 * that move, whole. Both are in the order of the strokes. Ranges that stay
 * join when they touch or when a short gap lies between them. */
let parts = (ribbons: t, ~seen: array<Pad.stroke>, ~moving: array<Pad.stroke>) => {
  let moves = entriesOf(ribbons, moving)
  let away = Set.fromArray(moves)
  let stays = entry => !(away->Set.has(entry))
  let still = entriesOf(ribbons, seen)->Array.filter(entry => entry.count > 0 && stays(entry))
  (ranges(ribbons, still, ~fits=stays), moves->Array.filter(entry => entry.count > 0)->Array.map(whole))
}

// The stages. A line that mixes reads a copy of what is drawn before it, and a copy costs
// much more than a line. Only lines that overlap need their order, so the lines go in
// stages: in a stage, the lines that cover come first, then one copy, then the lines that
// mix. A line goes in the first stage that follows all the earlier lines it meets. A grid
// tells which lines meet, so the work follows the length of the lines.

/** The side of a cell of the grid, in pad units. */
let stageCell = 32.

/** The lines from the first one that waits go on from the last stages. A line that left
 * or moved in the order starts them again. */
let stages = (ribbons: t, ~isHeld: Pad.stroke => bool) => {
  let staging = ribbons.staging
  if staging.again {
    staging.next->Map.clear
    staging.least = 0
    staging.most = 0
    staging.again = false
    staging.waits = ribbons.entries->Map.values->Array.fromIterator
  }
  let {next} = staging
  let waits = staging.waits->Array.toSorted((a, b) => a.rank -. b.rank)
  staging.waits = []
  waits->Array.forEach(entry =>
    if entry.count > 0 {
      let mixes = Pad.modeOf(entry.stroke) != 0
      let rises = stage => mixes ? stage + 1 : stage
      if isHeld(entry.stroke) {
        // An item can move this line anywhere: it follows all the lines before it, and all
        // the lines after it follow it.
        entry.stage = staging.most
        staging.most = rises(entry.stage)
        staging.least = staging.most
      } else {
        let cells = Set.make()
        let reach = entry.widest +. stageCell /. 2.
        let marks = ({x, y}: Ink.point) => {
          let cell = value => Math.floor(value /. stageCell)
          let (x0, x1) = (cell(x -. reach), cell(x +. reach))
          let row = ref(cell(y -. reach))
          while row.contents <= cell(y +. reach) {
            let column = ref(x0)
            while column.contents <= x1 {
              cells->Set.add(row.contents *. 1048576. +. column.contents)
              column := column.contents +. 1.
            }
            row := row.contents +. 1.
          }
        }
        // No point of the line is farther than half a cell from a mark.
        Lines.cubicsIn(ribbons.lines, (entry.first, entry.count))->Array.forEach(c => {
          let far = (a: Ink.point, b: Ink.point) => Math.hypot(a.x -. b.x, a.y -. b.y)
          // A cubic goes at most 3 times its longest side for one unit of t.
          let speed = 3. *. Math.max(far(c.p0, c.c1), Math.max(far(c.c1, c.c2), far(c.c2, c.p3)))
          let steps = Math.Int.max(1, Math.ceil(speed /. stageCell)->Float.toInt)
          for k in 0 to steps {
            marks(Curve.at(c, Int.toFloat(k) /. Int.toFloat(steps)))
          }
        })
        let stage = ref(staging.least)
        cells->Set.forEach(cell => stage := Math.Int.max(stage.contents, next->Map.get(cell)->Option.getOr(0)))
        entry.stage = stage.contents
        let after = rises(stage.contents)
        cells->Set.forEach(cell => next->Map.set(cell, after))
        staging.most = Math.Int.max(staging.most, after)
      }
    }
  )
}

/** What a frame draws one after the other: lines that cover, in ranges as `parts` gives
 * them, or lines that mix with what is drawn before them. The lines of a `Mixed` run do
 * not overlap, so they read one copy of the picture, in their `boxes`. */
type run =
  | Plain(array<drawn>)
  | Mixed({boxes: array<Ink.bounds>, lines: array<(int, drawn)>})

/** The runs of these strokes, two at most for each stage. `boxOf` gives the box of a
 * stroke's ink on the pad. The ranges of lines that cover join as in `parts`, unless
 * `joins` is false: a range then holds no other stroke. */
let runs = (
  ribbons: t,
  strokes: array<Pad.stroke>,
  ~joins=true,
  ~isHeld=_ => false,
  ~boxOf: Pad.stroke => Ink.bounds,
) => {
  stages(ribbons, ~isHeld)
  let staged = Map.make()
  entriesOf(ribbons, strokes)->Array.forEach(entry =>
    if entry.count > 0 {
      switch staged->Map.get(entry.stage) {
      | Some(list) => list->Array.push(entry)
      | None => staged->Map.set(entry.stage, [entry])
      }
    }
  )
  staged
  ->Map.entries
  ->Array.fromIterator
  ->Array.toSorted(((a, _), (b, _)) => Int.toFloat(a - b))
  ->Array.flatMap(((stage, entries)) => {
    let (plain, mixed) = (
      entries->Array.filter(({stroke}) => Pad.modeOf(stroke) == 0),
      entries->Array.filter(({stroke}) => Pad.modeOf(stroke) != 0),
    )
    [
      ...plain == [] ? [] : [Plain(joins ? ranges(ribbons, plain, ~fits=entry =>
              entry.stage == stage && Pad.modeOf(entry.stroke) == 0
            ) : plain->Array.map(whole))],
      ...mixed == []
        ? []
        : [
            Mixed({
              boxes: mixed->Array.map(({stroke}) => boxOf(stroke)),
              lines: mixed->Array.map(entry => (Pad.modeOf(entry.stroke), whole(entry))),
            }),
          ],
    ]
  })
}

/** The paint areas of these strokes, in order. */
let areasIn = (ribbons: t, strokes: array<Pad.stroke>) =>
  entriesOf(ribbons, strokes)->Array.filterMap(({stroke, area}) => area->Option.map(area => (stroke, area)))

/** A stroke's color. */
let colorOf = (ribbons: t, index) => Lines.colorOf(ribbons.lines, index)

let entryOf = (ribbons: t, pad: Pad.t, id) =>
  Pile.find(Pad.owned(pad).pile, id)->Option.flatMap(stroke => ribbons.entries->Map.get(stroke))

/** A stroke's curves, as the GPU draws them. */
let curvesOf = (ribbons: t, pad: Pad.t, id) =>
  entryOf(ribbons, pad, id)->Option.mapOr([], ({first, count}) => Lines.cubicsIn(ribbons.lines, (first, count)))

/** Where the ink at a place lies on its stroke. */
type ink = {along: float, born: float, number: float}

let inkOf = (lines: Lines.t, (curve, t)): ink => {
  along: Lines.alongAt(lines, curve, t),
  born: Lines.bornAt(lines, curve, t),
  number: Lines.seedOf(lines, Lines.strokeOf(lines, curve)),
}

/** The strokes whose boxes hold the point, the newest first. */
let entriesAt = (ribbons: t, pad: Pad.t, {x, y}: Gesture.spot) =>
  entriesOf(ribbons, Pad.strokesIn(pad, {left: x, top: y, right: x, bottom: y}))->Array.toReversed

/** The ink of the newest stroke of lines that covers the point, where its
 * center line passes nearest. */
let inkAt = (ribbons: t, pad: Pad.t, point: Gesture.spot) =>
  entriesAt(ribbons, pad, point)->Array.reduce(None, (found, {first, count}) =>
    switch found {
    | Some(_) => found
    | None => Lines.covering(ribbons.lines, (first, count), point)->Option.map(place => inkOf(ribbons.lines, place))
    }
  )

/** The lines or the paint areas hold the point. */
let covers = (ribbons: t, pad: Pad.t, point: Gesture.spot) =>
  entriesAt(ribbons, pad, point)->Array.some(({stroke, first, count, area}) =>
    switch area {
    | Some(area) => {
        let at = Pad.placeOf(pad, stroke)
        Area.covers(ribbons.areas, area, {x: point.x -. at.x, y: point.y -. at.y})
      }
    | None => Lines.covering(ribbons.lines, (first, count), point) != None
    }
  )

/** The strokes whose lines lie in a range of curves. */
let idsIn = (ribbons: t, {first, count}: drawn) =>
  ribbons.entries
  ->Map.values
  ->Array.fromIterator
  ->Array.filter(entry => entry.count > 0 && entry.first >= first && entry.first + entry.count <= first + count)
  ->Array.toSorted((a, b) => a.rank -. b.rank)
  ->Array.map(entry => entry.stroke.id)

/** The stroke under the pen. Its lines have a table of their own, with the
 * stroke in its first row; a paint area has a mesh. */
type live = {
  lines: Lines.t,
  mesh: Ribbon.mesh,
  mutable id: string,
  /** The frozen curves of the stroke's line that the table holds, and the
   * curves they take there: the tail comes after them. */
  mutable fitted: int,
  mutable frozen: int,
  /** The first curve the last move wrote. */
  mutable written: int,
  mutable area: option<Area.t>,
  /** The distance along the stroke where its frozen curves end, and where
   * its tail ends. */
  mutable frozenAlong: float,
  mutable total: float,
}

let live = () => {
  lines: Lines.make(~curves=256, ~strokes=1),
  mesh: Ribbon.make(~vertices=1024, ~indices=3072),
  id: "",
  fitted: 0,
  frozen: 0,
  written: 0,
  area: None,
  frozenAlong: 0.,
  total: 0.,
}

let clearsLive = (live: live) => {
  Lines.clears(live.lines)
  Ribbon.clears(live.mesh)
  live.id = ""
  live.fitted = 0
  live.frozen = 0
  live.written = 0
  live.area = None
  live.frozenAlong = 0.
  live.total = 0.
}

/** Follows the live stroke: the curves frozen since the last move are
 * written, and the tail of pen points from `tail` on is written again.
 * `seed` is its number, after the finished strokes. */
let lives = (live: live, stroke: option<Pad.stroke>, ~tail: int, ~looks: looks, ~normal, ~seed=0) =>
  switch stroke {
  | None => clearsLive(live)
  | Some(stroke) => {
      if stroke.id != live.id {
        clearsLive(live)
        live.id = stroke.id
      }
      let look = looks(stroke, ~depth=0.)
      switch stroke.area {
      | Some(cuts) => {
          Ribbon.clears(live.mesh)
          live.area = Some(Area.adds(live.mesh, spots(stroke.raw), cuts, look))
        }
      | None => {
          let lines = live.lines
          let curves = switch stroke.line {
          | Some(Bezier(curves)) => curves
          | _ => []
          }
          let bornAt = bornOf(stroke.raw)
          let halfAt = halfOf(stroke, look, ~normal)->Option.getOr(_ => look.half)
          live.written = live.frozen
          Lines.truncates(lines, live.frozen)
          if curves->Array.length > live.fitted {
            let fresh = curves->Array.slice(~start=live.fitted)->Array.flatMap(c => Curve.splits(c))
            live.frozenAlong = Lines.adds(lines, fresh, ~stroke=0, ~from=live.frozenAlong, ~halfAt, ~bornAt)
            live.fitted = curves->Array.length
            live.frozen = lines.curves.count
          }
          let joined = switch curves->Array.at(-1) {
          | Some(last) => [last.p3]
          | None => []
          }
          let rest = stroke.raw->Array.slice(~start=curves == [] ? 0 : tail)
          live.total = rest != []
            ? Lines.adds(lines, Curve.through([...joined, ...rest]), ~stroke=0, ~from=live.frozenAlong, ~halfAt, ~bornAt)
            : live.frozenAlong
          Lines.sets(lines, 0, ~color=look.color, ~depth=0., ~seed=Int.toFloat(seed), ~total=live.total)
        }
      }
    }
  }

/** The curves the live stroke wrote: the frozen ones, then its tail. */
let liveCurves = (live: live) => Lines.cubicsIn(live.lines, (0, live.lines.curves.count))

/** The live stroke holds the point. */
let liveCovers = (live: live, point) =>
  switch live.area {
  | Some(area) => Area.covers(live.mesh, area, point)
  | None => Lines.covering(live.lines, (0, live.lines.curves.count), point) != None
  }
