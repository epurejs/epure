// Wet paper: paint under the ink, in square cells of one pad unit. The cells
// come in tiles of `size` by `size`, made where the brush first lays paint.
// Each cell holds a color in OKLCH and an amount, from 0 for bare paper to 1.
//
// The brush has a color and a load: it is the brush of the board, with its
// rules. Each touch lays paint from the load and mixes it into the paint that
// is there. A brush with a load of a half or more keeps its pure color: it
// takes none of the paint under its center. Under a half, it takes more and
// more of it. At its end, the paint gets thin. An empty brush lays nothing on
// bare paper and only mixes the paint it crosses. A brush with no color takes
// the color of the first paint under it.
//
// With the finger, the switch to wet soaks the ink: a picture of the page at
// the sharpness of the screen. Each cell takes the mean of its pixels, so a
// brush can mix it, and shows the picture's pixels until a brush touches it.
//
// The rules here run on the CPU, and the scenarios check them. A view may
// give the paper an `engine` that runs the same rules on the GPU: each tile
// is then a texture, the brush lives there during a stroke, and the cells
// come back to the CPU only when something reads them.

type spot = Gesture.spot

/** The cells on a side of a tile. */
let size = 256

let side = Int.toFloat(size)

/** The pad units of strokes that empty a full brush. */
let dry = 1500.

/** A paper with less paint than this is bare, and a brush with less load
 * than this is empty. */
let trace = 0.004

/** The brush takes the color under its center only from this amount. */
let thick = 0.02

type brush = Board.brush = {color: option<Color.t>, load: float}

/** The picture that a soak gave a tile: `scale` pixels on a side of a
 * cell, in rows from the top, their colors multiplied by their alpha. */
type crisp = {scale: int, mutable pixels: Uint8Array.t}

/** A tile on the GPU, as the engine knows it, or a picture there. */
type handle

/** A picture of a box of whole cells, from the cell (x, y), `columns` by
 * `rows` cells, with `scale` pixels on a side of a cell: its pixels in rows
 * from the top, their colors multiplied by their alpha. A view with an
 * engine gives the picture on the GPU, and no pixels. */
type raster = {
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
 * cells under its center and ahead of it, with their tiles, if any. Each
 * also has its tile as it was before the stroke: none when it was bare. */
type part = {handle: handle, before: option<handle>, column: int, row: int, x0: int, y0: int, x1: int, y1: int}

type cell = {held: option<handle>, before: option<handle>, x: int, y: int, cx: int, cy: int}

type dab = {
  parts: array<part>,
  p: spot,
  radius: float,
  cost: float,
  opacity: float,
  within: Ink.bounds,
  center: cell,
  ahead: cell,
}

type wipe = {parts: array<part>, a: spot, b: spot, reach: float}

/** The GPU side of the paper, given by a view. `brush` reads back the brush
 * that the GPU holds; `sends` gives it one. `reads` fills the cells and the
 * picture from a tile; `writes` sends them. `texel` reads one cell: its
 * four floats. */
type rec engine = {
  makes: (~scale: option<int>) => handle,
  copies: handle => handle,
  reads: (handle, Float32Array.t, option<crisp>) => unit,
  writes: (handle, Float32Array.t, option<crisp>) => unit,
  texel: (handle, int, int) => array<float>,
  bytes: handle => float,
  sends: brush => unit,
  brush: unit => brush,
  /** The touches of a piece of a stroke, in their order. */
  dabs: array<dab> => unit,
  wipes: wipe => unit,
  /** A picture on the GPU soaks into these parts of tiles. */
  soaks: (array<part>, raster) => unit,
  /** The brush that the last stroke answered: the GPU holds it. */
  mutable held: option<brush>,
}

/** A tile on the GPU: `stale` while its cells on the CPU are older. */
and gpu = {engine: engine, handle: handle, mutable stale: bool}

/** `cells` holds four floats for each cell, in rows: the lightness, the
 * chroma, the hue and the amount. `version` changes with each change of the
 * tile, so a view sends only the tiles that changed. A soaked cell shows its
 * `crisp` pixels until a brush touches it. A tile on the GPU keeps its
 * cells there, and empty `cells` until it reads them back. */
type tile = {
  column: int,
  row: int,
  mutable cells: Float32Array.t,
  mutable crisp: option<crisp>,
  mutable version: int,
  mutable gpu: option<gpu>,
}

/** The tiles by key: "column,row". */
/** The engine sits in a ref: a host may freeze the paper. */
type t = {tiles: Dict.t<tile>, engine: ref<option<engine>>}

/** The tiles as they were before a change, by key: none for a tile the
 * change made. */
type patch = Dict.t<option<tile>>

@get_index external float: (Float32Array.t, int) => float = ""
@set_index external setFloat: (Float32Array.t, int, float) => unit = ""
@get_index external byte: (Uint8Array.t, int) => int = ""
@set_index external setByte: (Uint8Array.t, int, int) => unit = ""
@send external copyFloats: Float32Array.t => Float32Array.t = "slice"
@send external copyBytes: Uint8Array.t => Uint8Array.t = "slice"

let make = (): t => {tiles: Dict.make(), engine: ref(None)}

let versions = ref(0)

let changes = (tile: tile) => {
  versions := versions.contents + 1
  tile.version = versions.contents
}

let keyOf = (column, row) => `${column->Int.toString},${row->Int.toString}`

let tileMade = (column, row) => {
  let tile = {
    column,
    row,
    cells: Float32Array.fromLength(size * size * 4),
    crisp: None,
    version: 0,
    gpu: None,
  }
  changes(tile)
  tile
}

let cellCount = size * size * 4

/** The cells of a tile on the CPU, read back from the GPU when they are
 * older there. */
let cpu = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) if gpu.stale => {
      if tile.cells->TypedArray.length != cellCount {
        tile.cells = Float32Array.fromLength(cellCount)
      }
      tile.crisp->Option.forEach(crisp => {
        let length = size * crisp.scale * size * crisp.scale * 4
        if crisp.pixels->TypedArray.length != length {
          crisp.pixels = Uint8Array.fromLength(length)
        }
      })
      gpu.engine.reads(gpu.handle, tile.cells, tile.crisp)
      gpu.stale = false
    }
  | _ => ()
  }

