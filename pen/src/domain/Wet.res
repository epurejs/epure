// Wet paper: paint under the ink, in square cells. A cell is one pixel of the
// screen at zoom 1: 1, 2 or 3 cells on a side of a pad unit, the "scale" of the
// paper. All inks have this resolution (Anna, 2026-12-29). The cells come in tiles
// of `size` by `size` pad units, made where the brush first lays paint.
// `stroke`, `wipe`, `fills`, `at` and `bounds` take pad units; what they call takes
// cells. The paper keeps its scale on another device.
// Each cell holds a color in OKLCH and an amount, from 0 for bare paper to 1.
//
// The brush has a color and a load: it is the brush of the board, with its
// rules. Each touch lays paint from the load and mixes it into the paint that
// is there. A brush with a load of 0.95 or more keeps its pure color: it
// takes none of the paint under its center. Under 0.95, it takes more and
// more of it. At its end, the paint gets thin. An empty brush lays nothing on
// bare paper and only mixes the paint it crosses. A brush with no color takes
// the color of the first paint under it.
//
// Vector lines that become pixels, and the paint of ink, become cells as gouache:
// each pixel of their picture is one cell. Refused (Anna, 2026-12-29): one cell for
// a unit, with a small picture in each cell that a brush did not touch.
//
// The pencil is dry (Anna, 2026-12-24: gouache took its color as if it was
// paint). A tile keeps its lines in a picture of their own, `dry`, over the
// paint. A brush takes nothing from it: the paint that the brush lays covers
// it, by the share that each touch lays. Only a finger smudges it: the lines under
// the finger become paint first (Anna, 2026-12-30).
//
// The rules here run on the CPU, and the scenarios check them. A view may
// give the paper an `engine` that runs the same rules on the GPU: each tile
// is then a texture, the brush lives there during a stroke, and the cells
// come back to the CPU only when something reads them.

type spot = Gesture.spot

/** The pad units on a side of a tile. */
let size = 256

let side = Int.toFloat(size)

/** The cells for a pad unit of a new paper: the pixels of this screen, 1 to 3. */
let ofScreen: unit => int = %raw(`() => Math.max(1, Math.min(3, Math.ceil((globalThis.devicePixelRatio ?? 1) - 0.01)))`)

/** The pad units of strokes that empty a full brush. */
let dry = 1500.

/** A paper with less paint than this is bare, and a brush with less load
 * than this is empty. */
let trace = 0.004

/** The brush takes the color under its center only from this amount. */
let thick = 0.02

type lane = Board.lane = {color: option<Color.t>, amount: float}
type brush = Board.brush = {color: option<Color.t>, load: float, amount?: float, lanes?: array<lane>, axis?: Gesture.spot}

/** The dry lines of a tile: a pixel for each cell, in rows from the top, their
 * colors multiplied by their alpha. */
type lines = {mutable pixels: Uint8Array.t}

/** A tile on the GPU, as the engine knows it, or a picture there. */
type handle

/** `Dry` puts the picture over the dry lines of the tiles. `Hides` covers
 * the dry lines by the alpha of the picture. */
type lays = Dry | Hides

/** A picture of a box of the pad, from the unit (x, y), `columns` by
 * `rows` units, with a pixel for each cell of the paper: its pixels in rows
 * from the top, their colors multiplied by their alpha. A view with an
 * engine gives the picture on the GPU, and no pixels. */
type raster = {
  /** What the picture does: with none, it is the new paint of its box. */
  lays?: lays,
  x: int,
  y: int,
  columns: int,
  rows: int,
  scale: int,
  pixels: Uint8Array.t,
  picture?: handle,
}

/** One touch of the brush on the GPU: its tiles with the rectangle of cells
 * that it may change in each, from `x0`, `y0` to `x1`, `y1`, inclusive; the
 * cell under its center, with its tile, if any. Each also has its tile as it was before the stroke: none when it was bare. */
type part = {handle: handle, before: option<handle>, column: int, row: int, x0: int, y0: int, x1: int, y1: int}

type under = {held: option<handle>, before: option<handle>, column: int, row: int}

/** A canvas in the paper: a margin around it stays bare, and the brush paints in it
 * and past the margin. */
type sheet = {left: float, top: float, right: float, bottom: float, margin: float}

type dab = {
  parts: array<part>,
  p: spot,
  /** The center of the touch before it: the paint on bare paper goes from
   * there, so a thin point does not break into dots. */
  from: spot,
  radius: float,
  cost: float,
  opacity: float,
  /** The mixing mode, by its index in `Mix.modes`. */
  mode: int,
  /** The curves of the brush: the shape, the fill and the pickup, as
   * `Tune` says. */
  shape: float,
  fill: float,
  pick: float,
  /** The rim of the board's rule, px. */
  rim: float,
  /** The footprint of the brush. */
  nib: Nib.t,
  /** The brush is the smudge: see `Tune.clearing`. */
  smudges: bool,
  /** With the grain of the paper: see `Tune.grainAt`. */
  grained: bool,
  within: sheet,
  /** The line along which the brush goes, with no sense: its lanes lie across
   * it. The dot of a pen that does not move has none. */
  axis: option<spot>,
  /** The tiles under the brush, and the one in front of it. */
  tiles: array<under>,
  /** The brush may mix: see `Tune.lanes`. */
  laned: bool,
  /** The brush covers no dry line: see `moistens`. */
  moist: bool,
}

type wipe = {parts: array<part>, a: spot, b: spot, reach: float, opacity: float}

/** The GPU side of the paper, given by a view. `brush` reads back the brush
 * that the GPU holds; `sends` gives it one. `makes` takes the scale of the
 * paper, and if the tile has dry lines. `reads` fills the cells and the
 * dry lines from a tile; `writes` sends them. `texel` reads one cell: its
 * four floats. */
type rec engine = {
  makes: (~scale: int, ~dry: bool) => handle,
  copies: handle => handle,
  /** The textures of a copy go at once: the browser frees a handle late, and an iPad has
   * little room. Nothing may use the handle after it. */
  frees: handle => unit,
  reads: (handle, Float32Array.t, option<lines>) => unit,
  writes: (handle, Float32Array.t, option<lines>) => unit,
  texel: (handle, int, int) => array<float>,
  bytes: handle => float,
  sends: brush => unit,
  brush: unit => brush,
  /** A glimpse of the brush that the GPU holds, read with no wait: the
   * last one that came back, if any. */
  peeks: unit => option<brush>,
  /** The touches of a piece of a stroke, in their order. */
  dabs: array<dab> => unit,
  wipes: wipe => unit,
  /** The dry lines in the band become paint: `moistens`. */
  moistens: wipe => unit,
  /** A picture on the GPU soaks into these parts of tiles. */
  soaks: (array<part>, raster) => unit,
  /** The brush that the last stroke answered: the GPU holds it. */
  mutable held: option<brush>,
}

/** A tile on the GPU: `stale` while its cells on the CPU are older. */
and gpu = {engine: engine, handle: handle, mutable stale: bool}

/** `cells` holds four floats for each cell, in rows: the lightness, the
 * chroma, the hue and the amount. `version` changes with each change of the
 * tile, so a view sends only the tiles that changed. `scale` is the scale of
 * its paper. A tile on the GPU keeps its
 * cells there, and empty `cells` until it reads them back. */
type tile = {
  column: int,
  row: int,
  scale: int,
  mutable cells: Float32Array.t,
  /** The dry lines, over the paint. */
  mutable dry: option<lines>,
  mutable version: int,
  mutable gpu: option<gpu>,
}

/** The tiles by key: "column,row". */
/** The engine sits in a ref: a host may freeze the paper. */
type t = {
  tiles: Dict.t<tile>,
  /** The cells on a side of a pad unit. */
  scale: ref<int>,
  engine: ref<option<engine>>,
  /** The lanes of a brush that mixes here: `Tune.lanes`, or `Tune.phoneLanes`. */
  mutable lanes: int,
  /** The most tiles that a brush may wet: none sets no limit. */
  most: option<int>,
  /** A brush met a bare tile that the limit refused. */
  full: ref<bool>,
}

/** The tiles as they were before a change, by key: none for a tile the
 * change made. */
type patch = Dict.t<option<tile>>

@get_index external float: (Float32Array.t, int) => float = ""
@set_index external setFloat: (Float32Array.t, int, float) => unit = ""
@get_index external byte: (Uint8Array.t, int) => int = ""
@set_index external setByte: (Uint8Array.t, int, int) => unit = ""
@send external copyFloats: Float32Array.t => Float32Array.t = "slice"
@send external copyBytes: Uint8Array.t => Uint8Array.t = "slice"

let make = (~scale=1, ~lanes=Tune.lanes, ~most=?): t => {tiles: Dict.make(), scale: ref(scale), engine: ref(None), lanes, most, full: ref(false)}

/** The bare tiles that a brush may still wet, or none with no limit. */
let roomOf = (paper: t) =>
  paper.most->Option.map(most => Math.Int.max(0, most - paper.tiles->Dict.keysToArray->Array.length))

/** A brush may paint on this tile: it is wet, or the paper has room for it. */
let hasRoom = (paper: t, key) =>
  if paper.most == None || paper.tiles->Dict.has(key) || roomOf(paper) != Some(0) {
    true
  } else {
    paper.full := true
    false
  }

let versions = ref(0)

let changes = (tile: tile) => {
  versions := versions.contents + 1
  tile.version = versions.contents
}

let keyOf = (column, row) => `${column->Int.toString},${row->Int.toString}`

/** The column and the row of a key. */
let placeOfKey = (key: string) =>
  switch key->String.split(",")->Array.map(part => Int.fromString(part)->Option.getOr(0)) {
  | [column, row] => (column, row)
  | _ => (0, 0)
  }

/** The column and the row of each tile that a box of the pad meets. */
let tilesIn = (box: Ink.bounds) => {
  let first = value => Math.floor(value /. side)->Float.toInt
  let last = value => Math.ceil(value /. side)->Float.toInt - 1
  let found = []
  for row in first(box.top) to Math.Int.max(first(box.top), last(box.bottom)) {
    for column in first(box.left) to Math.Int.max(first(box.left), last(box.right)) {
      found->Array.push((column, row))
    }
  }
  found
}

