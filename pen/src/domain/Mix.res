// The mixing modes of wet paper. Each touch of the brush mixes its paint
// into the cell by the mode: toward the color that the mode makes of the
// paint and of the cell as it was before the stroke, so the touches of one
// stroke do not pile up. The paper keeps one layer, as the board (Anna,
// 2026-12-22). Refused: the modes of the edges (bleed, fractal, film, glow,
// arctan), which needed a second layer for the stroke, too slow live.
//
// The rule runs here on the CPU, and the same rule in GLSL in `glsl`: a
// change in one changes the other.

type mode = {
  /** The name the settings keep. */
  name: string,
  /** The sign on the tray: a math sign, no icon. */
  sign: string,
  title: string,
  help: string,
}

let modes: array<mode> = [
  {name: "over", sign: "=", title: "Over", help: "The paint covers by its opacity, as on the board."},
  {name: "multiply", sign: "×", title: "Multiply", help: "The paint darkens what is under it, as a glaze of ink."},
  {name: "add", sign: "+", title: "Add", help: "The paint adds its light to what is under it: colors burn to white."},
  {name: "subtract", sign: "−", title: "Subtract", help: "The paint takes its light away from what is under it."},
  {name: "lighten", sign: "∨", title: "Lighten", help: "The lighter of the paint and what is under it stays."},
  {name: "darken", sign: "∧", title: "Darken", help: "The darker of the paint and what is under it stays."},
  {name: "difference", sign: "Δ", title: "Difference", help: "The distance of the two colors: neon on dark, negative on light."},
  {name: "pigment", sign: "λ", title: "Pigment", help: "The paint mixes as pigments do: blue and yellow give green."},
  {name: "hue", sign: "∠", title: "Hue", help: "The paint gives only its hue: the light and the strength under it stay."},
  {name: "grain", sign: "∷", title: "Grain", help: "The paint settles in grains, as a granulating pigment."},
  {name: "flat", sign: "≡", title: "Flat", help: "The opacities do not add up: a color on itself changes nothing, as with inks for illustration."},
]

/** The place of the flat mode. */
let flat = 10

/** The amount of paint after a paint of this amount lies on another. Flat, they do not add
 * up: the larger one stays (Anna, 2026-12-31: "50% orange on top of 50% orange on paper
 * and get zero change"). */
let amountOf = (mode: int, ~under: float, ~amount: float) =>
  mode == flat ? Math.max(under, amount) : amount +. under *. (1. -. amount)

let over = "over"

/** The modes as their rectangle shows them, three in a row, from the row the closest to
 * the button (Anna, 2026-12-31). The common ones go in pairs, and the last column has the
 * strange ones. The list above keeps its own order: a stroke, a file and the GPU know a mode
 * by its place there. */
let columns = 3
let shown = [
  ...["flat", "over", "difference"],
  ...["multiply", "add", "hue"],
  ...["darken", "lighten", "subtract"],
  ...["pigment", "grain"],
]

let indexOf = (name: string) => Math.Int.max(0, modes->Array.findIndex(mode => mode.name == name))

let modeOf = (name: string) => modes->Array.getUnsafe(indexOf(name))

let known = (name: string) => modes->Array.some(mode => mode.name == name)

// Noise: a hash of a place, smooth noise and its fractal sum.

let fract = x => x -. Math.floor(x)

let hash = (x, y, seed) => fract(Math.sin((x +. seed *. 17.) *. 12.9898 +. (y +. seed *. 31.) *. 78.233) *. 43758.5453)

let smooth = t => t *. t *. (3. -. 2. *. t)

let noise = (x, y, seed) => {
  let (ix, iy) = (Math.floor(x), Math.floor(y))
  let (fx, fy) = (smooth(x -. ix), smooth(y -. iy))
  let mix = (a, b, t) => a +. (b -. a) *. t
  mix(
    mix(hash(ix, iy, seed), hash(ix +. 1., iy, seed), fx),
    mix(hash(ix, iy +. 1., seed), hash(ix +. 1., iy +. 1., seed), fx),
    fy,
  )
}

let clamp01 = x => Math.max(0., Math.min(1., x))

let rgbOf = (color: Color.t) => {
  let s = Color.shown(color)
  Color.linear(s.l, s.c, s.h)->Array.map(clamp01)
}

