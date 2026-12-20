// The paint on a wet paper, in the tiles of the pen (`Wet.res`). The brush has
// the rules of the board: pure paint first, then a mix, then a wet brush.
//
// Two pictures make it. `crisp` is what the paper showed when it became wet, at
// the full sharpness of the screen. The paint of the pen is in cells, one for
// about each unit of the page, that a brush can mix. Only the cells that a brush
// touched show their paint: all the rest stays as it was, to the pixel.
import { cover, wet } from './paint.js'
import { Board, Wet, ofBytes } from './pen.js'

const mostCells = 1.5e6
// Safari draws no canvas of more than 16.7 million pixels.
const mostPixels = 16e6

const made = (width, height) => Object.assign(document.createElement('canvas'), { width, height })

// The cells of a crisp picture: each takes the mean of its pixels.
const cellsOf = (crisp, { left, top }, sharp) => {
  const tiles = {}
  const { size } = Wet
  const columns = crisp.width / sharp
  const rows = crisp.height / sharp
  const { data } = crisp.getContext('2d').getImageData(0, 0, crisp.width, crisp.height)
  let last = -1
  let color = null
  for (let y = 0; y < rows; y++) {
    for (let x = 0; x < columns; x++) {
      const sum = [0, 0, 0, 0]
      for (let v = 0; v < sharp; v++) {
        let at = 4 * ((y * sharp + v) * crisp.width + x * sharp)
        for (let u = 0; u < sharp; u++, at += 4) {
          const alpha = data[at + 3]
          if (alpha === 0) continue
          for (let k = 0; k < 3; k++) sum[k] += data[at + k] * alpha
          sum[3] += alpha
        }
      }
      if (sum[3] === 0) continue
      const bytes = [0, 1, 2].map(k => Math.round(sum[k] / sum[3]))
      const amount = sum[3] / (255 * sharp * sharp)
      const same = (bytes[0] << 16) | (bytes[1] << 8) | bytes[2]
      if (same !== last) color = ofBytes(...bytes)
      last = same
      const cx = x + left
      const cy = y + top
      const column = Math.floor(cx / size)
      const row = Math.floor(cy / size)
      const tile = (tiles[column + ',' + row] ??= {
        column,
        row,
        cells: new Float32Array(4 * size * size),
        rgba: new Uint8Array(4 * size * size),
        version: 0,
      })
      const at = 4 * ((cy - row * size) * size + cx - column * size)
      tile.cells.set([color.l, color.c, color.h, amount], at)
      // The pen's bytes have the amount multiplied in.
      tile.rgba.set([...bytes.map(byte => Math.round(byte * amount)), Math.round(255 * amount)], at)
    }
  }
  return tiles
}

// The bytes of a tile of the pen: four floats and four bytes for each cell.
const tileBytes = Wet.size * Wet.size * 20

/** The bytes that a patch keeps for undo. */
export const weightOf = patch =>
  Object.values(patch.tiles).filter(Boolean).length * tileBytes +
  Object.values(patch.touched).filter(Boolean).length * Wet.size * Wet.size

const line = (a, b, t) => a + (b - a) * t

// One touch of the brush, of a radius in cells, that spends `cost` of its
// load. The `opacity` of the line makes each touch lighter. Answers the brush after it. `ahead` is the place at its front edge.
const dab = (paper, area, tiles, { color, load }, point, radius, ahead, cost, opacity) => {
  const r = Math.max(radius, 0.8)
  // The paint stops at the edges of the page, and the desk takes none.
  const out = point.x < area.left - r || point.y < area.top - r || point.x > area.right + r || point.y > area.bottom + r
  if (out) return { color, load }
  const pure = cover(load)
  const [under, amount] = Wet.at(paper, point) ?? []
  if (under && amount > Wet.thick) {
    color = color && load > 0 ? Board.blend(color, under, line(0.2, 0, pure) * amount) : under
  }
  if (!color) return { color, load }
  // At its end, the paint gets thin.
  const thin = Math.min(1, load / 0.2)
  for (let y = Math.max(area.top, Math.floor(point.y - r) - 1); y <= Math.min(area.bottom - 1, Math.ceil(point.y + r)); y++) {
    for (let x = Math.max(area.left, Math.floor(point.x - r) - 1); x <= Math.min(area.right - 1, Math.ceil(point.x + r)); x++) {
      const d = Math.max(0, Math.hypot(x + 0.5 - point.x, y + 0.5 - point.y) - 0.5) / r
      if (d > 1) continue
      const had = Wet.amountAt(paper, x, y)
      if (had < Wet.trace && load < Wet.trace) continue
      const k = line(0.35, 0.7, pure) * (1 - d * d) * opacity
      const [tile, index] = Wet.writable(paper, tiles, x, y)
      const mixed = had < Wet.trace ? color : Board.blend(Wet.colorOf(tile, index), color, k)
      Wet.sets(tile, index, mixed, had + (1 - had) * k * thin)
    }
  }
  load = Math.max(0, load - cost)
  if (Wet.amountAt(paper, Math.floor(ahead.x), Math.floor(ahead.y)) > Wet.thick) load = Math.max(load, Math.min(wet, load + 0.03))
  return { color, load }
}