/** The cells on a side of a tile. */
let wideOf = (scale: int) => size * scale

/** The numbers that the cells of a tile hold. */
let countOf = (scale: int) => 4 * wideOf(scale) * wideOf(scale)

let tileMade = (column, row, ~scale=1) => {
  let tile = {
    column,
    row,
    scale,
    cells: Float32Array.fromLength(countOf(scale)),
    dry: None,
    version: 0,
    gpu: None,
  }
  changes(tile)
  tile
}

/** The cells of a tile on the CPU, read back from the GPU when they are
 * older there. */
let cpu = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) if gpu.stale => {
      let count = countOf(tile.scale)
      if tile.cells->TypedArray.length != count {
        tile.cells = Float32Array.fromLength(count)
      }
      tile.dry->Option.forEach(dry =>
        if dry.pixels->TypedArray.length != count {
          dry.pixels = Uint8Array.fromLength(count)
        }
      )
      gpu.engine.reads(gpu.handle, tile.cells, tile.dry)
      gpu.stale = false
    }
  | _ => ()
  }

/** The CPU lets go of the cells that the GPU holds: they are large, and come back
 * when something reads them. */
let rests = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) if !gpu.stale => {
      gpu.stale = true
      tile.cells = Float32Array.fromLength(0)
      tile.dry->Option.forEach(dry => dry.pixels = Uint8Array.fromLength(0))
    }
  | _ => ()
  }

/** The same engine. A store hands the engine of a tile back in a wrapper of its
 * own, but a function as it is. Refused: the identity of the records, which sent
 * each tile again in each frame of a drawing that only shows (2026-12-28). */
let sameEngine = (a: engine, b: engine) => a.makes === b.makes

/** The tile on the GPU of this engine: sent there when it is not yet. */
let gpuOf = (engine: engine, tile: tile) =>
  switch tile.gpu {
  | Some(gpu) if sameEngine(gpu.engine, engine) => gpu
  | _ => {
      cpu(tile)
      let handle = engine.makes(~scale=tile.scale, ~dry=tile.dry != None)
      engine.writes(handle, tile.cells, tile.dry)
      let gpu = {engine, handle, stale: false}
      tile.gpu = Some(gpu)
      gpu
    }
  }

/** The paper leaves the GPU: each tile reads its cells back. */
let leaves = (paper: t) => {
  paper.tiles->Dict.forEach(tile => {
    cpu(tile)
    tile.gpu = None
  })
  paper.engine := None
}

/** The paper forgets a GPU that is gone, with no read back: a tile whose
 * cells were only there is bare. */
let forgets = (paper: t) => {
  paper.tiles->Dict.forEach(tile =>
    switch tile.gpu {
    | Some(gpu) => {
        if gpu.stale || tile.cells->TypedArray.length != countOf(tile.scale) {
          tile.cells = Float32Array.fromLength(countOf(tile.scale))
        }
        if gpu.stale {
          tile.dry = None
        }
        tile.gpu = None
        changes(tile)
      }
    | None => ()
    }
  )
  paper.engine := None
}

let copyLines = (one: lines): lines => {pixels: copyBytes(one.pixels)}

/** A copy of a tile: on the GPU, a copy of its textures, with its cells
 * read back only when something asks for them. */
let copy = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => {
      ...tile,
      cells: gpu.stale ? Float32Array.fromLength(0) : copyFloats(tile.cells),
      dry: tile.dry->Option.map(copyLines),
      gpu: Some({...gpu, handle: gpu.engine.copies(gpu.handle)}),
    }
  | None => {
      ...tile,
      cells: copyFloats(tile.cells),
      dry: tile.dry->Option.map(copyLines),
    }
  }

let floor = value => Math.floor(value)->Float.toInt

/** The key, column and row of the tile of a cell, and the cell's index in it. */
let place = (paper: t, cx, cy) => {
  let wide = wideOf(paper.scale.contents)
  let column = floor(Int.toFloat(cx) /. Int.toFloat(wide))
  let row = floor(Int.toFloat(cy) /. Int.toFloat(wide))
  (keyOf(column, row), (cy - row * wide) * wide + cx - column * wide, column, row)
}

/** A place of the pad, in cells. */
let inCells = (paper: t, p: spot): spot => {
  let k = Int.toFloat(paper.scale.contents)
  {x: p.x *. k, y: p.y *. k}
}

let sheetInCells = (paper: t, box: sheet): sheet => {
  let k = Int.toFloat(paper.scale.contents)
  {left: box.left *. k, top: box.top *. k, right: box.right *. k, bottom: box.bottom *. k, margin: box.margin *. k}
}

/** The middle of this cell lies in the margin of the canvas. */
let isBare = (cx, cy, {left, top, right, bottom, margin}: sheet) => {
  let x = Int.toFloat(cx) +. 0.5
  let y = Int.toFloat(cy) +. 0.5
  let isIn = by => x > left -. by && x < right +. by && y > top -. by && y < bottom +. by
  isIn(margin) && !isIn(0.)
}

/** A place that the brush reads. In the margin, the brush reads the nearest cell of the
 * canvas, so a smudge that comes back in brings no bare paper from there. */
let readIn = (p: spot, within: option<sheet>): spot =>
  switch within {
  | Some({left, top, right, bottom} as sheet) if isBare(floor(p.x), floor(p.y), sheet) => {
      x: Math.max(left, Math.min(right -. 1., floor(p.x)->Int.toFloat)),
      y: Math.max(top, Math.min(bottom -. 1., floor(p.y)->Int.toFloat)),
    }
  | _ => p
  }

let colorOf = (tile: tile, index): Color.t => {
  l: tile.cells->float(4 * index),
  c: tile.cells->float(4 * index + 1),
  h: tile.cells->float(4 * index + 2),
}

let amountOf = (tile: tile, index) => tile.cells->float(4 * index + 3)

let cellAt = (paper: t, cx, cy) => {
  let (key, index, _, _) = place(paper, cx, cy)
  paper.tiles->Dict.get(key)->Option.map(tile => (tile, index))
}

let amountAt = (paper: t, cx, cy) => cellAt(paper, cx, cy)->Option.mapOr(0., ((tile, index)) => amountOf(tile, index))

/** The paint at a point: its color and its amount, or none on bare paper.
 * A tile on the GPU gives the one cell. */
let at = (paper: t, p: spot) => {
  let p = inCells(paper, p)
  switch cellAt(paper, floor(p.x), floor(p.y)) {
  | Some(({gpu: Some(gpu), scale}, index)) if gpu.stale =>
    switch gpu.engine.texel(gpu.handle, mod(index, wideOf(scale)), index / wideOf(scale)) {
    | [l, c, h, amount] if amount > 0. => Some(({l, c, h}: Color.t), amount)
    | _ => None
    }
  | Some((tile, index)) if amountOf(tile, index) > 0. => Some((colorOf(tile, index), amountOf(tile, index)))
  | _ => None
  }
}

/** A cell with a dry line on it. */
let dried = (tile: tile, index) => tile.dry->Option.mapOr(false, ({pixels}) => pixels->byte(4 * index + 3) != 0)

/** The bytes that a cell shows: its color in sRGB, fitted, with its amount
 * as alpha, multiplied in. The view's shader draws the same. */
let screenBytes = (tile: tile, index) => {
  let amount = amountOf(tile, index)
  let shown = Color.shown(colorOf(tile, index))
  let toByte = value => Math.round(value *. 255.)->Float.toInt
  [
    ...Color.linear(shown.l, shown.c, shown.h)->Array.map(value =>
      toByte(Color.toScreen(Math.max(0., Math.min(1., value))) *. amount)
    ),
    toByte(amount),
  ]
}

/** A brush may paint on this cell. */
let takesCell = (paper: t, cx, cy) =>
  paper.most == None || {
    let (key, _, _, _) = place(paper, cx, cy)
    hasRoom(paper, key)
  }

/** The tile of a cell, ready for a change: the tile is kept in the patch as
 * it was before the first change, and made when the cell has none. A key
 * the patch holds is kept once, also when it holds no tile. */
let writable = (paper: t, kept: patch, cx, cy, ~before=kept) => {
  let (key, index, column, row) = place(paper, cx, cy)
  let had = paper.tiles->Dict.get(key)
  if !(kept->Dict.has(key)) {
    kept->Dict.set(key, had->Option.map(copy))
  }
  if before !== kept && !(before->Dict.has(key)) {
    before->Dict.set(key, had->Option.map(copy))
  }
  switch had {
  | Some(tile) => (tile, index)
  | None => {
      let tile = tileMade(column, row, ~scale=paper.scale.contents)
      paper.tiles->Dict.set(key, tile)
      (tile, index)
    }
  }
}

/** The dry lines of a cell go. */
let blanks = (tile: tile, index) =>
  tile.dry->Option.forEach(({pixels}) =>
    for k in 0 to 3 {
      pixels->setByte(4 * index + k, 0)
    }
  )

/** Paint laid over a cell, by this share, covers its dry lines. As
 * `capped`, a whole stroke covers them by its opacity at most, from `old`,
 * the tile before it. It covers them in every mixing mode, as ink does
 * (Anna, 2026-12-25). Refused: the modes 1 to 8 that left the lines on top. */
let hides = (tile: tile, index, share, ~old: option<tile>=?, ~opacity=1.) =>
  switch tile.dry {
  | Some({pixels}) if share >= trace => {
      let before = switch old {
      | Some({dry: Some(dry)}) => dry.pixels
      | _ => pixels
      }
      for k in 0 to 3 {
        let at = 4 * index + k
        let had = pixels->byte(at)
        if had > 0 {
          let left = Math.max(Int.toFloat(had) *. (1. -. share), Int.toFloat(before->byte(at)) *. (1. -. opacity))
          pixels->setByte(at, Math.Int.min(had, Math.floor(left +. 0.001)->Float.toInt))
        }
      }
    }
  | _ => ()
  }

/** The tile of this cell before the stroke, from the tiles that `before`
 * kept. */
let tileBefore = (before: patch, tile: tile) =>
  before
  ->Dict.get(keyOf(tile.column, tile.row))
  ->Option.flatMap(old => old)
  ->Option.map(old => {
    cpu(old)
    old
  })

