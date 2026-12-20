import { Color, Rings, ofHex, toHex } from './pen.js'
import { moveRing, openRing, turned, zoom } from './ring.js'
import { unit } from './unit.js'

const turn = 2 * Math.PI
const { hold, inner, outer, side } = Rings

const makeOverlay = () => {
  const canvas = document.createElement('canvas')
  canvas.id = 'ring'
  document.body.append(canvas)
  const context = canvas.getContext('2d')
  let picture = null
  let pictured = null

  // The square as one picture, a pixel for every 2 units.
  const squarePicture = square => {
    if (pictured === square) return picture
    const n = side / 2
    const image = new ImageData(n, n)
    for (let row = 0; row < n; row++) {
      for (let column = 0; column < n; column++) {
        const point = { x: square.corner.x + (column + 0.5) * 2, y: square.corner.y + (row + 0.5) * 2 }
        const { l, c, h } = Color.shown(Rings.squareColor(square, point))
        const bytes = Color.linear(l, c, h).map(value => Color.toScreen(Math.min(1, Math.max(0, value))) * 255)
        image.data.set([...bytes, 255], (row * n + column) * 4)
      }
    }
    picture = document.createElement('canvas')
    picture.width = picture.height = n
    picture.getContext('2d').putImageData(image, 0, 0)
    pictured = square
    return picture
  }

  const disc = (x, y, r, color, from = 0, to = turn) => {
    context.fillStyle = color
    context.beginPath()
    context.arc(x, y, r, from, to)
    context.fill()
  }

  const drawBand = ({ ring: { base, center, dir }, color }) => {
    const angle = Math.atan2(dir.y, dir.x)
    disc(center.x, center.y, outer + 3, '#0008')
    const slices = 120
    for (let i = 0; i < slices; i++) {
      const from = angle + (i / slices - 0.5) * turn
      context.fillStyle = Color.css(turned(base, (i + 0.5) / slices - 0.5))
      context.beginPath()
      context.arc(center.x, center.y, outer, from, from + turn / slices + 0.01)
      context.arc(center.x, center.y, inner, from + turn / slices + 0.01, from, true)
      context.fill()
    }
    // One half of the center is the first color, the other the new one.
    disc(center.x, center.y, inner, '#222')
    disc(center.x - 0.7, center.y - 0.7, inner - 2, toHex(base), 0.75 * Math.PI, 1.75 * Math.PI)
    disc(center.x + 0.7, center.y + 0.7, inner - 2, toHex(color), -0.25 * Math.PI, 0.75 * Math.PI)
  }

  const drawSquare = ({ square }) => {
    context.fillStyle = '#0008'
    context.fillRect(square.corner.x - 3, square.corner.y - 3, side + 6, side + 6)
    context.drawImage(squarePicture(square), square.corner.x, square.corner.y, side, side)
  }

  // The finger hides its place: a drop above it shows the color.
  const drawMark = ({ finger, color }) => {
    const y = finger.y - 46 < 18 ? finger.y + 46 : finger.y - 46
    disc(finger.x, y, 16, '#fff')
    disc(finger.x, y, 14, toHex(color))
    context.strokeStyle = '#fff'
    context.lineWidth = 1.5
    context.beginPath()
    context.arc(finger.x, finger.y, 6, 0, turn)
    context.stroke()
  }

  return ring => {
    canvas.classList.toggle('open', ring !== null)
    if (!ring) return
    const ratio = (window.devicePixelRatio || 1) / unit()
    canvas.width = Math.round(window.innerWidth * ratio)
    canvas.height = Math.round(window.innerHeight * ratio)
    context.setTransform(ratio * unit() * zoom, 0, 0, ratio * unit() * zoom, 0, 0)
    if (ring.square) drawSquare(ring)
    else drawBand(ring)
    drawMark(ring)
  }
}

/** A tap on the element calls `onTap`. A long press opens the ring on the
 * color of `read`, and each move gives a color to `onColor`. */
export const makeHolder = () => {
  const show = makeOverlay()
  return (element, { read, onTap, onColor }) => {
    let press = null
    let quietUntil = 0

    const end = () => {
      clearTimeout(press?.timer)
      if (press?.ring) {
        quietUntil = performance.now() + 400
        show(null)
      }
      press = null
    }

    element.classList.add('holds')
    element.addEventListener('contextmenu', event => event.preventDefault())
    element.addEventListener('pointerdown', event => {
      if (press || event.button > 0) return
      element.setPointerCapture(event.pointerId)
      const finger = { x: event.clientX / unit(), y: event.clientY / unit() }
      const first = read()
      press = { id: event.pointerId, finger, first, ring: null }
      press.timer = setTimeout(() => {
        press.ring = openRing(ofHex(first), press.finger, { width: innerWidth / unit(), height: innerHeight / unit() })
        show(press.ring)
      }, hold)
    })
    element.addEventListener('pointermove', event => {
      if (event.pointerId !== press?.id) return
      const finger = { x: event.clientX / unit(), y: event.clientY / unit() }
      if (press.ring) {
        press.ring = moveRing(press.ring, finger)
        show(press.ring)
        onColor(toHex(press.ring.color))
      } else if (Math.hypot(finger.x - press.finger.x, finger.y - press.finger.y) > 12) {
        clearTimeout(press.timer)
      }
    })
    element.addEventListener('pointerup', event => {
      if (event.pointerId === press?.id) end()
    })
    element.addEventListener('pointercancel', event => {
      if (event.pointerId !== press?.id) return
      if (press.ring) onColor(press.first)
      end()
    })
    element.addEventListener('click', () => {
      if (performance.now() > quietUntil) onTap()
    })
  }
}