/** The tile on the GPU of this engine: sent there when it is not yet. */
let gpuOf = (engine: engine, tile: tile) =>
  switch tile.gpu {
  | Some(gpu) if gpu.engine === engine => gpu
  | _ => {
      cpu(tile)
      let handle = engine.makes(~scale=tile.crisp->Option.map(crisp => crisp.scale))
      engine.writes(handle, tile.cells, tile.crisp)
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
        if gpu.stale || tile.cells->TypedArray.length != cellCount {
          tile.cells = Float32Array.fromLength(cellCount)
        }
        tile.gpu = None
        changes(tile)
      }
    | None => ()
    }
  )
  paper.engine := None
}

/** A copy of a tile: on the GPU, a copy of its textures, with its cells
 * read back only when something asks for them. */
let copy = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => {
      ...tile,
      cells: gpu.stale ? Float32Array.fromLength(0) : copyFloats(tile.cells),
      crisp: tile.crisp->Option.map(crisp => {...crisp, pixels: copyBytes(crisp.pixels)}),
      gpu: Some({...gpu, handle: gpu.engine.copies(gpu.handle)}),
    }
  | None => {
      ...tile,
      cells: copyFloats(tile.cells),
      crisp: tile.crisp->Option.map(crisp => {...crisp, pixels: copyBytes(crisp.pixels)}),
    }
  }

let floor = value => Math.floor(value)->Float.toInt

/** The key, column and row of the tile of a cell, and the cell's index in it. */
let place = (cx, cy) => {
  let column = floor(Int.toFloat(cx) /. side)
  let row = floor(Int.toFloat(cy) /. side)
  (keyOf(column, row), (cy - row * size) * size + cx - column * size, column, row)
}

let colorOf = (tile: tile, index): Color.t => {
  l: tile.cells->float(4 * index),
  c: tile.cells->float(4 * index + 1),
  h: tile.cells->float(4 * index + 2),
}

let amountOf = (tile: tile, index) => tile.cells->float(4 * index + 3)

let cellAt = (paper: t, cx, cy) => {
  let (key, index, _, _) = place(cx, cy)
  paper.tiles->Dict.get(key)->Option.map(tile => (tile, index))
}

let amountAt = (paper: t, cx, cy) => cellAt(paper, cx, cy)->Option.mapOr(0., ((tile, index)) => amountOf(tile, index))

/** The paint at a point: its color and its amount, or none on bare paper.
 * A tile on the GPU gives the one cell. */