let sets = (tile: tile, index, color: Color.t, amount) => {
  tile.cells->setFloat(4 * index, color.l)
  tile.cells->setFloat(4 * index + 1, color.c)
  tile.cells->setFloat(4 * index + 2, color.h)
  tile.cells->setFloat(4 * index + 3, amount)
  changes(tile)
}

let empties = (tile: tile, index) => {
  blanks(tile, index)
  for k in 0 to 3 {
    tile.cells->setFloat(4 * index + k, 0.)
  }
  changes(tile)
}

let mix = (a, b, t) => a +. (b -. a) *. t

/** The paint of a cell as it was before the stroke, from the tiles that
 * `before` kept: a cell of a tile it does not hold is as it is now. */
let beforeAt = (paper: t, before: patch, cx, cy) => {
  let (key, index, _, _) = place(paper, cx, cy)
  // A key that holds no tile reads as none: `has` tells it from a key that
  // is not there.
  switch before->Dict.get(key) {
  | Some(Some(tile)) => {
      cpu(tile)
      (colorOf(tile, index), amountOf(tile, index))
    }
  | _ if before->Dict.has(key) => (({l: 0., c: 0., h: 0.}: Color.t), 0.)
  | _ => cellAt(paper, cx, cy)->Option.mapOr((({l: 0., c: 0., h: 0.}: Color.t), 0.), ((tile, index)) => (colorOf(tile, index), amountOf(tile, index)))
  }
}

/** The distance of two colors in OKLab. */
let gap = (a: Color.t, b: Color.t) => {
  let radians = (color: Color.t) => color.h *. Math.Constants.pi /. 180.
  let (ra, rb) = (radians(a), radians(b))
  Math.hypot(
    a.l -. b.l,
    Math.hypot(a.c *. Math.cos(ra) -. b.c *. Math.cos(rb), a.c *. Math.sin(ra) -. b.c *. Math.sin(rb)),
  )
}

/** A cell under a stroke of this opacity, below 1: it never covers more
 * than the opacity over the paint it had before the stroke, by the mode, and its color
 * goes toward the paint by at most the opacity. So a tap, or a finger at
 * rest, is as light as the line it shows. */
let capped = (mixed: Color.t, amount, ~had, ~paint, ~old: (Color.t, float), ~opacity, ~mode, ~current=?) =>
  if opacity >= 1. {
    (mixed, amount)
  } else {
    let (color0, amount0) = old
    let amount = Math.min(amount, Math.max(had, Mix.amountOf(mode, ~under=amount0, ~amount=opacity)))
    // The smudge thins the paint by at most the opacity too.
    let amount = Math.max(amount, Math.min(had, amount0 *. (1. -. opacity)))
    let allowed = Board.blend(color0, paint, opacity)
    // A touch with a lower cap than an earlier one keeps what the earlier
    // one laid: the cap never takes paint back.
    let allowed = switch current {
    | Some(current) if gap(color0, current) > gap(color0, allowed) => current
    | _ => allowed
    }
    let mixed = amount0 >= trace && gap(color0, mixed) > gap(color0, allowed) ? allowed : mixed
    (mixed, amount)
  }

let blank: Color.t = {l: 0., c: 0., h: 0.}

/** The radius of a brush in cells. A touch reaches half a cell past it, so it is
 * half a cell less than half the width, and the thinnest brush draws a line of
 * one pixel (Anna, 2026-12-29). */
let thinnest = 0.25
let radiusOf = (paper: t, radius) => Math.max(radius *. Int.toFloat(paper.scale.contents) -. 0.5, thinnest)

/** The place in front of a brush that this pass did not touch yet. */
let frontOf = (p: spot, way: spot, radius, ~reach): spot => {
  x: p.x +. way.x *. (radius *. reach +. 2.),
  y: p.y +. way.y *. (radius *. reach +. 2.),
}

/** The mean of the paint that lies on the line of a lane, front to back, bare
 * paper too: its color, and its amount. Each place counts as the touch lays
 * there, so the cells that go toward this mean lose together what
 * they gain. */
let meanUnder = (paper: t, p: spot, axis: spot, radius, lane, ~lanes, ~nib, ~within=?, ~weight): lane => {
  let weights = ref(0.)
  let all = ref(0.)
  let color = ref(None)
  for read in 0 to Tune.reads - 1 {
    let (far, side) = Tune.placeAt(~lanes, ~lane, ~read)
    let (dx, dy) = ((axis.x *. far -. axis.y *. side) *. radius, (axis.y *. far +. axis.x *. side) *. radius)
    let {x, y} = readIn({x: p.x +. dx, y: p.y +. dy}, within)
    // A lane out of a flat brush still reads its line, by an even weight.
    let d = Math.hypot(side, far) *. radius /. Nib.toward(nib, ~radius, dx, dy)
    let w = d < 1. ? weight(d) : 0.001
    weights := weights.contents +. w
    switch cellAt(paper, floor(x), floor(y)) {
    | Some((tile, index)) if amountOf(tile, index) >= trace => {
        let more = w *. amountOf(tile, index)
        all := all.contents +. more
        color :=
          Some(
            switch color.contents {
            | None => colorOf(tile, index)
            | Some(color) => Board.blend(color, colorOf(tile, index), more /. all.contents)
            },
          )
      }
    | _ => ()
    }
  }
  {color: color.contents, amount: weights.contents > 0. ? all.contents /. weights.contents : 0.}
}

/** The paint under a place that the brush meets: what was there before the
 * stroke, or an earlier pass of the stroke. The brush goes over that pass when
 * the paper in front of it has paint of the stroke too: its own trail lies
 * only behind it. */
let wasAt = (paper: t, before: patch, at: spot, ~front: option<spot>, ~within=?) => {
  let at = readIn(at, within)
  let front = front->Option.map(readIn(_, within))
  let was = beforeAt(paper, before, floor(at.x), floor(at.y))->Pair.second
  switch front {
  | Some(front) => {
      let (cx, cy) = (floor(front.x), floor(front.y))
      let own = Math.max(0., amountAt(paper, cx, cy) -. beforeAt(paper, before, cx, cy)->Pair.second)
      own > 0. ? Math.max(was, Math.min(own, amountAt(paper, floor(at.x), floor(at.y)))) : was
    }
  | None => was
  }
}

/** A lane after a touch: it holds the mean of what lies under it, and keeps a part
 * of the paint that it had over this mean. So the smudge moves the paint
 * (Anna, 2026-12-26). Refused: cells that never lose paint, where each
 * shape kept its hard outline under the smudge, as on glass. */
let takes = (lane: lane, under: lane, ~load, ~opacity, ~step): lane => {
  // A clean lane takes all that it meets first.
  if lane.amount < 0. && (lane.color == None || load <= 0.) {
    under
  } else {
    let whole = lane.amount < 0. ? 1. : lane.amount
    let amount = under.amount +. Tune.keeping(~load, ~step) *. Math.max(0., whole -. under.amount)
    let share = 1. -. Math.pow(1. -. Tune.picks(~fill=0., ~pick=0., ~load, ~opacity), ~exp=step)
    let color = switch (lane.color, under.color) {
    | (Some(one), Some(other)) => {
        let (kept, met) = (whole *. (1. -. share), under.amount *. share)
        Some(kept +. met > 0. ? Board.blend(one, other, met /. (kept +. met)) : other)
      }
    | (None, color) | (color, None) => color
    }
    {color, amount}
  }
}

/** Two paints as one, the second by the share `t`, each by its amount. */
let joins = (a: lane, b: lane, t): (Color.t, float) => {
  let amountOf = (lane: lane) => lane.color == None ? 0. : lane.amount < 0. ? 1. : lane.amount
  let (one, other) = (amountOf(a) *. (1. -. t), amountOf(b) *. t)
  let amount = one +. other
  switch (a.color, b.color) {
  | (Some(a), Some(b)) => (amount > 0. ? Board.blend(a, b, other /. amount) : a, amount)
  | (Some(color), None) | (None, Some(color)) => (color, amount)
  | (None, None) => (blank, 0.)
  }
}

/** What the lanes hold over a cell: between the two nearest. */
let laneOver = (lanes: array<lane>, p: spot, axis: spot, radius, cx, cy) => {
  let (x, y) = (Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y)
  let side = (y *. axis.x -. x *. axis.y) /. (radius *. Tune.across)
  let count = lanes->Array.length
  let last = count - 1
  let at = Math.max(0., Math.min(Int.toFloat(last), (side +. 1.) /. 2. *. Int.toFloat(count) -. 0.5))
  let first = Math.Int.max(0, Math.Int.min(floor(at), last - 1))
  joins(lanes->Array.getUnsafe(first), lanes->Array.getUnsafe(Math.Int.min(first + 1, last)), at -. Int.toFloat(first))
}

/** The brush with its lanes as one color and one amount: their mean. */
let gathered = (brush: brush): brush =>
  switch brush.lanes {
  | None => {color: brush.color, load: brush.load, amount: ?brush.amount}
  | Some(lanes) => {
      let all = lanes->Array.reduceWithIndex(({color: None, amount: 0.}: lane), (all, lane, index) => {
        let (color, amount) = joins(all, lane, 1. /. Int.toFloat(index + 1))
        {color: all.color == None && lane.color == None ? None : Some(color), amount}
      })
      {color: all.color, load: brush.load, amount: all.amount}
    }
  }

/** One touch of the brush at p, in cells, of this radius, that spends `cost` of its
 * load, by the rule of the board (Anna, 2026-12-22: the paper kept layers).
 * On paint, a full brush covers the cell, and a brush with less paint mixes
 * into it, the less the farther from the center. On bare paper, it lays its
 * paint whole, out to a radius that gets narrow as the brush runs out. The
 * `opacity` of the line makes each touch lighter: the cell is then one layer
 * of paint, with an amount. The distance runs to the near side of a cell,
 * so the cell under the pen takes the whole touch: a thin brush lays as
 * much paint as a wide one. `ahead` is a place in front of it, for the smudge
 * of the bench. `way` is the way it goes, none for a dot.
 * Answers the brush after the touch. Refused: a touch that laid at most 70%
 * over paint, so the paint under it showed through as a layer.
 *
 * A brush that mixes is the smudge: with the refill off, or with a load under
 * `Tune.mixed` from the first paint that it meets (Anna, 2026-12-26: an empty
 * brush laid a hard band). It holds a color and an amount for each lane
 * across its `axis`. Bare paper counts as paint with an amount of 0. Refused: a
 * smudge that drags each cell under it, in place of a smudge that works well on
 * ink. */
