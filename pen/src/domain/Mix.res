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
  {name: "litmus", sign: "⇌", title: "Litmus", help: "A warm paint is an acid and a cool one a base: each turns the hue under it its own way."},
  {name: "fluorescent", sign: "∗", title: "Fluorescent", help: "The paint takes the blue light under it, and gives it back as its own color."},
  {name: "film", sign: "∿", title: "Oil film", help: "The two colors make a film of oil: their light is its thickness, which gives its color."},
  {name: "opponent", sign: "⊥", title: "Opponent", help: "The paint gives only its red or its green: the light, the blue and the yellow under it stay."},
  {name: "permute", sign: "σ", title: "Permute", help: "The paint puts the red, the green and the blue under it in other places. A grey stays grey."},
  {name: "solar", sign: "∩", title: "Solar", help: "The lights add up, and past the full light they fold back to the dark."},
  {name: "contrast", sign: "≠", title: "Contrast", help: "The color under the paint goes away from the color of the paint."},
  {name: "xor", sign: "⊕", title: "Exclusive or", help: "The bits of the two colors that are the same go out."},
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
 * strange ones. Above them lie the eight of 2027-01-01, from chemistry, optics and
 * color theory: Anna tried them and kept them all. The list above keeps its own order: a stroke, a file and the GPU know a mode
 * by its place there. */