/** A wet paper for a page. `draws` puts on a canvas what the page shows before
 * it is wet, and gets the scale and the place of the top left; without it the
 * paper is bare. */
export const makeWetPaper = (page, unit, draws) => {
  // About one unit, and a whole number of pixels of the screen: the picture then
  // goes pixel on pixel, also where a unit is 2.625 pixels.
  const dense = (window.devicePixelRatio || 1) / unit
  const times = Math.ceil(Math.sqrt((page.width * page.height) / unit ** 2 / mostCells))
  const pixels = Math.max(1, Math.round(dense * unit)) * times
  const cell = pixels / dense
  const area = {
    left: Math.floor(page.x / cell),
    top: Math.floor(page.y / cell),
    right: Math.ceil((page.x + page.width) / cell),
    bottom: Math.ceil((page.y + page.height) / cell),
  }
  const columns = area.right - area.left
  const rows = area.bottom - area.top
  /** The pixels of the picture on a side of a cell. */
  const sharp = Math.max(1, Math.min(pixels, Math.floor(Math.sqrt(mostPixels / (columns * rows)))))
  const crisp = draws ? made(columns * sharp, rows * sharp) : null
  if (draws) draws(crisp, { x: area.left * cell, y: area.top * cell, scale: sharp / cell })

  const paper = Wet.make()
  /** For each tile of cells, the ones that a brush touched. */
  let touched = {}
  const picture = made(columns * sharp, rows * sharp)
  const context = picture.getContext('2d')
  const cells = made(columns, rows)
  const cellsContext = cells.getContext('2d')
  const mask = made(columns, rows)
  const maskContext = mask.getContext('2d')
  const scratch = made(1, 1)
  const scratchContext = scratch.getContext('2d')
  let quiet = false

  // The picture again, for the cells from (left, top) to (right, bottom), the
  // last ones out.
  const paints = (left, top, right, bottom) => {
    if (quiet) return
    left = Math.max(left, area.left)
    top = Math.max(top, area.top)
    right = Math.min(right, area.right)
    bottom = Math.min(bottom, area.bottom)
    if (right <= left || bottom <= top) return
    const paint = new ImageData(right - left, bottom - top)
    const holes = new ImageData(right - left, bottom - top)
    const { size } = Wet
    for (let row = Math.floor(top / size); row * size < bottom; row++) {
      for (let column = Math.floor(left / size); column * size < right; column++) {
        const key = column + ',' + row
        const tile = paper.tiles[key]
        const marks = touched[key]
        for (let y = Math.max(top, row * size); y < Math.min(bottom, (row + 1) * size); y++) {
          for (let x = Math.max(left, column * size); x < Math.min(right, (column + 1) * size); x++) {
            const index = (y - row * size) * size + x - column * size
            const to = 4 * ((y - top) * paint.width + x - left)
            if (marks?.[index]) holes.data[to + 3] = 255
            const alpha = tile ? tile.rgba[4 * index + 3] : 0
            if (alpha === 0) continue
            for (let k = 0; k < 3; k++) paint.data[to + k] = (tile.rgba[4 * index + k] * 255) / alpha
            paint.data[to + 3] = alpha
          }
        }
      }
    }
    const x = left - area.left
    const y = top - area.top
    const width = right - left
    const height = bottom - top
    cellsContext.putImageData(paint, x, y)
    maskContext.putImageData(holes, x, y)

    // The touched cells, smooth: their neighbors count, so take two more.
    const wide = width + 4
    const high = height + 4
    scratch.width = wide * sharp
    scratch.height = high * sharp
    scratchContext.drawImage(cells, x - 2, y - 2, wide, high, 0, 0, scratch.width, scratch.height)
    scratchContext.globalCompositeOperation = 'destination-in'
    scratchContext.imageSmoothingEnabled = false
    scratchContext.drawImage(mask, x - 2, y - 2, wide, high, 0, 0, scratch.width, scratch.height)

    const place = [x * sharp, y * sharp, width * sharp, height * sharp]
    context.clearRect(...place)
    if (crisp) {
      context.drawImage(crisp, ...place, ...place)
      context.globalCompositeOperation = 'destination-out'
      context.imageSmoothingEnabled = false
      context.drawImage(mask, x, y, width, height, ...place)
      context.globalCompositeOperation = 'source-over'
    }
    context.drawImage(scratch, 2 * sharp, 2 * sharp, width * sharp, height * sharp, ...place)
  }

  const starts = () => {
    paper.tiles = crisp ? cellsOf(crisp, area, sharp) : {}
    touched = {}
  }
  const paintsAll = () => paints(area.left, area.top, area.right, area.bottom)
  starts()
  paintsAll()

  // Marks the cells under the brush from `a` to `b`, then shows them. The patch
  // takes the marks as they were.
  const touches = (patch, a, b, first, last) => {
    const { size } = Wet
    const most = Math.max(first, last) + 1
    const box = {
      left: Math.max(area.left, Math.floor(Math.min(a.x, b.x) - most)),
      top: Math.max(area.top, Math.floor(Math.min(a.y, b.y) - most)),
      right: Math.min(area.right, Math.ceil(Math.max(a.x, b.x) + most) + 1),
      bottom: Math.min(area.bottom, Math.ceil(Math.max(a.y, b.y) + most) + 1),
    }
    const dx = b.x - a.x
    const dy = b.y - a.y
    const length = dx * dx + dy * dy
    for (let y = box.top; y < box.bottom; y++) {
      for (let x = box.left; x < box.right; x++) {
        const px = x + 0.5 - a.x
        const py = y + 0.5 - a.y
        const t = length > 0 ? Math.max(0, Math.min(1, (px * dx + py * dy) / length)) : 0
        if (Math.hypot(px - t * dx, py - t * dy) > first + (last - first) * t) continue
        const column = Math.floor(x / size)
        const row = Math.floor(y / size)
        const key = column + ',' + row
        if (!(key in patch.touched)) patch.touched[key] = touched[key]?.slice()
        const marks = (touched[key] ??= new Uint8Array(size * size))
        marks[(y - row * size) * size + x - column * size] = 1
      }
    }
    // The smoothing takes one more cell on each side.
    paints(box.left - 1, box.top - 1, box.right + 1, box.bottom + 1)
  }

  const inCells = ({ x, y }) => ({ x: x / cell, y: y / cell })

  return {
    page,
    /** The bytes of the paper, its pictures and its tiles. */
    weight: () =>
      4 * (picture.width * picture.height + (crisp ? crisp.width * crisp.height : 0) + 2 * columns * rows) +
      Object.keys(paper.tiles).length * tileBytes,
    /** What a stroke keeps, to take it back. */
    patch: () => ({ tiles: {}, touched: {} }),
    /** Answers the brush at `to`. */
    stroke: (patch, brush, from, to, opacity = 1) => {
      const [a, b] = [inCells(from), inCells(to)]
      const radii = [from.w / 2 / cell, to.w / 2 / cell]
      const length = Math.hypot(b.x - a.x, b.y - a.y)
      const step = Math.max(0.5, Math.min(...radii) / 3)
      // A dot takes several touches, so it is as strong as a line.
      const count = length > 0 ? Math.ceil(length / step) : 6
      const front = length > 0 ? 2 / length : 0
      let after = brush
      for (let i = 1; i <= count; i++) {
        const t = i / count
        const radius = line(...radii, t)
        const at = part => ({ x: line(a.x, b.x, part), y: line(a.y, b.y, part) })
        // A dot has no length, and costs as one unit.
        const cost = (Math.max(1, length) * cell) / unit / count / Wet.dry
        after = dab(paper, area, patch.tiles, after, at(t), radius, at(t + front * (radius + 1)), cost, opacity)
      }
      touches(patch, a, b, Math.max(0.8, radii[0]) + 0.5, Math.max(0.8, radii[1]) + 0.5)
      return after
    },
    /** The paint at a point of the page, or null. */
    at: point => {
      const [color, amount] = Wet.at(paper, inCells(point)) ?? []
      return amount > 0.1 ? color : null
    },
    wipe: (patch, from, to) => {
      const [a, b] = [inCells(from), inCells(to)]
      const reach = Math.max(to.w / 2 / cell, 1)
      Wet.wipe(paper, patch.tiles, a, b, to.w / cell)
      touches(patch, a, b, reach, reach)
    },
    takesBack: patch => {
      Wet.swaps(paper, patch.tiles)
      Object.assign(touched, patch.touched)
      for (const key of new Set([...Object.keys(patch.tiles), ...Object.keys(patch.touched)])) {
        const [left, top] = key.split(',').map(part => part * Wet.size)
        paints(left - 1, top - 1, left + Wet.size + 1, top + Wet.size + 1)
      }
    },
    /** The paper as it was when it became wet, then the paint of `lays`. */
    replay: lays => {
      starts()
      quiet = true
      lays()
      quiet = false
      paintsAll()
    },
    draw: target => {
      const left = area.left * cell
      const top = area.top * cell
      const { a: scale, e, f } = target.getTransform()
      const x = e + left * scale
      const y = f + top * scale
      const near = value => Math.abs(value - Math.round(value)) < 0.02
      // At its own sharpness the picture goes pixel on pixel, with no smoothing.
      if (Math.abs((scale * cell) / sharp - 1) < 1e-4 && near(x) && near(y)) {
        target.save()
        target.setTransform(1, 0, 0, 1, 0, 0)
        target.drawImage(picture, Math.round(x), Math.round(y))
        target.restore()
      } else target.drawImage(picture, left, top, columns * cell, rows * cell)
    },
  }
}