let dab = (paper: t, kept: patch, brush: brush, p: spot, ~radius, ~nib=Nib.round, ~ahead=p, ~from=p, ~way: option<spot>=?, ~axis: option<spot>=?, ~cost, ~opacity, ~mode=0, ~model: Tune.model=Tune.model, ~moist=false, ~within=?, ~before=kept) => {
  let r = Math.max(radius, thinnest)
  let model = {...model, rim: Tune.rimAt(model.rim, ~radius=r)}
  let {fill, pick, ink} = model
  let inside = (cx, cy) =>
    !(within->Option.mapOr(false, isBare(cx, cy, _)))
  let {color, load} = brush
  let shape = Tune.shapeAt(model, ~load)
  // The paint under the brush that it picks up: under its center, or, with
  // `pickEdge`, also from its disc, more from its edge.
  let read = readIn(p, within)
  let center = cellAt(paper, floor(read.x), floor(read.y))->Option.flatMap(((tile, index)) =>
    amountOf(tile, index) > thick ? Some((colorOf(tile, index), amountOf(tile, index))) : None
  )
  let under = if model.pickEdge <= 0. {
    center
  } else {
    let sum = ref(None)
    let weights = ref(0.)
    let amounts = ref(0.)
    for cy in floor(p.y -. r) to Math.ceil(p.y +. r)->Float.toInt {
      for cx in floor(p.x -. r) to Math.ceil(p.x +. r)->Float.toInt {
        let d = Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) /. r
        switch cellAt(paper, cx, cy) {
        | Some((tile, index)) if d <= 1. && amountOf(tile, index) > thick => {
            let w = Math.max(Math.pow(d, ~exp=shape), 0.01)
            weights := weights.contents +. w
            amounts := amounts.contents +. w *. amountOf(tile, index)
            sum :=
              Some(
                switch sum.contents {
                | None => colorOf(tile, index)
                | Some(all) => Board.blend(all, colorOf(tile, index), w /. weights.contents)
                },
              )
          }
        | _ => ()
        }
      }
    }
    switch (center, sum.contents) {
    | (_, None) => center
    | (None, Some(disc)) => Some((disc, model.pickEdge *. amounts.contents /. weights.contents))
    | (Some((one, amount)), Some(disc)) =>
      Some((Board.blend(one, disc, model.pickEdge), mix(amount, amounts.contents /. weights.contents, model.pickEdge)))
    }
  }
  // The rule of the board has a rim, where its edge fades. Only it mixes with
  // transparent.
  let rimmed = model.rim > 0. && !(fill > 0.)
  let {smudges} = model
  let was = wasAt(paper, before, p, ~front=way->Option.map(way => frontOf(p, way, r, ~reach=nib.reach)), ~within?)
  // The paint of the paper wets the brush where its center meets it: the
  // paint that was there before the stroke, or an earlier pass of the stroke,
  // but not the trail that the brush lays now (Anna, 2026-12-23 and
  // 2026-12-26). Refused: the paint at its front edge, which made an
  // empty brush lay its old color on bare paper before it touched the ink.
  let meets = was > thick
  let mixes = rimmed && (smudges || brush.lanes != None || (meets && load < Tune.mixed))
  let s = !mixes ? 0. : smudges ? 1. : Tune.smears(~load)
  // The way since the touch before, in thirds of a radius: the touches of a slow
  // finger lie nearer, and each does less.
  let step = Math.min(1., Math.hypot(p.x -. from.x, p.y -. from.y) *. 3. /. r)
  let lanes = switch axis {
  | Some(axis) if mixes =>
    let lanes =
      brush.lanes->Option.getOr(
        Array.make(~length=paper.lanes, ({color, amount: brush.amount->Option.getOr(-1.)}: lane)),
      )
    Some(
      lanes->Array.mapWithIndex((lane, index) => {
        let under = meanUnder(paper, p, axis, r, index, ~lanes=lanes->Array.length, ~nib, ~within?, ~weight=d => Tune.lays(~shape, ~fill, ~load, ~d, ~opacity))
        takes(lane, under, ~load, ~opacity, ~step)
      }),
    )
  | _ => None
  }
  let color = switch (under, color) {
  | (_, color) if mixes => color
  | (Some((paint, amount)), Some(color)) if load > 0. =>
    Some(Board.blend(color, paint, Tune.picks(~fill, ~pick, ~load, ~opacity) *. amount))
  | (Some((paint, _)), _) => Some(paint)
  // An empty brush has no paint to give before it meets some: its last
  // color is gone.
  | (None, color) => load > 0. ? color : None
  }
  let spent = () => {
    let load = Math.max(0., load -. cost)
    meets ? Math.max(load, Math.min(model.wetCap, load +. model.wetRate)) : load
  }
  switch color {
  // With no way, a brush that mixes changes nothing: it has no lanes yet.
  | _ if mixes && lanes == None => {...brush, load: spent()}
  | None if !mixes => {color: None, load}
  | color => {
      let own = color->Option.getOr(blank)
      // At its end, the paint gets narrow on bare paper.
      let dry = load > 0. ? Tune.narrows(~load) : 0.
      // The smudge: the cells under the brush take the paint half a radius
      // behind them, read before the touch changes any.
      if model.smudge > 0. {
        let (dx, dy) = (ahead.x -. p.x, ahead.y -. p.y)
        let length = Math.hypot(dx, dy)
        if length > 0. {
          let (bx, by) = (dx /. length *. r *. 0.5, dy /. length *. r *. 0.5)
          let moves = []
          for cy in floor(p.y -. r) to Math.ceil(p.y +. r)->Float.toInt {
            for cx in floor(p.x -. r) to Math.ceil(p.x +. r)->Float.toInt {
              let d = Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) /. r
              if d <= 1. && inside(cx, cy) && takesCell(paper, cx, cy) {
                let w =
                  model.smudge *. (1. -. Math.pow(d, ~exp=shape)) *. Tune.edgeAt(model, ~radius=r, ~d)
                let back = cellAt(paper, floor(Int.toFloat(cx) +. 0.5 -. bx), floor(Int.toFloat(cy) +. 0.5 -. by))
                let (backColor, backAmount) =
                  back->Option.mapOr((own, 0.), ((tile, index)) => (colorOf(tile, index), amountOf(tile, index)))
                let had = amountAt(paper, cx, cy)
                if w > 0. && (backAmount >= trace || had >= trace) {
                  let amount = mix(had, backAmount, w)
                  let color = switch cellAt(paper, cx, cy) {
                  | Some((tile, index)) if had >= trace =>
                    backAmount < trace
                      ? colorOf(tile, index)
                      : Board.blend(colorOf(tile, index), backColor, w *. backAmount /. Math.max(amount, trace))
                  | _ => backColor
                  }
                  moves->Array.push((cx, cy, color, amount))
                }
              }
            }
          }
          moves->Array.forEach(((cx, cy, color, amount)) => {
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            sets(tile, index, color, amount)
          })
        }
      }
      let curves = fill > 0.
      // The disc over paint, and the band, narrower as the load ends, on bare
      // paper. The smudge has no band: bare paper is paint for it.
      let reach = r *. nib.reach +. (rimmed ? model.rim /. 2. : 0.)
      for cy in floor(Math.min(p.y, from.y) -. reach) - 1 to Math.ceil(Math.max(p.y, from.y) +. reach)->Float.toInt + 1 {
        for cx in floor(Math.min(p.x, from.x) -. reach) - 1 to Math.ceil(Math.max(p.x, from.x) +. reach)->Float.toInt + 1 {
          let (mx, my) = (Int.toFloat(cx) +. 0.5, Int.toFloat(cy) +. 0.5)
          let dpx = Math.max(0., Math.hypot(mx -. p.x, my -. p.y) -. 0.5)
          // The radius of the brush toward this cell.
          let side = Nib.toward(nib, ~radius=r, mx -. p.x, my -. p.y)
          let d = dpx /. side
          let had = amountAt(paper, cx, cy)
          // With the rim: the disc mixes the paint there, and the band brings
          // the cell up to its profile, never past it, so the touches that follow
          // one another do not add up and make no rings.
          let disc = rimmed ? Tune.covers(model, ~dpx, ~radius=side) : 1.
          let t = Nib.along(nib, ~radius=r, mx -. from.x, my -. from.y, p.x -. from.x, p.y -. from.y)
          let (bx, by) = (mx -. mix(from.x, p.x, t), my -. mix(from.y, p.y, t))
          let bandPx = Math.max(0., Math.hypot(bx, by) -. 0.5)
          let bandRadius = Nib.toward(nib, ~radius=r, bx, by)
          let band = rimmed ? Tune.covers(model, ~dpx=bandPx, ~radius=bandRadius *. dry) *. (1. -. s) : 1.
          let rim = disc
          let (paint, holds) = switch (lanes, axis) {
          | (Some(lanes), Some(axis)) => laneOver(lanes, p, axis, r, cx, cy)
          | _ => (own, 1.)
          }
          let touches = rimmed
            ? (had >= trace || (s > 0. && holds >= trace)) && disc > 0. || band > 0.
            : d <= 1. && (had >= trace || d < dry)
          if touches && inside(cx, cy) && takesCell(paper, cx, cy) {
            // The grain of the cell limits the whole stroke, as the opacity does. Refused: a
            // grain in each touch, which the touches that follow one another filled, with none
            // on bare paper (Anna, 2027-01-01).
            let opacity = opacity *. Mix.share(mode, ~x=Int.toFloat(cx), ~y=Int.toFloat(cy))
            // The weight of the touch, and the paint over the cell as one
            // layer: its amount, and its color toward the paint by the share
            // of the touch in it.
            // With the curves (a fill above 0), the touch lays its weight on
            // bare paper too, so a pointy brush shows its point, and a
            // stroke covers at most the weight of its shape over the paint
            // it had before: its edge never fills in by the touches that
            // follow one another.
            let d = Math.min(d, 1.)
            let edge = Tune.edgeAt(model, ~radius=r, ~d) *. rim
            let profile = Math.min(1., ink *. (1. -. Math.pow(Math.min(d, 1.), ~exp=shape))) *. edge
            let k =
              edge *.
              (had >= trace || curves || mixes ? Math.min(1., ink *. Tune.lays(~shape, ~fill, ~load, ~d, ~opacity)) : 1.) *.
              opacity *.
              mix(1., step, s) *.
              (model.grained ? Tune.grainAt(~x=Int.toFloat(cx), ~y=Int.toFloat(cy)) : 1.)
            // With the rim, the fresh paint of the band, and the mix of the
            // disc over the paint the cell had, as one share of the paint.
            // The disc brings the cell toward the amount of its lane, up or
            // down: the cells of a lane exchange their paint.
            let toward = had +. (holds -. had) *. s
            let k = rimmed ? (had >= trace ? k : k *. s) : k
            let left = rimmed ? had +. (toward -. had) *. k : had
            let tint = left > 0. ? toward *. k /. left : 0.
            let ground = Pair.second(beforeAt(paper, before, cx, cy))
            let fresh = if rimmed && band > 0. {
              let goal = ground +. Math.max(0., holds -. ground) *. Tune.profile(~rim=model.rim, ~load, ~dpx=bandPx, ~radius=bandRadius)
              Math.max(0., goal -. left) *. band *. opacity
            } else {
              0.
            }
            let amount = rimmed ? left +. fresh : had +. (1. -. had) *. k
            let k = rimmed ? (amount > 0. ? Math.min(1., (fresh +. left *. tint) /. amount) *. amount : 0.) : k
            if k > 0. || amount != had || !rimmed {
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            // The mode mixes toward what it makes of the paint and of the
            // cell as it was before the stroke: on paint only.
            let old = beforeAt(paper, before, cx, cy)
            let paint = mode == 0 || old->Pair.second < trace ? paint : Mix.target(mode, ~under=old->Pair.first, ~paint)
            let mixed = had < trace ? paint : amount < trace ? colorOf(tile, index) : Board.blend(colorOf(tile, index), paint, k /. amount)
            let current = colorOf(tile, index)
            let (mixed, amount) = capped(mixed, amount, ~had, ~paint, ~old, ~opacity=curves ? opacity *. profile : opacity, ~mode, ~current)
            if tile.dry != None && !moist {
              // Where the ground was bare, the band covers the lines as it
              // covers the paper: the soft edge of the disc left them in
              // streaks (Anna, 2026-12-25). Where the line fades, it covers
              // them by its paint: only what the cell gains counts.
              let gain = had < 1. ? Math.max(0., amount -. had) /. (1. -. had) : 0.
              let k = rimmed ? Math.max(mixes ? k : k *. ground, (1. -. ground) *. gain) : k
              hides(tile, index, k, ~old=?tileBefore(before, tile), ~opacity)
            }
            sets(tile, index, mixed, amount < trace ? 0. : amount)
            }
          }
        }
      }
      {color, load: spent(), amount: ?brush.amount, ?lanes, axis: ?brush.axis}
    }
  }
}

