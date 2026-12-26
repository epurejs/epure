// Wet paper: paint under the ink, in square cells of one pad unit. The cells
// come in tiles of `size` by `size`, made where the brush first lays paint.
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
// With the finger, the switch to wet soaks the ink: a picture of each tile
// that the ink meets, at the sharpness of the screen at zoom 1. Each cell
// takes the mean of its pixels, so a
// brush can mix it, and shows the picture's pixels until a brush touches it.
//
// The pencil is dry (Anna, 2026-12-24: gouache took its color as if it was
// paint). A tile keeps its lines in a picture of their own, `dry`, over the
// paint. A brush takes nothing from it: the paint that the brush lays covers
// it, by the share that each touch lays.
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

/** `Dry` puts the picture over the dry lines of the tiles. `Hides` covers
 * the dry lines by the alpha of the picture. */
type lays = Dry | Hides

/** A picture of a box of whole cells, from the cell (x, y), `columns` by
 * `rows` cells, with `scale` pixels on a side of a cell: its pixels in rows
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

type cell = {held: option<handle>, before: option<handle>, x: int, y: int, cx: int, cy: int}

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
  /** The load that the point of a line takes, for one unit of radius. */
  point: float,
  within: Ink.bounds,
  center: cell,
}

type wipe = {parts: array<part>, a: spot, b: spot, reach: float}

/** The GPU side of the paper, given by a view. `brush` reads back the brush
 * that the GPU holds; `sends` gives it one. `reads` fills the cells, the
 * picture and the dry lines from a tile; `writes` sends them. `texel` reads one cell: its
 * four floats. */
