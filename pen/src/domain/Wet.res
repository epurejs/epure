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

type spot = Gesture.spot

/** The cells on a side of a tile. */
let size = 256

let side = Int.toFloat(size)

/** The widest brush, in pad units: each touch mixes all the cells under
 * it, and a wider one froze a phone. */
let widest = 96.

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
type crisp = {scale: int, pixels: Uint8Array.t}

/** `cells` holds four floats for each cell, in rows: the lightness, the
 * chroma, the hue and the amount. `rgba` holds the cell's sRGB bytes with the
 * amount as alpha, multiplied in, as the view draws them. `version` changes
 * with each change of the tile, so a view sends only the tiles that changed.
 * A soaked cell shows its `crisp` pixels, and its `rgba` is clear, until a
 * brush touches it. */
type tile = {
  column: int,
  row: int,
  cells: Float32Array.t,
  rgba: Uint8Array.t,
  mutable crisp: option<crisp>,
  mutable version: int,
}

/** The tiles by key: "column,row". */
type t = {tiles: Dict.t<tile>}

/** The tiles as they were before a change, by key: none for a tile the
 * change made. */
type patch = Dict.t<option<tile>>

@get_index external float: (Float32Array.t, int) => float = ""
@set_index external setFloat: (Float32Array.t, int, float) => unit = ""
@get_index external byte: (Uint8Array.t, int) => int = ""
@set_index external setByte: (Uint8Array.t, int, int) => unit = ""
@send external copyFloats: Float32Array.t => Float32Array.t = "slice"
@send external copyBytes: Uint8Array.t => Uint8Array.t = "slice"

let make = (): t => {tiles: Dict.make()}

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
    rgba: Uint8Array.fromLength(size * size * 4),
    crisp: None,
    version: 0,
  }
  changes(tile)
  tile
}