let everywhere: sheet = {left: -1e9, top: -1e9, right: 1e9, bottom: 1e9, margin: 0.}

/** The tile on the GPU as it was before the stroke, from the tiles that
 * `before` kept: none when it was bare, and `held` when it did not change. */
let beforeOf = (engine: engine, before: patch, key, held) =>
  switch before->Dict.get(key) {
  | Some(Some(tile)) => Some(gpuOf(engine, tile).handle)
  | _ if before->Dict.has(key) => None
  | _ => held
  }

/** The parts of the tiles on the GPU in the cells from (x0, y0) to (x1, y1),
 * inclusive. Each tile is kept in the patch as it was
 * before its first change; a missing one is made, unless `existing`, or
 * `limited` on a full paper. */
let gpuParts = (paper: t, engine: engine, kept: patch, x0, y0, x1, y1, ~existing=false, ~limited=true, ~before=kept) => {
  let parts = []
  let scale = paper.scale.contents
  let wide = wideOf(scale)
  let of_ = value => floor(Int.toFloat(value) /. Int.toFloat(wide))
  if x0 <= x1 && y0 <= y1 {
    for row in of_(y0) to of_(y1) {
      for column in of_(x0) to of_(x1) {
        let key = keyOf(column, row)
        let had = paper.tiles->Dict.get(key)
        let tile = switch had {
        | Some(tile) => Some(tile)
        | None if existing || (limited && !hasRoom(paper, key)) => None
        | None => {
            let tile = {
              column,
              row,
              scale,
              cells: Float32Array.fromLength(0),
              dry: None,
              version: 0,
              gpu: Some({engine, handle: engine.makes(~scale, ~dry=false), stale: true}),
            }
            paper.tiles->Dict.set(key, tile)
            Some(tile)
          }
        }
        tile->Option.forEach(tile => {
          if !(kept->Dict.has(key)) {
            kept->Dict.set(key, had->Option.map(copy))
          }
          if before !== kept && !(before->Dict.has(key)) {
            before->Dict.set(key, had->Option.map(copy))
          }
          let gpu = gpuOf(engine, tile)
          gpu.stale = true
          changes(tile)
          parts->Array.push({
            handle: gpu.handle,
            before: beforeOf(engine, before, key, Some(gpu.handle)),
            column,
            row,
            x0: Math.Int.max(x0 - column * wide, 0),
            y0: Math.Int.max(y0 - row * wide, 0),
            x1: Math.Int.min(x1 - column * wide, wide - 1),
            y1: Math.Int.min(y1 - row * wide, wide - 1),
          })
        })
      }
    }
  }
  parts
}

/** The tiles on the GPU under a box of cells. */
let gpuUnder = (paper: t, engine: engine, x0, y0, x1, y1, ~before: patch): array<under> => {
  let found = []
  let at = value => floor(Int.toFloat(value) /. Int.toFloat(wideOf(paper.scale.contents)))
  for row in at(y0) to at(y1) {
    for column in at(x0) to at(x1) {
      let key = keyOf(column, row)
      paper.tiles->Dict.get(key)->Option.forEach(tile => {
        let held = Some(gpuOf(engine, tile).handle)
        found->Array.push({held, before: beforeOf(engine, before, key, held), column, row})
      })
    }
  }
  found
}

/** The line along which a brush goes, after a touch from `from` to `p`. It turns
 * over half a radius, so the steps of a slow finger do not shake the lanes. A way
 * back keeps the line, so the lanes stay on their side. */
let axisAfter = (axis: option<spot>, from: spot, p: spot, ~radius): option<spot> => {
  let (dx, dy) = (p.x -. from.x, p.y -. from.y)
  let far = Math.hypot(dx, dy)
  if far <= 0. {
    axis
  } else {
    let way: spot = {x: dx /. far, y: dy /. far}
    switch axis {
    | None => Some(way)
    | Some(axis) => {
        let sense = way.x *. axis.x +. way.y *. axis.y < 0. ? -1. : 1.
        let t = Math.min(1., far /. (radius *. 0.5))
        let (x, y) = (mix(axis.x, way.x *. sense, t), mix(axis.y, way.y *. sense, t))
        let size = Math.hypot(x, y)
        Some({x: x /. size, y: y /. size})
      }
    }
  }
}

/** The brush that the GPU holds is this one: the same values. A host's
 * store may hand the brush back in a wrapper of its own, so the identity of
 * the record says nothing (the GPU's brush was sent again at each piece, and
 * lost what it took from the paper). */
let same = (held: brush, brush: brush) => held.load == brush.load && held.color == brush.color && held.amount == brush.amount

/** The paint of a cell with its dry lines over it, as one color: for
 * the text, which keeps no picture, and for a finger that smudges them. */
let flat = (tile: tile, index): (Color.t, float) => {
  let (color, amount) = (colorOf(tile, index), amountOf(tile, index))
  switch tile.dry {
  | Some({pixels}) if dried(tile, index) => {
      let at = k => pixels->byte(4 * index + k)
      let alpha = at(3)
      let cover = Int.toFloat(alpha) /. 255.
      let whole = cover +. amount *. (1. -. cover)
      let one = k => Math.Int.min(255, at(k) * 255 / alpha)
      let line = Color.ofBytes(one(0), one(1), one(2))
      (amount < trace ? line : Board.blend(color, line, cover /. whole), whole)
    }
  | _ => (color, amount)
  }
}

/** A part of the dry lines in the band from a to b becomes paint of their cells, that the
 * finger then smudges (Anna, 2026-12-30). The whole stroke leaves `Tune.traces` of each line
 * as it was in `before`. In cells. */
let moistens = (paper: t, kept: patch, a: spot, b: spot, ~reach, ~opacity, ~before) => {
  let left = floor(Math.min(a.x, b.x) -. reach)
  let top = floor(Math.min(a.y, b.y) -. reach)
  let right = Math.ceil(Math.max(a.x, b.x) +. reach)->Float.toInt
  let bottom = Math.ceil(Math.max(a.y, b.y) +. reach)->Float.toInt
  switch paper.engine.contents {
  | Some(engine) =>
    engine.moistens({
      parts: gpuParts(paper, engine, kept, left, top, right, bottom, ~existing=true, ~before),
      a,
      b,
      reach,
      opacity,
    })
  | None =>
    for cy in top to bottom {
      for cx in left to right {
        let there = cellAt(paper, cx, cy)->Option.mapOr(false, ((tile, index)) => dried(tile, index))
        if there && Board.toSegment({x: Int.toFloat(cx) +. 0.5, y: Int.toFloat(cy) +. 0.5}, a, b) <= reach {
          let (tile, index) = writable(paper, kept, cx, cy, ~before)
          tile.dry->Option.forEach(({pixels}) => {
            let old = switch tileBefore(before, tile) {
            | Some({dry: Some(dry)}) => dry.pixels
            | _ => pixels
            }
            let at = k => 4 * index + k
            let had = Int.toFloat(pixels->byte(at(3))) /. 255.
            let one = k => Math.Int.min(255, pixels->byte(at(k)) * 255 / pixels->byte(at(3)))
            let line = Color.ofBytes(one(0), one(1), one(2))
            for k in 0 to 3 {
              let trace = Math.floor(Int.toFloat(old->byte(at(k))) *. Tune.tracesAt(opacity) +. 0.001)->Float.toInt
              pixels->setByte(at(k), Math.Int.min(pixels->byte(at(k)), trace))
            }
            let left = Int.toFloat(pixels->byte(at(3))) /. 255.
            let gives = left >= 1. ? 0. : Tune.spreads *. (had -. left) /. (1. -. left)
            if gives > 0. {
              let (color, amount) = (colorOf(tile, index), amountOf(tile, index))
              let whole = gives +. amount *. (1. -. gives)
              sets(tile, index, amount < trace ? line : Board.blend(color, line, gives /. whole), whole)
            } else {
              changes(tile)
            }
          })
        }
      }
    }
  }
}