type rec engine = {
  makes: (~scale: option<int>, ~dry: option<int>) => handle,
  copies: handle => handle,
  reads: (handle, Float32Array.t, option<crisp>, option<crisp>) => unit,
  writes: (handle, Float32Array.t, option<crisp>, option<crisp>) => unit,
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
  /** The dry lines, over the paint. */
  mutable dry: option<crisp>,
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

let tileMade = (column, row) => {
  let tile = {
    column,
    row,
    cells: Float32Array.fromLength(size * size * 4),
    crisp: None,
    dry: None,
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
      [tile.crisp, tile.dry]->Array.filterMap(one => one)->Array.forEach(crisp => {
        let length = size * crisp.scale * size * crisp.scale * 4
        if crisp.pixels->TypedArray.length != length {
          crisp.pixels = Uint8Array.fromLength(length)
        }
      })
      gpu.engine.reads(gpu.handle, tile.cells, tile.crisp, tile.dry)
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
      let handle = engine.makes(~scale=tile.crisp->Option.map(crisp => crisp.scale), ~dry=tile.dry->Option.map(dry => dry.scale))
      engine.writes(handle, tile.cells, tile.crisp, tile.dry)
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

let copyPicture = (one: crisp) => {...one, pixels: copyBytes(one.pixels)}

/** A copy of a tile: on the GPU, a copy of its textures, with its cells
 * read back only when something asks for them. */
let copy = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => {
      ...tile,
      cells: gpu.stale ? Float32Array.fromLength(0) : copyFloats(tile.cells),
      crisp: tile.crisp->Option.map(copyPicture),
      dry: tile.dry->Option.map(copyPicture),
      gpu: Some({...gpu, handle: gpu.engine.copies(gpu.handle)}),
    }
  | None => {
      ...tile,
      cells: copyFloats(tile.cells),
      crisp: tile.crisp->Option.map(copyPicture),
      dry: tile.dry->Option.map(copyPicture),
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

/** A picture has a pixel in this cell. */
let shows = (picture: option<crisp>, index) =>
  picture->Option.mapOr(false, ({scale, pixels}) => {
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

/** A soaked cell that no brush touched yet: its picture has a pixel. */
let crisped = (tile: tile, index) => shows(tile.crisp, index)

/** A cell with a dry line on it. */
let dried = (tile: tile, index) => shows(tile.dry, index)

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

/** The pixels of a picture in this cell go. */
let blanks = (picture: option<crisp>, index) =>
  picture->Option.forEach(({scale, pixels}) => {
    let wide = size * scale
    let x = mod(index, size) * scale
    let y = index / size * scale
    for v in 0 to scale - 1 {
      for u in 0 to 4 * scale - 1 {
        pixels->setByte(4 * ((y + v) * wide + x) + u, 0)
      }
    }
  })

/** The pixels of a cell's picture go: the cell shows its own paint. */
let uncrisps = (tile: tile, index) => blanks(tile.crisp, index)

/** Paint laid over a cell, by this share, covers its dry lines. As
 * `capped`, a whole stroke covers them by its opacity at most, from `old`,
 * the tile before it. It covers them in every mixing mode, as ink does
 * (Anna, 2026-12-25). Refused: the modes 1 to 8 that left the lines on top. */
let hides = (tile: tile, index, share, ~old: option<tile>=?, ~opacity=1.) =>
  switch tile.dry {
  | Some({scale, pixels}) if share >= trace => {
      let before = switch old {
      | Some({dry: Some(dry)}) if dry.scale == scale => dry.pixels
      | _ => pixels
      }
      let wide = size * scale
      let x = mod(index, size) * scale
      let y = index / size * scale
      for v in 0 to scale - 1 {
        for u in 0 to 4 * scale - 1 {
          let at = 4 * ((y + v) * wide + x) + u
          let had = pixels->byte(at)
          if had > 0 {
            let left = Math.max(Int.toFloat(had) *. (1. -. share), Int.toFloat(before->byte(at)) *. (1. -. opacity))
            pixels->setByte(at, Math.Int.min(had, Math.floor(left +. 0.001)->Float.toInt))
          }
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
  uncrisps(tile, index)
  tile.cells->setFloat(4 * index, color.l)
  tile.cells->setFloat(4 * index + 1, color.c)
  tile.cells->setFloat(4 * index + 2, color.h)
  tile.cells->setFloat(4 * index + 3, amount)
  changes(tile)
}

let empties = (tile: tile, index) => {
  uncrisps(tile, index)
  blanks(tile.dry, index)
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
let capped = (mixed: Color.t, amount, ~had, ~paint, ~old: (Color.t, float), ~opacity, ~current=?) =>
  if opacity >= 1. {
    (mixed, amount)
  } else {
    let (color0, amount0) = old
    let amount = Math.min(amount, Math.max(had, amount0 +. (1. -. amount0) *. opacity))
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

/** One touch of the brush at p, of this radius, that spends `cost` of its
 * load, by the rule of the board (Anna, 2026-12-22: the paper kept layers).
 * On paint, a full brush covers the cell, and a brush with less paint mixes
 * into it, the less the farther from the center. On bare paper, it lays its
 * paint whole, out to a radius that gets narrow as the brush runs out. The
 * `opacity` of the line makes each touch lighter: the cell is then one layer
 * of paint, with an amount. The distance runs to the near side of a cell,
 * so the cell under the pen takes the whole touch: a thin brush lays as
 * much paint as a wide one. `ahead` is a place in front of it, for the smudge.
 * Answers the brush after the touch. Refused: a touch that laid at most 70%
 * over paint, so the paint under it showed through as a layer. */
let dab = (paper: t, kept: patch, brush: brush, p: spot, ~radius, ~ahead=p, ~from=p, ~cost, ~opacity, ~mode=0, ~model: Tune.model=Tune.model, ~within=?, ~before=kept) => {
  let {fill, pick, ink} = model
  let inside = (cx, cy) =>
    within->Option.mapOr(true, (box: Ink.bounds) => {
      let x = Int.toFloat(cx) +. 0.5
      let y = Int.toFloat(cy) +. 0.5
      x > box.left && x < box.right && y > box.top && y < box.bottom
    })
  let r = Math.max(radius, 0.8)
  let {color, load} = brush
  let shape = Tune.shapeAt(model, ~load)
  // The paint under the brush that it picks up: under its center, or, with
  // `pickEdge`, also from its disc, more from its edge.
  let center = cellAt(paper, floor(p.x), floor(p.y))->Option.flatMap(((tile, index)) =>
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
  let color = switch (under, color) {
  | (Some((paint, amount)), Some(color)) if load > 0. =>
    Some(Board.blend(color, paint, Tune.picks(~fill, ~pick, ~load, ~opacity) *. amount))
  | (Some((paint, _)), _) => Some(paint)
  // An empty brush has no paint to give before it meets some: its last
  // color is gone.
  | (None, color) => load > 0. ? color : None
  }
  // The paint of the paper wets the brush where its center meets it, and
  // only the paint that was there before the stroke, not its own trail
  // (Anna, 2026-12-23). Refused: the paint at its front edge, which made an
  // empty brush lay its old color on bare paper before it touched the ink.
  let meets = beforeAt(paper, before, floor(p.x), floor(p.y))->Pair.second > thick
  switch color {
  | None => {color: None, load}
  | Some(paint) => {
      // At its end, the paint gets narrow on bare paper.
      let dry = Tune.pointed(~perRadius=model.point /. model.length, ~load, ~radius=r)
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
              if d <= 1. && inside(cx, cy) {
                let w =
                  model.smudge *. (1. -. Math.pow(d, ~exp=shape)) *. Tune.edgeAt(model, ~radius=r, ~d)
                let back = cellAt(paper, floor(Int.toFloat(cx) +. 0.5 -. bx), floor(Int.toFloat(cy) +. 0.5 -. by))
                let (backColor, backAmount) =
                  back->Option.mapOr(((paint: Color.t), 0.), ((tile, index)) => (colorOf(tile, index), amountOf(tile, index)))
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
      // The rule of the board has a rim, where its edge fades: the disc
      // over paint, and the band, narrower as the load ends, on bare paper.
      let rimmed = model.rim > 0. && !curves
      let reach = r +. (rimmed ? model.rim /. 2. : 0.)
      for cy in floor(Math.min(p.y, from.y) -. reach) - 1 to Math.ceil(Math.max(p.y, from.y) +. reach)->Float.toInt + 1 {
        for cx in floor(Math.min(p.x, from.x) -. reach) - 1 to Math.ceil(Math.max(p.x, from.x) +. reach)->Float.toInt + 1 {
          let dpx = Math.max(0., Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) -. 0.5)
          let d = dpx /. r
          let had = amountAt(paper, cx, cy)
          // With the rim: the disc mixes the paint there, and the band lays
          // fresh paint on what the cell lacks of a whole amount, so the
          // rims of the touches that follow one another make no rings.
          let disc = rimmed ? Tune.covers(model, ~dpx, ~radius=r) : 1.
          let band = rimmed ? Tune.covers(model, ~dpx=Math.max(0., Board.toSegment({x: Int.toFloat(cx) +. 0.5, y: Int.toFloat(cy) +. 0.5}, from, p) -. 0.5), ~radius=r *. dry) : 1.
          let rim = disc
          let touches = rimmed
            ? (had >= trace && disc > 0.) || band > 0.
            : d <= 1. && (had >= trace || d < dry)
          if touches && inside(cx, cy) {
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
              (had >= trace || curves ? Math.min(1., ink *. Tune.lays(~shape, ~fill, ~load, ~d, ~opacity)) : 1.) *.
              opacity *.
              Mix.share(mode, ~x=Int.toFloat(cx), ~y=Int.toFloat(cy))
            let (tile, index) = writable(paper, kept, cx, cy, ~before)
            // With the rim, the fresh paint of the band, and the mix of the
            // disc over the paint the cell had, as one share of the paint.
            let fresh = rimmed ? (1. -. had) *. band *. opacity : 0.
            let k = rimmed ? (had >= trace ? k : 0.) : k
            let amount = rimmed ? had +. fresh : had +. (1. -. had) *. k
            let k = rimmed && amount > 0. ? Math.min(1., (fresh +. had *. k) /. amount) *. amount : k
            // The mode mixes toward what it makes of the paint and of the
            // cell as it was before the stroke: on paint only.
            let old = beforeAt(paper, before, cx, cy)
            let paint = mode == 0 || old->Pair.second < trace ? paint : Mix.target(mode, ~under=old->Pair.first, ~paint)
            let mixed = had < trace ? paint : Board.blend(colorOf(tile, index), paint, k /. amount)
            let current = colorOf(tile, index)
            let (mixed, amount) = capped(mixed, amount, ~had, ~paint, ~old, ~opacity=curves ? opacity *. profile : opacity, ~current)
            if tile.dry != None {
              // Where the ground was bare, the band covers the lines as it
              // covers the paper: the soft edge of the disc left them in
              // streaks (Anna, 2026-12-25).
              let k = rimmed ? Math.max(k, (1. -. old->Pair.second) *. band *. opacity) : k
              hides(tile, index, k, ~old=?tileBefore(before, tile), ~opacity)
            }
            sets(tile, index, mixed, amount)
          }
        }
      }
      let load = Math.max(0., load -. cost)
      let load =
        meets
          ? Math.max(load, Math.min(model.wetCap, load +. model.wetRate))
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
              dry: None,
              version: 0,
              gpu: Some({engine, handle: engine.makes(~scale=None, ~dry=None), stale: true}),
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

/** The brush that the GPU holds is this one: the same values. A host's
 * store may hand the brush back in a wrapper of its own, so the identity of
 * the record says nothing (the GPU's brush was sent again at each piece, and
 * lost what it took from the paper). */
let same = (held: brush, brush: brush) => held.load == brush.load && held.color == brush.color

/** The brush from a to b, its radius going from `radii`'s first to its
 * second, with a touch every third of the radius and at least every half
 * unit. A dot takes six touches, so it is as strong as a line, and costs as
 * one unit. Each touch takes from the load, unless the brush never `dries`.
 * No cell out of the box `within` takes paint. Answers the brush at b.
 * `before` holds the tiles as they were before the whole stroke, for its
 * opacity: by default the patch, when the patch holds that stroke alone.
 * With an engine, the GPU lays the touches and keeps the brush: the answer
 * holds the load the touches spent, and `settled` reads the brush back. */
let stroke = (paper: t, kept: patch, brush: brush, a: spot, b: spot, ~radii, ~opacity, ~mode=0, ~model: Tune.model=Tune.model, ~dries=true, ~within=?, ~before=kept) => {
  let {shape, fill, pick, rim} = model
  let (first, last) = radii
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let step = Math.max(0.5, Math.min(first, last) *. model.spacing)
  let count = length > 0. ? Math.ceil(length /. step)->Float.toInt : 6
  let front = length > 0. ? 2. /. length : 0.
  let cost = dries ? Math.max(1., length) /. Int.toFloat(count) /. model.length : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  switch paper.engine.contents {
  | None => {
      let brush = ref(brush)
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = mix(first, last, t)
        brush := dab(paper, kept, brush.contents, at(t), ~radius, ~ahead=at(t +. front *. (radius +. 1.)), ~from=at(Int.toFloat(k - 1) /. Int.toFloat(count)), ~cost, ~opacity, ~mode, ~model, ~within?, ~before)
      }
      brush.contents
    }
  | Some(engine) => {
      switch engine.held {
      | Some(held) if same(held, brush) => ()
      | _ => engine.sends(brush)
      }
      let within = within->Option.getOr(everywhere)
      let touches = []
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let radius = Math.max(mix(first, last, t), 0.8)
        let p = at(t)
        let from = at(Int.toFloat(k - 1) /. Int.toFloat(count))
        let center = gpuCell(paper, engine, p, ~before)
        let parts = gpuParts(
          paper,
          engine,
          kept,
          floor(Math.min(p.x, from.x) -. radius) - 1,
          floor(Math.min(p.y, from.y) -. radius) - 1,
          Math.ceil(Math.max(p.x, from.x) +. radius)->Float.toInt + 1,
          Math.ceil(Math.max(p.y, from.y) +. radius)->Float.toInt + 1,
          ~within,
          ~before,
        )
        touches->Array.push({parts, p, from, radius, cost, opacity, mode, shape, fill, pick, rim, point: model.point /. model.length, within, center})
      }
      engine.dabs(touches)
      let answer = {...brush, load: Math.max(0., brush.load -. cost *. Int.toFloat(count))}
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
  | None => brush
  }

/** The brush as it is after a stroke: with an engine, as the GPU holds it. */
let settled = (paper: t, brush: brush) =>
  switch paper.engine.contents {
  | Some(engine) =>
    switch engine.held {
    | Some(held) if same(held, brush) => {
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
      let there = cellAt(paper, cx, cy)->Option.mapOr(false, ((tile, index)) => amountOf(tile, index) > 0. || dried(tile, index))
      if there && Board.toSegment(middle, a, b) <= reach {
        let (tile, index) = writable(paper, kept, cx, cy)
        empties(tile, index)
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
      for row in floor(Int.toFloat(y0) /. side) to floor(Int.toFloat(y1) /. side) {
        for column in floor(Int.toFloat(x0) /. side) to floor(Int.toFloat(x1) /. side) {
          paper.tiles->Dict.get(keyOf(column, row))->Option.forEach(tile => cpu(tile))
        }
      }
      let inside = (cx, cy) =>
        within->Option.mapOr(true, (box: Ink.bounds) => {
          let x = Int.toFloat(cx) +. 0.5
          let y = Int.toFloat(cy) +. 0.5
          x > box.left && x < box.right && y > box.top && y < box.bottom
        })
      let {shape, fill} = model
      let load = brush.load
      let lays = Tune.lays(~shape, ~fill, ~load, ~d=0.)
      for row in 0 to h - 1 {
        for column in 0 to w - 1 {
          let c = Math.min(1., cover->float(row * w + column))
          let (cx, cy) = (x0 + column, y0 + row)
          if c > 0.001 && inside(cx, cy) {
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
            let (mixed, amount) = capped(mixed, amount, ~had, ~paint, ~old, ~opacity, ~current)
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
            gpu.engine.writes(gpu.handle, tile.cells, tile.crisp, tile.dry)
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

/** The bytes of a tile that a patch copied: four floats for each cell. */
let tileBytes = Int.toFloat(size * size * 16)

/** The bytes of a tile, its picture too: on the GPU, its textures. */
let bytesOf = (tile: tile) =>
  switch tile.gpu {
  | Some(gpu) => gpu.engine.bytes(gpu.handle)
  | None => {
      let weight = one => one->Option.mapOr(0., (one: crisp) => Int.toFloat(one.pixels->TypedArray.length))
      tileBytes +. weight(tile.crisp) +. weight(tile.dry)
    }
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
    tile.gpu->Option.forEach(gpu => gpu.engine.writes(gpu.handle, tile.cells, tile.crisp, tile.dry))
    changes(tile)
  })
}

/** The dry lines of a tile at this sharpness: made clear when it has none,
 * and each pixel from the nearest one when the sharpness changes. */
let drawn = (tile: tile, scale) =>
  switch tile.dry {
  | Some(dry) if dry.scale == scale => dry.pixels
  | old => {
      let wide = size * scale
      let pixels = Uint8Array.fromLength(wide * wide * 4)
      old->Option.forEach(old =>
        for y in 0 to wide - 1 {
          for x in 0 to wide - 1 {
            for k in 0 to 3 {
              let from = 4 * (y * old.scale / scale * size * old.scale + x * old.scale / scale) + k
              pixels->setByte(4 * (y * wide + x) + k, old.pixels->byte(from))
            }
          }
        }
      )
      tile.dry = Some({scale, pixels})
      pixels
    }
  }

/** The dry lines of a picture go over those of the tiles, or its paint
 * covers them. The paint of the cells stays as it is. */
let driesHere = (paper: t, kept: patch, raster: raster, lays: lays) => {
  let {scale} = raster
  let wide = raster.columns * scale
  let touched = Dict.make()
  for cy in 0 to raster.rows - 1 {
    for cx in 0 to raster.columns - 1 {
      let (x, y) = (raster.x + cx, raster.y + cy)
      if lays == Dry || cellAt(paper, x, y)->Option.mapOr(false, ((tile, _)) => tile.dry != None) {
        let (tile, index) = writable(paper, kept, x, y)
        cpu(tile)
        let pixels = drawn(tile, scale)
        touched->Dict.set(keyOf(tile.column, tile.row), tile)
        for v in 0 to scale - 1 {
          for u in 0 to scale - 1 {
            let from = 4 * ((cy * scale + v) * wide + cx * scale + u)
            let to = 4 * ((index / size * scale + v) * size * scale + mod(index, size) * scale + u)
            let left = 255 - raster.pixels->byte(from + 3)
            if left < 255 {
              for k in 0 to 3 {
                let over = lays == Dry ? raster.pixels->byte(from + k) : 0
                pixels->setByte(to + k, Math.Int.min(255, over + (pixels->byte(to + k) * left + 127) / 255))
              }
            }
          }
        }
      }
    }
  }
  touched
  ->Dict.valuesToArray
  ->Array.forEach(tile => {
    tile.gpu->Option.forEach(gpu => gpu.engine.writes(gpu.handle, tile.cells, tile.crisp, tile.dry))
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
        ~existing=raster.lays == Some(Hides),
      )
      // The tiles know the scale of their picture; its pixels are on the GPU.
      parts->Array.forEach(part =>
        paper.tiles
        ->Dict.get(keyOf(part.column, part.row))
        ->Option.forEach(tile =>
          switch (raster.lays, tile.crisp, tile.dry) {
          | (None, Some({scale}), _) | (Some(Dry), _, Some({scale})) if scale == raster.scale => ()
          | (None, _, _) => tile.crisp = Some({scale: raster.scale, pixels: Uint8Array.fromLength(0)})
          | (Some(Dry), _, _) => tile.dry = Some({scale: raster.scale, pixels: Uint8Array.fromLength(0)})
          | (Some(Hides), _, _) => ()
          }
        )
      )
      engine.soaks(parts, raster)
    }
  | _ =>
    switch raster.lays {
    | None => soaksHere(paper, kept, raster)
    | Some(lays) => driesHere(paper, kept, raster, lays)
    }
  }

/** Every tile goes. */
let clears = (paper: t) => paper.tiles->Dict.keysToArray->Array.forEach(key => paper.tiles->Dict.delete(key))

let painted = (tile: tile) => {
  cpu(tile)
  let found = ref(false)
  let index = ref(0)
  while !found.contents && index.contents < size * size {
    found := amountOf(tile, index.contents) > 0. || dried(tile, index.contents)
    index := index.contents + 1
  }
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
    for index in 0 to size * size - 1 {
      if amountOf(tile, index) > 0. || dried(tile, index) {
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

/** The paint of a cell with its dry lines over it, as one color: the text
 * keeps no picture. */
let flat = (tile: tile, index): (Color.t, float) => {
  let (color, amount) = (colorOf(tile, index), amountOf(tile, index))
  switch tile.dry {
  | Some({scale, pixels}) if dried(tile, index) => {
      let sums = [0, 0, 0, 0]
      for v in 0 to scale - 1 {
        for u in 0 to scale - 1 {
          let at = 4 * ((index / size * scale + v) * size * scale + mod(index, size) * scale + u)
          sums->Array.forEachWithIndex((sum, k) => sums->Array.setUnsafe(k, sum + pixels->byte(at + k)))
        }
      }
      let alpha = sums->Array.getUnsafe(3)
      let cover = Int.toFloat(alpha) /. Int.toFloat(255 * scale * scale)
      let whole = cover +. amount *. (1. -. cover)
      if alpha == 0 {
        (color, amount)
      } else {
        let one = k => Math.Int.min(255, sums->Array.getUnsafe(k) * 255 / alpha)
        let line = Color.ofBytes(one(0), one(1), one(2))
        (amount < trace ? line : Board.blend(color, line, cover /. whole), whole)
      }
    }
  | _ => (color, amount)
  }
}

let tileText = (tile: tile) => {
  cpu(tile)
  let bytes = []
  let index = ref(0)
  let count = size * size
  while index.contents < count {
    let one = index.contents
    let (color, amount) = flat(tile, one)
    let amount = toByte(amount)
    if amount == 0 {
      let start = one
      while index.contents < count && toByte(flat(tile, index.contents)->Pair.second) == 0 {
        index := index.contents + 1
      }
      let length = index.contents - start - 1
      bytes->Array.pushMany([length / 256, mod(length, 256), 0, 0])
    } else {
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