let at = (paper: t, p: spot) =>
  switch cellAt(paper, floor(p.x), floor(p.y)) {
  | Some(({gpu: Some(gpu)}, index)) if gpu.stale =>
    switch gpu.engine.texel(gpu.handle, mod(index, size), index / size) {
    | [l, c, h, amount] if amount > 0. => Some(({l, c, h}: Color.t), amount)
    | _ => None
    }
  | Some((tile, index)) if amountOf(tile, index) > 0. => Some((colorOf(tile, index), amountOf(tile, index)))
  | _ => None
  }

/** A soaked cell that no brush touched yet: its picture has a pixel. */
let crisped = (tile: tile, index) =>
  tile.crisp->Option.mapOr(false, ({scale, pixels}) => {
    let wide = size * scale
    let x = mod(index, size) * scale
    let y = index / size * scale
    let found = ref(false)
    for v in 0 to scale - 1 {
      for u in 0 to 4 * scale - 1 {
        if pixels->byte(4 * ((y + v) * wide + x) + u) != 0 {
          found := true
        }
      }
    }
    found.contents
  })

/** The bytes that a cell shows: its color in sRGB, fitted, with its amount
 * as alpha, multiplied in, and nothing while its picture shows. The view's
 * shader draws the same. */
let screenBytes = (tile: tile, index) => {
  let amount = crisped(tile, index) ? 0. : amountOf(tile, index)
  let shown = Color.shown(colorOf(tile, index))
  let toByte = value => Math.round(value *. 255.)->Float.toInt
  [
    ...Color.linear(shown.l, shown.c, shown.h)->Array.map(value =>
      toByte(Color.toScreen(Math.max(0., Math.min(1., value))) *. amount)
    ),
    toByte(amount),
  ]
}

/** The tile of a cell, ready for a change: the tile is kept in the patch as
 * it was before the first change, and made when the cell has none. A key
 * the patch holds is kept once, also when it holds no tile. */
let writable = (paper: t, kept: patch, cx, cy, ~before=kept) => {
  let (key, index, column, row) = place(cx, cy)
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
      let tile = tileMade(column, row)
      paper.tiles->Dict.set(key, tile)
      (tile, index)
    }
  }
}

/** The pixels of a cell's picture go: the cell shows its own paint. */
let uncrisps = (tile: tile, index) =>
  tile.crisp->Option.forEach(({scale, pixels}) => {
    let wide = size * scale
    let x = mod(index, size) * scale
    let y = index / size * scale
    for v in 0 to scale - 1 {
      for u in 0 to 4 * scale - 1 {
        pixels->setByte(4 * ((y + v) * wide + x) + u, 0)
      }
    }
  })

let sets = (tile: tile, index, color: Color.t, amount) => {
  uncrisps(tile, index)
  tile.cells->setFloat(4 * index, color.l)
  tile.cells->setFloat(4 * index + 1, color.c)
  tile.cells->setFloat(4 * index + 2, color.h)
  tile.cells->setFloat(4 * index + 3, amount)
  changes(tile)
}

let empties = (tile: tile, index) => {
  uncrisps(tile, index)
  for k in 0 to 3 {
    tile.cells->setFloat(4 * index + k, 0.)
  }
  changes(tile)
}

let mix = (a, b, t) => a +. (b -. a) *. t

/** The paint of a cell as it was before the stroke, from the tiles that
 * `before` kept: a cell of a tile it does not hold is as it is now. */
