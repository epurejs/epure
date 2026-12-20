// A brush with an amount of paint, on the pen's board. A tube charges it. A
// stroke adds its paint until the brush is empty. An empty brush is wet: it
// only moves and mixes the paint under it.
import { Board } from './pen.js'

/** The pixels of the board that a charged brush paints before it is empty. */
export const reach = 600
/** The most paint that a wet brush takes from the board. */
export const wet = 0.12

/** `color` is null on a clean brush, and `load` goes from 1 to 0. */
export const emptyBrush = { color: null, load: 0 }
export const charge = color => ({ color, load: 1 })

/** The ms of a press that charges an empty brush to the full. */
export const full = 400

/** The brush after a press of `ms` on a paint. The new paint mixes with the
 * paint that the brush still has, each by its amount. */
export const soak = (brush, color, ms) => {
  const load = Math.min(1, brush.load + ms / full)
  const added = load - brush.load
  if (added <= 0) return brush
  return { color: brush.load > 0 ? Board.blend(brush.color, color, added / load) : color, load }
}

/** The brush after a press of `ms` that gives it this paint alone. */
export const load = (brush, color, ms) => ({ color, load: Math.min(1, brush.load + ms / full) })

const mix = (a, b, t) => a + (b - a) * t

/** How much a brush covers: 1 from a half load up, where it lays its pure
 * paint, then less and less, down to 0 for a wet brush that only mixes. */
export const cover = load => Math.min(1, load / 0.5)

/** One touch of the brush. Answers the brush after it. `ahead` is the place
 * at its front edge: the paint under its center can be its own. */
export const dab = (board, brush, point, ahead = point) => {
  const under = Board.at(board, point)
  let { color, load } = brush
  const pure = cover(load)
  // A full brush stays pure. An empty one takes the paint under it.
  if (under) color = color && load > 0 ? Board.blend(color, under, mix(0.3, 0, pure)) : under
  if (!color) return brush
  const { cell, cols, rows } = Board
  const radius = Board.brush
  // At its end, the paint gets narrow on an empty place.
  const dry = radius * Math.min(1, load / 0.2)
  const lay = mix(0.2, 1, pure)
  for (let cy = Math.max(0, Math.floor((point.y - radius) / cell)); cy < Math.min(rows, (point.y + radius) / cell); cy++) {
    for (let cx = Math.max(0, Math.floor((point.x - radius) / cell)); cx < Math.min(cols, (point.x + radius) / cell); cx++) {
      const d = Math.hypot((cx + 0.5) * cell - point.x, (cy + 0.5) * cell - point.y)
      if (d > radius) continue
      const index = cy * cols + cx
      const old = board.cells[index]
      if (old) Board.sets(board, index, Board.blend(old, color, lay * mix(1 - d / radius, 1, pure)))
      else if (d < dry) Board.sets(board, index, color)
    }
  }
  load = Math.max(0, load - Board.step / reach)
  if (Board.at(board, ahead)) load = Math.max(load, Math.min(wet, load + 0.03))
  return { color, load }
}

/** The brush from `a` to `b`. Answers the brush at `b`. */
export const smear = (board, brush, a, b) => {
  const length = Math.hypot(b.x - a.x, b.y - a.y)
  const count = Math.ceil(length / Board.step)
  const front = (Board.brush + Board.cell) / length
  for (let i = 1; i <= count; i++) {
    const t = i / count
    const point = { x: mix(a.x, b.x, t), y: mix(a.y, b.y, t) }
    const ahead = { x: mix(a.x, b.x, t + front), y: mix(a.y, b.y, t + front) }
    brush = dab(board, brush, point, ahead)
  }
  return brush
}
