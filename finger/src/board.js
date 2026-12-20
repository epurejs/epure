import { startPress } from './brush.js'
import { Board, ofHex, toHex } from './pen.js'
import { dab, smear } from './paint.js'

export const tubes = ['#ffffff', '#111111', '#d6453d', '#e0a21b', '#3c9d4e', '#2f6fd0', '#b2459e']

/** The rows that show: 70% of the pen's board, so the drawing has more room. */
const rows = Math.round(Board.rows * 0.7)

// The board of paint. A tap fills the brush with the paint under
// it, which is then the color of the pen. A drag mixes: it lays
// the paint of the brush, until the brush is empty. `saved` is the paint as
// text, and `onPaint` gives it after each change.
//
// A press that does not move charges the brush: with the paint under the
// finger, or with the color of `read` on an empty place. The first move ends
// the charge until the lift. `onPress` gives the place of the finger during the
// press, then null.
export const makeBoard = (canvas, { saved, brush, read, onPick, onPaint, onPress }) => {
  const context = canvas.getContext('2d')
  let paint = saved ? Board.decode(saved) : Board.make()
  let stroke = null

  canvas.width = Board.cols
  canvas.height = rows
  const draw = () => context.putImageData(new ImageData(paint.rgba, Board.cols, Board.rows), 0, 0)
  draw()

  const place = event => {
    const box = canvas.getBoundingClientRect()
    return {
      x: ((event.clientX - box.left) / box.width) * Board.width,
      y: ((event.clientY - box.top) / box.height) * rows * Board.cell,
    }
  }

  canvas.addEventListener('contextmenu', event => event.preventDefault())
  canvas.addEventListener('pointerdown', event => {
    if (stroke) return
    canvas.setPointerCapture(event.pointerId)
    const point = place(event)
    const endPress = startPress(brush, Board.at(paint, point) ?? ofHex(read()), event, onPress)
    stroke = { id: event.pointerId, last: point, moved: false, endPress }
  })
  canvas.addEventListener('pointermove', event => {
    if (event.pointerId !== stroke?.id) return
    const point = place(event)
    if (!stroke.moved && Math.hypot(point.x - stroke.last.x, point.y - stroke.last.y) < 6) return
    if (!stroke.moved) stroke.endPress()
    stroke.moved = true
    brush.set(smear(paint, brush.read(), stroke.last, point))
    stroke.last = point
    draw()
  })
  canvas.addEventListener('pointerup', event => {
    if (event.pointerId !== stroke?.id) return
    const { last, moved, endPress } = stroke
    stroke = null
    if (moved) {
      brush.lifts()
      return onPaint(Board.encode(paint))
    }
    // The brush keeps the paint of a press for the next stroke.
    if (endPress()) return
    const under = Board.at(paint, last)
    if (under) {
      onPick(toHex(under))
      brush.taps(under)
    } else if (brush.read().load > 0) {
      brush.set(dab(paint, brush.read(), last))
      draw()
      onPaint(Board.encode(paint))
    } else brush.taps(ofHex(read()))
  })
  canvas.addEventListener('pointercancel', event => {
    if (event.pointerId !== stroke?.id) return
    stroke.endPress()
    stroke = null
    onPaint(Board.encode(paint))
  })

  return {
    isEmpty: () => Board.isEmpty(paint),
    clean: () => {
      paint = Board.make()
      draw()
      onPaint('')
    },
  }
}
