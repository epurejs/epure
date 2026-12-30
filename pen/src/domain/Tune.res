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
 * brush mixes after 5% of its length (`lengthOf`), and the most after 28%: a
 * line 40 px wide from 38 px, and the most from 213 px. Anna, 2026-12-23: with 0.9 and 0, the mix showed twice too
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

/** How much a brush that met paint is the smudge, from 0 to 1, as its load goes
 * from `mixed` down to `wetFrom` (Anna, 2026-12-26). */
let smears = (~load) => Math.max(0., Math.min(1., (mixed -. load) /. (mixed -. wetFrom)))

/** The lanes of a brush that mixes, across its way: each holds a color and an
 * amount of its own, so lines along the way stay apart (Anna, 2026-12-26).
 * With 8, a thin line fell between two lanes. They lie on this share of
 * the radius on each side. */
let lanes = 24
let across = 0.95

/** On a phone, 3 lanes: 24 were too slow there (Anna, 2026-12-29). Refused: one
 * lane, which mixed all that lay under the brush. */
let phoneLanes = 3

/** Where the middle of a lane lies from the center, in radii. */
let laneAt = (index, ~lanes) => ((Int.toFloat(index) +. 0.5) /. Int.toFloat(lanes) *. 2. -. 1.) *. across

/** The places that a lane reads on its line under the brush, front to back. Its
 * neighbor reads between them, so a thin line across the way is not lost. */
let reads = 12
let readAt = (~lane, ~read) => {
  let shift = Float.mod(Int.toFloat(lane) *. 0.618, 1.)
  (Int.toFloat(read) +. shift) /. Int.toFloat(reads) *. 2. -. 1.
}

/** The turn between two reads of a brush that is one lane: the golden angle, so
 * they lie evenly over its disc. */
let golden = 2.39996

/** The place of a read from the center, in radii: along the way, then across it. */
let placeAt = (~lanes, ~lane, ~read) =>
  if lanes == 1 {
    let far = Math.sqrt((Int.toFloat(read) +. 0.5) /. Int.toFloat(reads)) *. across
    let turn = Int.toFloat(read) *. golden
    (Math.cos(turn) *. far, Math.sin(turn) *. far)
  } else {
    let side = laneAt(lane, ~lanes)
    (readAt(~lane, ~read) *. Math.sqrt(1. -. side *. side), side)
  }

/** How much of the paint over the mean stays in a lane after a third of a
 * radius (Anna, 2026-12-26): the trail goes farther out of a drawing. With 0, it
 * ended at once. A brush with a load keeps all of it. */
let carries = 0.85
let keeping = (~load, ~step) => Math.pow(mix(1., carries, smears(~load)), ~exp=step)

/** Every setting of the brush on wet paper, for the bench (`brush.html`,
 * Anna, 2026-12-22). The defaults are the brush as it is: the GPU follows
 * the shape, the fill and the pickup, and keeps the defaults of the rest. */
type model = {
  /** The px of stroke that empty a full brush 100 px wide, and the power of the
   * width for the others: see `lengthOf`. */
  long: float,
  power: float,
  /** The shape p, the fill q (0 for the board's rule) and the pickup m. */
  shape: float,
  fill: float,
  pick: float,
  /** How the load changes the shape: p × load^edges, so an emptying brush
   * mixes more at its edge. 0: no change. */
  edges: float,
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
  /** The smudge: it mixes with bare paper as with paint, whatever its load. */
  smudges: bool,
  /** The smudge of the pencil: its hollows take almost none of it. */
  grained: bool,
  /** The px of a cell of the paper: 1 on the pad, 2 on the bench, which
   * draws a quarter of the pixels. The soft edge reads the radius in px. */
  cell: float,
}