let copy = (tile: tile) => {
  ...tile,
  cells: copyFloats(tile.cells),
  rgba: copyBytes(tile.rgba),
  crisp: tile.crisp->Option.map(crisp => {...crisp, pixels: copyBytes(crisp.pixels)}),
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

/** The paint at a point: its color and its amount, or none on bare paper. */
let at = (paper: t, p: spot) =>
  switch cellAt(paper, floor(p.x), floor(p.y)) {
  | Some((tile, index)) if amountOf(tile, index) > 0. => Some((colorOf(tile, index), amountOf(tile, index)))
  | _ => None
  }

/** The tile of a cell, ready for a change: the tile is kept in the patch as
 * it was before the first change, and made when the cell has none. A key
 * the patch holds is kept once, also when it holds no tile. */
let writable = (paper: t, kept: patch, cx, cy) => {
  let (key, index, column, row) = place(cx, cy)
  let had = paper.tiles->Dict.get(key)
  if !(kept->Dict.has(key)) {
    kept->Dict.set(key, had->Option.map(copy))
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
  let shown = Color.shown(color)
  Color.linear(shown.l, shown.c, shown.h)->Array.forEachWithIndex((value, k) =>
    tile.rgba->setByte(
      4 * index + k,
      Math.round(Color.toScreen(Math.max(0., Math.min(1., value))) *. 255. *. amount)->Float.toInt,
    )
  )
  tile.rgba->setByte(4 * index + 3, Math.round(amount *. 255.)->Float.toInt)
  changes(tile)
}

let empties = (tile: tile, index) => {
  uncrisps(tile, index)
  for k in 0 to 3 {
    tile.cells->setFloat(4 * index + k, 0.)
    tile.rgba->setByte(4 * index + k, 0)
  }
  changes(tile)
}

let mix = (a, b, t) => a +. (b -. a) *. t

/** One touch of the brush at p, of this radius, that spends `cost` of its
 * load. Its strength falls from 0.7 to 0.35 as the brush covers less, and
 * the `opacity` of the line makes each touch lighter. The distance runs to
 * the near side of a cell, so the cell under the pen takes the whole touch:
 * a thin brush lays as much paint as a wide one. `ahead` is the place at
 * its front edge. Answers the brush after the touch. */
let dab = (paper: t, kept: patch, brush: brush, p: spot, ~radius, ~ahead=p, ~cost, ~opacity, ~within=?) => {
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
    Some(Board.blend(color, colorOf(tile, index), mix(0.2, 0., pure) *. amountOf(tile, index)))
  | (Some((tile, index)), _) if amountOf(tile, index) > thick => Some(colorOf(tile, index))
  | (_, color) => color
  }
  switch color {
  | None => brush
  | Some(paint) => {
      // At its end, the paint gets thin.
      let thin = Math.min(1., load /. 0.2)
      for cy in floor(p.y -. r) - 1 to Math.ceil(p.y +. r)->Float.toInt + 1 {
        for cx in floor(p.x -. r) - 1 to Math.ceil(p.x +. r)->Float.toInt + 1 {
          let d = Math.max(0., Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) -. 0.5) /. r
          let had = amountAt(paper, cx, cy)
          if d <= 1. && (had >= trace || load >= trace) && inside(cx, cy) {
            let k = mix(0.35, 0.7, pure) *. (1. -. d *. d) *. opacity
            let (tile, index) = writable(paper, kept, cx, cy)
            let mixed = had < trace ? paint : Board.blend(colorOf(tile, index), paint, k)
            sets(tile, index, mixed, had +. (1. -. had) *. k *. thin)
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

/** The brush from a to b, its radius going from `radii`'s first to its
 * second, with a touch every third of the radius and at least every half
 * unit. A dot takes six touches, so it is as strong as a line, and costs as
 * one unit. Each touch takes from the load, unless the brush never `dries`.
 * No cell out of the box `within` takes paint. Answers the brush at b. */
let stroke = (paper: t, kept: patch, brush: brush, a: spot, b: spot, ~radii, ~opacity, ~dries=true, ~within=?) => {
  let (first, last) = radii
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let step = Math.max(0.5, Math.min(first, last) /. 3.)
  let count = length > 0. ? Math.ceil(length /. step)->Float.toInt : 6
  let front = length > 0. ? 2. /. length : 0.
  let cost = dries ? Math.max(1., length) /. Int.toFloat(count) /. dry : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  let brush = ref(brush)
  for k in 1 to count {
    let t = Int.toFloat(k) /. Int.toFloat(count)
    let radius = mix(first, last, t)
    brush := dab(paper, kept, brush.contents, at(t), ~radius, ~ahead=at(t +. front *. (radius +. 1.)), ~cost, ~opacity, ~within?)
  }
  brush.contents
}

/** The eraser from a to b: the cells whose center is in its band, of this
 * width, go bare. The band is at least one cell wide on each side. */
let wipe = (paper: t, kept: patch, a: spot, b: spot, ~width) => {
  let reach = Math.max(width /. 2., 1.)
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

/** The bytes of a tile that a patch copied: four floats and four bytes for
 * each cell. */
let tileBytes = Int.toFloat(size * size * 20)

/** The bytes of a tile, its picture too. */
let bytesOf = (tile: tile) =>
  tileBytes +. tile.crisp->Option.mapOr(0., crisp => Int.toFloat(crisp.pixels->TypedArray.length))

/** The bytes that a patch keeps: a tile the change made keeps none. */
let weightOf = (patch: patch) =>
  patch->Dict.valuesToArray->Array.reduce(0., (sum, tile) => sum +. tile->Option.mapOr(0., bytesOf))

/** A picture of a box of whole cells, from the cell (x, y), `columns` by
 * `rows` cells, with `scale` pixels on a side of a cell: its pixels in rows
 * from the top, their colors multiplied by their alpha. */
type raster = {x: int, y: int, columns: int, rows: int, scale: int, pixels: Uint8Array.t}

/** The cells of a picture take its paint: each cell the mean of its pixels,
 * which a brush mixes, and the pixels themselves, which the cell shows
 * until a brush touches it. The picture replaces the paint of its box. */
let soaks = (paper: t, kept: patch, raster: raster) => {
  let {scale} = raster
  let wide = raster.columns * scale
  let side = size * scale
  let touched = Dict.make()
  for cy in 0 to raster.rows - 1 {
    for cx in 0 to raster.columns - 1 {
      let (tile, index) = writable(paper, kept, raster.x + cx, raster.y + cy)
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
      for k in 0 to 3 {
        tile.rgba->setByte(4 * index + k, 0)
      }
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
  touched->Dict.valuesToArray->Array.forEach(changes)
}

/** Every tile goes. */
let clears = (paper: t) => paper.tiles->Dict.keysToArray->Array.forEach(key => paper.tiles->Dict.delete(key))

let painted = (tile: tile) => {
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
