// The rule of the wet brush of the bench (`WetBrush`), 2026-12-23. A full brush lays its own paint, pure, for a
// long way; an empty one only moves the paint that is there.
//
// The brush is a square of texels, one for each cell of the paper under it.
// At each touch, each texel and its cell exchange a share of their paint, so
// the paint is moved and none is made or lost. The reserve of the brush then
// puts fresh paint in its texels, and a texel that is all fresh takes
// nothing from the paper. The reserve goes down with the length of the line;
// it leaves the edge first, where the brush presses less, and the center
// last.
//
// Paint is kept as its optical density (-ln of the linear light) times its
// amount, and the amount. Paints then mix as pigments, by a plain weighted
// mean: blue and yellow give green, and the blend of the GPU can do it.

/** The radii of line that empty a brush of fill 1. */
let reach = 200.

/** The radii of line in which a texel exchanges its paint: a wide brush
 * carries paint farther. */
let carry = 0.45

/** The exponent of the pressure, 1 - d^p, from the point, 0 to 1. */
let powerOf = point => Math.pow(10., ~exp=1. -. point)

/** The px between two touches. Above 3 px a wide brush shows a moiré. */
let spacing = width => Math.max(1., Math.min(3., width /. 12.))

/** The least light of a paint: a channel with no light would win every mix. */
let floor = 0.002

/** The density of a paint: -ln of its linear light. */
let density = (color: Color.t) => {
  let shown = Color.shown(color)
  Color.linear(shown.l, shown.c, shown.h)->Array.map(value => -.Math.log(Math.max(floor, Math.min(1., value))))
}

/** `pressure`: at `dpx` px from the center, 1 at the center, with a rim of
 * one px. `fresh`: how much of a texel is the brush's own paint; above a load
 * of a half, all of it. `share`: what a texel exchanges with its cell in a
 * step, over the carry length. `feed`: what the reserve puts in a texel. */
let glsl = `
float pressure(float dpx, float radius, float power) {
  return (1.0 - pow(min(1.0, dpx / radius), power)) * clamp(radius - dpx + 0.5, 0.0, 1.0);
}
float fresh(float load, float w) { return smoothstep(0.0, 1.0, 2.0 * load - 0.4 * (1.0 - w)); }
float share(float stride, float w, float f) { return 1.0 - exp(-stride * w * (1.0 + 3.0 * f)); }
float feed(float stride, float f) { return f >= 0.999 ? 1.0 : 1.0 - exp(-stride * f / (1.0 - f)); }
`