let model = {
  long: 1000.,
  power: 0.3,
  shape,
  fill,
  pick,
  edges: 0.,
  ink: 1.,
  soft: 0.,
  smudge: 0.,
  pickEdge: 0.,
  wetRate: 0.03,
  // The paint under the brush goes out with it on bare paper. It mixes as before,
  // since a load under `mixed` mixes the most. Refused (Anna, 2026-12-26): 0.12,
  // as on the board: the line got a fifth of its width at once, and ended.
  wetCap: 0.35,
  spacing: 1. /. 3.,
  rim: 1.5,
  smudges: false,
  grained: false,
  cell: 1.,
}

/** A finger smudges with its own size, in points of the screen at each zoom, and with its own
 * strength, whatever the brush of the pen. Refused: twice the width of the pen, which felt
 * as a line, and 50% or 80% for gouache, too weak (Anna, 2026-12-30). */
let fingerWidth = 40.

/** The strength of the finger, times the opacity of the pen (Anna, 2026-12-30): all of it on
 * gouache. Ink keeps traces of its lines. */
let fingerOpacity = brush => brush == "ink" ? 0.65 : 1.

/** A smudge on the dry lines of the pencil leaves this share of them in place, as traces,
 * and spreads this share of the rest; what is left goes away with the finger. Refused: a
 * smudge that takes the whole line and blurs it as gouache (Anna, 2026-12-30). */
let traces = 0.45

/** The share that stays, for a smudge at this opacity. */
let tracesAt = opacity => 1. -. (1. -. traces) *. opacity
let spreads = 0.75

/** How much of a touch of the smudge of the pencil a cell takes, by the grain of the paper
 * there: a hollow takes almost none, and stays as it was. Refused: a smudge as smooth as an
 * airbrush (Anna, 2026-12-30), and a cell that keeps more than the finger carries, where the
 * graphite grew along the way. */
let grainAt = (~x, ~y) => {
  let t = Math.max(0., Math.min(1., (Mix.noise(x *. 0.7, y *. 0.7, 3.) -. 0.35) /. 0.35))
  0.02 +. 0.98 *. t *. t *. (3. -. 2. *. t)
}

/** The smudge goes twice as far (Anna, 2026-12-23: it ran out too fast). */
let smudge = {...model, long: 2. *. model.long, smudges: true}

/** The units of stroke that empty a full brush of this radius: a wide brush holds
 * more paint (Anna, 2026-12-26). Refused: 600 units for every brush, where a
 * wide line ended after its own width. Refused: 10 widths and at least 200 units,
 * where a thin line was too short. */
let lengthOf = (model: model, ~radius) => model.long *. Math.pow(2. *. radius /. 100., ~exp=model.power)

/** How far a line on bare paper is in its end, from 0 to 1: the end starts after
 * a fifth of its length. */
let endFrom = 0.8
let ending = load => Math.max(0., Math.min(1., (endFrom -. load) /. endFrom))

/** The end of a line (Anna, 2026-12-26). Its width shrinks to 40%, and its profile
 * across is `1 - r^p`, with r from 0 at the center to 1 at the edge: p goes from 10,
 * nearly sharp, to 1. The whole fades out, since the center of `1 - r^p` alone
 * never does. Refused: a hard point; the smudge as the end, with a round front
 * and a step in the width. */
let narrowest = 0.4
let sharpest = 10.
let bluntest = 1.
let narrows = (~load) => mix(1., narrowest, ending(load))
let sharpness = (~load) => sharpest *. Math.pow(bluntest /. sharpest, ~exp=ending(load))
let fading = (~load) => {
  let t = ending(load)
  1. -. t *. t *. (3. -. 2. *. t)
}

/** The paint that a line on bare paper wants at `dpx` from its middle, from 0 to
 * 1, inside the outline that `covers` gives. */
let profile = (~rim, ~load, ~dpx, ~radius) => {
  let r = Math.min(1., dpx /. (radius *. narrows(~load) +. rim /. 2.))
  (1. -. Math.pow(r, ~exp=sharpness(~load))) *. fading(~load)
}

