// The curves of the brush on wet paper, to try on the phone (Anna,
// 2026-12-22: the brush mixed only at the end). Two curves, one after the
// other: the shape says where the brush lays and where it mixes, from its
// center to its edge; the fill says how much it still lays as its load
// ends. The pickup says how much paint it takes from the paper. A fill of
// 0 is the rule of the board, as it was: the shape and the pickup then do
// nothing. Temporary: three rows of the docked tray set them, each with its
// title, its curve and a slider.

/** The knobs: the shape, the fill and the pickup. */
type knob = Shape | Fill | Pick

let knobs = [Shape, Fill, Pick]

let nameOf = (knob: knob) =>
  switch knob {
  | Shape => "shape"
  | Fill => "fill"
  | Pick => "pickup"
  }

/** The title of a knob in its row. */
let titleOf = (knob: knob) =>
  switch knob {
  | Shape => "Shape: pointy to flat"
  | Fill => "Fill: lays along the stroke"
  | Pick => "Pickup: takes along the stroke"
  }

/** The values at the start: the board's rule. */
let shape = 4.
let fill = 0.
let pick = 0.3

/** Each knob is a slider (Anna, 2026-12-22): its place `t`, from 0 at the
 * left to 1 at the right, gives its value. The shape p goes from 1, a
 * pointy brush (its underside is a cone, y = x), to 10, a flat one (y =
 * x^10), on a log scale. The fill q is a power that goes both ways: the
 * middle is 1, a straight line; to the left 1/20, to the right 20, on a log
 * scale; its first 8% is the board's rule, 0. The pickup m goes from 0 to
 * 1. */
let board = 0.08

/** The widest power: 20, and its root 1/20. */
let most = Math.log2(20.)

/** A power from a place on a half: -1 gives 1/20, 0 gives 1, 1 gives 20. */
let power = (u: float) => Math.pow(2., ~exp=u *. most)

let valueAt = (knob: knob, t: float) => {
  let t = Math.max(0., Math.min(1., t))
  switch knob {
  | Shape => Math.pow(10., ~exp=t)
  | Fill if t < board => 0.
  | Fill => power(t < 0.5 ? (t -. 0.5) /. (0.5 -. board) : (t -. 0.5) /. 0.5)
  | Pick => t
  }
}

/** The place of a value on its slider. */
let placeOf = (knob: knob, value: float) => {
  let u = Math.log2(Math.max(value, 1e-6)) /. most
  switch knob {
  | Shape => Math.log10(Math.max(value, 1.))
  | Fill if value == 0. => 0.
  | Fill => u < 0. ? 0.5 +. u *. (0.5 -. board) : 0.5 +. u *. 0.5
  | Pick => value
  }
}

/** A saved value out of its slider reads as its end, and a wrong one as its
 * default. */
let known = (knob: knob, value: float, ~default) =>
  if Float.isNaN(value) || value < 0. {
    default
  } else {
    switch knob {
    | Shape => Math.max(1., Math.min(10., value))
    | Fill => value == 0. ? 0. : Math.max(0.05, Math.min(20., value))
    | Pick => Math.min(1., value)
    }
  }

/** A value as its row writes it. */
let labelOf = (knob: knob, value: float) => {
  let two = value->Float.toFixed(~digits=2)
  switch knob {
  | Shape => `p = ${two}`
  | Fill => value == 0. ? "board" : `q = ${two}`
  | Pick => `m = ${two}`
  }
}

let mix = (a, b, t) => a +. (b -. a) *. t

/** The load from which the brush on wet paper keeps its pure color, and the
 * load under which it mixes the most, with a straight line between. A full
 * brush is empty after 600 px, so it mixes from 30 px, and the most from
 * 170 px. Anna, 2026-12-23: with 0.9 and 0, the mix showed twice too
 * late, and with 0.5 and 0, as on the board, the brush was unusable.
 * Anna, 2026-12-25: with 0.6 and `takes` 0.3, the mix showed too
 * late and then ended too fast. On a line 42 px wide, it now shows from about
 * 105 px and ends at about 300; it was 127 and 290. */
let pure = 0.95
let mixed = 0.72

/** The most paint that the brush takes at one touch, by the board's rule. */
let takes = 0.15

/** The share of the board's rule that a load keeps pure. */
let cover = load => Math.max(0., Math.min(1., (load -. mixed) /. (pure -. mixed)))

