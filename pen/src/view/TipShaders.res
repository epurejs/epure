// The shaders of the brushes that paint: see `Tip` for what they do.

/** The noise at a place in pad units. */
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
`

let wholeVertex = `#version 300 es
void main() { gl_Position = vec4(vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0, 0.0, 1.0); }`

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

/** The exchange of a place of the tip with the paper under it. `q` is the
 * place on the tip, from -1 to 1 across the farthest reach of its shape. */
let exchange = `${common}
${Nib.glsl}
uniform vec4 u_tip;    // the center, the farthest reach, and the cells of a unit
uniform vec2 u_dir;
uniform float u_step;  // the step, over the width of the tip
uniform float u_mixes; // the exchanges of one whole pass
uniform int u_press;   // 0: a step; 1: the tip comes down; 2: it lifts
uniform float u_takes; // how easily the paint leaves the paper: 1, as it leaves the tip
float shareAt(vec2 q) {
  float radius = u_tip.z / u_nib.w;
  q *= u_nib.w;
  float side = nibToward(radius, q);
  float d = length(q) * radius / side;
  float edge = clamp((1.0 - d) * side * u_tip.w + 0.5, 0.0, 1.0);
  // The half length of the tip there, along its way, and the place on it: on
  // the circle that the shape becomes, then in radii.
  vec2 even = nibEvened(radius, q);
  even *= d / max(length(even), 1e-6);
  vec2 way = nibEvened(radius, u_dir);
  float stretch = length(way);
  way /= stretch;
  float across = dot(even, vec2(-way.y, way.x));
  float half_ = sqrt(max(0.0, 1.0 - across * across)) / stretch;
  float along = dot(even, way) / stretch;
  // A press gives a place what the way of the tip does not: what lies behind
  // its middle at the start, and before it at the end.
  float part = u_press == 0
    ? u_step / max(half_, 0.2 / stretch)
    : clamp(0.5 + (u_press == 1 ? -0.5 : 0.5) * along / max(half_, 0.05 / stretch), 0.0, 1.0);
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
uniform float u_most; // the amount that a line lays on bare paper
out vec4 o;
void main() {
  float k = shareAt(v_q) * modeShare();
  vec4 paper = texelFetch(u_paper, ivec2(gl_FragCoord.xy), 0);
  vec4 tip = texture(u_held, v_q * 0.5 + 0.5);
  if (u_mode > 0 && tip.a > 1e-4) tip.rgb = modeOf(tip.rgb / tip.a) * tip.a;
  o = max(paper + k * (tip - paper * u_takes), 0.0);
  // Flat, the paints mix, and their amount stays at what a line lays or at what was there.
  if (u_mode == 10) {
    float most = max(u_most, texelFetch(u_base, ivec2(gl_FragCoord.xy), 0).a);
    if (o.a > most) o *= most / o.a;
  }
}`

/** A piece of the line of a tip, from one point to the next. */
let sweepVertex = `${common}
uniform vec4 u_nib; // its reach is the last
layout(location = 0) in vec3 a_from; // x, y and radius, in pad units
layout(location = 1) in float a_fromFlow;
layout(location = 2) in vec3 a_to;
layout(location = 3) in float a_toFlow;
layout(location = 4) in float a_turn; // how the pen turns the tip there
layout(location = 5) in float a_fromWalk; // the way of the pen up to there, in textures
layout(location = 6) in float a_toWalk;
uniform float u_cells;
out vec2 v_at;
flat out vec4 v_from;
flat out vec4 v_to;
flat out vec2 v_turn;
flat out vec2 v_walk;
void main() {
  float edge = 1.0 / u_cells;
  vec2 low = min(a_from.xy - a_from.z * u_nib.w, a_to.xy - a_to.z * u_nib.w) - edge;
  vec2 high = max(a_from.xy + a_from.z * u_nib.w, a_to.xy + a_to.z * u_nib.w) + edge;
  v_at = mix(low, high, vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)));
  v_from = vec4(a_from, a_fromFlow);
  v_to = vec4(a_to, a_toFlow);
  v_turn = vec2(cos(a_turn), sin(a_turn));
  v_walk = vec2(a_fromWalk, a_toWalk);
  gl_Position = vec4((v_at - u_box.xy) / u_box.zw * 2.0 - 1.0, 0.0, 1.0);
}`

/** The cover of that piece: the tip fades from its center by its hardness,
 * and over one cell at its edge. A light flow leaves the hollows bare. */
let sweepFragment = `${common}
${Nib.glsl}
in vec2 v_at;
flat in vec4 v_from;
flat in vec4 v_to;
flat in vec2 v_turn;
flat in vec2 v_walk;
// The paper as the tip sees it, once the pen turned it.
vec2 turned(vec2 at) { return vec2(v_turn.x * at.x + v_turn.y * at.y, v_turn.x * at.y - v_turn.y * at.x); }
uniform float u_cells;
uniform vec3 u_look; // the hardness, the grain and the chance of the pen
uniform vec2 u_seed; // the place of the chance of this line
uniform vec2 u_bump; // the noise of the pressure, and its length
uniform float u_own; // the share of the pen in the texture, over that of the paper
out vec4 o;
// The texture of the pen after this way: it becomes another one along the line. The two
// weights keep its contrast, so a line has no light and dark parts.
float penAt(float walk) {
  float z = floor(walk), turn = 1.5707963 * (walk - z);
  float one = noise(v_at / 0.4 + u_seed + mod(z, 97.0) * vec2(37.3, 61.7));
  float two = noise(v_at / 0.4 + u_seed + mod(z + 1.0, 97.0) * vec2(37.3, 61.7));
  return 0.5 + (one - 0.5) * cos(turn) + (two - 0.5) * sin(turn);
}
// The part of one pass of the tip over this cell that this piece makes: the parts of a
// whole pass make 1.
float passOf(float reach) {
  vec2 along = v_to.xy - v_from.xy;
  float h = length(along);
  if (h < 1e-4) return 0.0;
  vec2 from = v_at - v_from.xy, way = along / h;
  float off = from.x * way.y - from.y * way.x;
  float a = dot(from, way);
  float chord = sqrt(max(reach * reach - off * off, 0.25 / (u_cells * u_cells)));
  return max(0.0, min(h, a + chord) - max(0.0, a - chord)) / (2.0 * chord);
}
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
  // A tip that is not a circle: its shape where it lies the nearest. The pieces
  // are short, so its size there is that of the piece.
  bool round_ = u_nib.x == 1.0 && u_nib.w == 1.0;
  float out_;
  if (round_) out_ = away();
  else {
    float radius = max(v_from.z, v_to.z);
    k = nibAlong(radius, turned(v_at - v_from.xy), turned(along));
    tip = mix(v_from.zw, v_to.zw, k);
    vec2 off = v_at - v_from.xy - k * along;
    tip.x = nibToward(tip.x, turned(off));
    out_ = length(off) - tip.x;
  }
  // The chance of the pen moves the edge in, by 1 unit at most.
  float d = out_ + u_look.z * min(1.0, 0.5 * tip.x) * noise(v_at / 0.8 + u_seed.yx);
  float cover = clamp(0.5 - d * u_cells, 0.0, 1.0);
  // The root keeps the soft edge wide: else only the middle of the line shows, as a thin
  // sharp one (Anna, 2026-12-30).
  float side = u_look.x < 1.0 ? sqrt(smoothstep(0.0, 1.0, -d / max(tip.x, 1e-3) / (1.0 - u_look.x))) : 1.0;
  float paper = 0.65 * noise(v_at / 0.36) + 0.35 * noise(v_at / 1.2 + vec2(0.0, 17.0));
  float pen = penAt(mix(v_walk.x, v_walk.y, clamp(k, 0.0, 1.0)));
  // Two textures mixed are flatter than one: the last factor gives the
  // contrast back.
  float rough = 0.5 + (mix(paper, pen, u_own) - 0.5) * 0.79 / length(vec2(0.74 * (1.0 - u_own), u_own));
  // The pressure of the hand moves slowly up and down: three noises make about
  // a normal law, with a deviation of 1.
  vec2 far = v_at / u_bump.y;
  float hand = (noise(far + u_seed.yx) + noise(far / 1.7 + u_seed * 2.0) + noise(far / 0.6 + u_seed.yx * 3.0)) / 3.0;
  // It never falls far: else one line breaks into dashes.
  float bump = max(0.75, 1.0 + u_bump.x * (hand - 0.5) / 0.13);
  // The hardest pressure stops under the deepest hollows.
  float press = min(1.35, tip.y * side * bump);
  float filled = smoothstep(0.0, 1.0, (press * (1.35 - 0.5 * press) - rough) / 0.7 + 0.43);
  // A light flow is also paler on the tops of the grain.
  // The grain grows with the width, as with the side of a lead: a wide line is
  // paler and shows the paper more. The grain has many greys. Refused: a grain that is full or
  // bare, which looked like a wax crayon, and a thin line with almost no grain, which looked like
  // a fine pen (Anna, 2026-12-30).
  float wide = smoothstep(0.7, 5.0, tip.x);
  float grain = u_look.y * mix(0.75, 1.0, wide);
  float lays = cover * mix(0.8 * min(1.0, press), filled * mix(0.4, 1.0, tip.y), grain) * mix(1.0, 0.75, wide);
  // The largest cover, and the graphite of all the passes, which adds up.
  o = vec4(vec3(lays), passOf(tip.x) * -log(1.0 - min(lays, 0.98)));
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
  vec4 mask = texelFetch(u_mask, cell, 0);
  float cover = max(mask.r, 1.0 - exp(-mask.a)) * u_opacity * modeShare();
  if (cover <= 0.0) { o = base; return; }
  vec3 paint = modeOf(u_density);
  float rest = min(base.a, 1.0) * (1.0 - cover);
  float covered = cover + rest;
  float amount = mixAmount(u_mode, min(base.a, 1.0), cover);
  if (rest > 1e-4) {
    vec3 lab = (labOf(paint) * cover + labOf(base.rgb / base.a) * rest) / covered;
    float chroma = length(lab.yz);
    float hue = chroma > 1e-5 ? degrees(atan(lab.z, lab.y)) : 0.0;
    paint = -log(clamp(mixRgb(vec3(lab.x, chroma, hue < 0.0 ? hue + 360.0 : hue)), 0.004, 1.0));
  }
  o = vec4(paint * amount, amount);
}`