let columns = 3
let shown = [
  ...["flat", "over", "difference"],
  ...["multiply", "add", "hue"],
  ...["darken", "lighten", "subtract"],
  ...["pigment", "grain", "litmus"],
  ...["opponent", "contrast", "film"],
  ...["fluorescent", "solar", "permute"],
  ...["xor"],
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

let at = (rgb, index) => rgb->Array.getUnsafe(index)

let zip = (a, b, f) => a->Array.mapWithIndex((v, i) => f(v, b->Array.getUnsafe(i)))

/** Pigments mix in their absorbance, as in Kubelka-Munk. */
let ks = v => {
  let v = Math.max(v, 0.001)
  (1. -. v) *. (1. -. v) /. (2. *. v)
}
let unks = k => 1. +. k -. Math.sqrt(k *. k +. 2. *. k)

let mixed = (a, b, t) => a +. (b -. a) *. t

/** The two axes of the color: from green to red, and from blue to yellow. */
let axesOf = (color: Color.t) => {
  let turn = color.h *. Math.Constants.pi /. 180.
  (color.c *. Math.cos(turn), color.c *. Math.sin(turn))
}

let ofAxes = (l, a, b): Color.t => {
  let c = Math.hypot(a, b)
  let h = c > 0.00001 ? Math.atan2(~y=b, ~x=a) *. 180. /. Math.Constants.pi : 0.
  {l: clamp01(l), c, h: h < 0. ? h +. 360. : h}
}

/** How far the litmus turns the hue, in degrees: a warm paint one way, a cool one the other. */
let litmusTurn = (paint: Color.t) => 700. *. paint.c *. Math.cos((paint.h -. 50.) *. Math.Constants.pi /. 180.)

/** The light of a color of the screen, as the eye weighs it. */
let weight = rgb => 0.3 *. at(rgb, 0) +. 0.59 *. at(rgb, 1) +. 0.11 *. at(rgb, 2)

/** The color that the mode makes of the paint and of the cell under it,
 * as it was before the stroke: the touch mixes the cell toward it. */
let target = (mode: int, ~under: Color.t, ~paint: Color.t): Color.t => {
  let both = (f: (float, float) => float) => ofRgb(zip(rgbOf(under), rgbOf(paint), f))
  let onScreen = f => {
    let shown = color => rgbOf(color)->Array.map(Color.toScreen)
    ofRgb(f(shown(under), shown(paint))->Array.map(value => Color.ofScreen(clamp01(value))))
  }
  switch mode {
  | 1 => both((u, v) => u *. v)
  | 2 => both((u, v) => Math.min(1., u +. v))
  | 3 => both((u, v) => Math.max(0., u +. v -. 1.))
  | 4 => both(Math.max)
  | 5 => both(Math.min)
  | 6 => both((u, v) => Math.abs(u -. v))
  | 7 => both((u, v) => unks((ks(u) +. ks(v)) /. 2.))
  | 8 => {l: under.l, c: Math.max(under.c, paint.c *. 0.5), h: paint.h}
  // Litmus. A grey has no hue to turn, so it first takes some of the paint's.
  | 11 => {
      let ((a, b), (pa, pb)) = (axesOf(under), axesOf(paint))
      let dye = 0.6 *. (1. -. Math.min(1., under.c *. 10.))
      let turned = ofAxes(under.l, a +. dye *. pa, b +. dye *. pb)
      {...turned, h: Float.mod(turned.h +. litmusTurn(paint) +. 720., 360.)}
    }
  // Fluorescent: the short light goes in, and comes out as the paint.
  | 12 => {
      let (u, v) = (rgbOf(under), rgbOf(paint))
      let taken = 0.15 *. at(u, 0) +. 0.3 *. at(u, 1) +. 0.7 *. at(u, 2)
      let left = (k, share) => clamp01(at(u, k) *. share +. 1.5 *. taken *. at(v, k))
      ofRgb([left(0, 0.9), left(1, 0.55), left(2, 0.15)])
    }
  // Film of oil: the waves of red, green and blue light meet at each thickness.
  | 13 =>
    onScreen((u, v) => {
      let thick = 0.35 +. 1.1 *. weight(u) +. 0.9 *. weight(v)
      let wave = (k, length) =>
        mixed(0.5 -. 0.5 *. Math.cos(2. *. Math.Constants.pi *. thick *. 540. /. length), at(v, k), 0.15)
      [wave(0, 650.), wave(1, 540.), wave(2, 440.)]
    })
  // Opponent, by Hering.
  | 14 => {
      let ((_, b), (a, _)) = (axesOf(under), axesOf(paint))
      ofAxes(under.l, 1.3 *. a, b)
    }
  | 15 =>
    onScreen((u, v) => [
      mixed(at(u, 1), at(u, 2), at(v, 0)),
      mixed(at(u, 2), at(u, 0), at(v, 1)),
      mixed(at(u, 0), at(u, 1), at(v, 2)),
    ])
  // Solar, after Sabattier.
  | 16 => onScreen((u, v) => zip(u, v, (u, v) => 1. -. Math.abs(1. -. u -. v)))
  // Contrast, after Chevreul.
  | 17 => {
      let ((a, b), (pa, pb)) = (axesOf(under), axesOf(paint))
      ofAxes(under.l +. 0.35 *. (under.l -. paint.l), 1.3 *. a -. pa, 1.3 *. b -. pb)
    }
  // Four bits for each channel. Refused: eight, where the rounding of wet paint, which holds
  // half floats, turned whole areas to another color.
  | 18 =>
    onScreen((u, v) =>
      zip(u, v, (u, v) => {
        let bits = value => Math.round(value *. 15.)->Float.toInt
        Int.toFloat(Int.bitwiseXor(bits(u), bits(v))) /. 15.
      })
    )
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
vec3 mixToLight(vec3 v) {
  return mix(v / 12.92, pow((v + 0.055) / 1.055, vec3(2.4)), step(0.04045, v));
}
vec3 mixToScreen(vec3 v) {
  return mix(12.92 * v, 1.055 * pow(v, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, v));
}
vec2 mixAxes(vec3 c) { return c.y * vec2(cos(radians(c.z)), sin(radians(c.z))); }
vec3 mixOfAxes(float l, vec2 ab) {
  float c = length(ab);
  float h = c > 1e-5 ? degrees(atan(ab.y, ab.x)) : 0.0;
  return vec3(clamp(l, 0.0, 1.0), c, h < 0.0 ? h + 360.0 : h);
}
// The modes on the light, the chroma and the hue.
bool mixHasHue(int mode) { return mode == 8 || mode == 11 || mode == 14 || mode == 17; }
vec3 mixHue(int mode, vec3 under, vec3 paint) {
  if (mode == 8) return vec3(under.x, max(under.y, paint.y * 0.5), paint.z);
  vec2 u = mixAxes(under), v = mixAxes(paint);
  if (mode == 14) return mixOfAxes(under.x, vec2(1.3 * v.x, u.y));
  if (mode == 17) return mixOfAxes(under.x + 0.35 * (under.x - paint.x), 1.3 * u - v);
  vec3 turned = mixOfAxes(under.x, u + 0.6 * (1.0 - min(1.0, under.y * 10.0)) * v);
  turned.z = mod(turned.z + 700.0 * paint.y * cos(radians(paint.z - 50.0)) + 720.0, 360.0);
  return turned;
}
// The modes on the colors of the screen.
vec3 mixScreen(int mode, vec3 u, vec3 v) {
  if (mode == 13) {
    vec3 eye = vec3(0.3, 0.59, 0.11);
    float thick = 0.35 + 1.1 * dot(u, eye) + 0.9 * dot(v, eye);
    return mix(0.5 - 0.5 * cos(6.283185307 * thick * 540.0 / vec3(650.0, 540.0, 440.0)), v, 0.15);
  }
  if (mode == 15) return mix(u.gbr, u.brg, v);
  if (mode == 16) return 1.0 - abs(1.0 - u - v);
  return vec3(ivec3(floor(u * 15.0 + 0.5)) ^ ivec3(floor(v * 15.0 + 0.5))) / 15.0;
}
// The modes on linear light, and those of the screen.
vec3 mixLight(int mode, vec3 u, vec3 v) {
  if (mode == 1) return u * v;
  if (mode == 2) return min(vec3(1.0), u + v);
  if (mode == 3) return max(vec3(0.0), u + v - 1.0);
  if (mode == 4) return max(u, v);
  if (mode == 5) return min(u, v);
  if (mode == 6) return abs(u - v);
  if (mode == 12)
    return min(vec3(1.0), u * vec3(0.9, 0.55, 0.15) + 1.5 * dot(u, vec3(0.15, 0.3, 0.7)) * v);
  if (mode > 12) {
    vec3 on = mixScreen(mode, mixToScreen(clamp(u, 0.0, 1.0)), mixToScreen(clamp(v, 0.0, 1.0)));
    return mixToLight(clamp(on, 0.0, 1.0));
  }
  return mixUnks((mixKs(u) + mixKs(v)) / 2.0);
}
// The modes that lay the paint as it is: over, grain and flat.
bool mixCovers(int mode) { return mode < 1 || mode == 9 || mode == 10; }
vec3 mixTarget(int mode, vec3 under, vec3 paint) {
  if (mixCovers(mode)) return paint;
  if (mixHasHue(mode)) return mixHue(mode, under, paint);
  return mixOfRgb(mixLight(mode, mixRgb(under), mixRgb(paint)));
}
// The same, from linear light to linear light.
vec3 mixLit(int mode, vec3 under, vec3 paint) {
  return mixHasHue(mode) ? mixRgb(mixHue(mode, mixOfRgb(under), mixOfRgb(paint))) : mixLight(mode, under, paint);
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
vec4 mixLine(int mode, vec4 below, vec4 paint, vec2 cell) {
  float a = paint.a * mixShare(mode, floor(cell.x), floor(cell.y));
  vec3 shown = paint.rgb;
  if (below.a > 0.0 && !mixCovers(mode)) {
    vec3 under = mixToLight(clamp(below.rgb / below.a, 0.0, 1.0));
    vec3 own = mixToLight(paint.rgb);
    vec3 light = mixLit(mode, under, own);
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
