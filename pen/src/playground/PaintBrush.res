// The brushes that paint, first tries on brushes.html: Oil, Ink, and Ink that
// flows and dries (Anna, 2026-12-23: colors that mix, and one try with drying
// and physics).
//
// Oil is wet on wet (Anna, 2026-12-23: Acrylic, before it, looked like
// glazing). Its tip is a row of bristles across the line. Each bristle has a
// tip, which touches the paper, and a belly, the reserve behind it. A bristle
// takes a share of the paint under it and lays as much of its own, so over a
// full layer only its color changes. The paint it takes goes up the bristle
// and comes down later: the tip keeps its color for a while, turns gently to
// the color of the paper, and carries it farther on. The belly gives only the
// paint that the tip lost, so on bare paper the tip turns to the color of the
// pen again. A
// bristle holds more paint in the middle of the brush than at its sides, as
// the chord of a round brush: the sides change color first, and run out first.
//
// Ink moves the wet paint of the paper (Anna, 2026-12-23: the first
// ones felt like a layer laid over it, with a texture that hid what happens).
// The tip is a disc that holds paint at each of its places, and it travels
// with the hand. At each step, each place of the tip and the paper under it
// exchange a share of their paint: what one gives, the other takes. So the
// tip carries the red it crosses, lays it farther on, and its reserve fills
// only the room that this leaves: the line turns yellow again.
//
// Each cell takes the same exchange in one pass, whatever its place across the
// line: the exchange is stronger where the tip is short. So a line is flat.
//
// Ink that flows and dries has a tip of bristles: a half circle that sweeps the
// paper, one strip for each step. Then the water carries its ink.
//
// A color is its density: minus the log of its linear red, green and blue.
// Mixed there, yellow and blue give green, as paints do and as light does not.
// The paper keeps, for each cell, its density times its amount of paint, and
// its amount. The second texture is the water of the ink that flows.

//
// The mixing modes of `Mix` work on ink and on oil (Anna, 2026-12-24). As on wet
// paper, a mode reads the paper as it was before the line (`base`), so the
// steps of one line do not pile up: the tip lays the color that the mode makes
// of its paint and of the paint there. On bare paper, it lays its own paint.
// The tip then takes its paint from `base` too: else it takes back the color
// that the mode just made, and the mode goes over its own result.

//
// The pencil draws over the paint and takes none of it (Anna, 2026-12-24: a
// brush as Procreate makes them). A stroke first covers a mask, where a cell
// keeps its largest cover, then the paint goes over the paper as it was before
// the stroke, once: a line that crosses itself keeps one tone. The tip sweeps
// the line with no gap, so it needs no stamps and leaves no beads. Two textures
// make its cover (Anna, 2026-12-24): the grain of the paper, which stays in
// place under all the lines, and a chance of the pen, new for each line. The
// tip presses less at its side, so the textures break the edge: a clean edge
// looked like paint. A hard pressure keeps some of the hollows.

type kind = Oil | Oil2 | Ink | Flow | Pencil

/** A stroke for the GPU: x, y, radius, time and flow of each point, the density of
 * its color, the paint in the brush at its start, and its opacity. */
type stroke = {
  mutable points: Float32Array.t,
  mutable count: int,
  /** The hand still draws it: more points come, and the tip stays down. */
  mutable live: bool,
  density: array<float>,
  load: float,
  /** The brush never runs out. */
  endless: bool,
  /** The tip keeps the paint it had at the end of the line before. */
  keeps: bool,
  opacity: float,
  /** The mixing mode, by its index in `Mix.modes`. */
  mode: int,
}

type stripe = {x: float, width: float, density: array<float>}

let densityOf = (color: Color.t) =>
  Color.linear(color.l, color.c, color.h)->Array.map(value =>
    -.Math.log(Math.max(0.004, Math.min(1., value)))
  )

/** `flow` is the strength of the tip there, from 0 to 1. Only the pencil
 * reads it. */
type point = {x: float, y: float, r: float, t: float, flow: float}

/** The settings of a brush that draws over the paint, each from 0 to 1. */
type tips = {
  /** 1 for a sharp edge, 0 for a tip that fades from its center. */
  hardness: float,
  /** How much the hollows of the paper show under a light pressure. */
  grain: float,
  /** The chance of the pen: its share of the texture, and how much it eats
   * the edge of the line. */
  loose: float,
  /** The width at no pressure, as a share of the width of the pen. */
  thin: float,
  /** The flow that no pressure takes away. */
  fade: float,
}

/** A smooth line through the middles of the pieces, in pieces of 2 units,
 * and how many of its points stay as they are when the line gets longer: all
 * but its last piece. */
let pieces = (points: array<point>) => {
  let last = points->Array.length - 1
  if last < 2 {
    (points, Math.Int.min(1, last + 1))
  } else {
    let out = [points->Array.getUnsafe(0)]
    let steady = ref(1)
    for index in 1 to last - 1 {
      if index == last - 1 {
        steady := out->Array.length
      }
      let b = points->Array.getUnsafe(index)
      let a = out->Array.getUnsafe(out->Array.length - 1)
      let next = points->Array.getUnsafe(index + 1)
      let c =
        index == last - 1
          ? next
          : {
              x: (b.x +. next.x) /. 2.,
              y: (b.y +. next.y) /. 2.,
              r: (b.r +. next.r) /. 2.,
              t: (b.t +. next.t) /. 2.,
              flow: (b.flow +. next.flow) /. 2.,
            }
      let length = Math.hypot(b.x -. a.x, b.y -. a.y) +. Math.hypot(c.x -. b.x, c.y -. b.y)
      let count = Math.Int.max(1, Math.ceil(length /. 2.)->Float.toInt)
      for k in 1 to count {
        let s = Int.toFloat(k) /. Int.toFloat(count)
        let u = 1. -. s
        let at = (a, b, c) => u *. u *. a +. 2. *. u *. s *. b +. s *. s *. c
        out->Array.push({
          x: at(a.x, b.x, c.x),
          y: at(a.y, b.y, c.y),
          r: at(a.r, b.r, c.r),
          t: at(a.t, b.t, c.t),
          flow: at(a.flow, b.flow, c.flow),
        })
      }
    }
    (out, steady.contents)
  }
}

let smoothed = (points: array<point>) => {
  let (out, _) = pieces(points)
  out
}

/** The pressure of the full flow, over the normal one. In the cases of Anna, a
 * light touch is 0.7 times the normal, most of a line 1.8 times, and a hard
 * one 3 times: with the full flow at 1.5, a light touch looked like a middle
 * one (Anna, 2026-12-24). */
let fullFlow = 3.2

/** The pressure of a line with no pressure, as a finger's, over the normal
 * one: the middle of a hand, not the full flow (Anna, 2026-12-24). */
let middleForce = 1.8

/** The width, over that of the pen, and the flow of a tip where the pen
 * presses `force` times the normal pressure. The middle pressure gives the
 * width of the pen, as a finger does. Both grow up to the full flow: the
 * width stopped at 1.5 times the normal, so most of a line had one width
 * (Anna, 2026-12-24). */
let pressedTip = (tips: tips, ~force) => {
  let force = Math.min(fullFlow, force)
  (
    tips.thin +. (1. -. tips.thin) *. Math.pow(force /. middleForce, ~exp=1.3),
    1. -. tips.fade *. (1. -. force /. fullFlow),
  )
}

