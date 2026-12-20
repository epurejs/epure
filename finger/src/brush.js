// The brush: one for the board and for a wet page. It has a paint and a load.
import { charge, emptyBrush, soak, wet } from './paint.js'

/** The ms of a touch before it charges the brush: a shorter one is a tap. */
const still = 180

export const makeBrush = onChange => {
  let brush = emptyBrush
  const set = next => {
    brush = next
    onChange(brush)
  }
  return {
    read: () => brush,
    set,
    rinse: () => set(emptyBrush),
    /** A tap on a paint: the brush is full of it, and loses the paint it had. */
    taps: color => set(charge(color)),
    /** At the lift of a stroke, a wet brush keeps no paint for the next one. */
    lifts: () => brush.load <= wet && set(emptyBrush),
  }
}

/** A finger that rests charges the brush with a paint, the longer the more.
 * `adds` says how: the board mixes with `soak`, the page gives `load`.
 * `show` gets the place of the finger on the screen, then null. The answer
 * ends the charge, and says whether there was one. */
export const startPress = (brush, color, event, show, adds = soak) => {
  const { clientX: x, clientY: y } = event
  const since = performance.now() + still
  let until = since
  let charges = false
  let ended = false
  const step = () => {
    if (ended) return
    const now = performance.now()
    if (now > since) {
      charges = true
      brush.set(adds(brush.read(), color, now - until))
      until = now
      show({ x, y })
    }
    requestAnimationFrame(step)
  }
  requestAnimationFrame(step)
  return () => {
    ended = true
    if (charges) show(null)
    return charges
  }
}