let ofRgb = rgb => Color.ofLinear(rgb[0]->Option.getOr(0.), rgb[1]->Option.getOr(0.), rgb[2]->Option.getOr(0.))

let zip = (a, b, f) => a->Array.mapWithIndex((v, i) => f(v, b->Array.getUnsafe(i)))

/** Pigments mix in their absorbance, as in Kubelka-Munk. */
let ks = v => {
  let v = Math.max(v, 0.001)
  (1. -. v) *. (1. -. v) /. (2. *. v)
}
let unks = k => 1. +. k -. Math.sqrt(k *. k +. 2. *. k)

/** The color that the mode makes of the paint and of the cell under it,
 * as it was before the stroke: the touch mixes the cell toward it. */
let target = (mode: int, ~under: Color.t, ~paint: Color.t): Color.t => {
  let both = (f: (float, float) => float) => ofRgb(zip(rgbOf(under), rgbOf(paint), f))
  switch mode {
  | 1 => both((u, v) => u *. v)
  | 2 => both((u, v) => Math.min(1., u +. v))
  | 3 => both((u, v) => Math.max(0., u +. v -. 1.))
  | 4 => both(Math.max)
  | 5 => both(Math.min)
  | 6 => both((u, v) => Math.abs(u -. v))
  | 7 => both((u, v) => unks((ks(u) +. ks(v)) /. 2.))
  | 8 => {l: under.l, c: Math.max(under.c, paint.c *. 0.5), h: paint.h}
  | _ => paint
  }
}

/** The color and the alpha of a picture after a vector line lies on it, its colors not
 * multiplied by its alpha. The line mixes only as much as the picture covers: on bare
 * paper it keeps its own color. `x` and `y` are cells, for the grain. The painter does
 * the same in GLSL: see `line`. */
let lays = (mode: int, ~under as (below, held): (Color.t, float), ~paint: Color.t, ~opacity: float, ~share=1.): (
  Color.t,
  float,
) => {
  let a = opacity *. share
  let alpha = amountOf(mode, ~under=held, ~amount=a)
  let covered = a +. held *. (1. -. a)
  let shown = color => rgbOf(color)->Array.map(Color.toScreen)
  let mixed = shown(target(mode, ~under=below, ~paint))
  let (own, old) = (shown(paint), shown(below))
  let at = index => {
    let of_ = rgb => rgb->Array.getUnsafe(index)
    covered == 0.
      ? 0.
      : ((1. -. a) *. held *. of_(old) +. a *. ((1. -. held) *. of_(own) +. held *. of_(mixed))) /. covered
  }
  (ofRgb([at(0), at(1), at(2)]->Array.map(Color.ofScreen)), alpha)
}

/** The grain mode: the share of a touch that a cell takes, by a noise of
 * its place. Other modes: all of it. */
let share = (mode: int, ~x: float, ~y: float) =>
  mode == 9 ? clamp01(0.15 +. 1.4 *. noise(x *. 0.9, y *. 0.9, 0.)) : 1.

/** The same rule in GLSL, for `WetGpu`: colors as vec3 of the lightness,
 * the chroma and the hue. It needs `toLinear` and `fitChroma`. */
