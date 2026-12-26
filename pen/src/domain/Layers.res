// The layers of a wet tile, as the bytes that the pen file compresses: its
// cells, its picture and its dry lines. A cell that shows its picture is in no
// layer of cells: a reader takes the mean of its pixels, as the soak does.

/** `Halves` are the cells as the GPU holds them, for a file with no loss.
 * `Cells` are the same cells as a picture, in the colors of the screen. */
type kind = Halves | Cells | Crisp | Dry

/** `scale` pixels on a side of a cell. The bytes of a picture are RGBA, their
 * colors multiplied by their alpha. */
type t = {kind: kind, scale: int, bytes: Uint8Array.t}

/** The pixels on a side of a layer. */
let sideOf = scale => Wet.size * scale

let isBlank: Uint8Array.t => bool = %raw(`bytes => bytes.every(value => value === 0)`)

/** The bytes of a picture, each moved by `loss` at most, so they compress
 * better: each goes to the nearest step of `2 * loss + 1`. The same loss a
 * second time changes nothing. A pixel with paint keeps some, and no color
 * goes over its alpha. */
let rounded = (bytes: Uint8Array.t, ~loss) =>
  if loss <= 0 {
    bytes
  } else {
    let step = 2 * loss + 1
    let count = bytes->TypedArray.length
    let out = Uint8Array.fromLength(count)
    let near = value => Math.Int.min(255, (value + loss) / step * step)
    for pixel in 0 to count / 4 - 1 {
      let at = 4 * pixel
      let had = bytes->Wet.byte(at + 3)
      if had > 0 {
        let alpha = Math.Int.max(1, near(had))
        out->Wet.setByte(at + 3, alpha)
        for k in 0 to 2 {
          let color = near(bytes->Wet.byte(at + k))
          out->Wet.setByte(at + k, color <= alpha ? color : alpha < step ? 0 : alpha)
        }
      }
    }
    out
  }

/** A cell has paint of its own to keep. */
let owns = (tile: Wet.tile, index) => Wet.amountOf(tile, index) > 0. && !Wet.crisped(tile, index)

/** The cells as a picture: the bytes that the screen shows. */
let cellsOf = (tile: Wet.tile) => {
  let out = Uint8Array.fromLength(Wet.cellCount)
  for index in 0 to Wet.size * Wet.size - 1 {
    if owns(tile, index) {
      let amount = Math.min(1., Wet.amountOf(tile, index))
      let shown = Color.shown(Wet.colorOf(tile, index))
      let alpha = Math.Int.max(1, Math.round(amount *. 255.)->Float.toInt)
      out->Wet.setByte(4 * index + 3, alpha)
      Color.linear(shown.l, shown.c, shown.h)->Array.forEachWithIndex((value, k) => {
        let screen = Color.toScreen(Math.max(0., Math.min(1., value)))
        out->Wet.setByte(4 * index + k, Math.Int.min(alpha, Math.round(screen *. amount *. 255.)->Float.toInt))
      })
    }
  }
  out
}

let setCell = (cells, index, color: Color.t, amount) => {
  cells->Wet.setFloat(4 * index, color.l)
  cells->Wet.setFloat(4 * index + 1, color.c)
  cells->Wet.setFloat(4 * index + 2, color.h)
  cells->Wet.setFloat(4 * index + 3, amount)
}

/** The color of a screen byte that was multiplied by its alpha. */
let unmultiplied = (color, alpha) => {
  let value = Math.min(1., color /. alpha)
  value <= 0.04045 ? value /. 12.92 : Math.pow((value +. 0.055) /. 1.055, ~exp=2.4)
}

/** The paint of a cell from the sums of the bytes of its `count` pixels. */
let paintOf = (red, green, blue, alpha, ~count) => {
  let of_ = color => unmultiplied(Int.toFloat(color), Int.toFloat(alpha))
  (Color.ofLinear(of_(red), of_(green), of_(blue)), Int.toFloat(alpha) /. Int.toFloat(255 * count))
}

let takesCells = (tile: Wet.tile, bytes) =>
  for index in 0 to Wet.size * Wet.size - 1 {
    let at = k => bytes->Wet.byte(4 * index + k)
    if at(3) > 0 {
      let (color, amount) = paintOf(at(0), at(1), at(2), at(3), ~count=1)
      tile.cells->setCell(index, color, amount)
    }
  }

