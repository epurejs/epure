// The pen's ring of hues and its square, under a finger: larger, and always
// in the window. The pen's numbers are for the tip of a pencil, so each place
// of the window is divided by `zoom` before the pen reads it.
import { Rings } from './pen.js'

export const zoom = 1.4
const margin = 4

const scaled = ({ x, y }) => ({ x: x / zoom, y: y / zoom })

/** The color a turn `f` of the hue away. The pen gives a white ring for a
 * white, since a full light holds no tint: here a white shows its hues at a
 * lightness of 0.8. */
export const turned = (base, f) => {
  const white = base.c < Rings.grey && base.l > 0.8
  return Rings.around(white && Math.abs(f) > 0.03 ? { ...base, l: 0.8 } : base, f)
}

/** Opens the ring for a color. The finger starts in the band, on the hue of
 * the color. The ring is above the finger, or below it without room. */
export const openRing = (base, at, size) => {
  const finger = scaled(at)
  const room = { width: size.width / zoom, height: size.height / zoom }
  const reach = Rings.outer + margin
  const up = finger.y - Rings.start - reach >= 0
  const wished = {
    x: Rings.clamp(finger.x, reach, room.width - reach),
    y: Rings.clamp(finger.y + (up ? -Rings.start : Rings.start), reach, room.height - reach),
  }
  // In a corner, the finger still starts in the band.
  const way = Rings.sub(wished, finger)
  const center = Rings.add(finger, Rings.scale(Rings.unit(way), Math.min(Rings.magnitude(way), Rings.outer - margin)))
  const ring = { center, dir: Rings.unit(Rings.sub(finger, center)), base }
  return { ring, room, square: null, color: base, finger }
}

/** The ring after a move of the finger. The center gives the first color
 * back. A crossing of the outer edge opens the square. */
export const moveRing = (open, at) => {
  const finger = scaled(at)
  if (open.square) return { ...open, finger, color: Rings.squareColor(open.square, finger) }
  const zone = Rings.zoneOf(open.ring, finger)
  if (zone === 'Inside') return { ...open, finger, color: open.ring.base }
  const color = turned(open.ring.base, Rings.turnOf(open.ring, finger))
  if (zone === 'Band') return { ...open, finger, color }
  const { corner, h } = Rings.squareAt(color, finger)
  const square = {
    corner: {
      x: Rings.clamp(corner.x, margin, open.room.width - Rings.side - margin),
      y: Rings.clamp(corner.y, margin, open.room.height - Rings.side - margin),
    },
    h,
  }
  return { ...open, finger, square, color: Rings.squareColor(square, finger) }
}