let beforeAt = (paper: t, before: patch, cx, cy) => {
  let (key, index, _, _) = place(cx, cy)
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
 * than the opacity over the paint it had before the stroke, and its color
 * goes toward the paint by at most the opacity. So a tap, or a finger at
 * rest, is as light as the line it shows. */
let capped = (mixed: Color.t, amount, ~had, ~paint, ~old: (Color.t, float), ~opacity) =>
  if opacity >= 1. {
    (mixed, amount)
  } else {
    let (color0, amount0) = old
    let amount = Math.min(amount, Math.max(had, amount0 +. (1. -. amount0) *. opacity))
    let allowed = Board.blend(color0, paint, opacity)
    let mixed = amount0 >= trace && gap(color0, mixed) > gap(color0, allowed) ? allowed : mixed
    (mixed, amount)
  }

/** One touch of the brush at p, of this radius, that spends `cost` of its
 * load, by the rule of the board (Anna, 2026-12-22: the paper kept layers).
 * On paint, a full brush covers the cell, and a brush with less paint mixes
 * into it, the less the farther from the center. On bare paper, it lays its
 * paint whole, out to a radius that gets narrow as the brush runs out. The
 * `opacity` of the line makes each touch lighter: the cell is then one layer
 * of paint, with an amount. The distance runs to the near side of a cell,
 * so the cell under the pen takes the whole touch: a thin brush lays as
 * much paint as a wide one. `ahead` is the place at its front edge.
 * Answers the brush after the touch. Refused: a touch that laid at most 70%
 * over paint, so the paint under it showed through as a layer. */
let dab = (paper: t, kept: patch, brush: brush, p: spot, ~radius, ~ahead=p, ~cost, ~opacity, ~within=?, ~before=kept) => {
  let inside = (cx, cy) =>
    within->Option.mapOr(true, (box: Ink.bounds) => {
      let x = Int.toFloat(cx) +. 0.5
      let y = Int.toFloat(cy) +. 0.5
      x > box.left && x < box.right && y > box.top && y < box.bottom
    })
  let r = Math.max(radius, 0.8)
  let {color, load} = brush
  let pure = Board.cover(load)
  let color = switch (cellAt(paper, floor(p.x), floor(p.y)), color) {
  | (Some((tile, index)), Some(color)) if amountOf(tile, index) > thick && load > 0. =>
    Some(Board.blend(color, colorOf(tile, index), mix(0.3, 0., pure) *. amountOf(tile, index)))
  | (Some((tile, index)), _) if amountOf(tile, index) > thick => Some(colorOf(tile, index))
  | (_, color) => color
  }
  switch color {
  | None => brush
  | Some(paint) => {
      // At its end, the paint gets narrow on bare paper.
      let dry = Math.min(1., load /. 0.2)
      let lays = mix(0.2, 1., pure)
      for cy in floor(p.y -. r) - 1 to Math.ceil(p.y +. r)->Float.toInt + 1 {
        for cx in floor(p.x -. r) - 1 to Math.ceil(p.x +. r)->Float.toInt + 1 {
          let d = Math.max(0., Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) -. 0.5) /. r
          let had = amountAt(paper, cx, cy)
          if d <= 1. && (had >= trace || d < dry) && inside(cx, cy) {
            // The weight of the touch, and the paint over the cell as one
            // layer: its amount, and its color toward the paint by the share
            // of the touch in it.
            let k = (had >= trace ? lays *. mix(1. -. d, 1., pure) : 1.) *. opacity
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            let amount = had +. (1. -. had) *. k
            let mixed = had < trace ? paint : Board.blend(colorOf(tile, index), paint, k /. amount)
            let (mixed, amount) = capped(mixed, amount, ~had, ~paint, ~old=beforeAt(paper, before, cx, cy), ~opacity)
            sets(tile, index, mixed, amount)
          }
        }
      }
      let load = Math.max(0., load -. cost)
      let load =
        amountAt(paper, floor(ahead.x), floor(ahead.y)) > thick
          ? Math.max(load, Math.min(Board.wet, load +. 0.03))
          : load
      {color, load}
    }
  }
}

let everywhere: Ink.bounds = {left: -1e9, top: -1e9, right: 1e9, bottom: 1e9}

/** The tile on the GPU as it was before the stroke, from the tiles that
 * `before` kept: none when it was bare, and `held` when it did not change. */
let beforeOf = (engine: engine, before: patch, key, held) =>
  switch before->Dict.get(key) {
  | Some(Some(tile)) => Some(gpuOf(engine, tile).handle)
  | _ if before->Dict.has(key) => None
  | _ => held
  }

/** The parts of the tiles on the GPU in the cells from (x0, y0) to (x1, y1),
 * inclusive, inside `within`. Each tile is kept in the patch as it was
 * before its first change; a missing one is made, unless `existing`. */