/** The points of a stroke of the pad, with the radius of the tip at each. */
let rawOf = (pad: Pad.t, stroke: Pad.stroke, ~tips: option<tips>=?) => {
  let settings = {
    ...pad.settings,
    pressure: stroke.pressure == Some(true),
    width: stroke.width->Option.getOr(pad.settings.width),
  }
  let felt = Ink.felt(stroke.raw)
  let start = stroke.raw[0]->Option.flatMap(point => point.t)->Option.getOr(0.)
  // A pointer that feels no pressure, as a mouse or a finger, presses at the
  // normal pressure at each point.
  let feels = settings.pressure && stroke.raw->Array.some(point => point.p != settings.normal)
  stroke.raw->Array.mapWithIndex((point, index) => {
    let pressure = felt->Array.getUnsafe(index)
    let width = Ink.width(settings, pressure)
    let (width, flow) = switch tips {
    | Some(tips) if feels && settings.width > 0. => {
        let (share, flow) = pressedTip(tips, ~force=pressure /. settings.normal)
        (settings.width *. share, flow)
      }
    | Some(tips) => {
        let (_, flow) = pressedTip(tips, ~force=middleForce)
        (width, flow)
      }
    | None => (width, 1.)
    }
    {
      x: point.x,
      y: point.y,
      r: Math.max(0.5, width /. 2.),
      t: point.t->Option.getOr(start),
      flow,
    }
  })
}

let hexOf = (stroke: Pad.stroke) =>
  switch stroke.ink {
  | Some(Plain(hex)) => hex
  | Some(Cell({light})) | Some(Lane({light})) => light
  | None => "#222222ff"
  }

let opacityOf = hex => hex->String.length == 9 ? Int.toFloat(Color.channel(hex, 7)) /. 255. : 1.

let packed = (points: array<point>) =>
  Float32Array.fromArray(points->Array.flatMap(({x, y, r, t, flow}) => [x, y, r, t, flow]))

/** What the brush held when a stroke started, as the case recorded it: a
 * brush cleaned in the tray is empty, and only moves the paint it meets. A
 * case that recorded none starts each stroke full. */
let setAt = (case: Case.t, t) =>
  case.events->Array.filter(event => event.kind == "set" && event.t <= t)->Array.at(-1)

/** The strokes that a pad wrote for this case. */
let strokesOf = (pad: Pad.t, case: Case.t, ~mode=0, ~tips: option<tips>=?): array<stroke> =>
  pad.strokes->Array.map(stroke => {
    let start = stroke.raw[0]->Option.flatMap(point => point.t)->Option.getOr(0.)
    let points = smoothed(rawOf(pad, stroke, ~tips?))
    let hex = hexOf(stroke)
    let set = setAt(case, start)
    let held = set->Option.flatMap(event => event.brush)
    {
      points: packed(points),
      count: points->Array.length,
      live: false,
      density: densityOf(
        held->Option.flatMap(held => held.color)->Option.getOr(Color.ofHex(hex)),
      ),
      load: held->Option.mapOr(1., held => held.load),
      endless: false,
      keeps: false,
      opacity: opacityOf(hex),
      mode,
    }
  })

// The shaders.

/** The bristles, and the grain of the paper, at a place in pad units. */
let common = `#version 300 es
precision highp float;
precision highp int;
uniform vec4 u_box; // left, top, width and height of the paper, pad units
float hash(vec2 p) {
  uvec2 q = uvec2(ivec2(floor(p)) + 32768) * uvec2(1597334673u, 3812015801u);
  return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float grain(vec2 at) { return 0.6 * noise(at / 1.7) + 0.4 * noise(at / 5.0 + 17.0); }
// How far a bristle stands out, from 0 to 1, at u across the brush.
float bristle(float u) { return 0.55 * noise(vec2(u * 22.0 + 40.0, 3.5)) + 0.45 * noise(vec2(u * 7.0 + 90.0, 8.5)); }
// The place of a bristle: c is the center, the radius and the arc, from -1,
// the back of the tip, to 1, its front.
vec2 combAt(float u, vec4 c, vec2 dir) {
  return c.xy + (vec2(-dir.y, dir.x) * u + dir * c.w * sqrt(max(0.0, 1.0 - u * u))) * c.z;
}
`

let combVertex = `${common}
uniform vec4 u_from;
uniform vec4 u_to;
uniform vec4 u_dirs;
out float v_u;
out vec2 v_at;
void main() {
  float u = sin((float(gl_VertexID >> 1) / 24.0 - 0.5) * 3.14159265);
  bool ahead = (gl_VertexID & 1) == 1;
  v_u = u;
  v_at = combAt(u, ahead ? u_to : u_from, ahead ? u_dirs.zw : u_dirs.xy);
  gl_Position = vec4((v_at - u_box.xy) / u_box.zw * 2.0 - 1.0, 0.0, 1.0);
}`

let wholeVertex = `#version 300 es
void main() { gl_Position = vec4(vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0, 0.0, 1.0); }`

/** What each bristle holds after a step: its density, and the share of it that
 * is the brush's own ink. */
let holdFragment = `${common}
uniform highp sampler2D u_held;
uniform highp sampler2D u_paper;
uniform vec4 u_to;
uniform vec2 u_dir;
uniform vec4 u_own;    // the density of the pen's color, and the reserve left
uniform float u_step;  // the step, pad units
uniform float u_pick;
uniform float u_feed;
out vec4 o;
void main() {
  ivec2 i = ivec2(gl_FragCoord.xy);
  float u = gl_FragCoord.x / float(textureSize(u_held, 0).x) * 2.0 - 1.0;
  vec4 h = texelFetch(u_held, i, 0);
  vec2 uv = (combAt(u, u_to, u_dir) - u_box.xy) / u_box.zw;
  bool inside = all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
  vec4 p = inside ? texture(u_paper, uv) : vec4(0.0);
  float there = clamp(p.a, 0.0, 1.0);
  float s = u_step / max(u_to.z, 1.0);
  float feed = (1.0 - exp(-s * u_feed)) * u_own.a;
  float take = (1.0 - exp(-s * u_pick * (0.4 + 1.2 * bristle(u)))) * there;
  vec4 held = mix(h, vec4(p.rgb, 0.0), take);
  o = mix(held, vec4(u_own.rgb, 1.0), feed);
}`

/** The paint that a strip of bristles lays. */
let layFragment = `${common}
in float v_u;
in vec2 v_at;
uniform highp sampler2D u_held;
uniform float u_opacity;
layout(location = 0) out vec4 o_paint;
layout(location = 1) out vec4 o_body;
void main() {
  vec4 h = texture(u_held, vec2(v_u * 0.5 + 0.5, 0.5));
  float edge = clamp((1.0 - abs(v_u)) / max(fwidth(v_u), 1e-4), 0.0, 1.0);
  float own = clamp(h.a, 0.0, 1.0);
  // Each pass takes the place of a part of the ink there, so a scribble
  // stops at twice the ink of one pass, and does not go black.
  o_paint = vec4(h.rgb * u_opacity * 0.9, 0.45) * own * edge;
  o_body = vec4(0.0, 0.9 * edge, 0.0, edge);
}`

/** The mixing mode of the paint that the tip lays, on densities for one
 * amount of paint. It fades in where the paper has little paint. */
let modes = `
${WetGpu.common}
${Mix.glsl}
uniform highp sampler2D u_base; // the paper before the line
uniform int u_mode;
vec3 modeOf(vec3 paint) {
  if (u_mode < 1 || u_mode > 8) return paint;
  vec4 base = texelFetch(u_base, ivec2(gl_FragCoord.xy), 0);
  if (base.a < 0.004) return paint;
  vec3 under = exp(-base.rgb / base.a);
  vec3 mine = exp(-paint);
  vec3 light = u_mode == 8
    ? mixRgb(mixTarget(8, mixOfRgb(under), mixOfRgb(mine)))
    : mixLight(u_mode, under, mine);
  return mix(paint, -log(clamp(light, 0.004, 1.0)), clamp(base.a * 2.0, 0.0, 1.0));
}
// The share of the exchange that a cell takes: less of it in the grain.
float modeShare() {
  vec2 at = u_box.xy + gl_FragCoord.xy / vec2(textureSize(u_base, 0)) * u_box.zw;
  return u_mode == 9 ? mixShare(9, at.x, at.y) : 1.0;
}
`

/** Oil. `u_oil` holds the share of the paint that the tip and the paper
 * exchange, the paint of a full bristle in the middle, the share of a part
 * under which the tip lays less, and the share that a dry tip takes. */