/** How wet a brush that mixes is, from 0 to 1: it takes the paint and lays it
 * farther on. Over an opacity of 50%, it gets wetter up to 100%, and as its load
 * goes from `mixed` down to `wetFrom`, so a full brush starts to mix as before
 * (Anna, 2026-12-26). Refused: a dry brush at each opacity, whose touch laid 20%
 * at its center and nothing at its edge. */
let wetFrom = 0.35
let wetness = (~load, ~opacity) => {
  let clamp = value => Math.max(0., Math.min(1., value))
  clamp((opacity -. 0.5) /. 0.5) *. clamp((mixed -. load) /. (mixed -. wetFrom))
}

/** The weight of a wet touch at its center, and the most paint that a wet brush
 * takes at one touch: what lies under its center is mostly its own paint. A
 * brush 40 px wide carries a red over a yellow for about 100 px, and turns to
 * orange. With a touch of 0.7, the red hardly mixed. */
let wetLays = 0.5
let wetTakes = 0.5

/** The weight of a touch over paint, at the distance `d` from the center
 * (0 at the center, 1 at the edge), with this load: the cell goes toward
 * the paint by it, and keeps the rest of its own. */
let lays = (~shape, ~fill, ~load, ~d, ~opacity=0.) =>
  if fill == 0. {
    let pure = cover(load)
    let wet = wetness(~load, ~opacity)
    mix(mix(0.2, wetLays, wet), 1., pure) *. mix(mix(1. -. d, 1. -. d *. d, wet), 1., pure)
  } else {
    Math.pow(Math.max(load, 0.), ~exp=fill) *. (1. -. Math.pow(Math.min(d, 1.), ~exp=shape))
  }

/** How much of the paint under its tip the brush takes, with this load. */
let picks = (~fill, ~pick, ~load, ~opacity=0.) =>
  fill == 0. ? mix(mix(takes, wetTakes, wetness(~load, ~opacity)), 0., cover(load)) : pick *. (1. -. Math.pow(Math.max(load, 0.), ~exp=fill))

/** Every setting of the brush on wet paper, for the bench (`brush.html`,
 * Anna, 2026-12-22). The defaults are the brush as it is: the GPU follows
 * the shape, the fill and the pickup, and keeps the defaults of the rest. */
type model = {
  /** The px of stroke that empty a full brush. */
  length: float,
  /** The shape p, the fill q (0 for the board's rule) and the pickup m. */
  shape: float,
  fill: float,
  pick: float,
  /** How the load changes the shape: p × load^edges, so an emptying brush
   * mixes more at its edge. 0: no change. */
  edges: float,
  /** The length of the point where a line runs out on bare paper, in radii of
   * the brush there: see `pointed`. 0: the line never narrows. */
  point: float,
  /** How much ink the brush carries: the weight of a touch is
   * min(1, ink × load^q × (1 − d^p)). Above 1, the center stays full and
   * the edge fades, so a pointy brush draws a line that keeps its point,
   * and narrows as it empties (Anna, 2026-12-22). */
  ink: float,
  /** The soft edge: a share of the radius where the touch fades out, for
   * a wide brush; a thin brush stays sharp (Anna, 2026-12-22: a wide brush
   * looked like a marker). The share grows with the radius, full from
   * `wide` units. 0: a sharp edge. */
  soft: float,
  /** The smudge: each touch drags the paint from behind it, half a radius
   * back, into the cells under it, by this share at its center: the paint
   * under the brush smears. 0: no smudge. */
  smudge: float,
  /** Where the brush picks up: 0 under its center only, 1 from the whole
   * disc, more from its edge. */
  pickEdge: float,
  /** The paint that wet paper gives back to the brush at each touch, and
   * the load it stops at. */
  wetRate: float,
  wetCap: float,
  /** The space between two touches, a share of the radius. */
  spacing: float,
  /** The rule of the board: the px of the rim where the edge of the brush
   * fades out, so its edge is smooth at the pen's resolution (Anna,
   * 2026-12-22, from the bench). 0: a hard edge. */
  rim: float,
  /** The px of a cell of the paper: 1 on the pad, 2 on the bench, which
   * draws a quarter of the pixels. The soft edge reads the radius in px. */
  cell: float,
}