/** The brush from a to b, its radius going from `radii`'s first to its
 * second, all in pad units, with a touch every third of the radius and at least
 * every half cell. A dot takes six touches, so it is as strong as a line, and costs as
 * one unit. Each touch takes from the load, unless the brush never `dries`.
 * No cell in the margin of the canvas `within` takes paint or gives it. Answers the brush at b.
 * `before` holds the tiles as they were before the whole stroke, for its
 * opacity: by default the patch, when the patch holds that stroke alone.
 * With an engine, the GPU lays the touches and keeps the brush: the answer
 * holds the load the touches spent, and `settled` reads the brush back. With `moist`, it
 * smudges the dry lines too. */
let stroke = (paper: t, kept: patch, brush: brush, a: spot, b: spot, ~radii, ~nib=Nib.round, ~opacity, ~mode=0, ~model: Tune.model=Tune.model, ~dries=true, ~moist=false, ~within=?, ~before=kept) => {
  let {shape, fill, pick, rim} = model
  let units = Math.hypot(b.x -. a.x, b.y -. a.y)
  // A wide brush spends less of its load for the same way.
  // A still pen spends as slowly at each width, so a rest finds a full brush full.
  let costAt = (count, t) => {
    let radius = mix(Pair.first(radii), Pair.second(radii), t)
    !dries ? 0. : units > 0. ? units /. Int.toFloat(count) /. Tune.lengthOf(model, ~radius) : 1. /. Int.toFloat(count) /. (0.6 *. model.long)
  }
  let (first, last) = (radiusOf(paper, Pair.first(radii)), radiusOf(paper, Pair.second(radii)))
  let (a, b) = (inCells(paper, a), inCells(paper, b))
  let within = within->Option.map(sheetInCells(paper, _))
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let step = Math.max(0.5, Math.min(first, last) *. Nib.spacing(nib, model.spacing))
  let count = length > 0. ? Math.ceil(length /. step)->Float.toInt : 6
  let front = length > 0. ? 2. /. length : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  let way: option<spot> = length > 0. ? Some({x: (b.x -. a.x) /. length, y: (b.y -. a.y) /. length}) : None
  let axis = ref(brush.axis)
  if moist {
    moistens(paper, kept, a, b, ~reach=Math.max(first, last) *. nib.reach +. 2., ~opacity, ~before)
  }
  switch paper.engine.contents {
  | None => {
      let brush = ref(brush)
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = mix(first, last, t)
        let from = at(Int.toFloat(k - 1) /. Int.toFloat(count))
        axis := axisAfter(axis.contents, from, at(t), ~radius)
        brush := dab(paper, kept, brush.contents, at(t), ~radius, ~nib, ~way?, ~axis=?(way == None ? None : axis.contents), ~ahead=at(t +. front *. (radius +. 1.)), ~from, ~cost=costAt(count, t), ~opacity, ~mode, ~model, ~moist, ~within?, ~before)
      }
      {...brush.contents, axis: ?axis.contents}
    }
  | Some(engine) => {
      switch engine.held {
      | Some(held) if same(held, brush) => ()
      | _ => engine.sends(brush)
      }
      let within = within->Option.getOr(everywhere)
      let touches = []
      let spent = ref(0.)
      for k in 1 to count {
        spent := spent.contents +. costAt(count, Int.toFloat(k) /. Int.toFloat(count))
      }
      let left = Math.max(0., brush.load -. spent.contents)
      // A full brush reads the paint under its center only.
      let laned = model.smudges || left < Tune.mixed
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = mix(first, last, t)
        let p = at(t)
        let from = at(Int.toFloat(k - 1) /. Int.toFloat(count))
        axis := axisAfter(axis.contents, from, p, ~radius)
        let line = way == None ? None : axis.contents
        let far = radius *. nib.reach
        let wide = laned ? far +. 3. : 0.
        // The brush reads around its center, and in the canvas for what lies in the margin.
        let first: spot = {x: p.x -. wide, y: p.y -. wide}
        let last: spot = {x: p.x +. wide, y: p.y +. wide}
        let {left, top, right, bottom, margin} = within
        let near =
          first.x < right +. margin && last.x > left -. margin && first.y < bottom +. margin && last.y > top -. margin
        let first: spot = near ? {x: Math.min(first.x, right -. 1.), y: Math.min(first.y, bottom -. 1.)} : first
        let last: spot = near ? {x: Math.max(last.x, left), y: Math.max(last.y, top)} : last
        let tiles = gpuUnder(paper, engine, floor(first.x), floor(first.y), floor(last.x), floor(last.y), ~before)
        let parts = gpuParts(
          paper,
          engine,
          kept,
          floor(Math.min(p.x, from.x) -. far) - 1,
          floor(Math.min(p.y, from.y) -. far) - 1,
          Math.ceil(Math.max(p.x, from.x) +. far)->Float.toInt + 1,
          Math.ceil(Math.max(p.y, from.y) +. far)->Float.toInt + 1,
          ~before,
        )
        touches->Array.push({parts, p, from, radius, cost: costAt(count, t), opacity, mode, shape, fill, pick, rim, nib, smudges: model.smudges, grained: model.grained, within, axis: line, tiles, laned, moist})
      }
      engine.dabs(touches)
      let answer = {...brush, load: left, axis: ?axis.contents}
      engine.held = Some(answer)
      answer
    }
  }
}

/** The brush to show while a stroke paints: with an engine, the last
 * glimpse of the GPU's brush, which takes paint from the paper; the brush
 * that `stroke` answers only spends its load. */
let glimpsed = (paper: t, brush: brush) =>
  switch paper.engine.contents {
  | Some(engine) =>
    switch engine.held {
    | Some(held) if same(held, brush) => engine.peeks()->Option.getOr(brush)
    | _ => brush
    }
  | None => gathered(brush)
  }

/** The brush after a stroke, as the GPU holds it. Its lanes become one color,
 * and the next stroke starts with it. */
let settles = (paper: t, brush: brush) =>
  switch paper.engine.contents {
  | Some(engine) =>
    switch engine.held {
    | Some(held) if same(held, brush) => {
        let exact = engine.brush()
        engine.held = None
        exact
      }
    | _ => gathered(brush)
    }
  | None => gathered(brush)
  }

/** A brush with less paint than this in what it holds is clean at the lift. */
let clean = 0.05

/** The brush as it is after a stroke: with an engine, as the GPU holds it. A
 * brush that lost its paint to transparent is empty. */
let settled = (paper: t, brush: brush) =>
  switch settles(paper, brush) {
  | {amount} if amount < clean => {color: None, load: 0.}
  | brush => brush
  }

/** The dry lines of a cell keep this share of what they had before the
 * stroke, if they show more. Rounded down, so a faint one goes. */
let fades = (dry: option<lines>, old: option<lines>, index, left) =>
  dry->Option.forEach(({pixels}) => {
    let before = old->Option.mapOr(pixels, old => old.pixels)
    for k in 0 to 3 {
      let at = 4 * index + k
      let faded = Math.floor(Int.toFloat(before->byte(at)) *. left +. 0.001)->Float.toInt
      pixels->setByte(at, Math.Int.min(pixels->byte(at), faded))
    }
  })

/** The eraser from a to b, in its band of this width, in pad units. At 100%, the cells
 * whose center is in it go bare: the band is at least one cell wide on each
 * side. Under it, a cell keeps a share of the paint it had in `before`, the
 * paper before the stroke, so a stroke takes off its opacity at most, however
 * often it comes back, and a second stroke takes more (Anna, 2026-12-26). The
 * edge gets softer as the opacity goes down: see `Tune.erases`. */
let wipe = (paper: t, kept: patch, a: spot, b: spot, ~width, ~opacity=1., ~before=kept) => {
  let radius = Math.max(width *. Int.toFloat(paper.scale.contents) /. 2., 1.)
  let (a, b) = (inCells(paper, a), inCells(paper, b))
  let reach = opacity < 1. ? radius +. Tune.eraserRim : radius
  switch paper.engine.contents {
  | Some(engine) => {
      let parts = gpuParts(
        paper,
        engine,
        kept,
        floor(Math.min(a.x, b.x) -. reach),
        floor(Math.min(a.y, b.y) -. reach),
        Math.ceil(Math.max(a.x, b.x) +. reach)->Float.toInt,
        Math.ceil(Math.max(a.y, b.y) +. reach)->Float.toInt,
        ~existing=true,
        ~before,
      )
      engine.wipes({parts, a, b, reach: radius, opacity})
    }
  | None =>
    for cy in floor(Math.min(a.y, b.y) -. reach) to Math.ceil(Math.max(a.y, b.y) +. reach)->Float.toInt {
      for cx in floor(Math.min(a.x, b.x) -. reach) to Math.ceil(Math.max(a.x, b.x) +. reach)->Float.toInt {
        let middle: spot = {x: Int.toFloat(cx) +. 0.5, y: Int.toFloat(cy) +. 0.5}
        let there = cellAt(paper, cx, cy)->Option.mapOr(false, ((tile, index)) => amountOf(tile, index) > 0. || dried(tile, index))
        let far = there ? Board.toSegment(middle, a, b) : infinity
        if opacity >= 1. {
          if far <= radius {
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            empties(tile, index)
          }
        } else if there {
          let left = 1. -. Tune.erases(~opacity, ~dpx=Math.max(0., far -. 0.5), ~radius)
          if left < 1. {
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            let old = tileBefore(before, tile)
            let amount = Math.min(amountOf(tile, index), beforeAt(paper, before, cx, cy)->Pair.second *. left)
            fades(tile.dry, old->Option.flatMap(old => old.dry), index, left)
            tile.cells->setFloat(4 * index + 3, amount < trace ? 0. : amount)
            changes(tile)
          }
        }
      }
    }
  }
}