let gpuParts = (paper: t, engine: engine, kept: patch, x0, y0, x1, y1, ~within: Ink.bounds, ~existing=false, ~before=kept) => {
  let x0 = Math.Int.max(x0, floor(within.left) - 1)
  let y0 = Math.Int.max(y0, floor(within.top) - 1)
  let x1 = Math.Int.min(x1, Math.ceil(within.right)->Float.toInt + 1)
  let y1 = Math.Int.min(y1, Math.ceil(within.bottom)->Float.toInt + 1)
  let parts = []
  if x0 <= x1 && y0 <= y1 {
    for row in floor(Int.toFloat(y0) /. side) to floor(Int.toFloat(y1) /. side) {
      for column in floor(Int.toFloat(x0) /. side) to floor(Int.toFloat(x1) /. side) {
        let key = keyOf(column, row)
        let had = paper.tiles->Dict.get(key)
        let tile = switch had {
        | Some(tile) => Some(tile)
        | None if existing => None
        | None => {
            let tile = {
              column,
              row,
              cells: Float32Array.fromLength(0),
              crisp: None,
              version: 0,
              gpu: Some({engine, handle: engine.makes(~scale=None), stale: true}),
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
            x0: Math.Int.max(x0 - column * size, 0),
            y0: Math.Int.max(y0 - row * size, 0),
            x1: Math.Int.min(x1 - column * size, size - 1),
            y1: Math.Int.min(y1 - row * size, size - 1),
          })
        })
      }
    }
  }
  parts
}

/** The cell under a point on the GPU, with its tile if it has one. */
let gpuCell = (paper: t, engine: engine, p: spot, ~before: patch): cell => {
  let (cx, cy) = (floor(p.x), floor(p.y))
  let (key, index, _, _) = place(cx, cy)
  let held = paper.tiles->Dict.get(key)->Option.map(tile => gpuOf(engine, tile).handle)
  {
    held,
    before: beforeOf(engine, before, key, held),
    x: mod(index, size),
    y: index / size,
    cx,
    cy,
  }
}

/** The brush from a to b, its radius going from `radii`'s first to its
 * second, with a touch every third of the radius and at least every half
 * unit. A dot takes six touches, so it is as strong as a line, and costs as
 * one unit. Each touch takes from the load, unless the brush never `dries`.
 * No cell out of the box `within` takes paint. Answers the brush at b.
 * `before` holds the tiles as they were before the whole stroke, for its
 * opacity: by default the patch, when the patch holds that stroke alone.
 * With an engine, the GPU lays the touches and keeps the brush: the answer
 * holds the load the touches spent, and `settled` reads the brush back. */
let stroke = (paper: t, kept: patch, brush: brush, a: spot, b: spot, ~radii, ~opacity, ~dries=true, ~within=?, ~before=kept) => {
  let (first, last) = radii
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let step = Math.max(0.5, Math.min(first, last) /. 3.)
  let count = length > 0. ? Math.ceil(length /. step)->Float.toInt : 6
  let front = length > 0. ? 2. /. length : 0.
  let cost = dries ? Math.max(1., length) /. Int.toFloat(count) /. dry : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  switch paper.engine.contents {
  | None => {
      let brush = ref(brush)
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = mix(first, last, t)
        brush := dab(paper, kept, brush.contents, at(t), ~radius, ~ahead=at(t +. front *. (radius +. 1.)), ~cost, ~opacity, ~within?, ~before)
      }
      brush.contents
    }
  | Some(engine) => {
      switch engine.held {
      | Some(held) if held === brush => ()
      | _ => engine.sends(brush)
      }
      let within = within->Option.getOr(everywhere)
      let touches = []
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = Math.max(mix(first, last, t), 0.8)
        let p = at(t)
        let center = gpuCell(paper, engine, p, ~before)
        let parts = gpuParts(
          paper,
          engine,
          kept,
          floor(p.x -. radius) - 1,
          floor(p.y -. radius) - 1,
          Math.ceil(p.x +. radius)->Float.toInt + 1,
          Math.ceil(p.y +. radius)->Float.toInt + 1,
          ~within,
          ~before,
        )
        let ahead = gpuCell(paper, engine, at(t +. front *. (radius +. 1.)), ~before)
        touches->Array.push({parts, p, radius, cost, opacity, within, center, ahead})
      }
      engine.dabs(touches)
      let answer = {...brush, load: Math.max(0., brush.load -. cost *. Int.toFloat(count))}
      engine.held = Some(answer)
      answer
    }
  }
}

/** The brush as it is after a stroke: with an engine, as the GPU holds it. */
let settled = (paper: t, brush: brush) =>
  switch paper.engine.contents {
  | Some(engine) =>
    switch engine.held {
    | Some(held) if held === brush => {
        let exact = engine.brush()
        engine.held = Some(exact)
        exact
      }
    | _ => brush
    }
  | None => brush
  }

/** The eraser from a to b: the cells whose center is in its band, of this
 * width, go bare. The band is at least one cell wide on each side. */