/** The rim of a brush of this radius, in cells: a brush of about one pixel has a
 * sharp one, or it draws pale pixels at its sides (Anna, 2026-12-29). */
let rimAt = (rim, ~radius) => Math.min(rim, Math.max(0.5, 2. *. radius))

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

/** How soft the eraser is, from 0 to 1: a hard disc at 100%, softer as its
 * opacity goes down, and from the center to the edge at 30% and under (Anna,
 * 2026-12-26). */
let softest = 0.3
let softness = opacity => Math.max(0., Math.min(1., (1. -. opacity) /. (1. -. softest)))

/** The share that the eraser takes off a cell at `dpx` from its line. The
 * edge of the hard disc fades over 1.5 px. */
let eraserRim = 1.5
let erases = (~opacity, ~dpx, ~radius) => {
  let hard = Math.max(0., Math.min(1., (radius -. dpx) /. eraserRim +. 0.5))
  let t = Math.max(0., 1. -. dpx /. radius)
  opacity *. mix(hard, t *. t *. (3. -. 2. *. t), softness(opacity))
}

/** The same rules in GLSL, for the GPU. */
let glsl = `
const int LANES = LANE_COUNT;
const int READS = ${reads->Int.toString};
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
float tuneEnding(float load) {
  return clamp((${endFrom->Float.toString} - load) / ${endFrom->Float.toString}, 0.0, 1.0);
}
float tuneNarrows(float load) {
  return mix(1.0, ${narrowest->Float.toString}, tuneEnding(load));
}
float tuneRim(float rim, float radius) {
  return min(rim, max(0.5, 2.0 * radius));
}
float tuneProfile(float rim, float load, float dpx, float wide) {
  float t = tuneEnding(load);
  float r = min(1.0, dpx / (wide * tuneNarrows(load) + rim / 2.0));
  float sharp = float(${sharpest->Float.toString}) * pow(float(${(bluntest /. sharpest)->Float.toString}), t);
  return (1.0 - (r > 0.0 ? pow(r, sharp) : 0.0)) * (1.0 - t * t * (3.0 - 2.0 * t));
}
float tuneSmears(float load) {
  return clamp((${mixed->Float.toString} - load) / ${(mixed -. wetFrom)->Float.toString}, 0.0, 1.0);
}
float tuneErases(float opacity, float dpx, float radius) {
  float hard = clamp((radius - dpx) / ${eraserRim->Float.toString} + 0.5, 0.0, 1.0);
  float t = max(0.0, 1.0 - dpx / radius);
  float soft = clamp((1.0 - opacity) / ${(1. -. softest)->Float.toString}, 0.0, 1.0);
  return opacity * mix(hard, t * t * (3.0 - 2.0 * t), soft);
}
float tuneKeeping(float load, float stride) {
  return pow(mix(1.0, ${carries->Float.toString}, tuneSmears(load)), stride);
}
float tuneReadAt(int lane, int read) {
  return (float(read) + fract(float(lane) * 0.618)) / float(READS) * 2.0 - 1.0;
}
const float ACROSS = ${across->Float.toString};
// As placeAt.
vec2 tunePlaceAt(int lane, int read) {
  if (LANES == 1) {
    float turn = float(read) * ${golden->Float.toString};
    return vec2(cos(turn), sin(turn)) * sqrt((float(read) + 0.5) / float(READS)) * ACROSS;
  }
  float side = ((float(lane) + 0.5) / float(LANES) * 2.0 - 1.0) * ACROSS;
  return vec2(tuneReadAt(lane, read) * sqrt(1.0 - side * side), side);
}
float tunePicks(float fill, float pick, float load, float opacity) {
  return fill == 0.0 ? mix(mix(${takes->Float.toString}, ${wetTakes->Float.toString}, tuneWet(load, opacity)), 0.0, tunePure(load)) : pick * (1.0 - pow(max(load, 0.0), fill));
}
`
