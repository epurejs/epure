// Wet paper: paint under the ink, in square cells of one pad unit. The cells
// come in tiles of `size` by `size`, made where the brush first lays paint.
// Each cell holds a color in OKLCH and an amount, from 0 for bare paper to 1.
//
// The brush has a color and a load. Each touch lays paint from the load,
// mixes the brush into the paint that is there, and takes some of the paint
// under its center. A full brush takes little, and an empty brush takes most.
// An empty brush lays nothing on bare paper and only mixes the paint it
// crosses. A brush with no color takes the color of the first paint under it.

type spot = Gesture.spot

/** The cells on a side of a tile. */
let size = 256

let side = Int.toFloat(size)

/** The share of its paint that a touch lays in its center, at full opacity. */
let lay = 0.5

/** The share of the paint under its center that an empty brush takes at
 * each touch. */
let pickup = 0.12

/** The pad units of strokes that empty a full brush. */
let dry = 1500.

/** A paper with less paint than this is bare, and a brush with less load
 * than this is empty. */
let trace = 0.004

/** The brush takes the color under its center only from this amount. */
let thick = 0.02

type brush = {color: option<Color.t>, load: float}

/** `cells` holds four floats for each cell, in rows: the lightness, the
 * chroma, the hue and the amount. `rgba` holds the cell's sRGB bytes with the
 * amount as alpha, multiplied in, as the view draws them. `version` changes
 * with each change of the tile, so a view sends only the tiles that changed. */
type tile = {
  column: int,
  row: int,
  cells: Float32Array.t,
  rgba: Uint8Array.t,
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
    version: 0,
  }
  changes(tile)
  tile
}

let copy = (tile: tile) => {...tile, cells: copyFloats(tile.cells), rgba: copyBytes(tile.rgba)}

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
 * it was before the first change, and made when the cell has none. */
let writable = (paper: t, kept: patch, cx, cy) => {
  let (key, index, column, row) = place(cx, cy)
  let had = paper.tiles->Dict.get(key)
  if kept->Dict.get(key)->Option.isNone {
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

let sets = (tile: tile, index, color: Color.t, amount) => {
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
  for k in 0 to 3 {
    tile.cells->setFloat(4 * index + k, 0.)
    tile.rgba->setByte(4 * index + k, 0)
  }
  changes(tile)
}

let mix = (a, b, t) => a +. (b -. a) *. t

/** One touch of the brush at p, of this radius, that lays this share of its
 * paint in its center. Answers the brush after the touch. The distance runs
 * to the near side of a cell, so the cell under the pen takes the whole
 * touch: a thin brush lays as much paint as a wide one. */
let dab = (paper: t, kept: patch, brush: brush, p: spot, ~radius, ~strength) => {
  let r = Math.max(radius, 0.8)
  let brush = switch cellAt(paper, floor(p.x), floor(p.y)) {
  | Some((tile, index)) if amountOf(tile, index) > thick => {
      let under = colorOf(tile, index)
      let share = pickup *. amountOf(tile, index) *. (1. -. 0.8 *. brush.load)
      {...brush, color: Some(brush.color->Option.mapOr(under, color => Board.blend(color, under, share)))}
    }
  | _ => brush
  }
  brush.color->Option.forEach(paint =>
    for cy in floor(p.y -. r) - 1 to Math.ceil(p.y +. r)->Float.toInt + 1 {
      for cx in floor(p.x -. r) - 1 to Math.ceil(p.x +. r)->Float.toInt + 1 {
        let d = Math.max(0., Math.hypot(Int.toFloat(cx) +. 0.5 -. p.x, Int.toFloat(cy) +. 0.5 -. p.y) -. 0.5) /. r
        let had = amountAt(paper, cx, cy)
        if d <= 1. && (had >= trace || brush.load >= trace) {
          let k = strength *. (1. -. d *. d)
          let (tile, index) = writable(paper, kept, cx, cy)
          let mixed = had < trace ? paint : Board.blend(colorOf(tile, index), paint, k)
          sets(tile, index, mixed, had +. (1. -. had) *. k *. brush.load)
        }
      }
    }
  )
  brush
}

/** The brush from a to b, its radius going from `radii`'s first to its
 * second, with a touch every third of the radius and at least every half
 * unit. Each touch takes from the load, unless the brush never `dries`.
 * Answers the brush at b. */
let stroke = (paper: t, kept: patch, brush: brush, a: spot, b: spot, ~radii, ~strength, ~dries=true) => {
  let (first, last) = radii
  let step = Math.max(0.5, Math.min(first, last) /. 3.)
  let count = Math.ceil(Math.hypot(b.x -. a.x, b.y -. a.y) /. step)->Float.toInt
  let brush = ref(brush)
  for k in count > 0 ? 1 : 0 to count {
    let t = count > 0 ? Int.toFloat(k) /. Int.toFloat(count) : 1.
    let touched = dab(
      paper,
      kept,
      brush.contents,
      {x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)},
      ~radius=mix(first, last, t),
      ~strength,
    )
    brush := (dries ? {...touched, load: Math.max(0., touched.load -. step /. dry)} : touched)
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