let oilCommon = `${common}
uniform vec4 u_oil;
uniform float u_thick; // the layer that a full tip leaves on bare paper: the opacity
uniform vec3 u_shape;  // the paint of a side bristle, and the two powers of the shape across the brush
// The paint of one of the three parts of a full bristle, at u across the
// brush: more in the middle. With the powers 2 and 0.5, it is the chord of a
// round brush; with 1 and 1, it goes down in a straight line to the sides.
float partAt(float u) {
  return u_oil.y / 3.0 * mix(u_shape.x, 1.0, pow(max(0.0, 1.0 - pow(abs(u), u_shape.y)), u_shape.z));
}
// How wet the tip is, from 0 to 1.
float wetAt(float amount, float u) { return clamp(amount / (u_oil.z * partAt(u)), 0.0, 1.0); }
// The share of the paint under it that a bristle takes.
float takesAt(float wet) { return u_oil.x * mix(u_oil.w, 1.0, wet); }
// How much a bristle touches the paper, from the share of its belly that is
// left: with a reach, a bristle with no belly left does nothing.
uniform float u_spends;
float touchAt(float belly) { return u_spends > 0.5 ? clamp(belly / u_oil.z, 0.0, 1.0) : 1.0; }
`

/** The bristles after a step, in four rows: three parts, from the tip up,
 * then the belly, as the share of it that is left. The paint that a bristle
 * takes goes to its upper part, and comes down to the tip as the tip lays its
 * own: so the tip keeps its color for a while, then loses it gently. Each
 * part gives the one under it what that one lost, and the belly, with the
 * color of the pen, gives the upper part. */
let oilHoldFragment = `${oilCommon}
uniform highp sampler2D u_held;
uniform highp sampler2D u_paper;
uniform vec4 u_to;
uniform vec2 u_dir;
uniform vec4 u_own;    // the density of the pen's paint, and 1 for a belly that never ends
uniform float u_belly; // the paint of a full belly, in the middle
uniform float u_step;  // the way of the tip, pad units
uniform float u_lands; // the share of its chord that a bristle exchanges while the tip comes down, or 0
uniform float u_load;  // the brush at the start of a line; under 0 after it
out vec4 o;
void main() {
  ivec2 i = ivec2(gl_FragCoord.xy);
  float u = gl_FragCoord.x / float(textureSize(u_held, 0).x) * 2.0 - 1.0;
  float part = partAt(u);
  if (u_load >= 0.0) {
    o = i.y == 3 ? vec4(0.0, 0.0, 0.0, u_load) : vec4(u_own.rgb, 1.0) * part * min(1.0, 4.0 * u_load);
    return;
  }
  vec4 low = texelFetch(u_held, ivec2(i.x, 0), 0);
  vec4 mid = texelFetch(u_held, ivec2(i.x, 1), 0);
  vec4 top = texelFetch(u_held, ivec2(i.x, 2), 0);
  // No amount goes under 0: a part with less than no paint gave a black line
  // where a bristle ran out.
  float belly = max(0.0, texelFetch(u_held, ivec2(i.x, 3), 0).a);
  vec2 uv = (combAt(u, u_to, u_dir) - u_box.xy) / u_box.zw;
  bool inside = all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
  vec4 paper = inside ? texture(u_paper, uv) : vec4(0.0);
  float way = u_step * (u_lands > 0.0 ? u_lands * sqrt(max(0.0, 1.0 - u * u)) : 1.0);
  float wet = wetAt(low.a, u);
  float touch = touchAt(belly);
  float takes = takesAt(wet) * touch;
  // As the three passes of the paper: the tip fills the bare part, then
  // changes a share of the layer for its own paint.
  float there = clamp(paper.a, 0.0, 1.0);
  float fills = (1.0 - there) * wet * touch * u_thick;
  float gives = min(low.a, (fills * (1.0 - takes) + takes * (there + fills) * wet) * way);
  low *= 1.0 - gives / max(low.a, 1e-6);
  vec4 taken = paper * takes * way;
  float down = clamp(part - low.a, 0.0, max(0.0, mid.a));
  float down2 = clamp(part - mid.a + down, 0.0, max(0.0, top.a));
  float whole = max(1e-6, u_belly * part * 3.0 / u_oil.y);
  // With a reach, the belly is a length of line: it goes down on paint too,
  // and it fills the bristle as long as some is left.
  float lacks = max(0.0, part - top.a + down2 - taken.a);
  float fed = u_spends > 0.5 ? (belly > 0.0 ? lacks : 0.0) : min(lacks, belly * whole);
  float spent = u_spends > 0.5 ? way : fed;
  vec4 fromMid = mid * (down / max(mid.a, 1e-6));
  vec4 fromTop = top * (down2 / max(top.a, 1e-6));
  o = i.y == 0 ? low + fromMid
    : i.y == 1 ? mid - fromMid + fromTop
    : i.y == 2 ? top - fromTop + taken + vec4(u_own.rgb, 1.0) * fed
    : vec4(0.0, 0.0, 0.0, belly - spent / whole * (1.0 - u_own.a));
  o = max(o, 0.0);
}`

/** The paper behind the bristles, in three passes: the tip fills the bare
 * part of a cell, then the cell gives a share of its paint, and takes as much
 * of the tip's. Each pass is right at a cell that the edge of the line covers
 * in part: with two passes, such a cell lost paint, and the edge of a line
 * over paint showed white dots. */
let oilLayFragment = `${oilCommon}
${modes}
in float v_u;
uniform highp sampler2D u_held;
uniform int u_pass;
out vec4 o;
void main() {
  vec4 tip = texture(u_held, vec2(v_u * 0.5 + 0.5, 0.125));
  float edge = clamp((1.0 - abs(v_u)) / max(fwidth(v_u), 1e-4), 0.0, 1.0) * modeShare();
  float wet = wetAt(tip.a, v_u);
  float touch = touchAt(texture(u_held, vec2(v_u * 0.5 + 0.5, 0.875)).a);
  float share = takesAt(wet) * touch * edge;
  vec4 paint = vec4(modeOf(tip.rgb / max(tip.a, 1e-6)), 1.0) * wet;
  o = u_pass == 0 ? paint * (u_thick * edge * touch)
    : u_pass == 1 ? vec4(0.0, 0.0, 0.0, share)
    : paint * (share / (1.0 - share));
}`

/** The exchange of a place of the tip with the paper under it. `q` is the
 * place on the disc, from -1 to 1 across it. */
let exchange = `${common}
uniform vec4 u_tip;    // the center, the radius, and the cells of a unit
uniform vec2 u_dir;
uniform float u_step;  // the step, over the width of the tip
uniform float u_mixes; // the exchanges of one whole pass
uniform int u_press;   // 0: a step; 1: the tip comes down; 2: it lifts
uniform float u_takes; // how easily the paint leaves the paper: 1, as it leaves the tip
float shareAt(vec2 q) {
  float d = length(q);
  float edge = clamp((1.0 - d) * u_tip.z * u_tip.w + 0.5, 0.0, 1.0);
  // The half length of the tip there, along its way, and the place on it.
  float across = dot(q, vec2(-u_dir.y, u_dir.x));
  float half_ = sqrt(max(0.0, 1.0 - across * across));
  float along = dot(q, u_dir);
  // A press gives a place what the way of the tip does not: what lies behind
  // its middle at the start, and before it at the end.
  float part = u_press == 0
    ? u_step / max(half_, 0.2)
    : clamp(0.5 + (u_press == 1 ? -0.5 : 0.5) * along / max(half_, 0.05), 0.0, 1.0);
  return edge * (1.0 - exp(-u_mixes * part));
}
`