/** Each cell with a pixel of the picture takes the mean of its pixels. */
let takesCrisp = (tile: Wet.tile, crisp: Wet.crisp) => {
  let {scale, pixels} = crisp
  let wide = sideOf(scale)
  for index in 0 to Wet.size * Wet.size - 1 {
    let (red, green, blue, alpha) = (ref(0), ref(0), ref(0), ref(0))
    let x = mod(index, Wet.size) * scale
    let y = index / Wet.size * scale
    for v in 0 to scale - 1 {
      for u in 0 to scale - 1 {
        let at = 4 * ((y + v) * wide + x + u)
        red := red.contents + pixels->Wet.byte(at)
        green := green.contents + pixels->Wet.byte(at + 1)
        blue := blue.contents + pixels->Wet.byte(at + 2)
        alpha := alpha.contents + pixels->Wet.byte(at + 3)
      }
    }
    if alpha.contents > 0 {
      let (color, amount) = paintOf(red.contents, green.contents, blue.contents, alpha.contents, ~count=scale * scale)
      if amount >= Wet.trace {
        tile.cells->setCell(index, color, amount)
      }
    }
  }
}

/** The own cells of a tile as half floats, one plane for each of the four
 * values, each value less the one before it, its high bytes first: they
 * compress best so. */
let halvesOf: (Float32Array.t, int => bool) => Uint8Array.t = %raw(`(cells, owns) => {
  const count = cells.length / 4
  const float = new Float32Array(1), bits = new Uint32Array(float.buffer)
  const half = value => {
    float[0] = value
    const sign = bits[0] >>> 16 & 0x8000, size = bits[0] & 0x7fffffff
    if (size >= 0x477ff000) return sign | 0x7bff
    if (size >= 0x38800000) return sign | size - 0x38000000 + 0x1000 >>> 13
    return sign | Math.round(Math.abs(value) * 16777216)
  }
  const owned = Uint8Array.from({length: count}, (_, index) => (owns(index) ? 1 : 0))
  const out = new Uint8Array(count * 8)
  for (let k = 0; k < 4; k++) {
    let last = 0
    for (let index = 0; index < count; index++) {
      const value = owned[index] ? half(cells[index * 4 + k]) : 0
      const step = value - last & 0xffff
      last = value
      out[k * 2 * count + index] = step >> 8
      out[(k * 2 + 1) * count + index] = step & 255
    }
  }
  return out
}`)

let takesHalves: (Float32Array.t, Uint8Array.t) => unit = %raw(`(cells, bytes) => {
  const count = cells.length / 4
  const float = bits => {
    const size = bits & 0x7fff, sign = bits & 0x8000 ? -1 : 1
    return size < 0x400 ? sign * size / 16777216 : sign * 2 ** ((size >> 10) - 15) * (1 + (size & 1023) / 1024)
  }
  for (let k = 0; k < 4; k++) {
    let last = 0
    for (let index = 0; index < count; index++) {
      last = last + (bytes[k * 2 * count + index] << 8 | bytes[(k * 2 + 1) * count + index]) & 0xffff
      if (last) cells[index * 4 + k] = float(last)
    }
  }
}`)

/** The layers of a tile with this loss, and none for a bare tile. The cells
 * come back from the GPU first. */
let of_ = (tile: Wet.tile, ~loss): array<t> => {
  Wet.cpu(tile)
  let picture = (kind, picture: option<Wet.crisp>) =>
    picture->Option.map(({scale, pixels}) => {kind, scale, bytes: rounded(pixels, ~loss)})
  let cells = if loss <= 0 {
    {kind: Halves, scale: 1, bytes: halvesOf(tile.cells, index => owns(tile, index))}
  } else {
    {kind: Cells, scale: 1, bytes: rounded(cellsOf(tile), ~loss)}
  }
  [Some(cells), picture(Crisp, tile.crisp), picture(Dry, tile.dry)]
  ->Array.filterMap(one => one)
  ->Array.filter(one => !isBlank(one.bytes))
}

/** A tile from its layers. */
let tileOf = (~column, ~row, layers: array<t>): Wet.tile => {
  let tile = Wet.tileMade(column, row)
  layers->Array.forEach(({kind, scale, bytes}) =>
    switch kind {
    | Halves => takesHalves(tile.cells, bytes)
    | Cells => takesCells(tile, bytes)
    | Crisp => {
        let crisp: Wet.crisp = {scale, pixels: bytes}
        takesCrisp(tile, crisp)
        tile.crisp = Some(crisp)
      }
    | Dry => tile.dry = Some({scale, pixels: bytes})
    }
  )
  tile
}
