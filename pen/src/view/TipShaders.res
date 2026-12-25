// The shaders of the brushes that paint: see `Tip` for what they do.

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