/** The tip after an exchange. Its reserve then fills the room left in it. */
let tipFragment = `${exchange}
uniform highp sampler2D u_held;
uniform highp sampler2D u_paper;
uniform vec4 u_own; // the density of the pen's paint times its amount, and the amount
uniform float u_fill;
out vec4 o;
void main() {
  vec2 q = gl_FragCoord.xy / vec2(textureSize(u_held, 0)) * 2.0 - 1.0;
  vec4 held = texelFetch(u_held, ivec2(gl_FragCoord.xy), 0);
  float k = shareAt(q);
  vec2 uv = (u_tip.xy + q * u_tip.z - u_box.xy) / u_box.zw;
  bool inside = all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
  vec4 paper = inside ? texture(u_paper, uv) : vec4(0.0);
  held += k * (paper * u_takes - held);
  float room = u_own.a > 0.0 ? max(0.0, 1.0 - held.a / u_own.a) : 0.0;
  o = max(held + u_own * room * u_fill, 0.0);
}`

let discVertex = `${exchange}
out vec2 v_q;
void main() {
  float wide = 1.0 + 4.0 / (u_tip.z * u_tip.w);
  v_q = (vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0) * wide;
  gl_Position = vec4((u_tip.xy + v_q * u_tip.z - u_box.xy) / u_box.zw * 2.0 - 1.0, 0.0, 1.0);
}`

/** The paper after the same exchange, with the cells around the disc as they
 * are. */
let paperFragment = `${exchange}
${modes}
in vec2 v_q;
uniform highp sampler2D u_held;
uniform highp sampler2D u_paper;
out vec4 o;
void main() {
  float k = shareAt(v_q) * modeShare();
  vec4 paper = texelFetch(u_paper, ivec2(gl_FragCoord.xy), 0);
  vec4 tip = texture(u_held, v_q * 0.5 + 0.5);
  if (u_mode > 0 && tip.a > 1e-4) tip.rgb = modeOf(tip.rgb / tip.a) * tip.a;
  o = max(paper + k * (tip - paper * u_takes), 0.0);
}`

/** A piece of the line of a tip, from one point to the next. */
let sweepVertex = `${common}
layout(location = 0) in vec3 a_from; // x, y and radius, in pad units
layout(location = 1) in float a_fromFlow;
layout(location = 2) in vec3 a_to;
layout(location = 3) in float a_toFlow;
uniform float u_cells;
out vec2 v_at;
flat out vec4 v_from;
flat out vec4 v_to;
void main() {
  float edge = 1.0 / u_cells;
  vec2 low = min(a_from.xy - a_from.z, a_to.xy - a_to.z) - edge;
  vec2 high = max(a_from.xy + a_from.z, a_to.xy + a_to.z) + edge;
  v_at = mix(low, high, vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)));
  v_from = vec4(a_from, a_fromFlow);
  v_to = vec4(a_to, a_toFlow);
  gl_Position = vec4((v_at - u_box.xy) / u_box.zw * 2.0 - 1.0, 0.0, 1.0);
}`

/** The cover of that piece: the tip fades from its center by its hardness,
 * and over one cell at its edge. A light flow leaves the hollows bare. */
let sweepFragment = `${common}
in vec2 v_at;
flat in vec4 v_from;
flat in vec4 v_to;
uniform float u_cells;
uniform vec3 u_look; // the hardness, the grain and the chance of the pen
uniform vec2 u_seed; // the place of the chance of this line
out vec4 o;
float away() {
  vec2 along = v_to.xy - v_from.xy;
  float h = length(along);
  if (h <= abs(v_from.z - v_to.z) + 1e-4)
    return min(length(v_at - v_from.xy) - v_from.z, length(v_at - v_to.xy) - v_to.z);
  vec2 y = along / h;
  vec2 from = v_at - v_from.xy;
  vec2 p = vec2(abs(from.x * y.y - from.y * y.x), dot(from, y));
  float b = (v_from.z - v_to.z) / h;
  float a = sqrt(1.0 - b * b);
  float k = dot(p, vec2(-b, a));
  if (k < 0.0) return length(p) - v_from.z;
  if (k > a * h) return length(p - vec2(0.0, h)) - v_to.z;
  return dot(p, vec2(a, b)) - v_from.z;
}
void main() {
  vec2 along = v_to.xy - v_from.xy;
  float k = clamp(dot(v_at - v_from.xy, along) / max(dot(along, along), 1e-6), 0.0, 1.0);
  vec2 tip = mix(v_from.zw, v_to.zw, k); // the radius and the flow
  // The chance of the pen moves the edge in, by 1 unit at most.
  float d = away() + u_look.z * min(1.0, 0.5 * tip.x) * noise(v_at / 0.8 + u_seed.yx);
  float cover = clamp(0.5 - d * u_cells, 0.0, 1.0);
  float side = u_look.x < 1.0 ? smoothstep(0.0, 1.0, -d / max(tip.x, 1e-3) / (1.0 - u_look.x)) : 1.0;
  float paper = 0.65 * noise(v_at / 0.45) + 0.35 * noise(v_at / 1.2 + vec2(0.0, 17.0));
  float pen = noise(v_at / 0.5 + u_seed);
  // Two textures mixed are flatter than one: the last factor gives the
  // contrast back.
  float rough = 0.5 + (mix(paper, pen, u_look.z) - 0.5) * (1.0 + 0.8 * u_look.z);
  // The hardest pressure stops under the deepest hollows.
  float press = tip.y * side;
  float filled = smoothstep(0.0, 1.0, (press * (1.35 - 0.5 * press) - rough) / 0.3 + 0.35);
  // A light flow is also paler on the tops of the grain.
  o = vec4(cover * mix(press, filled * mix(0.4, 1.0, tip.y), u_look.y));
}`

/** The paper as it was before the stroke, with the stroke over it once. The
 * two colors mix in Oklab. */
let coverFragment = `${common}
${modes}
uniform highp sampler2D u_mask;
uniform vec3 u_density;
uniform float u_opacity;
out vec4 o;
vec3 labOf(vec3 density) {
  vec3 lch = mixOfRgb(exp(-density));
  return vec3(lch.x, lch.y * vec2(cos(radians(lch.z)), sin(radians(lch.z))));
}
void main() {
  ivec2 cell = ivec2(gl_FragCoord.xy);
  vec4 base = texelFetch(u_base, cell, 0);
  float cover = texelFetch(u_mask, cell, 0).r * u_opacity * modeShare();
  if (cover <= 0.0) { o = base; return; }
  vec3 paint = modeOf(u_density);
  float rest = min(base.a, 1.0) * (1.0 - cover);
  float amount = cover + rest;
  if (rest > 1e-4) {
    vec3 lab = (labOf(paint) * cover + labOf(base.rgb / base.a) * rest) / amount;
    float chroma = length(lab.yz);
    float hue = chroma > 1e-5 ? degrees(atan(lab.z, lab.y)) : 0.0;
    paint = -log(clamp(mixRgb(vec3(lab.x, chroma, hue < 0.0 ? hue + 360.0 : hue)), 0.004, 1.0));
  }
  o = vec4(paint * amount, amount);
}`

/** One step of the water and of the ink in it. Water goes to the cells around,
 * into dry paper only where it is high enough for the grain. Ink spreads
 * between wet cells, and goes with the water to the edge, where it dries: so
 * the edge gets dark. Each exchange takes from one cell what it gives to the
 * other. */
let flowFragment = `${common}
uniform highp sampler2D u_paper;
uniform highp sampler2D u_body;
uniform ivec4 u_rect; // the cells that may be wet: from, to
uniform int u_far;
uniform float u_cells;
uniform float u_dries;
layout(location = 0) out vec4 o_paint;
layout(location = 1) out vec4 o_body;
float hold(ivec2 cell) {
  vec2 at = u_box.xy + (vec2(cell) + 0.5) / u_cells;
  return 0.1 + 0.55 * (0.6 * noise(at / 9.0) + 0.4 * noise(at / 22.0 + 7.0));
}
void main() {
  ivec2 cell = ivec2(gl_FragCoord.xy);
  vec4 paint = texelFetch(u_paper, cell, 0);
  vec4 body = texelFetch(u_body, cell, 0);
  float w = min(body.g, 1.2);
  float mine = hold(cell);
  vec4 moved = vec4(0.0);
  float water = 0.0;
  for (int i = 0; i < 4; i++) {
    ivec2 to = cell + (i < 2 ? ivec2(i * 2 - 1, 0) : ivec2(0, i * 2 - 5)) * u_far;
    if (any(lessThan(to, u_rect.xy)) || any(greaterThanEqual(to, u_rect.zw))) continue;
    float v = min(texelFetch(u_body, to, 0).g, 1.2);
    if (w <= 0.0 && v <= 0.0) continue;
    // The one that is lower takes water only over the height of its grain.
    float high = max(w, v);
    float low = min(w, v);
    float gate = low > 0.02 ? 1.0 : step(w < v ? mine : hold(to), high);
    float runs = 0.2 * gate * (v - w);
    water += runs;
    vec4 other = texelFetch(u_paper, to, 0);
    float both = smoothstep(0.0, 0.35, low);
    moved += 0.2 * both * (other - paint);
    float drift = 0.55 * runs;
    moved += drift > 0.0 ? drift * other : drift * paint;
  }
  o_paint = max(paint + moved, 0.0);
  o_body = vec4(body.r, max(0.0, w + water - u_dries), 0.0, 0.0);
}`