let wipe = (paper: t, kept: patch, a: spot, b: spot, ~width) => {
  let reach = Math.max(width /. 2., 1.)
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
        ~within=everywhere,
        ~existing=true,
      )
      engine.wipes({parts, a, b, reach})
    }
  | None =>
  for cy in floor(Math.min(a.y, b.y) -. reach) to Math.ceil(Math.max(a.y, b.y) +. reach)->Float.toInt {
    for cx in floor(Math.min(a.x, b.x) -. reach) to Math.ceil(Math.max(a.x, b.x) +. reach)->Float.toInt {
      let middle: spot = {x: Int.toFloat(cx) +. 0.5, y: Int.toFloat(cy) +. 0.5}
      if amountAt(paper, cx, cy) > 0. && Board.toSegment(middle, a, b) <= reach {
        let (tile, index) = writable(paper, kept, cx, cy)
        empties(tile, index)
      }
    }
  }
  }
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

/** The bytes of a tile that a patch copied: four floats for each cell. */
let tileBytes = Int.toFloat(size * size * 16)

/** The bytes of a tile, its picture too: on the GPU, its textures. */
let bytesOf = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => gpu.engine.bytes(gpu.handle)
  | None => tileBytes +. tile.crisp->Option.mapOr(0., crisp => Int.toFloat(crisp.pixels->TypedArray.length))
  }

/** The bytes that a patch keeps: a tile the change made keeps none. */
let weightOf = (patch: patch) =>
  patch->Dict.valuesToArray->Array.reduce(0., (sum, tile) => sum +. tile->Option.mapOr(0., bytesOf))


/** The cells of a picture take its paint: each cell the mean of its pixels,
 * which a brush mixes, and the pixels themselves, which the cell shows
 * until a brush touches it. The picture replaces the paint of its box.
 * A picture on the GPU soaks there, with the engine. */
let soaksHere = (paper: t, kept: patch, raster: raster) => {
  let {scale} = raster
  let wide = raster.columns * scale
  let side = size * scale
  let touched = Dict.make()
  for cy in 0 to raster.rows - 1 {
    for cx in 0 to raster.columns - 1 {
      let (tile, index) = writable(paper, kept, raster.x + cx, raster.y + cy)
      cpu(tile)
      let pixels = switch tile.crisp {
      | Some(crisp) if crisp.scale == scale => crisp.pixels
      | _ => {
          let pixels = Uint8Array.fromLength(side * side * 4)
          tile.crisp = Some({scale, pixels})
          pixels
        }
      }
      touched->Dict.set(keyOf(tile.column, tile.row), tile)
      let (r, g, b, a) = (ref(0), ref(0), ref(0), ref(0))
      let x = mod(index, size) * scale
      let y = index / size * scale
      for v in 0 to scale - 1 {
        for u in 0 to scale - 1 {
          let from = 4 * ((cy * scale + v) * wide + cx * scale + u)
          let to = 4 * ((y + v) * side + x + u)
          for k in 0 to 3 {
            pixels->setByte(to + k, raster.pixels->byte(from + k))
          }
          r := r.contents + raster.pixels->byte(from)
          g := g.contents + raster.pixels->byte(from + 1)
          b := b.contents + raster.pixels->byte(from + 2)
          a := a.contents + raster.pixels->byte(from + 3)
        }
      }
      let amount = Int.toFloat(a.contents) /. Int.toFloat(scale * scale * 255)
      if amount < trace {
        for k in 0 to 3 {
          tile.cells->setFloat(4 * index + k, 0.)
        }
      } else {
        let unmultiplied = channel => Math.Int.min(255, channel * 255 / a.contents)
        let color = Color.ofBytes(unmultiplied(r.contents), unmultiplied(g.contents), unmultiplied(b.contents))
        tile.cells->setFloat(4 * index, color.l)
        tile.cells->setFloat(4 * index + 1, color.c)
        tile.cells->setFloat(4 * index + 2, color.h)
        tile.cells->setFloat(4 * index + 3, amount)
      }
    }
  }
  touched
  ->Dict.valuesToArray
  ->Array.forEach(tile => {
    // A tile on the GPU takes its new cells and picture there.
    tile.gpu->Option.forEach(gpu => gpu.engine.writes(gpu.handle, tile.cells, tile.crisp))
    changes(tile)
  })
}

