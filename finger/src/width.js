// The width of a line: the dial of the line button, and the gravity.

// No limit that a finger can reach: only a line of no width, or one of no end.
const least = 0.05
const most = 1e4
const clamp = (value, low, high) => Math.max(low, Math.min(high, value))

/** The width after a drag of the line button. Up or right is more, down or
 * left is less. 80 px double the width: the pen's 36 px are too fine for a
 * finger. */
export const dial = (width, dx, dy) => clamp(width * 2 ** ((dx - dy) / 80), least, most)

/** The tilt, in degrees, that gives the largest and the thinnest line. */
const steep = 50
const large = 5
const thin = 1 / 12
const hair = 0.05

/** The opacity after a drag of the line button: right is more, left is less,
 * 10% for each 20 px. */
export const dialOpacity = (opacity, dx) => clamp(opacity + dx / 200, 0.05, 1)

/** The width of a line while the phone tilts, in degrees: 50 with its top up
 * is large, 0 flat is the width itself, -50 with its top down is a hair. */
export const byTilt = (width, tilt) =>
  Math.max(hair, width * (tilt > 0 ? large ** (Math.min(tilt, steep) / steep) : thin ** (Math.min(-tilt, steep) / steep)))

/** The value follows its last one over `ms`, so a line does not jump. */
export const smooth = (last, next, ms) => last + (next - last) * (1 - Math.exp(-Math.max(0, ms) / 50))