/** The paper on the screen: the light goes through the paint to the white
 * under it. */
let showFragment = `${common}
uniform highp sampler2D u_paper;
uniform float u_scale;
uniform float u_high;
uniform int u_covers;
uniform int u_clear;
out vec4 o;
vec3 screenOf(vec3 lin) {
  return mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
}
void main() {
  vec2 at = u_box.xy + vec2(gl_FragCoord.x, u_high - gl_FragCoord.y) / u_scale;
  vec2 uv = (at - u_box.xy) / u_box.zw;
  vec4 paint = texture(u_paper, uv);
  // The pencil covers by its amount, on the page as on a clear ground.
  if (u_covers == 2) {
    float cover = clamp(paint.a, 0.0, 1.0);
    vec3 color = screenOf(exp(-paint.rgb / max(paint.a, 1e-4)));
    o = u_clear == 1 ? vec4(color * cover, cover) : vec4(mix(screenOf(vec3(1.0, 0.982, 0.93)), color, cover), 1.0);
    return;
  }
  vec3 bare = vec3(1.0, 0.982, 0.93);
  float amount = clamp(paint.a, 0.0, 1.0);
  // Oil covers: a cell shows the color of its mix, and the paper only under a
  // thin layer. Else the light goes through the paint.
  vec3 lin = u_covers == 1
    ? mix(bare, exp(-paint.rgb / max(paint.a, 1e-4)), 1.0 - pow(1.0 - amount, 1.5))
    : clamp(mix(bare, vec3(1.0), amount) * exp(-paint.rgb), 0.0, 1.0);
  o = vec4(screenOf(lin), 1.0);
  // On a clear ground, the layer shows what is under it. Oil covers it by
  // its amount. Ink darkens it: a canvas cannot multiply, so this is exact
  // on white only.
  if (u_clear == 1) {
    if (u_covers == 1) {
      float cover = 1.0 - pow(1.0 - amount, 1.5);
      o = vec4(screenOf(exp(-paint.rgb / max(paint.a, 1e-4))) * cover, cover);
    } else {
      vec3 through = screenOf(clamp(exp(-paint.rgb), 0.0, 1.0));
      float alpha = 1.0 - min(through.r, min(through.g, through.b));
      o = vec4(through - 1.0 + alpha, alpha);
    }
  }
}`

/** The settings of a brush that moves the paint. */
type moves = {
  /** The exchanges of one whole pass of the tip: 3 changes 95% of the paint. */
  mixes: float,
  /** The amount of paint in a full tip. The paper takes about as much. */
  full: float,
  /** The length of line that fills an empty tip, over its radius. */
  fills: float,
  /** The units of line that take the reserve down to a third of its paint. */
  reach: float,
  /** How easily the paint leaves the paper: 1, as easily as it leaves the tip.
   * Under 1, the paper keeps more than the tip, so a clean tip leaves no hole
   * where it lands, and a line over old paint shows more of its own color. */
  takes: float,
}

/** The settings of oil. Lengths are in radii of the widest tip of a line. */
type oils = {
  /** The share of the paint under it that a wet bristle takes. */
  wets: float,
  /** The paint in a full bristle in the middle of the brush, as the length of
   * line that it covers. Over paint, the tip keeps its color for a third of
   * this length, and is half of the color of the paper after about this
   * length. */
  holds: float,
  /** The share of the paint of its lowest part under which the tip lays a
   * thinner layer. */
  thin: float,
  /** The share of `wets` that a dry tip takes. Over 0, a clean brush takes
   * paint and lays it farther on. At 0, a bristle with no paint does nothing
   * (Anna, 2026-12-23: it must not leave white). */
  takes: float,
  /** The length of bare paper that a full belly covers. */
  carries: float,
  /** The length of line that a full brush draws, in pad units, as the wet
   * brush of today: it takes the place of `carries`. The belly is then this
   * length: it goes down over paint too, and a bristle with none left does
   * not touch the paper (Anna, 2026-12-23: a line over paint must end in a
   * point too). 0 for none. */
  reach: float,
  /** The paint of a bristle at the side of the brush, as a share of one in
   * the middle. The sides lose their color and run out this much sooner. */
  sides: float,
  /** The shape of the paint across the brush: 1 less the place to the power
   * `round`, to the power `slope`. 2 and 0.5 give the chord of a round brush,
   * where most bristles hold as much. 1 and 1 give a straight slope, so a
   * line that runs out gets narrow at a constant rate, to a point. */
  round: float,
  slope: float,
}

/** The settings of the ink that flows. */
type flows = {
  /** How fast a bristle takes the ink of the paper, for each radius. */
  pick: float,
  /** How fast the reserve fills the bristles, for each radius. */
  feed: float,
  reach: float,
}

type rule = {moves?: moves, flows?: flows, oils?: oils, tips?: tips}

let ruleOf = kind =>
  switch kind {
  | Oil => {
      oils: {wets: 0.95, holds: 10., thin: 0.5, takes: 0.5, carries: 50., reach: 0., sides: 0.25, round: 2., slope: 0.5},
    }
  // Anna, 2026-12-23: the paint stays in the middle, and a brush that runs out
  // ends in a long point.
  | Oil2 => {
      oils: {wets: 0.95, holds: 10., thin: 0.15, takes: 0., carries: 50., reach: 900., sides: 0.3, round: 1., slope: 0.8},
    }
  | Ink => {moves: {mixes: 2.5, full: 0.8, fills: 0.25, reach: 2600., takes: 0.45}}
  | Flow => {flows: {pick: 0.25, feed: 1.2, reach: 2400.}}
  | Pencil => {tips: {hardness: 0.5, grain: 1., loose: 0.4, thin: 0.15, fade: 0.9}}
  }

type sheet = {box: EpureSurface.Model.rect, cells: float, scale: float}

/** A painting that goes on: `goes` paints up to a time of the case, in ms,
 * and says if all is painted and dry; `shows` draws it in the canvas. It
 * reads the strokes at each call: a live stroke can get points, and the list
 * can get strokes at its end. */
/** `level` is the reserve of the brush after its last step, from 1 to 0. */
type painting = {goes: float => bool, shows: unit => unit, level: unit => float, mb: float}

type t = {
  canvas: Dom.element,
  starts: (sheet, rule, array<stripe>, array<stroke>) => painting,
  /** Waits for the GPU. */
  waits: unit => unit,
}

/** None without a GPU that draws into float textures. With `clear`, the
 * canvas is clear where the paper has no paint. */