/** The fill on wet paper (Anna, 2026-12-22): the shape inside `outline`
 * takes the brush's paint, one touch of the board's rule over each cell, as
 * the center of a touch lays it: a full brush covers, a brush with less
 * paint mixes, and the mixing mode applies. Each cell takes the share of it
 * that the shape covers, by its rows and two lines in each, so the edge is
 * smooth. On the CPU; with an engine, the tiles come back from the GPU and
 * go there again. The brush stays as it is. */
let fills = (paper: t, kept: patch, outline: array<spot>, brush: brush, ~opacity, ~mode=0, ~model: Tune.model=Tune.model, ~within=?, ~before=kept) =>
  switch (brush.color, outline->Array.length >= 3) {
  | (Some(paint), true) => {
      let outline = outline->Array.map(inCells(paper, _))
      let within = within->Option.map(sheetInCells(paper, _))
      let xs = outline->Array.map(p => p.x)
      let ys = outline->Array.map(p => p.y)
      let x0 = floor(Math.minMany(xs))
      let y0 = floor(Math.minMany(ys))
      let x1 = Math.ceil(Math.maxMany(xs))->Float.toInt
      let y1 = Math.ceil(Math.maxMany(ys))->Float.toInt
      let w = x1 - x0 + 1
      let h = y1 - y0 + 1
      let cover = Float32Array.fromLength(w * h)
      let count = outline->Array.length
      for row in 0 to h - 1 {
        [0.25, 0.75]->Array.forEach(part => {
          let sy = Int.toFloat(y0 + row) +. part
          let crossings = []
          for k in 0 to count - 1 {
            let a = outline->Array.getUnsafe(k)
            let b = outline->Array.getUnsafe(mod(k + 1, count))
            if (a.y <= sy && sy < b.y) || (b.y <= sy && sy < a.y) {
              crossings->Array.push(a.x +. (sy -. a.y) /. (b.y -. a.y) *. (b.x -. a.x))
            }
          }
          crossings->Array.sort((a, b) => a -. b)
          let pairs = crossings->Array.length / 2
          for k in 0 to pairs - 1 {
            let left = crossings->Array.getUnsafe(2 * k)
            let right = crossings->Array.getUnsafe(2 * k + 1)
            for cx in Math.Int.max(floor(left), x0) to Math.Int.min(floor(right), x1) {
              let overlap = Math.min(right, Int.toFloat(cx + 1)) -. Math.max(left, Int.toFloat(cx))
              if overlap > 0. {
                let index = row * w + (cx - x0)
                cover->setFloat(index, cover->float(index) +. overlap *. 0.5)
              }
            }
          }
        })
      }
      // The tiles on the GPU come back to the CPU first.
      let touched = Dict.make()
      let of_ = value => floor(Int.toFloat(value) /. Int.toFloat(wideOf(paper.scale.contents)))
      for row in of_(y0) to of_(y1) {
        for column in of_(x0) to of_(x1) {
          paper.tiles->Dict.get(keyOf(column, row))->Option.forEach(tile => cpu(tile))
        }
      }
      let inside = (cx, cy) =>
        !(within->Option.mapOr(false, isBare(cx, cy, _)))
      let {shape, fill} = model
      let load = brush.load
      let lays = Tune.lays(~shape, ~fill, ~load, ~d=0.)
      for row in 0 to h - 1 {
        for column in 0 to w - 1 {
          let c = Math.min(1., cover->float(row * w + column))
          let (cx, cy) = (x0 + column, y0 + row)
          if c > 0.001 && inside(cx, cy) && takesCell(paper, cx, cy) {
            let had = amountAt(paper, cx, cy)
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            touched->Dict.set(keyOf(tile.column, tile.row), tile)
            let share = Mix.share(mode, ~x=Int.toFloat(cx), ~y=Int.toFloat(cy))
            let k = had >= trace ? lays *. c *. opacity *. share : 0.
            let fresh = (1. -. had) *. c *. opacity *. share
            let amount = had +. fresh
            let weight = amount > 0. ? Math.min(1., (fresh +. had *. k) /. amount) : 0.
            let old = beforeAt(paper, before, cx, cy)
            let paint = mode == 0 || old->Pair.second < trace ? paint : Mix.target(mode, ~under=old->Pair.first, ~paint)
            let current = colorOf(tile, index)
            let mixed = had < trace ? paint : Board.blend(current, paint, weight)
            let (mixed, amount) = capped(mixed, amount, ~had, ~paint, ~old, ~opacity, ~mode, ~current)
            if tile.dry != None {
              hides(tile, index, weight *. amount, ~old=?tileBefore(before, tile), ~opacity)
            }
            sets(tile, index, mixed, amount)
          }
        }
      }
      // The tiles on the GPU take their new cells.
      touched->Dict.forEach(tile =>
        switch tile.gpu {
        | Some(gpu) => {
            gpu.engine.writes(gpu.handle, tile.cells, tile.dry)
            gpu.stale = false
          }
        | None => ()
        }
      )
      brush
    }
  | _ => brush
  }

/** Puts back the tiles of a patch, and answers the tiles it replaced. */
let swaps = (paper: t, patch: patch): patch => {
  let replaced = Dict.make()
  patch->Dict.forEachWithKey((tile, key) => {
    replaced->Dict.set(key, paper.tiles->Dict.get(key))
    switch tile {
    | Some(tile) => paper.tiles->Dict.set(key, tile)
    | None => paper.tiles->Dict.delete(key)
    }
  })
  replaced
}

/** The bytes of a tile that a patch copied, with its dry lines: on the GPU, its
 * textures. */
let bytesOf = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => gpu.engine.bytes(gpu.handle)
  | None => Int.toFloat(countOf(tile.scale) * (tile.dry == None ? 4 : 5))
  }

/** The bytes that a patch keeps: a tile the change made keeps none. */
let weightOf = (patch: patch) =>
  patch->Dict.valuesToArray->Array.reduce(0., (sum, tile) => sum +. tile->Option.mapOr(0., bytesOf))


/** The tiles that a picture changed go to the GPU again. */
let sendsAgain = (touched: Dict.t<tile>) =>
  touched->Dict.forEach(tile => {
    tile.gpu->Option.forEach(gpu => gpu.engine.writes(gpu.handle, tile.cells, tile.dry))
    changes(tile)
  })

/** Each cell of the box takes the color of its pixel in the picture. The
 * picture replaces the paint of its box. A picture on the GPU soaks there, with
 * the engine. */
let soaksHere = (paper: t, kept: patch, raster: raster) => {
  let scale = paper.scale.contents
  let wide = raster.columns * scale
  let touched = Dict.make()
  for cy in 0 to raster.rows * scale - 1 {
    for cx in 0 to wide - 1 {
      let (tile, index) = writable(paper, kept, raster.x * scale + cx, raster.y * scale + cy)
      cpu(tile)
      touched->Dict.set(keyOf(tile.column, tile.row), tile)
      let at = k => raster.pixels->byte(4 * (cy * wide + cx) + k)
      let alpha = at(3)
      let amount = Int.toFloat(alpha) /. 255.
      if amount < trace {
        for k in 0 to 3 {
          tile.cells->setFloat(4 * index + k, 0.)
        }
      } else {
        let unmultiplied = k => Math.Int.min(255, at(k) * 255 / alpha)
        let color = Color.ofBytes(unmultiplied(0), unmultiplied(1), unmultiplied(2))
        tile.cells->setFloat(4 * index, color.l)
        tile.cells->setFloat(4 * index + 1, color.c)
        tile.cells->setFloat(4 * index + 2, color.h)
        tile.cells->setFloat(4 * index + 3, amount)
      }
    }
  }
  sendsAgain(touched)
}

/** The dry lines of a tile: made clear when it has none. */
let drawn = (tile: tile) =>
  switch tile.dry {
  | Some({pixels}) => pixels
  | None => {
      let pixels = Uint8Array.fromLength(countOf(tile.scale))
      tile.dry = Some({pixels: pixels})
      pixels
    }
  }

/** The dry lines of a picture go over those of the tiles, or its paint
 * covers them. The paint of the cells stays as it is. */
let driesHere = (paper: t, kept: patch, raster: raster, lays: lays) => {
  let scale = paper.scale.contents
  let wide = raster.columns * scale
  let touched = Dict.make()
  for cy in 0 to raster.rows * scale - 1 {
    for cx in 0 to wide - 1 {
      let (x, y) = (raster.x * scale + cx, raster.y * scale + cy)
      if lays == Dry || cellAt(paper, x, y)->Option.mapOr(false, ((tile, _)) => tile.dry != None) {
        let (tile, index) = writable(paper, kept, x, y)
        cpu(tile)
        let pixels = drawn(tile)
        touched->Dict.set(keyOf(tile.column, tile.row), tile)
        let from = 4 * (cy * wide + cx)
        let left = 255 - raster.pixels->byte(from + 3)
        if left < 255 {
          for k in 0 to 3 {
            let over = lays == Dry ? raster.pixels->byte(from + k) : 0
            pixels->setByte(4 * index + k, Math.Int.min(255, over + (pixels->byte(4 * index + k) * left + 127) / 255))
          }
        }
      }
    }
  }
  sendsAgain(touched)
}

let soaks = (paper: t, kept: patch, raster: raster) =>
  switch (paper.engine.contents, raster.picture) {
  | (Some(engine), Some(_)) => {
      let scale = paper.scale.contents
      let parts = gpuParts(
        paper,
        engine,
        kept,
        raster.x * scale,
        raster.y * scale,
        (raster.x + raster.columns) * scale - 1,
        (raster.y + raster.rows) * scale - 1,
        ~existing=raster.lays == Some(Hides),
        // The pad chose the lines that have room: no picture is cut.
        ~limited=false,
      )
      // The tiles know that they have dry lines; the pixels are on the GPU.
      if raster.lays == Some(Dry) {
        parts->Array.forEach(part =>
          paper.tiles
          ->Dict.get(keyOf(part.column, part.row))
          ->Option.forEach(tile =>
            if tile.dry == None {
              tile.dry = Some({pixels: Uint8Array.fromLength(0)})
            }
          )
        )
      }
      engine.soaks(parts, raster)
    }
  | _ =>
    switch raster.lays {
    | None => soaksHere(paper, kept, raster)
    | Some(lays) => driesHere(paper, kept, raster, lays)
    }
  }