let soaks = (paper: t, kept: patch, raster: raster) =>
  switch (paper.engine.contents, raster.picture) {
  | (Some(engine), Some(_)) => {
      let parts = gpuParts(
        paper,
        engine,
        kept,
        raster.x,
        raster.y,
        raster.x + raster.columns - 1,
        raster.y + raster.rows - 1,
        ~within=everywhere,
      )
      // The tiles know the scale of their picture; its pixels are on the GPU.
      parts->Array.forEach(part =>
        paper.tiles
        ->Dict.get(keyOf(part.column, part.row))
        ->Option.forEach(tile =>
          switch tile.crisp {
          | Some(crisp) if crisp.scale == raster.scale => ()
          | _ => tile.crisp = Some({scale: raster.scale, pixels: Uint8Array.fromLength(0)})
          }
        )
      )
      engine.soaks(parts, raster)
    }
  | _ => soaksHere(paper, kept, raster)
  }

/** Every tile goes. */
let clears = (paper: t) => paper.tiles->Dict.keysToArray->Array.forEach(key => paper.tiles->Dict.delete(key))

let painted = (tile: tile) => {
  cpu(tile)
  let found = ref(false)
  let index = ref(0)
  while !found.contents && index.contents < size * size {
    found := amountOf(tile, index.contents) > 0.
    index := index.contents + 1
  }
  found.contents
}

let isBare = (paper: t) => !(paper.tiles->Dict.valuesToArray->Array.some(painted))

/** The box around the paint, in pad units, or none on bare paper. */
let bounds = (paper: t): option<Ink.bounds> =>
  paper.tiles
  ->Dict.valuesToArray
  ->Array.reduce(None, (box: option<Ink.bounds>, tile) => {
    cpu(tile)
    let box = ref(box)
    for index in 0 to size * size - 1 {
      if amountOf(tile, index) > 0. {
        let x = Int.toFloat(tile.column * size + mod(index, size))
        let y = Int.toFloat(tile.row * size + index / size)
        box := Some(
          switch box.contents {
          | Some(b) => {
              left: Math.min(b.left, x),
              top: Math.min(b.top, y),
              right: Math.max(b.right, x +. 1.),
              bottom: Math.max(b.bottom, y +. 1.),
            }
          | None => {left: x, top: y, right: x +. 1., bottom: y +. 1.}
          },
        )
      }
    }
    box.contents
  })

// The paint as text: each tile with paint as "column,row,base64", apart by
// spaces. A painted cell takes four bytes: its lightness, its chroma over
// 0.4, its hue over 360, and its amount, each from 0 to 255. A run of bare
// cells takes four bytes too: its amount byte is 0, and its first two bytes
// hold the length of the run less one.

let chroma = 0.4

let toByte = value => Math.round(Math.max(0., Math.min(1., value)) *. 255.)->Float.toInt

let tileText = (tile: tile) => {
  cpu(tile)
  let bytes = []
  let index = ref(0)
  let count = size * size
  while index.contents < count {
    let one = index.contents
    let amount = toByte(amountOf(tile, one))
    if amount == 0 {
      let start = one
      while index.contents < count && toByte(amountOf(tile, index.contents)) == 0 {
        index := index.contents + 1
      }
      let length = index.contents - start - 1
      bytes->Array.pushMany([length / 256, mod(length, 256), 0, 0])
    } else {
      let color = colorOf(tile, one)
      bytes->Array.pushMany([toByte(color.l), toByte(color.c /. chroma), toByte(color.h /. 360.), amount])
      index := index.contents + 1
    }
  }
  `${tile.column->Int.toString},${tile.row->Int.toString},${Board.toBase64(bytes)}`
}

let encode = (paper: t) =>
  paper.tiles
  ->Dict.valuesToArray
  ->Array.filter(painted)
  ->Array.map(tileText)
  ->Array.join(" ")

let tileOfText = (text: string) =>
  switch text->String.split(",") {
  | [column, row, data] =>
    switch (Int.fromString(column), Int.fromString(row)) {
    | (Some(column), Some(row)) => {
        let bytes = try Board.ofBase64(data) catch {
        | _ => []
        }
        let tile = tileMade(column, row)
        let count = size * size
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
  let paper = make()
  text
  ->String.split(" ")
  ->Array.filterMap(tileOfText)
  ->Array.forEach(tile => paper.tiles->Dict.set(keyOf(tile.column, tile.row), tile))
  paper
}