let make: bool => option<t> = %raw(`(clear) => {
  const canvas = document.createElement("canvas")
  const gl = canvas.getContext("webgl2", { antialias: false, alpha: clear, preserveDrawingBuffer: true })
  if (!gl || !gl.getExtension("EXT_color_buffer_float")) return undefined
  const compile = (vertex, fragment) => {
    const program = gl.createProgram()
    for (const [kind, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
      const shader = gl.createShader(kind)
      gl.shaderSource(shader, source)
      gl.compileShader(shader)
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader))
      gl.attachShader(program, shader)
    }
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program))
    const places = {}
    return { program, at: (name) => (name in places ? places[name] : (places[name] = gl.getUniformLocation(program, name))) }
  }
  const holds = compile(wholeVertex, holdFragment)
  const lays = compile(combVertex, layFragment)
  const tips = compile(wholeVertex, tipFragment)
  const papersOf = compile(discVertex, paperFragment)
  const oilHold = compile(wholeVertex, oilHoldFragment)
  const oilLay = compile(combVertex, oilLayFragment)
  const flows = compile(wholeVertex, flowFragment)
  const sweepOf = compile(sweepVertex, sweepFragment)
  const covers = compile(wholeVertex, coverFragment)
  const shows = compile(wholeVertex, showFragment)
  const textureOf = (format, width, height) => {
    const texture = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, width, height)
    for (const side of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, side, gl.LINEAR)
    for (const side of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, side, gl.CLAMP_TO_EDGE)
    return texture
  }
  const target = (...textures) => {
    const frame = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
    textures.forEach((texture, i) => gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, texture, 0))
    gl.drawBuffers(textures.map((_, i) => gl.COLOR_ATTACHMENT0 + i))
    return { frame, textures }
  }
  const frees = ({ frame, textures }) => { textures.forEach((texture) => gl.deleteTexture(texture)); gl.deleteFramebuffer(frame) }
  const BRISTLES = 128
  const PLACES = 128
  const HAIRS = 64
  // A bristle changes a small share of its paint at each step, so the error
  // of a half float adds up along a line, and shows as stripes.
  const exact = gl.getExtension("OES_texture_float_linear") ? gl.RGBA32F : gl.RGBA16F
  let hairs = [0, 1].map(() => target(textureOf(exact, HAIRS, 4)))
  let held = [0, 1].map(() => target(textureOf(gl.RGBA16F, BRISTLES, 1)))
  let disc = [0, 1].map(() => target(textureOf(gl.RGBA16F, PLACES, PLACES)))
  // The pieces of a line of the pencil: each point, then the next one.
  const POINT = 5
  const lines = gl.createVertexArray()
  const buffer = gl.createBuffer()
  gl.bindVertexArray(lines)
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
  for (const [place, size, from] of [[0, 3, 0], [1, 1, 4], [2, 3, POINT], [3, 1, POINT + 4]]) {
    gl.enableVertexAttribArray(place)
    gl.vertexAttribPointer(place, size, gl.FLOAT, false, 4 * POINT, 4 * from)
    gl.vertexAttribDivisor(place, 1)
  }
  const plain = gl.createVertexArray()
  gl.bindVertexArray(plain)
  const reads = (program, name, unit, texture) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.uniform1i(program.at(name), unit)
  }
  let sheet
  const sheetOf = (wide, high, flows, count) => {
    if (sheet && sheet.wide === wide && sheet.high === high && sheet.flows === flows && sheet.papers.length === count) return sheet
    if (sheet) { sheet.papers.forEach(frees); if (sheet.base) frees(sheet.base); if (sheet.mask) frees(sheet.mask) }
    // Ink has a second paper: to read one while the other takes the paint.
    // Oil needs one only.
    const paper = () => flows
      ? target(textureOf(gl.RGBA16F, wide, high), textureOf(gl.RG16F, wide, high))
      : target(textureOf(gl.RGBA16F, wide, high))
    sheet = { wide, high, flows, papers: Array.from({ length: count }, paper) }
    return sheet
  }

  const starts = ({ box, cells, scale }, rule, stripes, strokes) => {
    const wide = Math.ceil(box.width * cells)
    const high = Math.ceil(box.height * cells)
    const { moves: paints, flows: runs, oils, tips: draws } = rule
    const { papers } = sheetOf(wide, high, !!runs, oils ? 1 : 2)
    const paper = papers[0]
    /** Keeps the paper as it is before a line with a mixing mode. */
    const keepsBase = () => {
      sheet.base ??= target(textureOf(gl.RGBA16F, wide, high))
      gl.disable(gl.SCISSOR_TEST)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, paper.frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, sheet.base.frame)
      gl.blitFramebuffer(0, 0, wide, high, 0, 0, wide, high, gl.COLOR_BUFFER_BIT, gl.NEAREST)
    }
    /** The paper that the tip takes from. */
    const under = (stroke) => (stroke.mode ? sheet.base : paper).textures[0]
    const modeSets = (program, stroke) => {
      gl.uniform1i(program.at("u_mode"), stroke.mode)
      reads(program, "u_base", 2, stroke.mode ? sheet.base.textures[0] : null)
    }
    const boxed = (program) => gl.uniform4f(program.at("u_box"), box.x, box.y, wide / cells, high / cells)
    const all = () => { gl.disable(gl.SCISSOR_TEST); gl.disable(gl.BLEND) }
    all()
    gl.clearColor(0, 0, 0, 0)
    for (const { frame } of papers) { gl.bindFramebuffer(gl.FRAMEBUFFER, frame); gl.clear(gl.COLOR_BUFFER_BIT) }
    gl.enable(gl.SCISSOR_TEST)
    for (const { frame } of papers) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
      for (const { x, width, density } of stripes) {
        const left = Math.round((x - box.x) * cells)
        gl.scissor(left, 0, Math.round((x + width - box.x) * cells) - left, high)
        gl.clearBufferfv(gl.COLOR, 0, [...density, 1])
      }
    }
    all()

    // The pencil: papers[1] is the paper before the stroke in hand, and the
    // mask is clear between two strokes.
    let touched // the cells of the stroke in hand
    if (draws) {
      sheet.mask ??= target(textureOf(gl.R8, wide, high))
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
    }

    let index = 0
    let next = 0
    let level = 1
    let tip // the tip while it is down
    // The water: the time it reached, when all is dry, and where it may be.
    const TICK = 1000 / 30
    const DRIES = 4500
    let clock = 0
    let wetUntil = 0
    let wet
    let turn = 0

    const cellsOf = (left, top, right, bottom, more) => [
      Math.max(0, Math.floor((left - box.x) * cells) - more),
      Math.max(0, Math.floor((top - box.y) * cells) - more),
      Math.min(wide, Math.ceil((right - box.x) * cells) + more),
      Math.min(high, Math.ceil((bottom - box.y) * cells) + more),
    ]

    const dries = () => {
      const [x0, y0, x1, y1] = wet
      if (x1 <= x0 || y1 <= y0) return
      gl.disable(gl.BLEND)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.viewport(0, 0, wide, high)
      gl.useProgram(flows.program)
      boxed(flows)
      gl.uniform1f(flows.at("u_cells"), cells)
      gl.uniform1f(flows.at("u_dries"), TICK / DRIES / 2)
      gl.uniform4i(flows.at("u_rect"), x0, y0, x1, y1)
      // Two steps bring the paint back to the first paper. The far steps carry
      // it quickly, the near ones make it smooth.
      for (const [from, to] of [[0, 1], [1, 0]]) {
        gl.uniform1i(flows.at("u_far"), Math.max(1, Math.round([3, 1, 2, 1][turn++ % 4] * cells)))
        reads(flows, "u_paper", 0, papers[from].textures[0])
        reads(flows, "u_body", 1, papers[from].textures[1])
        gl.bindFramebuffer(gl.FRAMEBUFFER, papers[to].frame)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      }
      all()
    }
    /** The water goes on up to a time. */
    const waters = (time) => {
      if (!runs) return
      while (clock + TICK <= time) {
        if (clock >= wetUntil) { clock = time; break }
        clock += TICK
        dries()
      }
    }

    /** The bristles take, then lay, from one place of the tip to the next. */
    const sweeps = (stroke, from, to, step) => {
      const reserve = stroke.endless ? 1 : stroke.load * Math.exp(-tip.walked / runs.reach)
      gl.disable(gl.BLEND)
      gl.useProgram(holds.program)
      boxed(holds)
      reads(holds, "u_held", 0, held[0].textures[0])
      reads(holds, "u_paper", 1, paper.textures[0])
      gl.uniform4f(holds.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform2f(holds.at("u_dir"), to.dx, to.dy)
      gl.uniform4f(holds.at("u_own"), ...stroke.density, reserve)
      gl.uniform1f(holds.at("u_step"), step)
      gl.uniform1f(holds.at("u_pick"), runs.pick)
      gl.uniform1f(holds.at("u_feed"), runs.feed)
      gl.bindFramebuffer(gl.FRAMEBUFFER, held[1].frame)
      gl.viewport(0, 0, BRISTLES, 1)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      held.reverse()

      gl.useProgram(lays.program)
      boxed(lays)
      reads(lays, "u_held", 0, held[0].textures[0])
      reads(lays, "u_paper", 1, null)
      gl.uniform4f(lays.at("u_from"), from.x, from.y, from.r, from.arc)
      gl.uniform4f(lays.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform4f(lays.at("u_dirs"), from.dx, from.dy, to.dx, to.dy)
      gl.uniform1f(lays.at("u_opacity"), stroke.opacity)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.FUNC_ADD)
      gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.viewport(0, 0, wide, high)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 50)
      gl.disable(gl.BLEND)

      const more = Math.ceil(40 * cells)
      const [x0, y0, x1, y1] = cellsOf(Math.min(from.x, to.x) - to.r, Math.min(from.y, to.y) - to.r, Math.max(from.x, to.x) + to.r, Math.max(from.y, to.y) + to.r, more)
      const old = wetUntil > clock && wet ? wet : [x0, y0, x1, y1]
      wet = [Math.min(old[0], x0), Math.min(old[1], y0), Math.max(old[2], x1), Math.max(old[3], y1)]
    }

    const oilSets = (program, stroke) => {
      gl.useProgram(program.program)
      boxed(program)
      gl.uniform4f(program.at("u_oil"), oils.wets * stroke.opacity, oils.holds * tip.most, oils.thin, oils.takes)
      gl.uniform1f(program.at("u_thick"), stroke.opacity)
      gl.uniform3f(program.at("u_shape"), oils.sides, oils.round, oils.slope)
      gl.uniform1f(program.at("u_spends"), oils.reach > 0 ? 1 : 0)
      reads(program, "u_held", 0, hairs[0].textures[0])
    }
    /** The bristles of oil after a step to a place; a load fills them at the
     * start of a line. */
    const oilHolds = (stroke, to, step, lands, load) => {
      gl.disable(gl.BLEND)
      oilSets(oilHold, stroke)
      reads(oilHold, "u_paper", 1, under(stroke))
      gl.uniform4f(oilHold.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform2f(oilHold.at("u_dir"), to.dx, to.dy)
      gl.uniform4f(oilHold.at("u_own"), ...stroke.density, stroke.endless ? 1 : 0)
      gl.uniform1f(oilHold.at("u_belly"), oils.reach > 0 ? oils.reach : oils.carries * tip.most)
      gl.uniform1f(oilHold.at("u_step"), step)
      gl.uniform1f(oilHold.at("u_lands"), lands)
      gl.uniform1f(oilHold.at("u_load"), load)
      gl.bindFramebuffer(gl.FRAMEBUFFER, hairs[1].frame)
      gl.viewport(0, 0, HAIRS, 4)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      hairs.reverse()
      reads(oilHold, "u_paper", 1, null)
    }
    /** The bristles of oil take, then the paper behind them gives its share
     * and takes theirs. While the tip comes down, a bristle exchanges only a
     * share of its chord. */
    const oilSweeps = (stroke, from, to, step, lands = 0) => {
      oilHolds(stroke, to, step, lands, -1)
      oilSets(oilLay, stroke)
      modeSets(oilLay, stroke)
      gl.uniform4f(oilLay.at("u_from"), from.x, from.y, from.r, from.arc)
      gl.uniform4f(oilLay.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform4f(oilLay.at("u_dirs"), from.dx, from.dy, to.dx, to.dy)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.FUNC_ADD)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.viewport(0, 0, wide, high)
      const passes = [[gl.ONE_MINUS_DST_ALPHA, gl.ONE], [gl.ZERO, gl.ONE_MINUS_SRC_ALPHA], [gl.DST_ALPHA, gl.ONE]]
      passes.forEach(([mine, theirs], pass) => {
        gl.uniform1i(oilLay.at("u_pass"), pass)
        gl.blendFunc(mine, theirs)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 50)
      })
      gl.disable(gl.BLEND)
    }
    const sweep = oils ? oilSweeps : sweeps

    /** The tip and the paper under it exchange their paint, once: step is the
     * way of the tip, and press 1 when it comes down, 2 when it lifts. */
    const exchanges = (stroke, step, press) => {
      const { x, y, r, dx, dy } = tip
      const [x0, y0, x1, y1] = cellsOf(x - r, y - r, x + r, y + r, 1)
      if (x1 <= x0 || y1 <= y0) return
      // Thin ink has less color in as much water.
      const mixes = paints.mixes
      const reserve = stroke.endless ? 1 : stroke.load * Math.exp(-tip.walked / paints.reach)
      level = reserve
      const full = paints.full * Math.min(1, reserve)
      const color = stroke.opacity
      const sets = (program) => {
        gl.useProgram(program.program)
        boxed(program)
        gl.uniform4f(program.at("u_tip"), x, y, r, cells)
        gl.uniform2f(program.at("u_dir"), dx, dy)
        gl.uniform1f(program.at("u_step"), step / (2 * r))
        gl.uniform1f(program.at("u_mixes"), mixes)
        gl.uniform1i(program.at("u_press"), press)
        gl.uniform1f(program.at("u_takes"), paints.takes)
        reads(program, "u_held", 0, disc[0].textures[0])
        reads(program, "u_paper", 1, papers[0].textures[0])
      }
      all()
      sets(tips)
      reads(tips, "u_paper", 1, under(stroke))
      gl.uniform4f(tips.at("u_own"), ...stroke.density.map((one) => one * color * full), full)
      gl.uniform1f(tips.at("u_fill"), press === 1 ? 1 : 1 - Math.exp(-step / (paints.fills * r)))
      gl.bindFramebuffer(gl.FRAMEBUFFER, disc[1].frame)
      gl.viewport(0, 0, PLACES, PLACES)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      // The paper goes to the second one and back, for these cells alone.
      sets(papersOf)
      modeSets(papersOf, stroke)
      gl.bindFramebuffer(gl.FRAMEBUFFER, papers[1].frame)
      gl.viewport(0, 0, wide, high)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      gl.disable(gl.SCISSOR_TEST)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, papers[1].frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, papers[0].frame)
      gl.blitFramebuffer(x0, y0, x1, y1, x0, y0, x1, y1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      disc.reverse()
    }

    /** The pencil draws the pieces of its line up to a point. */
    const sweepsTo = (stroke, end) => {
      const first = Math.max(0, next - 1)
      let data = stroke.points.subarray(POINT * first, POINT * end)
      // A dot is a piece from a point to itself.
      if (end - first === 1) data = new Float32Array([...data, ...data])
      let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
      for (let i = 0; i < data.length; i += POINT) {
        left = Math.min(left, data[i] - data[i + 2])
        right = Math.max(right, data[i] + data[i + 2])
        top = Math.min(top, data[i + 1] - data[i + 2])
        bottom = Math.max(bottom, data[i + 1] + data[i + 2])
      }
      const [x0, y0, x1, y1] = cellsOf(left, top, right, bottom, 1)
      if (x1 <= x0 || y1 <= y0) return
      touched = touched
        ? [Math.min(touched[0], x0), Math.min(touched[1], y0), Math.max(touched[2], x1), Math.max(touched[3], y1)]
        : [x0, y0, x1, y1]
      gl.viewport(0, 0, wide, high)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.useProgram(sweepOf.program)
      boxed(sweepOf)
      gl.uniform1f(sweepOf.at("u_cells"), cells)
      gl.uniform3f(sweepOf.at("u_look"), draws.hardness, draws.grain, draws.loose)
      // The chance comes from the start of the line, so the same line is the
      // same at each drawing.
      gl.uniform2f(sweepOf.at("u_seed"), (Math.abs(stroke.points[0]) * 71.3) % 911, (Math.abs(stroke.points[1]) * 57.7) % 787)
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.bindVertexArray(lines)
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
      gl.bufferData(gl.ARRAY_BUFFER, data, gl.STREAM_DRAW)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.MAX)
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, data.length / POINT - 1)
      gl.blendEquation(gl.FUNC_ADD)
      gl.disable(gl.BLEND)
      gl.bindVertexArray(plain)
      gl.useProgram(covers.program)
      boxed(covers)
      reads(covers, "u_mask", 0, sheet.mask.textures[0])
      reads(covers, "u_base", 2, papers[1].textures[0])
      gl.uniform1i(covers.at("u_mode"), stroke.mode)
      gl.uniform3f(covers.at("u_density"), ...stroke.density)
      gl.uniform1f(covers.at("u_opacity"), stroke.opacity)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      gl.disable(gl.SCISSOR_TEST)
      reads(covers, "u_base", 2, null)
    }
    /** At the end of its line, the paper is the ground of the next one. */
    const keepsLine = () => {
      if (!touched) return
      const [x0, y0, x1, y1] = touched
      touched = undefined
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, paper.frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, papers[1].frame)
      gl.blitFramebuffer(x0, y0, x1, y1, x0, y0, x1, y1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
      gl.disable(gl.SCISSOR_TEST)
    }
    /** All the pieces up to a time go in one draw. */
    const drawsTo = (until) => {
      while (index < strokes.length) {
        const stroke = strokes[index]
        let end = next
        while (end < stroke.count && pointAt(stroke, end).t <= until) end++
        if (end > next) {
          sweepsTo(stroke, end)
          next = end
        }
        if (next < stroke.count || stroke.live) return false
        keepsLine()
        index++
        next = 0
      }
      return true
    }

    const pointAt = (stroke, i) => {
      const k = POINT * i
      return { x: stroke.points[k], y: stroke.points[k + 1], r: stroke.points[k + 2], t: stroke.points[k + 3] }
    }

    const lands = (stroke) => {
      if (stroke.mode && !runs) keepsBase()
      const first = pointAt(stroke, 0)
      // The direction of the start, from the first point far enough.
      let dx = 1, dy = 0
      for (let i = 1; i < stroke.count; i++) {
        const one = pointAt(stroke, i)
        const far = Math.hypot(one.x - first.x, one.y - first.y)
        if (far > 0.3 * first.r || (i === stroke.count - 1 && far > 0)) { dx = (one.x - first.x) / far; dy = (one.y - first.y) / far; break }
      }
      gl.disable(gl.BLEND)
      tip = { x: first.x, y: first.y, r: first.r, dx, dy, tail: { x: first.x - dx * first.r * 0.6, y: first.y - dy * first.r * 0.6 }, walked: 0, opened: first.r, most: first.r }
      if (paints) {
        const full = paints.full * (stroke.endless ? 1 : Math.min(1, stroke.load))
        if (!stroke.keeps) {
          gl.bindFramebuffer(gl.FRAMEBUFFER, disc[0].frame)
          gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * full * stroke.opacity), full])
        }
        exchanges(stroke, 0, 1)
        return
      }
      const PARTS = 8
      const place = (k) => ({ ...tip, arc: (2 * k) / PARTS - 1 })
      if (oils) {
        for (let i = 1; i < stroke.count; i++) tip.most = Math.max(tip.most, pointAt(stroke, i).r)
        oilHolds(stroke, place(PARTS), 0, 0, stroke.endless ? 1 : stroke.load)
        for (let k = 0; k < PARTS; k++) oilSweeps(stroke, place(k), place(k + 1), (2 * first.r) / PARTS, 0.25)
        return
      }
      gl.bindFramebuffer(gl.FRAMEBUFFER, held[0].frame)
      gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * stroke.load), Math.min(1, stroke.load * 4)])
      // The tip comes down: its bristles go from its back to its front.
      for (let k = 0; k < PARTS; k++) sweeps(stroke, place(k), place(k + 1), (2 * first.r) / PARTS)
    }

    const moves = (stroke, to) => {
      const far = Math.hypot(to.x - tip.x, to.y - tip.y)
      const most = Math.min(3, Math.max(0.5, 0.1 * tip.r))
      const count = Math.ceil(far / most)
      const from = { ...tip }
      for (let i = 1; i <= count; i++) {
        const k = i / count
        const x = from.x + (to.x - from.x) * k
        const y = from.y + (to.y - from.y) * k
        const r = from.r + (to.r - from.r) * k
        // The tip drags its tail, so it turns as a brush does.
        const away = Math.hypot(x - tip.tail.x, y - tip.tail.y)
        const lag = 0.6 * r
        let { dx, dy } = tip
        if (away > 1e-3) { dx = (x - tip.tail.x) / away; dy = (y - tip.tail.y) / away }
        const tail = away > lag ? { x: x - dx * lag, y: y - dy * lag } : tip.tail
        const before = { ...tip, arc: 1 }
        tip = { x, y, r, dx, dy, tail, walked: tip.walked + far / count, opened: tip.opened, most: Math.max(tip.most, r) }
        if (paints) { exchanges(stroke, far / count, 0); continue }
        sweep(stroke, before, { ...tip, arc: 1 }, far / count)
        // At its start, a tip that opens faster than it moves leaves a hole
        // behind its front: its whole disc touches, each time it is a tenth
        // wider.
        if (tip.walked < tip.r && tip.r > 1.1 * tip.opened) {
          tip.opened = tip.r
          sweep(stroke, { ...tip, arc: -1 }, { ...tip, arc: 1 }, 0)
        }
      }
    }

    const lifts = (stroke) => {
      if (paints) exchanges(stroke, 0, 2)
      tip = undefined
    }

    return {
      mb: (wide * high * (oils ? 8 : runs ? 24 : draws ? 17 : 16)) / 1e6,
      goes: (until) => {
        all()
        if (draws) return drawsTo(until)
        while (index < strokes.length) {
          const stroke = strokes[index]
          if (next >= stroke.count) {
            // A live stroke waits for its next points, with the tip down.
            if (stroke.live) break
            if (next > 0) lifts(stroke)
            index++
            next = 0
            continue
          }
          const point = pointAt(stroke, next)
          // A live stroke lands once it shows its way: else the tip came down
          // turned to the right, and left a notch at the start of the line.
          if (stroke.live && next === 0) {
            const last = pointAt(stroke, stroke.count - 1)
            if (Math.hypot(last.x - point.x, last.y - point.y) <= 0.3 * point.r) break
          }
          if (point.t > until) break
          waters(point.t)
          if (next === 0) {
            if (runs && wetUntil <= clock) clock = point.t
            lands(stroke)
          } else moves(stroke, point)
          wetUntil = point.t + DRIES
          next++
          if (next >= stroke.count && !stroke.live) { lifts(stroke); index++; next = 0 }
        }
        const last = index >= strokes.length
        waters(last && until === Infinity ? wetUntil : until)
        return last && (!runs || clock + TICK > wetUntil)
      },
      level: () => level,
      shows: () => {
        all()
        const w = Math.ceil(box.width * scale)
        const h = Math.ceil(box.height * scale)
        if (canvas.width !== w) canvas.width = w
        if (canvas.height !== h) canvas.height = h
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.viewport(0, 0, w, h)
        gl.useProgram(shows.program)
        boxed(shows)
        reads(shows, "u_paper", 0, paper.textures[0])
        gl.uniform1i(shows.at("u_covers"), draws ? 2 : oils ? 1 : 0)
        gl.uniform1i(shows.at("u_clear"), clear ? 1 : 0)
        gl.uniform1f(shows.at("u_scale"), scale)
        gl.uniform1f(shows.at("u_high"), h)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      },
    }
  }
  const waits = () => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, held[0].frame)
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, new Float32Array(4))
  }
  return { canvas, starts, waits }
}`)