/** A tile at another scale: each cell from the nearest one. */
let sharpened = (tile: tile, scale): tile =>
  if tile.scale == scale {
    tile
  } else {
    cpu(tile)
    let made = tileMade(tile.column, tile.row, ~scale)
    let (wide, old) = (wideOf(scale), wideOf(tile.scale))
    let dry = tile.dry->Option.map(({pixels}) => (pixels, drawn(made)))
    for y in 0 to wide - 1 {
      for x in 0 to wide - 1 {
        let from = 4 * (y * tile.scale / scale * old + x * tile.scale / scale)
        let to = 4 * (y * wide + x)
        for k in 0 to 3 {
          made.cells->setFloat(to + k, tile.cells->float(from + k))
          dry->Option.forEach(((pixels, into)) => into->setByte(to + k, pixels->byte(from + k)))
        }
      }
    }
    made
  }

/** The paper goes to another scale, with its paint. */
let rescales = (paper: t, scale) =>
  if paper.scale.contents != scale {
    paper.scale := scale
    paper.tiles->Dict.toArray->Array.forEach(((key, tile)) => paper.tiles->Dict.set(key, sharpened(tile, scale)))
  }

/** A bare paper takes the tiles of another one, and its scale. The paint of a
 * paper with one cell for a unit comes from before 2026-12-29: it takes the scale of
 * this paper, so that a brush draws as sharp on it. */
let opens = (paper: t, given: t) => {
  if given.scale.contents > 1 && given.tiles->Dict.keysToArray != [] {
    paper.scale := given.scale.contents
  }
  given.tiles->Dict.forEachWithKey((tile, key) => paper.tiles->Dict.set(key, sharpened(tile, paper.scale.contents)))
}

/** The paint of `from` goes over that of `to`, moved down by `dy` whole units:
 * only its rows from `top` to `bottom`, the last one out. A cell with paint takes the
 * place of the cell under it. No byte of the paint changes, so a file can move its
 * paint back. The two take the finer scale; a bare `to` takes that of `from`. `to` is
 * a paper of its own, with no view. */
let lays = (to: t, from: t, ~top=?, ~bottom=?, ~dy=0) => {
  if to.tiles->Dict.keysToArray == [] {
    to.scale := from.scale.contents
  } else {
    rescales(to, Math.Int.max(to.scale.contents, from.scale.contents))
  }
  let scale = to.scale.contents
  let wide = wideOf(scale)
  let dy = dy * scale
  from.tiles->Dict.forEach(tile => {
    let first = tile.row * wide
    let start = Math.Int.max(first, top->Option.mapOr(first, top => top * scale))
    let last = Math.Int.min(first + wide, bottom->Option.mapOr(first + wide, bottom => bottom * scale)) - 1
    if start <= last {
      cpu(tile)
      let tile = sharpened(tile, scale)
      // The rows go to one tile, or to two.
      let of_ = value => floor(Int.toFloat(value) /. Int.toFloat(wide))
      for row in of_(start + dy) to of_(last + dy) {
        let key = keyOf(tile.column, row)
        let into = to.tiles->Dict.get(key)->Option.getOr(tileMade(tile.column, row, ~scale))
        cpu(into)
        let found = ref(false)
        for cy in Math.Int.max(start, row * wide - dy) to Math.Int.min(last, (row + 1) * wide - dy - 1) {
          for x in 0 to wide - 1 {
            let index = (cy - first) * wide + x
            let at = (cy + dy - row * wide) * wide + x
            if amountOf(tile, index) > 0. {
              found := true
              for k in 0 to 3 {
                into.cells->setFloat(4 * at + k, tile.cells->float(4 * index + k))
              }
            }
            if dried(tile, index) {
              found := true
              tile.dry->Option.forEach(({pixels}) => {
                let onto = drawn(into)
                for k in 0 to 3 {
                  onto->setByte(4 * at + k, pixels->byte(4 * index + k))
                }
              })
            }
          }
        }
        if found.contents {
          changes(into)
          to.tiles->Dict.set(key, into)
        }
      }
    }
  })
}

/** Every tile goes. */
let clears = (paper: t) => paper.tiles->Dict.keysToArray->Array.forEach(key => paper.tiles->Dict.delete(key))

let painted = (tile: tile) => {
  cpu(tile)
  let found = ref(false)
  let index = ref(0)
  let count = countOf(tile.scale) / 4
  while !found.contents && index.contents < count {
    found := amountOf(tile, index.contents) > 0. || dried(tile, index.contents)
    index := index.contents + 1
  }
  rests(tile)
  found.contents
}

/** The tiles of a change that it left with no paint go, their pictures
 * with them, so they cost nothing (Anna, 2026-12-23: the eraser frees the
 * tiles it empties). The patch keeps them as they were, for undo. */
let dropsBare = (paper: t, kept: patch) =>
  kept
  ->Dict.keysToArray
  ->Array.forEach(key =>
    switch paper.tiles->Dict.get(key) {
    | Some(tile) if !painted(tile) => paper.tiles->Dict.delete(key)
    | _ => ()
    }
  )

let isBare = (paper: t) => !(paper.tiles->Dict.valuesToArray->Array.some(painted))

/** The box around the paint, in pad units, or none on bare paper. */
let bounds = (paper: t): option<Ink.bounds> =>
  paper.tiles
  ->Dict.valuesToArray
  ->Array.reduce(None, (box: option<Ink.bounds>, tile) => {
    cpu(tile)
    let box = ref(box)
    let wide = wideOf(tile.scale)
    let cell = 1. /. Int.toFloat(tile.scale)
    for index in 0 to wide * wide - 1 {
      if amountOf(tile, index) > 0. || dried(tile, index) {
        let x = Int.toFloat(tile.column * wide + mod(index, wide)) *. cell
        let y = Int.toFloat(tile.row * wide + index / wide) *. cell
        box := Some(
          switch box.contents {
          | Some(b) => {
              left: Math.min(b.left, x),
              top: Math.min(b.top, y),
              right: Math.max(b.right, x +. cell),
              bottom: Math.max(b.bottom, y +. cell),
            }
          | None => {left: x, top: y, right: x +. cell, bottom: y +. cell}
          },
        )
      }
    }
    rests(tile)
    box.contents
  })

// The paint as text: each tile with paint as "column,row,base64", apart by
// spaces, and with ",scale" at its end for more than one cell for a unit. A painted cell takes four bytes: its lightness, its chroma over
// 0.4, its hue over 360, and its amount, each from 0 to 255. A run of bare
// cells takes four bytes too: its amount byte is 0, and its first two bytes
// hold the length of the run less one.

let chroma = 0.4

let toByte = value => Math.round(Math.max(0., Math.min(1., value)) *. 255.)->Float.toInt

let tileText = (tile: tile) => {
  cpu(tile)
  let bytes = []
  let index = ref(0)
  let count = countOf(tile.scale) / 4
  while index.contents < count {
    let one = index.contents
    let (color, amount) = flat(tile, one)
    let amount = toByte(amount)
    if amount == 0 {
      let start = one
      while index.contents < count && index.contents - start < 65536 && toByte(flat(tile, index.contents)->Pair.second) == 0 {
        index := index.contents + 1
      }
      let length = index.contents - start - 1
      bytes->Array.pushMany([length / 256, mod(length, 256), 0, 0])
    } else {
      bytes->Array.pushMany([toByte(color.l), toByte(color.c /. chroma), toByte(color.h /. 360.), amount])
      index := index.contents + 1
    }
  }
  rests(tile)
  let scale = tile.scale == 1 ? "" : `,${tile.scale->Int.toString}`
  `${tile.column->Int.toString},${tile.row->Int.toString},${Board.toBase64(bytes)}${scale}`
}

let encode = (paper: t) =>
  paper.tiles
  ->Dict.valuesToArray
  ->Array.filter(painted)
  ->Array.map(tileText)
  ->Array.join(" ")

let tileOfText = (text: string) =>
  switch text->String.split(",") {
  | [column, row, data] | [column, row, data, _] =>
    switch (Int.fromString(column), Int.fromString(row), text->String.split(",")->Array.get(3)->Option.mapOr(Some(1), text => Int.fromString(text))) {
    | (Some(column), Some(row), Some(scale)) if scale >= 1 && scale <= 3 => {
        let bytes = try Board.ofBase64(data) catch {
        | _ => []
        }
        let tile = tileMade(column, row, ~scale)
        let count = countOf(scale) / 4
        let index = ref(0)
        let read = ref(0)
        while read.contents + 3 < bytes->Array.length && index.contents < count {
          let at = k => bytes->Array.getUnsafe(read.contents + k)
          if at(3) == 0 {
            index := index.contents + at(0) * 256 + at(1) + 1
          } else {
            let color: Color.t = {
              l: Int.toFloat(at(0)) /. 255.,
              c: Int.toFloat(at(1)) /. 255. *. chroma,
              h: Int.toFloat(at(2)) /. 255. *. 360.,
            }
            sets(tile, index.contents, color, Int.toFloat(at(3)) /. 255.)
            index := index.contents + 1
          }
          read := read.contents + 4
        }
        index.contents == count && read.contents == bytes->Array.length ? Some(tile) : None
      }
    | _ => None
    }
  | _ => None
  }

/** A paper from its text. A tile that does not read is bare. */
let decode = (text: string) => {
  let tiles = text->String.split(" ")->Array.filterMap(tileOfText)
  let scale = tiles->Array.reduce(1, (most, tile) => Math.Int.max(most, tile.scale))
  let paper = make(~scale)
  tiles->Array.forEach(tile => paper.tiles->Dict.set(keyOf(tile.column, tile.row), sharpened(tile, scale)))
  paper
}
