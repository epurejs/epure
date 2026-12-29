// The layers of a wet tile, as the bytes that the pen file compresses: its cells
// and its dry lines. The cells of a paper with 2 or 3 cells for a unit go in the
// layer `Crisp`, which an older pen draws as sharp: it held a picture of ink over
// larger cells until 2026-12-29. Such a file still opens: its two layers become
// cells of the finer scale.

/** `Halves` are the cells as the GPU holds them, for a file with no loss.
 * `Cells` are the same cells as a picture, in the colors of the screen. */
type kind = Halves | Cells | Crisp | Dry

/** `scale` pixels on a side of a pad unit. The bytes of a picture are RGBA, their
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

/** The cells as a picture: the bytes that the screen shows, as `Wet.screenBytes`,
 * with no list for each cell, since a tile of a phone has 590,000 cells. A cell
 * with the color of the one before it is not counted again. */
let bytesOfCells: Float32Array.t => Uint8Array.t = %raw(`cells => {
  const out = new Uint8Array(cells.length)
  let red = 0, green = 0, blue = 0
  let l = -1, c = -1, h = -1
  let cos = 0, sin = 0
  const finds = chroma => {
    const a = chroma * cos, b = chroma * sin
    const big = l + 0.3963377774 * a + 0.2158037573 * b
    const mid = l - 0.1055613458 * a - 0.0638541728 * b
    const small = l - 0.0894841775 * a - 1.291485548 * b
    const x = big * big * big, y = mid * mid * mid, z = small * small * small
    red = 4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z
    green = -1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z
    blue = -0.0041960863 * x - 0.7034186147 * y + 1.707614701 * z
    return red >= -0.0001 && red <= 1.0001 && green >= -0.0001 && green <= 1.0001 && blue >= -0.0001 && blue <= 1.0001
  }
  const screen = value => value <= 0 ? 0 : value >= 1 ? 1 : value <= 0.0031308 ? 12.92 * value : 1.055 * Math.pow(value, 1 / 2.4) - 0.055
  for (let at = 0; at < cells.length; at += 4) {
    const amount = Math.min(1, cells[at + 3])
    if (!(amount > 0)) continue
    if (cells[at] !== l || cells[at + 1] !== c || cells[at + 2] !== h) {
      l = cells[at]; c = cells[at + 1]; h = cells[at + 2]
      cos = Math.cos(h * Math.PI / 180); sin = Math.sin(h * Math.PI / 180)
      if (!finds(c)) {
        // As Color.fit.
        let low = 0, high = c
        for (let k = 0; k < 14; k++) {
          const middle = (low + high) / 2
          if (finds(middle)) low = middle
          else high = middle
        }
        finds(low)
      }
      red = screen(red); green = screen(green); blue = screen(blue)
    }
    const alpha = Math.max(1, Math.round(amount * 255))
    out[at] = Math.min(alpha, Math.round(red * amount * 255))
    out[at + 1] = Math.min(alpha, Math.round(green * amount * 255))
    out[at + 2] = Math.min(alpha, Math.round(blue * amount * 255))
    out[at + 3] = alpha
  }
  return out
}`)

let cellsOf = (tile: Wet.tile) => bytesOfCells(tile.cells)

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

/** The cells of a tile take the pixels of a picture of `scale` pixels on a side of a
 * unit, each from the nearest one. A clear pixel changes nothing. */
let takesCells = (tile: Wet.tile, bytes, ~scale) => {
  let (wide, old) = (Wet.wideOf(tile.scale), Wet.wideOf(scale))
  for index in 0 to wide * wide - 1 {
    let from = index / wide * scale / tile.scale * old + mod(index, wide) * scale / tile.scale
    let at = k => Int.toFloat(bytes->Wet.byte(4 * from + k))
    let alpha = at(3)
    if alpha > 0. {
      let color = k => unmultiplied(at(k), alpha)
      tile.cells->setCell(index, Color.ofLinear(color(0), color(1), color(2)), alpha /. 255.)
    }
  }
}

/** The cells of a tile as half floats, one plane for each of the four
 * values, each value less the one before it, its high bytes first: they
 * compress best so. */
let halvesOf: Float32Array.t => Uint8Array.t = %raw(`cells => {
  const count = cells.length / 4
  const float = new Float32Array(1), bits = new Uint32Array(float.buffer)
  const half = value => {
    float[0] = value
    const sign = bits[0] >>> 16 & 0x8000, size = bits[0] & 0x7fffffff
    if (size >= 0x477ff000) return sign | 0x7bff
    if (size >= 0x38800000) return sign | size - 0x38000000 + 0x1000 >>> 13
    return sign | Math.round(Math.abs(value) * 16777216)
  }
  const out = new Uint8Array(count * 8)
  for (let k = 0; k < 4; k++) {
    let last = 0
    for (let index = 0; index < count; index++) {
      const value = cells[index * 4 + 3] > 0 ? half(cells[index * 4 + k]) : 0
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
  let {scale} = tile
  let cells = if loss <= 0 {
    {kind: Halves, scale, bytes: halvesOf(tile.cells)}
  } else {
    {kind: scale == 1 ? Cells : Crisp, scale, bytes: rounded(cellsOf(tile), ~loss)}
  }
  let layers = [
    Some(cells),
    // A copy: the tile lets its own go below.
    tile.dry->Option.map(({pixels}) => {kind: Dry, scale, bytes: rounded(Wet.copyBytes(pixels), ~loss)}),
  ]
  Wet.rests(tile)
  layers
  ->Array.filterMap(one => one)
  ->Array.filter(one => !isBlank(one.bytes))
}

/** A tile from its layers. Its scale is the finest of theirs, or `scale` when all
 * have one cell for a unit. */
let tileOf = (~column, ~row, ~scale=1, layers: array<t>): Wet.tile => {
  let finest = layers->Array.reduce(1, (most, {scale}) => Math.Int.max(most, scale))
  let scale = finest > 1 ? finest : scale
  let tile = Wet.tileMade(column, row, ~scale)
  let made = layers->Array.reduce(tile, (tile, {kind, scale: own, bytes}) =>
    switch kind {
    | Halves => {
        let one = Wet.tileMade(column, row, ~scale=own)
        takesHalves(one.cells, bytes)
        Wet.sharpened(one, scale)
      }
    | Cells | Crisp => {
        takesCells(tile, bytes, ~scale=own)
        tile
      }
    | Dry => tile
    }
  )
  layers->Array.forEach(({kind, scale: own, bytes}) =>
    if kind == Dry {
      let lines = Wet.tileMade(column, row, ~scale=own)
      lines.dry = Some({pixels: bytes})
      made.dry = Wet.sharpened(lines, scale).dry
    }
  )
  made
}