let model = {
  // The board's reach (Anna, 2026-12-22: the board's rule on the phone);
  // 1500 before.
  length: 600.,
  shape,
  fill,
  pick,
  edges: 0.,
  ink: 1.,
  soft: 0.,
  smudge: 0.,
  point: 10.,
  pickEdge: 0.,
  wetRate: 0.03,
  // The paint under the brush goes out with it on bare paper: 210 units of line,
  // or 420 with the smudge, whose first part keeps its width. It mixes as before,
  // since a load under `mixed` mixes the most. Refused (Anna, 2026-12-26): 0.12,
  // as on the board: the line got a fifth of its width at once, and ended.
  wetCap: 0.35,
  spacing: 1. /. 3.,
  rim: 1.5,
  cell: 1.,
}

/** The least and the most load that the point of a line takes: 120 and 360 of
 * the 600 units of a full brush. */
let pointLeast = 0.2
let pointMost = 0.6

/** The width of a line on bare paper, as a share of its brush, at this load.
 * Its point is as long as `perRadius` × radius, in loads. The line gets narrow
 * slowly, then fast, then gently, as Anna drew it (2026-12-24). Refused: a
 * straight point of 120 units for every brush: a wide one ended round, since
 * the disc before hid the point. */
let pointed = (~perRadius, ~load, ~radius) =>
  if perRadius <= 0. {
    1.
  } else {
    let long = Math.max(pointLeast, Math.min(pointMost, perRadius *. radius))
    let gone = 1. -. Math.max(0., Math.min(1., load /. long))
    let left = 1. -. Math.pow(gone, ~exp=1.5)
    left *. left
  }

/** The share of a cell at `dpx` from the center that a disc of `radius`
 * covers: with a rim, it fades over the rim's px, half in, half out. */
let covers = (model: model, ~dpx, ~radius) =>
  radius <= 0.
    ? 0.
    : model.rim > 0.
    ? Math.max(0., Math.min(1., (radius -. dpx) /. model.rim +. 0.5))
    : dpx <= radius ? 1. : 0.

/** The radius in px from which the soft edge is whole. */
let wide = 10.

/** The weight of the soft edge at the distance `d` from the center, for a
 * brush of this radius: 1 inside, down to 0 at the edge, smooth. */
let edgeAt = (model: model, ~radius, ~d) => {
  let share = model.soft *. Math.max(0., Math.min(1., (radius *. model.cell -. 1.) /. (wide -. 1.)))
  if share <= 0. {
    1.
  } else {
    let t = Math.max(0., Math.min(1., (1. -. d) /. share))
    t *. t *. (3. -. 2. *. t)
  }
}

/** The shape at this load. */
let shapeAt = (model: model, ~load) =>
  model.edges == 0. ? model.shape : Math.max(0.05, model.shape *. Math.pow(Math.max(load, 0.), ~exp=model.edges))

/** The same rules in GLSL, for the GPU. */
let glsl = `
float tunePure(float load) {
  return clamp((load - ${mixed->Float.toString}) / ${(pure -. mixed)->Float.toString}, 0.0, 1.0);
}
float tuneWet(float load, float opacity) {
  return clamp((opacity - 0.5) / 0.5, 0.0, 1.0) * clamp((${mixed->Float.toString} - load) / ${(mixed -. wetFrom)->Float.toString}, 0.0, 1.0);
}
float tuneLays(float shape, float fill, float load, float d, float opacity) {
  if (fill == 0.0) {
    float pure = tunePure(load);
    float wet = tuneWet(load, opacity);
    return mix(mix(0.2, ${wetLays->Float.toString}, wet), 1.0, pure) * mix(mix(1.0 - d, 1.0 - d * d, wet), 1.0, pure);
  }
  return pow(max(load, 0.0), fill) * (1.0 - pow(min(d, 1.0), shape));
}
float tunePointed(float perRadius, float load, float radius) {
  if (perRadius <= 0.0) return 1.0;
  float len = clamp(perRadius * radius, ${pointLeast->Float.toString}, ${pointMost->Float.toString});
  float left = 1.0 - pow(1.0 - clamp(load / len, 0.0, 1.0), 1.5);
  return left * left;
}
float tunePicks(float fill, float pick, float load, float opacity) {
  return fill == 0.0 ? mix(mix(${takes->Float.toString}, ${wetTakes->Float.toString}, tuneWet(load, opacity)), 0.0, tunePure(load)) : pick * (1.0 - pow(max(load, 0.0), fill));
}
`