let glsl = `
float mixFract(float x) { return x - floor(x); }
float mixHash(float x, float y, float seed) {
  return mixFract(sin((x + seed * 17.0) * 12.9898 + (y + seed * 31.0) * 78.233) * 43758.5453);
}
float mixSmooth(float t) { return t * t * (3.0 - 2.0 * t); }
float mixNoise(float x, float y, float seed) {
  float ix = floor(x), iy = floor(y);
  float fx = mixSmooth(x - ix), fy = mixSmooth(y - iy);
  return mix(mix(mixHash(ix, iy, seed), mixHash(ix + 1.0, iy, seed), fx),
             mix(mixHash(ix, iy + 1.0, seed), mixHash(ix + 1.0, iy + 1.0, seed), fx), fy);
}
vec3 mixRgb(vec3 c) {
  return clamp(toLinear(c.x, fitChroma(c.x, c.y, c.z), c.z), 0.0, 1.0);
}
vec3 mixOfRgb(vec3 rgb) {
  float big = pow(max(dot(vec3(0.4122214708, 0.5363325363, 0.0514459929), rgb), 0.0), 1.0 / 3.0);
  float mid = pow(max(dot(vec3(0.2119034982, 0.6806995451, 0.1073969566), rgb), 0.0), 1.0 / 3.0);
  float small = pow(max(dot(vec3(0.0883024619, 0.2817188376, 0.6299787005), rgb), 0.0), 1.0 / 3.0);
  float l = 0.2104542553 * big + 0.793617785 * mid - 0.0040720468 * small;
  float a = 1.9779984951 * big - 2.428592205 * mid + 0.4505937099 * small;
  float b = 0.0259040371 * big + 0.7827717662 * mid - 0.808675766 * small;
  float c = length(vec2(a, b));
  // A grey has no hue: atan(0, 0) is not a number on some GPUs, and each mix
  // with it lost its color (Anna, 2026-12-24).
  float h = c > 1e-5 ? degrees(atan(b, a)) : 0.0;
  return vec3(l, c, h < 0.0 ? h + 360.0 : h);
}
vec3 mixKs(vec3 v) { v = max(v, vec3(0.001)); return (1.0 - v) * (1.0 - v) / (2.0 * v); }
vec3 mixUnks(vec3 k) { return 1.0 + k - sqrt(k * k + 2.0 * k); }
// The modes 1 to 7, on linear light.
vec3 mixLight(int mode, vec3 u, vec3 v) {
  if (mode == 1) return u * v;
  if (mode == 2) return min(vec3(1.0), u + v);
  if (mode == 3) return max(vec3(0.0), u + v - 1.0);
  if (mode == 4) return max(u, v);
  if (mode == 5) return min(u, v);
  if (mode == 6) return abs(u - v);
  return mixUnks((mixKs(u) + mixKs(v)) / 2.0);
}
vec3 mixTarget(int mode, vec3 under, vec3 paint) {
  if (mode == 8) return vec3(under.x, max(under.y, paint.y * 0.5), paint.z);
  if (mode < 1 || mode > 7) return paint;
  return mixOfRgb(mixLight(mode, mixRgb(under), mixRgb(paint)));
}
// As amountOf.
float mixAmount(int mode, float under, float amount) {
  return mode == 10 ? max(under, amount) : amount + under * (1.0 - amount);
}
float mixShare(int mode, float x, float y) {
  return mode == 9 ? clamp(0.15 + 1.4 * mixNoise(x * 0.9, y * 0.9, 0.0), 0.0, 1.0) : 1.0;
}
`

/** `lays` in GLSL, for a vector line: the picture under it and its paint in sRGB. The
 * answer lies over the picture with the normal blend, its colors multiplied by its alpha. In
 * the flat mode, it takes the place of the picture. */
let line = `
vec3 mixToLight(vec3 v) {
  return mix(v / 12.92, pow((v + 0.055) / 1.055, vec3(2.4)), step(0.04045, v));
}
vec3 mixToScreen(vec3 v) {
  return mix(12.92 * v, 1.055 * pow(v, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, v));
}
vec4 mixLine(int mode, vec4 below, vec4 paint, vec2 cell) {
  float a = paint.a * mixShare(mode, floor(cell.x), floor(cell.y));
  vec3 shown = paint.rgb;
  if (below.a > 0.0 && mode > 0 && mode < 9) {
    vec3 under = mixToLight(clamp(below.rgb / below.a, 0.0, 1.0));
    vec3 own = mixToLight(paint.rgb);
    vec3 light = mode == 8 ? mixRgb(mixTarget(8, mixOfRgb(under), mixOfRgb(own))) : mixLight(mode, under, own);
    shown = mix(shown, mixToScreen(clamp(light, 0.0, 1.0)), below.a);
  }
  // The flat mode gives the picture after the line, which takes the place of the one under it.
  if (mode == 10) {
    float covered = a + below.a * (1.0 - a);
    if (covered <= 0.0) return vec4(0.0);
    float alpha = mixAmount(mode, below.a, a);
    return vec4((shown * a + below.rgb * (1.0 - a)) * (alpha / covered), alpha);
  }
  return vec4(shown * a, a);
}
`
