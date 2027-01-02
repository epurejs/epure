// Wet paper on the GPU: the engine that `Wet` calls when a view gives it
// one. It runs the rules of `Wet` in shaders, so their numbers stay those
// of `Wet.dab`, `Wet.wipe` and `Board.blend`: a change there changes here.
//
// Each tile is a texture in RGBA16F with a texel for each cell, 256, 512 or 768
// on a side: the lightness, the
// chroma, the hue in degrees and the amount, as the cells hold them, rows
// from the top. Its dry lines are in an RGBA8 texture beside it.
// The brush is one texel of RGBA32F: its color, -1 in the lightness for no
// color, and its load. A second texel holds its amount. Two brush texels take turns, and a scratch texture
// holds the cells as they were under the eraser. A tile that a brush paints has a
// spare: the touches read the tile and draw into the spare, then the two swap.
//
// A touch is three draws: the brush takes the paint under its center, the
// brush lays its paint in the cells of its rectangle, and the brush spends
// its load and takes some from the paint it meets. The engine keeps the GL
// state of the painter as it was. A tile's textures go when its tile goes.
//
// Without `EXT_color_buffer_float`, the GPU cannot draw into float
// textures: there is no engine, and `Wet` runs on the CPU.

/** A float as GLSL writes it: with its point. */
let glsl = (value: float) => {
  let text = value->Float.toString
  text->String.includes(".") || text->String.includes("e") ? text : `${text}.0`
}

/** The shader code that the touches and the view share: the constants of
 * `Wet` and `Board`, `Color.linear`, `Color.fit` and `Board.blend`. */
let common = `
const float TRACE = ${glsl(Wet.trace)};
const float THICK = ${glsl(Wet.thick)};
const float WET = ${glsl(Tune.model.wetCap)};

vec3 toLinear(float l, float c, float h) {
  float r = radians(h);
  float a = c * cos(r);
  float b = c * sin(r);
  float big = l + 0.3963377774 * a + 0.2158037573 * b;
  float mid = l - 0.1055613458 * a - 0.0638541728 * b;
  float small = l - 0.0894841775 * a - 1.291485548 * b;
  big = big * big * big;
  mid = mid * mid * mid;
  small = small * small * small;
  return vec3(
    4.0767416621 * big - 3.3077115913 * mid + 0.2309699292 * small,
    -1.2684380046 * big + 2.6097574011 * mid - 0.3413193965 * small,
    -0.0041960863 * big - 0.7034186147 * mid + 1.707614701 * small
  );
}

bool fits(vec3 v) {
  return all(greaterThanEqual(v, vec3(-0.0001))) && all(lessThanEqual(v, vec3(1.0001)));
}

float fitChroma(float l, float c, float h) {
  if (fits(toLinear(l, c, h))) return c;
  float low = 0.0;
  float high = c;
  for (int i = 0; i < 14; i++) {
    float middle = (low + high) / 2.0;
    if (fits(toLinear(l, middle, h))) low = middle; else high = middle;
  }
  return low;
}

vec3 blend(vec3 a, vec3 b, float w) {
  if (w <= 0.0) return a;
  if (w >= 1.0) return b;
  float pull = w * b.y;
  float total = (1.0 - w) * a.y + pull;
  float turn = mod(b.z - a.z + 540.0, 360.0) - 180.0;
  float h = total > 1e-6 ? mod(a.z + turn * pull / total + 360.0, 360.0) : a.z;
  float ra = radians(a.z);
  float rb = radians(b.z);
  float straight = length(vec2(mix(a.y * cos(ra), b.y * cos(rb), w), mix(a.y * sin(ra), b.y * sin(rb), w)));
  float l = mix(a.x, b.x, w);
  return vec3(l, fitChroma(l, (mix(a.y, b.y, w) + straight) / 2.0, h), h);
}

float gap(vec3 a, vec3 b) {
  float ra = radians(a.z);
  float rb = radians(b.z);
  return length(vec3(a.x - b.x, a.y * cos(ra) - b.y * cos(rb), a.y * sin(ra) - b.y * sin(rb)));
}
`

/** The view draws a tile of paint: each cell in sRGB, fitted, its amount
 * as alpha, multiplied in, as `Wet.screenBytes` gives it. A cell is one flat
 * square. Where a pixel of the screen covers more than one cell, it takes the mean of
 * some of them, or thin lines break at a small zoom. */
let displayFragment = `#version 300 es
precision highp float;
${common}
uniform highp sampler2D u_image;
uniform highp sampler2D u_dry;
uniform int u_dried;
in vec2 v_uv;
out vec4 color;
// A cell in sRGB, fitted, multiplied by its amount.
vec4 shows(vec4 cell) {
  if (cell.w <= 0.0) return vec4(0.0);
  vec3 lin = clamp(toLinear(cell.x, fitChroma(cell.x, cell.y, cell.z), cell.z), 0.0, 1.0);
  vec3 shown = mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
  return vec4(shown * cell.w, cell.w);
}
void main() {
  ivec2 side = textureSize(u_image, 0);
  vec2 place = v_uv * vec2(side);
  // The cells on a side of a pixel.
  float across = length(vec2(dFdx(place.x), dFdy(place.x)));
  color = vec4(0.0);
  // Near, a few samples are enough. Far out, a pixel is the average of all its cells, each
  // by its part in the pixel: with 4 samples on a side, small paint jittered as it moved
  // (Anna, 2026-12-30). The cells of a tile are then read about once each.
  bool far = across > 4.0;
  if (far) across = min(across, 32.0);
  vec2 low = place - across / 2.0;
  vec2 high = place + across / 2.0;
  ivec2 first = ivec2(floor(low));
  ivec2 count = far ? ivec2(ceil(high)) - first : ivec2(across > 1.2 ? int(ceil(across)) : 1);
  float weight = far ? across * across : float(count.x * count.y);
  for (int v = 0; v < count.y; v++) for (int u = 0; u < count.x; u++) {
    vec2 step = vec2(u, v);
    ivec2 cell = far
      ? first + ivec2(u, v)
      : ivec2(floor(place + (count.x == 1 ? vec2(0.0) : ((step + 0.5) / float(count.x) - 0.5) * across)));
    vec2 part = far ? min(vec2(cell) + 1.0, high) - max(vec2(cell), low) : vec2(1.0);
    ivec2 at = clamp(cell, ivec2(0), side - 1);
    vec4 one = shows(texelFetch(u_image, at, 0));
    if (u_dried == 1) {
      vec4 line = texelFetch(u_dry, at, 0);
      one = line + one * (1.0 - line.a);
    }
    color += one * part.x * part.y;
  }
  color /= weight;
}`

let quad = `#version 300 es
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  gl_Position = vec4(corner * 2.0 - 1.0, 0.0, 1.0);
}`

/** The touches of a piece, at most `most` at once, or `mostLaned` for a brush
 * that may mix, whose lanes cost more. `u_dabs` holds a column for each: its
 * center, radius and cost; the center of the touch before it, and its axis, 0
 * for a dot. The brush reads the cell under its center, the one in front of it, and
 * `Tune.reads` under each lane. A brush is a column of texels too: its
 * color, -1 in the lightness for none, and its load; its amount, under 0 for
 * none known, and 1 for a brush that met paint; then its lanes, each a color
 * and an amount. A brush that mixes shows the mean of its lanes in the first two. */
let most = 32
let mostLaned = 2
/** With one lane, a touch reads less: more go at once. With a few, as on a phone,
 * each touch reads through those before it, so four at once cost less than eight. */
let mostSingle = 8
let mostFew = 4
let laneReads = Tune.reads
let tracesAt = Tune.tracesAt

let touches = `
${Mix.glsl}
${Tune.glsl}
${Nib.glsl}
uniform highp sampler2D u_dabs;
uniform int u_count;
uniform float u_opacity;
uniform int u_mode;
uniform vec3 u_tune;
uniform float u_rim;
uniform float u_smudges;
uniform vec4 u_within;
uniform float u_margin;

vec4 dabAt(int j) { return texelFetch(u_dabs, ivec2(j, 0), 0); }
vec2 fromAt(int j) { return texelFetch(u_dabs, ivec2(j, 1), 0).xy; }
vec2 axisAt(int j) { return texelFetch(u_dabs, ivec2(j, 1), 0).zw; }
// The place k that the brush reads, from its center, in radii: on the line of a lane.
vec2 lanePlace(int k) {
  return tunePlaceAt((k - 2) / READS, (k - 2) % READS);
}
vec2 placeAt(int j, int k) {
  vec4 dab = dabAt(j);
  if (k == 0) return floor(dab.xy);
  if (k == 1) {
    vec2 way = dab.xy - fromAt(j);
    return floor(dab.xy + way / max(length(way), 1e-9) * (dab.z * u_nib.w + 2.0));
  }
  vec2 axis = axisAt(j);
  vec2 place = lanePlace(k);
  return floor(dab.xy + (axis * place.x + vec2(-axis.y, axis.x) * place.y) * dab.z);
}
// As Wet.isBare: the middle of a cell lies in the margin of the canvas.
bool isIn(vec2 mid, float by) {
  return all(greaterThan(mid, u_within.xy - by)) && all(lessThan(mid, u_within.zw + by));
}
bool isBare(vec2 mid) { return isIn(mid, u_margin) && !isIn(mid, 0.0); }
// As Wet.readIn: in the margin, the nearest cell of the canvas.
vec2 cellAt(int j, int k) {
  vec2 place = placeAt(j, k);
  return isBare(floor(place) + 0.5) ? clamp(floor(place), u_within.xy, u_within.zw - 1.0) : place;
}
// As step in Wet.dab.
float strideOf(int j) {
  vec4 dab = dabAt(j);
  return min(1.0, distance(dab.xy, fromAt(j)) * 3.0 / dab.z);
}
bool isRimmed() { return u_rim > 0.0 && u_tune.y == 0.0; }
// How much a brush is the smudge, as s in Wet.dab.
float smearOf(float load, bool mixes) {
  return !mixes ? 0.0 : u_smudges > 0.5 ? 1.0 : tuneSmears(load);
}
// As Wet.joins: two paints as one, each a color and an amount.
vec4 joins(vec4 a, vec4 b, float t) {
  float one = (a.x < 0.0 ? 0.0 : a.w < 0.0 ? 1.0 : a.w) * (1.0 - t);
  float other = (b.x < 0.0 ? 0.0 : b.w < 0.0 ? 1.0 : b.w) * t;
  float amount = one + other;
  if (a.x < 0.0) return vec4(b.xyz, amount);
  if (b.x < 0.0) return vec4(a.xyz, amount);
  return vec4(amount > 0.0 ? blend(a.xyz, b.xyz, other / amount) : a.xyz, amount);
}
// As Wet.laneOver: the place of a cell between the lanes.
float laneOf(vec2 mid, vec4 dab, vec2 axis) {
  vec2 far = mid - dab.xy;
  float side = (far.y * axis.x - far.x * axis.y) / (dab.z * ACROSS);
  return clamp((side + 1.0) / 2.0 * float(LANES) - 0.5, 0.0, float(LANES - 1));
}

// The share of the last touch that a cell took: Wet.hides covers the dry
// lines by it.
float share = 0.0;

// A touch on one cell, as the loop of Wet.dab, by the rule of the board:
// the cell as it is after it. before is the cell as it was before the
// stroke, for Wet.capped. touched says that the touch changed it.
// b is the paint of the brush over the cell, and its amount there; s says how
// much the brush is the smudge.
vec4 lays(vec4 old, vec4 before, vec2 mid, vec4 dab, vec2 from, vec4 b, float load, float s, float stride, bool mixes, inout bool touched) {
  share = 0.0;
  // As Wet.dab: the grain of the cell limits the whole stroke, as the opacity does.
  float limit = u_opacity * mixShare(u_mode, floor(mid.x), floor(mid.y));
  if (b.x < 0.0) return old;
  float holds = b.w;
  float rim = tuneRim(u_rim, dab.z);
  float dpx = max(0.0, distance(mid, dab.xy) - 0.5);
  float side = nibToward(dab.z, mid - dab.xy);
  float d = dpx / side;
  float had = old.w;
  float dry = load > 0.0 ? tuneNarrows(load) : 0.0;
  // The rule of the board has a rim, as Tune.covers: the disc over paint,
  // the band on bare paper.
  bool rimmed = u_rim > 0.0 && u_tune.y == 0.0;
  float disc = !rimmed ? 1.0 : clamp((side - dpx) / rim + 0.5, 0.0, 1.0);
  vec2 way = dab.xy - from;
  vec2 off = mid - from - nibAlong(dab.z, mid - from, way) * way;
  float bandPx = max(0.0, length(off) - 0.5);
  float bandRadius = nibToward(dab.z, off);
  float band = !rimmed ? 1.0 : dry <= 0.0 ? 0.0 : clamp((bandRadius * dry - bandPx) / rim + 0.5, 0.0, 1.0) * (1.0 - s);
  bool touches = rimmed ? (disc > 0.0 && (had >= TRACE || (s > 0.0 && holds >= TRACE))) || band > 0.0 : d <= 1.0 && (had >= TRACE || d < dry);
  if (!touches || isBare(mid)) return old;
  d = min(d, 1.0);
  float k = disc * (had >= TRACE || mixes ? tuneLays(u_tune.x, u_tune.y, load, d, limit) : 1.0) * limit * mix(1.0, stride, s);
  // With the rim, as Wet.dab: the fresh paint of the band on what the cell
  // lacks, and the mix of the disc over what it had.
  // As Tune.grainAt, for the smudge of the pencil.
  if (u_smudges > 1.5) k *= 0.02 + 0.98 * smoothstep(0.35, 0.7, mixNoise(floor(mid.x) * 0.7, floor(mid.y) * 0.7, 3.0));
  float toward = had + (holds - had) * s;
  if (rimmed && had < TRACE) k *= s;
  float left = rimmed ? had + (toward - had) * k : had;
  float tint = left > 0.0 ? toward * k / left : 0.0;
  float goal = before.w + max(0.0, holds - before.w) * (band > 0.0 ? tuneProfile(rim, load, bandPx, bandRadius) : 0.0);
  float fresh = rimmed ? max(0.0, goal - left) * band * limit : 0.0;
  float amount = rimmed ? left + fresh : had + (1.0 - had) * k;
  if (rimmed) k = amount > 0.0 ? min(1.0, (fresh + left * tint) / amount) * amount : 0.0;
  if (rimmed && k <= 0.0 && amount == had) return old;
  touched = true;
  // As Wet.dab: on a bare ground, the band covers the dry lines.
  float gain = had < 1.0 ? max(0.0, amount - had) / (1.0 - had) : 0.0;
  share = rimmed ? max(mixes ? k : k * before.w, (1.0 - before.w) * gain) : k;
  // The mode mixes toward what it makes of the paint and of the cell as it
  // was before the stroke: on paint only.
  vec3 own = b.xyz;
  vec3 paint = u_mode == 0 || before.w < TRACE ? own : mixTarget(u_mode, before.xyz, own);
  vec3 mixed = had < TRACE ? paint : amount < TRACE ? old.xyz : blend(old.xyz, paint, k / amount);
  if (limit < 1.0) {
    amount = min(amount, max(had, mixAmount(u_mode, before.w, limit)));
    amount = max(amount, min(had, before.w * (1.0 - limit)));
    vec3 allowed = blend(before.xyz, paint, limit);
    // As Wet.capped: a brush that took the paint of the ground has a lower
    // cap, and the cap never takes back what the line laid (Anna, 2026-12-24:
    // the way back over a purple line on yellow erased it).
    if (had >= TRACE && gap(before.xyz, old.xyz) > gap(before.xyz, allowed)) allowed = old.xyz;
    if (before.w >= TRACE && gap(before.xyz, mixed) > gap(before.xyz, allowed)) mixed = allowed;
  }
  return vec4(mixed, amount < TRACE ? 0.0 : amount);
}
`

/** The cells that the brush reads through the touches, as they were, from one
 * tile: a column for each touch. A cell of another tile stays
 * as the clear made it. */
let probeFragment = `#version 300 es
precision highp float;
const int MOST = ${most->Int.toString};
${common}
${touches}
uniform highp sampler2D u_tile;
uniform vec2 u_origin;
out vec4 o;
void main() {
  vec2 cell = cellAt(int(gl_FragCoord.x), int(gl_FragCoord.y)) - u_origin;
  if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, vec2(textureSize(u_tile, 0))))) discard;
  o = texelFetch(u_tile, ivec2(cell), 0);
}`

/** The brush through the touches, as Wet.dab takes it: at each, it takes
 * the paint under its center and its lanes, lays, then spends its load and takes some
 * from the paint that was there before the stroke. The paint under it is the probe's,
 * with the touches before laid on it. Column j is the brush as touch j lays;
 * column u_count is the brush after the last touch. */
let chainOf = (~laned) => `#version 300 es
precision highp float;
const int MOST = ${laned ? "MOST_LANED" : most->Int.toString};
const bool LANED = ${laned ? "true" : "false"};
const int HELD = ${laned ? "LANE_COUNT" : "1"};
${common}
${touches}
uniform highp sampler2D u_start;
uniform ivec2 u_startAt;
uniform highp sampler2D u_probe;
uniform highp sampler2D u_probeBefore;
out vec4 o;
vec4 laid[MOST];
float smears[MOST];
bool mixed[MOST];
vec4 lanes[MOST * HELD];
vec4 held[HELD];

// The brush of touch m over a cell.
vec4 paintOf(int m, vec2 mid) {
  if (!mixed[m]) return vec4(laid[m].xyz, 1.0);
  vec2 axis = axisAt(m);
  if (axis == vec2(0.0)) return vec4(-1.0, 0.0, 0.0, 0.0);
  float at = laneOf(mid, dabAt(m), axis);
  int first = min(int(floor(at)), max(HELD - 2, 0));
  return joins(lanes[m * HELD + first], lanes[m * HELD + min(first + 1, HELD - 1)], at - float(first));
}
// A cell that touch j reads, with the touches before it.
vec4 readAt(int j, int k, out float was) {
  vec4 cell = texelFetch(u_probe, ivec2(j, k), 0);
  vec4 before = texelFetch(u_probeBefore, ivec2(j, k), 0);
  vec2 mid = cellAt(j, k) + 0.5;
  bool touched = false;
  for (int m = 0; m < j; m++) cell = lays(cell, before, mid, dabAt(m), fromAt(m), paintOf(m, mid), laid[m].w, smears[m], strideOf(m), mixed[m], touched);
  was = before.w;
  return cell;
}
// As Wet.meanUnder.
vec4 meanUnder(int j, int lane, float load) {
  float weights = 0.0;
  vec4 all = vec4(-1.0, 0.0, 0.0, 0.0);
  for (int read = 0; read < READS; read++) {
    int k = 2 + lane * READS + read;
    vec2 place = lanePlace(k);
    vec2 axis = axisAt(j);
    float radius = dabAt(j).z;
    float d = length(place) * radius / nibToward(radius, (axis * place.x + vec2(-axis.y, axis.x) * place.y) * radius);
    float w = d < 1.0 ? tuneLays(u_tune.x, u_tune.y, load, d, u_opacity) : 0.001;
    float was;
    vec4 found = readAt(j, k, was);
    weights += w;
    if (found.w < TRACE) continue;
    float more = w * found.w;
    all = vec4(all.x < 0.0 ? found.xyz : blend(all.xyz, found.xyz, more / (all.w + more)), all.w + more);
  }
  return vec4(all.xyz, weights > 0.0 ? all.w / weights : 0.0);
}
// As Wet.takes.
vec4 takes(vec4 lane, vec4 under, float load, float stride) {
  if (lane.w < 0.0 && (lane.x < 0.0 || load <= 0.0)) return under;
  float whole = lane.w < 0.0 ? 1.0 : lane.w;
  float amount = under.w + tuneKeeping(load, stride) * max(0.0, whole - under.w);
  if (lane.x < 0.0) return vec4(under.xyz, amount);
  if (under.x < 0.0) return vec4(lane.xyz, amount);
  float part = 1.0 - pow(1.0 - tunePicks(0.0, 0.0, load, u_opacity), stride);
  float kept = whole * (1.0 - part);
  float met = under.w * part;
  return vec4(kept + met > 0.0 ? blend(lane.xyz, under.xyz, met / (kept + met)) : under.xyz, amount);
}
vec4 picks(vec4 b, vec4 under) {
  float load = b.w;
  if (under.w > THICK && b.x >= 0.0 && load > 0.0) return vec4(blend(b.xyz, under.xyz, tunePicks(u_tune.y, u_tune.z, load, u_opacity) * under.w), load);
  if (under.w > THICK) return vec4(under.xyz, load);
  return load > 0.0 ? b : vec4(-1.0, 0.0, 0.0, load);
}
void main() {
  int index = int(gl_FragCoord.x);
  int row = int(gl_FragCoord.y);
  if (!LANED && row >= 2) {
    o = vec4(-1.0, 0.0, 0.0, -1.0);
    return;
  }
  vec4 brush = texelFetch(u_start, u_startAt, 0);
  vec4 more = texelFetch(u_start, u_startAt + ivec2(0, 1), 0);
  bool dirty = more.y > 0.5;
  if (LANED && dirty) for (int k = 0; k < HELD; k++) held[k] = texelFetch(u_start, u_startAt + ivec2(0, 2 + k), 0);
  int last = min(index, u_count - 1);
  for (int j = 0; j <= last; j++) {
    vec4 dab = dabAt(j);
    float was;
    vec4 under = readAt(j, 0, was);
    bool still = axisAt(j) == vec2(0.0);
    // As Wet.wasAt: an earlier pass of the stroke. No touch of this piece lies in
    // front of the brush.
    float own = 0.0;
    if (LANED && !still) own = max(0.0, texelFetch(u_probe, ivec2(j, 1), 0).w - texelFetch(u_probeBefore, ivec2(j, 1), 0).w);
    if (own > 0.0) was = max(was, min(own, under.w));
    bool mixes = LANED && isRimmed() && (u_smudges > 0.5 || dirty || (was > THICK && brush.w < ${glsl(Tune.mixed)}));
    float s = smearOf(brush.w, mixes);
    if (mixes && !still) {
      if (!dirty) for (int k = 0; k < HELD; k++) held[k] = vec4(brush.xyz, more.x);
      dirty = true;
      for (int k = 0; k < HELD; k++) {
        held[k] = takes(held[k], meanUnder(j, k, brush.w), brush.w, strideOf(j));
      }
    } else if (!mixes) {
      brush = picks(brush, under);
    }
    laid[j] = brush;
    smears[j] = s;
    mixed[j] = mixes;
    if (LANED) for (int k = 0; k < HELD; k++) lanes[j * HELD + k] = held[k];
    if (j < index) {
      if (brush.x >= 0.0 || mixes) {
        brush.w = max(0.0, brush.w - dab.w);
        if (was > THICK) brush.w = max(brush.w, min(WET, brush.w + 0.03));
      }
    }
  }
  bool ends = index >= u_count;
  if (row >= 2) {
    o = LANED && dirty ? held[min(row - 2, HELD - 1)] : vec4(-1.0, 0.0, 0.0, -1.0);
    return;
  }
  vec4 all = vec4(brush.xyz, more.x);
  if (LANED && dirty) {
    all = vec4(-1.0, 0.0, 0.0, 0.0);
    for (int k = 0; k < HELD; k++) all = joins(all, held[k], 1.0 / float(k + 1));
  }
  bool blends = ends ? dirty : mixed[last];
  o = row == 1 ? vec4(all.w, dirty ? 1.0 : 0.0, blends ? 1.0 : 0.0, 0.0) : vec4(all.xyz, brush.w);
}`

/** The touches lay their paint on a tile, in their order. With `u_covers`, they
 * cover its dry lines, as `Wet.hides`. */
let layFragment = `#version 300 es
precision highp float;
const int MOST = ${most->Int.toString};
${common}
${touches}
uniform highp sampler2D u_old;
uniform highp sampler2D u_before;
uniform int u_bare;
uniform highp sampler2D u_lays;
uniform vec2 u_origin;
uniform int u_covers;
uniform highp sampler2D u_dry;
uniform highp sampler2D u_dryBefore;
out vec4 o;
// The brush of touch j over a cell, as Wet.laneOver.
vec4 paintOf(int j, vec2 mid, bool mixes) {
  if (!mixes) return vec4(texelFetch(u_lays, ivec2(j, 0), 0).xyz, 1.0);
  vec2 axis = axisAt(j);
  if (axis == vec2(0.0)) return vec4(-1.0, 0.0, 0.0, 0.0);
  float at = laneOf(mid, dabAt(j), axis);
  int first = max(min(int(floor(at)), LANES - 2), 0);
  return joins(texelFetch(u_lays, ivec2(j, 2 + first), 0), texelFetch(u_lays, ivec2(j, 2 + min(first + 1, LANES - 1)), 0), at - float(first));
}
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy);
  vec2 mid = u_origin + vec2(at) + 0.5;
  vec4 cell = texelFetch(u_old, at, 0);
  vec4 before = u_bare == 1 ? vec4(0.0) : texelFetch(u_before, at, 0);
  bool touched = false;
  float left = 1.0;
  for (int j = 0; j < u_count; j++) {
    float load = texelFetch(u_lays, ivec2(j, 0), 0).w;
    bool mixes = texelFetch(u_lays, ivec2(j, 1), 0).z > 0.5;
    cell = lays(cell, before, mid, dabAt(j), fromAt(j), paintOf(j, mid, mixes), load, smearOf(load, mixes), strideOf(j), mixes, touched);
    if (share >= TRACE) left *= 1.0 - share;
  }
  // The paint goes into another texture, so a cell with no touch goes there too.
  if (u_covers == 1) {
    if (!touched || left >= 1.0) discard;
    vec4 had = texelFetch(u_dry, at, 0);
    float grain = mixShare(u_mode, floor(mid.x), floor(mid.y));
    vec4 kept = max(had * left, texelFetch(u_dryBefore, at, 0) * (1.0 - u_opacity * grain));
    o = min(had, floor(kept * 255.0 + 0.001) / 255.0);
    return;
  }
  o = cell;
}`

/** The cell for a pixel in sRGB, its color multiplied by its alpha. */
let cellOf = `
vec4 cellOf(vec4 sum) {
  float amount = sum.a;
  if (amount < TRACE) {
    return vec4(0.0);
  }
  vec3 rgb = min(vec3(1.0), sum.rgb / sum.a);
  vec3 lin = mix(rgb / 12.92, pow((rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, rgb));
  float big = pow(dot(vec3(0.4122214708, 0.5363325363, 0.0514459929), lin), 1.0 / 3.0);
  float mid = pow(dot(vec3(0.2119034982, 0.6806995451, 0.1073969566), lin), 1.0 / 3.0);
  float small = pow(dot(vec3(0.0883024619, 0.2817188376, 0.6299787005), lin), 1.0 / 3.0);
  float l = 0.2104542553 * big + 0.793617785 * mid - 0.0040720468 * small;
  float a = 1.9779984951 * big - 2.428592205 * mid + 0.4505937099 * small;
  float b = 0.0259040371 * big + 0.7827717662 * mid - 0.808675766 * small;
  float c = length(vec2(a, b));
  // A grey has no hue: atan(0, 0) is not a number on some GPUs, and each mix
  // with it lost its color (Anna, 2026-12-24).
  float h = c > 1e-5 ? degrees(atan(b, a)) : 0.0;
  return vec4(l, c, h < 0.0 ? h + 360.0 : h, amount);
}
`

/** Each cell takes the color of its pixel in a picture, rows from the bottom, as
 * `Wet.soaks`: the color unmultiplied, in OKLCH as `Color.ofBytes`, and the
 * amount from the alpha. */
let soakFragment = `#version 300 es
precision highp float;
${common}
${cellOf}
uniform highp sampler2D u_picture;
uniform ivec2 u_from;
uniform int u_high;
out vec4 o;
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy) + u_from;
  o = cellOf(texelFetch(u_picture, ivec2(at.x, u_high - 1 - at.y), 0));
}`

/** A picture on the GPU, rows from the bottom, for the dry lines of a tile,
 * rows from the top: over them, or, by its alpha alone, to cover them. */
let lineFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_picture;
uniform ivec2 u_from;
uniform int u_high;
out vec4 o;
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy) + u_from;
  o = texelFetch(u_picture, ivec2(at.x, u_high - 1 - at.y), 0);
}`

/** A part of the dry lines in a band becomes paint of their cells, as `Wet.moistens`: the
 * cells first, then, with `u_lines`, the traces that stay. */
let moistFragment = `#version 300 es
precision highp float;
${common}
${cellOf}
uniform vec2 u_origin;
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_reach;
uniform int u_lines;
uniform highp sampler2D u_old;
uniform highp sampler2D u_dry;
uniform highp sampler2D u_dryBefore;
uniform float u_traces;
out vec4 o;
void main() {
  ivec2 texel = ivec2(gl_FragCoord.xy);
  vec2 mid = u_origin + vec2(texel) + 0.5;
  vec2 ab = u_b - u_a;
  float length2 = dot(ab, ab);
  float t = length2 > 0.0 ? clamp(dot(mid - u_a, ab) / length2, 0.0, 1.0) : 0.0;
  vec4 line = texelFetch(u_dry, texel, 0);
  if (line.a <= 0.0 || distance(mid, u_a + t * ab) > u_reach) discard;
  vec4 left = min(line, floor(texelFetch(u_dryBefore, texel, 0) * 255.0 * u_traces + 0.001) / 255.0);
  if (u_lines == 1) {
    o = left;
    return;
  }
  float gives = left.a >= 1.0 ? 0.0 : ${glsl(Tune.spreads)} * (line.a - left.a) / (1.0 - left.a);
  vec4 one = cellOf(line);
  if (gives <= 0.0 || one.w <= 0.0) discard;
  vec4 old = texelFetch(u_old, texel, 0);
  float whole = gives + old.w * (1.0 - gives);
  o = vec4(old.w < TRACE ? one.xyz : blend(old.xyz, one.xyz, gives / whole), whole);
}`

/** The eraser: `Wet.wipe`, with `Board.toSegment`. */
let wipeFragment = `#version 300 es
precision highp float;
uniform vec2 u_origin;
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_reach;
uniform float u_opacity;
uniform int u_lines;
uniform highp sampler2D u_old;
uniform highp sampler2D u_before;
const float TRACE = ${glsl(Wet.trace)};
${Tune.glsl}
out vec4 o;
void main() {
  ivec2 texel = ivec2(gl_FragCoord.xy);
  vec2 mid = u_origin + vec2(texel) + 0.5;
  vec2 ab = u_b - u_a;
  float length2 = dot(ab, ab);
  float t = length2 > 0.0 ? clamp(dot(mid - u_a, ab) / length2, 0.0, 1.0) : 0.0;
  float far = distance(mid, u_a + t * ab);
  if (u_opacity >= 1.0) {
    if (far > u_reach) discard;
    o = vec4(0.0);
    return;
  }
  // As Wet.wipe: a share of what was there before the stroke.
  float left = 1.0 - tuneErases(u_opacity, max(0.0, far - 0.5), u_reach);
  if (left >= 1.0) discard;
  vec4 old = texelFetch(u_old, texel, 0);
  vec4 before = texelFetch(u_before, texel, 0);
  if (u_lines == 1) {
    o = min(old, floor(before * left * 255.0 + 0.001) / 255.0);
    return;
  }
  float amount = min(old.w, before.w * left);
  o = vec4(old.xyz, amount < TRACE ? 0.0 : amount);
}`

let chainFull = chainOf(~laned=false)
let chainLaned = chainOf(~laned=true)

let keeperOf = GlKeeps.make

/** The engine for this context, if the GPU draws into float textures. A brush that
 * mixes has this many lanes, as the `Tune.model` of the strokes. */
let make: (Gl.t, ~lanes: int) => option<Wet.engine> = %raw(`(gl, lanes) => {
  if (!gl.getExtension("EXT_color_buffer_float")) return undefined
  const mostHeld = lanes === 1 ? mostSingle : lanes <= 4 ? mostFew : mostLaned
  const rows = 2 + lanes
  const places = 2 + lanes * laneReads
  const sized = (source) => source.replace("#version 300 es\n", "#version 300 es\n#define LANE_COUNT " + lanes + "\n#define MOST_LANED " + mostHeld + "\n")
  const UNITS = 256
  const compile = (fragment) => {
    const shader = (kind, source) => {
      const made = gl.createShader(kind)
      gl.shaderSource(made, sized(source))
      gl.compileShader(made)
      if (!gl.getShaderParameter(made, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(made))
      return made
    }
    const program = gl.createProgram()
    gl.attachShader(program, shader(gl.VERTEX_SHADER, quad))
    gl.attachShader(program, shader(gl.FRAGMENT_SHADER, fragment))
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(program))
    const places = {}
    return { program, at: (name) => (name in places ? places[name] : (places[name] = gl.getUniformLocation(program, name))) }
  }
  let programs
  try {
    programs = {
      probe: compile(probeFragment),
      chain: compile(chainFull),
      laned: compile(chainLaned),
      lay: compile(layFragment),
      wipe: compile(wipeFragment),
      moist: compile(moistFragment),
      soak: compile(soakFragment),
      line: compile(lineFragment),
    }
  } catch (error) {
    console.warn("@epure/pen: wet paper stays on the CPU:", error)
    return undefined
  }
  const keeps = keeperOf(gl)
  const textureOf = (internal, w, h, filter) => {
    const texture = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, internal, w, h)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filter)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filter)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
    return texture
  }
  const targetOf = (texture) => {
    const target = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, target)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
    return target
  }

  const MOST = most
  const ROWS = rows
  const floatsOf = (w, h) => {
    const texture = textureOf(gl.RGBA32F, w, h, gl.NEAREST)
    return { texture, target: targetOf(texture) }
  }
  // The brush that a host sends, the brushes through the
  // touches of a piece, in turns, the paint under them, and the touches.
  const { sent, chains, probe, probeBefore, dabsTexture } = keeps(() => {
    return {
      sent: floatsOf(1, ROWS),
      chains: [floatsOf(MOST + 1, ROWS), floatsOf(MOST + 1, ROWS)],
      probe: floatsOf(MOST, places),
      probeBefore: floatsOf(MOST, places),
      dabsTexture: textureOf(gl.RGBA32F, MOST, 2, gl.NEAREST),
    }
  })
  let turn = 0
  const brushOut = new Float32Array(ROWS * 4)
  const data = new Float32Array(MOST * 2 * 4)
  // Where the brush is now: a texel of one of these textures.
  let brushAt = { ...sent, x: 0 }
  // A brush from its two texels: the color and the load, then the amount.
  const brushOf = (out) => ({
    color: out[0] < 0 ? undefined : { l: out[0], c: out[1], h: out[2] },
    load: out[3],
    ...(out[4] < 0 ? {} : { amount: out[4] }),
  })

  // The touches read a tile and draw into its spare, then the two change places.
  // Refused: a copy of the tile, and a draw into the tile itself. On a phone, the
  // GPU works in small blocks, and a fast wide smudge showed torn blocks there
  // (Anna, 2026-12-29). "stale" is what the last touches changed in the tile and
  // not in the spare; null when all of the spare is old.
  // A few for small tiles, and less for large ones: a spare is as large as its tile.
  const sparesOf = (scale) => (scale === 1 ? 12 : scale === 2 ? 8 : 5)
  const dropsSpare = (held) => {
    if (!held.spare) return
    gl.deleteTexture(held.spare)
    gl.deleteFramebuffer(held.spareTarget)
    held.spare = null
    held.spareTarget = null
    held.stale = null
  }
  const spareOf = (held) => {
    // The last used goes to the end, and the first ones go.
    spares.delete(held)
    spares.add(held)
    if (!held.spare) {
      held.spare = textureOf(gl.RGBA16F, held.side, held.side, gl.NEAREST)
      held.spareTarget = targetOf(held.spare)
      held.stale = null
    }
    if (!held.stale) {
      blit(held.target, held.spareTarget, held.side)
      held.stale = { x0: held.side, y0: held.side, x1: -1, y1: -1 }
    }
  }
  const swaps = (held, stale) => {
    ;[held.paint, held.spare] = [held.spare, held.paint]
    ;[held.target, held.spareTarget] = [held.spareTarget, held.target]
    held.stale = stale
  }
  const trimsSpares = () => {
    for (const held of spares) {
      if (spares.size <= sparesOf(held.scale)) return
      spares.delete(held)
      dropsSpare(held)
    }
  }

  // A tile's textures go with its tile.
  const spares = new Set()
  const goes = (held) => {
    spares.delete(held)
    if (gl.isContextLost()) return
    gl.deleteTexture(held.paint)
    gl.deleteFramebuffer(held.target)
    dropsSpare(held)
    if (held.dry) {
      gl.deleteTexture(held.dry)
      gl.deleteFramebuffer(held.dryTarget)
    }
  }
  const gone = new FinalizationRegistry(goes)
  const frees = (handle) => { gone.unregister(handle); goes(handle.held) }
  const blit = (read, draw, side) => {
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, read)
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, draw)
    gl.blitFramebuffer(0, 0, side, side, 0, 0, side, side, gl.COLOR_BUFFER_BIT, gl.NEAREST)
  }
  // The dry lines of a tile, clear at first, and none when they go.
  const dryOf = (held, dry) => {
    if (!!held.dry === !!dry) return
    if (dry) {
      held.dry = textureOf(gl.RGBA8, held.side, held.side, gl.NEAREST)
      held.dryTarget = targetOf(held.dry)
    } else {
      gl.deleteTexture(held.dry)
      gl.deleteFramebuffer(held.dryTarget)
      held.dry = null
      held.dryTarget = null
    }
  }
  // A tile as it was under a piece or under the eraser, one texture for each size.
  const scratches = {}
  const scratchOf = (internal, side) => {
    const key = internal + "," + side
    if (!scratches[key]) {
      const texture = textureOf(internal, side, side, gl.NEAREST)
      scratches[key] = { texture, target: targetOf(texture) }
    }
    return scratches[key]
  }
  const makes = (scale, dry) =>
    keeps(() => {
      const side = UNITS * scale
      const paint = textureOf(gl.RGBA16F, side, side, gl.NEAREST)
      const held = { scale, side, paint, target: targetOf(paint), spare: null, spareTarget: null, stale: null, dry: null, dryTarget: null }
      dryOf(held, dry)
      const handle = { held }
      gone.register(handle, held, handle)
      return handle
    })
  const copies = (handle) =>
    keeps(() => {
      const from = handle.held
      const made = makes(from.scale, !!from.dry)
      blit(from.target, made.held.target, from.side)
      if (from.dry) blit(from.dryTarget, made.held.dryTarget, from.side)
      return made
    })
  const reads = (handle, cells, dry) =>
    keeps(() => {
      const held = handle.held
      gl.bindFramebuffer(gl.FRAMEBUFFER, held.target)
      gl.readPixels(0, 0, held.side, held.side, gl.RGBA, gl.FLOAT, cells)
      if (dry && held.dry) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, held.dryTarget)
        gl.readPixels(0, 0, held.side, held.side, gl.RGBA, gl.UNSIGNED_BYTE, dry.pixels)
      }
    })
  const writes = (handle, cells, dry) =>
    keeps(() => {
      const held = handle.held
      held.stale = null
      gl.activeTexture(gl.TEXTURE0)
      gl.bindTexture(gl.TEXTURE_2D, held.paint)
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, held.side, held.side, gl.RGBA, gl.FLOAT, cells)
      dryOf(held, !!dry)
      if (dry) {
        gl.bindTexture(gl.TEXTURE_2D, held.dry)
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, held.side, held.side, gl.RGBA, gl.UNSIGNED_BYTE, dry.pixels)
      }
    })
  const texel = (handle, x, y) =>
    keeps(() => {
      const out = new Float32Array(4)
      gl.bindFramebuffer(gl.FRAMEBUFFER, handle.held.target)
      gl.readPixels(x, y, 1, 1, gl.RGBA, gl.FLOAT, out)
      return Array.from(out)
    })
  const bytes = ({ held }) => held.side * held.side * (held.dry ? 12 : 8)
  // A glimpse of the brush while a stroke paints, read back with no wait:
  // a read into a buffer, and a fence; a later call takes it when the GPU
  // is done. It answers the last glimpse it took.
  const pack = gl.createBuffer()
  gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
  gl.bufferData(gl.PIXEL_PACK_BUFFER, 32, gl.STREAM_READ)
  gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
  let fence = null
  let glimpse = undefined
  const forgets = () => {
    if (fence) gl.deleteSync(fence)
    fence = null
    glimpse = undefined
  }
  const peeks = () =>
    keeps(() => {
      if (fence) {
        const status = gl.clientWaitSync(fence, 0, 0)
        if (status !== gl.ALREADY_SIGNALED && status !== gl.CONDITION_SATISFIED) return glimpse
        const out = new Float32Array(8)
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
        gl.getBufferSubData(gl.PIXEL_PACK_BUFFER, 0, out)
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
        gl.deleteSync(fence)
        fence = null
        glimpse = brushOf(out)
      }
      gl.bindFramebuffer(gl.FRAMEBUFFER, brushAt.target)
      gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
      gl.readPixels(brushAt.x, 0, 1, 2, gl.RGBA, gl.FLOAT, 0)
      gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
      fence = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0)
      gl.flush()
      return glimpse
    })
  const sends = (brush) =>
    keeps(() => {
      forgets()
      const color = brush.color
      gl.activeTexture(gl.TEXTURE0)
      gl.bindTexture(gl.TEXTURE_2D, sent.texture)
      const value = [...(color ? [color.l, color.c, color.h] : [-1, 0, 0]), brush.load, brush.amount ?? -1, 0, 0, 0]
      brushOut.fill(0)
      brushOut.set(value)
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 1, ROWS, gl.RGBA, gl.FLOAT, brushOut)
      brushAt = { ...sent, x: 0 }
    })
  const brush = () =>
    keeps(() => {
      const out = new Float32Array(8)
      gl.bindFramebuffer(gl.FRAMEBUFFER, brushAt.target)
      gl.readPixels(brushAt.x, 0, 1, 2, gl.RGBA, gl.FLOAT, out)
      return brushOf(out)
    })
  // Draws a program into a target, on a rectangle of its texels.
  const draws = (one, target, x, y, w, h, set) => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, target)
    gl.viewport(x, y, w, h)
    gl.useProgram(one.program)
    set(one.at)
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
  }
  const bindsUnit = (unit, texture) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    gl.bindTexture(gl.TEXTURE_2D, texture)
  }
  // The uniforms that every program of the touches reads.
  const touchUniforms = (at, count, first) => {
    gl.uniform1i(at("u_dabs"), 3)
    gl.uniform1i(at("u_count"), count)
    gl.uniform1f(at("u_opacity"), first.opacity)
    gl.uniform1i(at("u_mode"), first.mode)
    gl.uniform3f(at("u_tune"), first.shape, first.fill, first.pick)
    gl.uniform1f(at("u_rim"), first.rim)
    const nib = first.nib
    gl.uniform4f(at("u_nib"), nib.ratio, Math.cos(nib.angle), Math.sin(nib.angle), nib.reach)
    gl.uniform2fv(at("u_waves"), nib.waves)
    gl.uniform1f(at("u_smudges"), first.grained ? 2 : first.smudges ? 1 : 0)
    const within = first.within
    gl.uniform4f(at("u_within"), within.left, within.top, within.right, within.bottom)
    gl.uniform1f(at("u_margin"), within.margin)
  }
  // At most MOST touches: the probe, the chain of the brush, then each tile.
  const piece = (list) => {
    const count = list.length
    const first = list[0]
    data.fill(0)
    list.forEach((dab, j) => {
      data.set([dab.p.x, dab.p.y, dab.radius, dab.cost], 4 * j)
      data.set([dab.from.x, dab.from.y, dab.axis?.x ?? 0, dab.axis?.y ?? 0], 4 * (MOST + j))
    })
    bindsUnit(3, dabsTexture)
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, MOST, 2, gl.RGBA, gl.FLOAT, data)
    // The paint under the centers, from each tile that holds one:
    // as it is, and as it was before the stroke.
    const high = first.laned ? places : 1
    const probes = (into, tileOf) => {
      gl.bindFramebuffer(gl.FRAMEBUFFER, into.target)
      gl.viewport(0, 0, count, high)
      gl.clearColor(0, 0, 0, 0)
      gl.clear(gl.COLOR_BUFFER_BIT)
      // Each tile once, with the cell of its top left corner.
      const probed = new Map()
      list.forEach(({ tiles }) => tiles.forEach((tile) => tileOf(tile) && probed.set(tileOf(tile), [tile.column * tileOf(tile).held.side, tile.row * tileOf(tile).held.side])))
      probed.forEach((origin, handle) => {
        bindsUnit(0, handle.held.paint)
        draws(programs.probe, into.target, 0, 0, count, high, (at) => {
          touchUniforms(at, count, first)
          gl.uniform1i(at("u_tile"), 0)
          gl.uniform2f(at("u_origin"), origin[0], origin[1])
        })
      })
    }
    probes(probe, (cell) => cell.held)
    probes(probeBefore, (cell) => cell.before)
    // The brush through the touches.
    const chain = chains[1 - turn]
    bindsUnit(0, brushAt.texture)
    bindsUnit(1, probe.texture)
    bindsUnit(2, probeBefore.texture)
    draws(first.laned ? programs.laned : programs.chain, chain.target, 0, 0, count + 1, ROWS, (at) => {
      touchUniforms(at, count, first)
      gl.uniform1i(at("u_start"), 0)
      gl.uniform2i(at("u_startAt"), brushAt.x, 0)
      gl.uniform1i(at("u_probe"), 1)
      gl.uniform1i(at("u_probeBefore"), 2)
    })
    // Each tile, on the rectangle that the touches cover in it.
    const parts = new Map()
    list.forEach((dab) =>
      dab.parts.forEach((part) => {
        const had = parts.get(part.handle)
        parts.set(part.handle, had
          ? { ...had, x0: Math.min(had.x0, part.x0), y0: Math.min(had.y0, part.y0), x1: Math.max(had.x1, part.x1), y1: Math.max(had.y1, part.y1) }
          : part)
      }))
    parts.forEach((part) => {
      const held = part.handle.held
      spareOf(held)
      const was = held.paint
      bindsUnit(0, was)
      bindsUnit(1, chain.texture)
      // The tile before the stroke: the tile itself, as it is before the lay.
      const before = part.before === part.handle ? was : part.before?.held.paint
      bindsUnit(2, before ?? was)
      const lays = (target, covers, box = part) =>
        draws(programs.lay, target, box.x0, box.y0, box.x1 - box.x0 + 1, box.y1 - box.y0 + 1, (at) => {
          touchUniforms(at, count, first)
          gl.uniform1i(at("u_old"), 0)
          gl.uniform1i(at("u_before"), 2)
          gl.uniform1i(at("u_bare"), before ? 0 : 1)
          gl.uniform1i(at("u_lays"), 1)
          gl.uniform2f(at("u_origin"), part.column * held.side, part.row * held.side)
          gl.uniform1i(at("u_covers"), covers)
          gl.uniform1i(at("u_dry"), 4)
          gl.uniform1i(at("u_dryBefore"), 5)
        })
      // The touches cover the dry lines in every mode. The units 4 and 5 always
      // hold a picture that no lay draws into.
      const covers = !!held.dry && !first.moist
      const under = scratchOf(gl.RGBA8, covers ? held.side : 1)
      if (covers) blit(held.dryTarget, under.target, held.side)
      const old = part.before === part.handle ? null : part.before?.held
      // A new scratch took the unit in use.
      bindsUnit(2, before ?? was)
      bindsUnit(4, under.texture)
      bindsUnit(5, covers && old?.dry ? old.dry : under.texture)
      // The spare also takes what the touches before these changed.
      const { stale } = held
      lays(held.spareTarget, 0, {
        x0: Math.min(part.x0, stale.x0),
        y0: Math.min(part.y0, stale.y0),
        x1: Math.max(part.x1, stale.x1),
        y1: Math.max(part.y1, stale.y1),
      })
      swaps(held, { x0: part.x0, y0: part.y0, x1: part.x1, y1: part.y1 })
      if (covers) lays(held.dryTarget, 1)
    })
    turn = 1 - turn
    brushAt = { ...chain, x: count }
  }
  const dabs = (all) =>
    keeps(() => {
      // A brush that may mix goes on in small pieces: its lanes cost more.
      const most = all.some((dab) => dab.laned) ? mostHeld : MOST
      for (let start = 0; start < all.length; start += most) piece(all.slice(start, start + most))
      trimsSpares()
    })
  const wipes = (wipe) =>
    keeps(() => {
      wipe.parts.forEach((part) => {
        const held = part.handle.held
        held.stale = null
        const w = part.x1 - part.x0 + 1
        const h = part.y1 - part.y0 + 1
        // Under 100%, the shader reads the tile as it is, in a copy, and as it
        // was before the stroke.
        const soft = wipe.opacity < 1
        const before = part.before && part.before !== part.handle ? part.before.held : undefined
        const reads = (copy, old) => {
          bindsUnit(0, copy.texture)
          bindsUnit(2, old ?? copy.texture)
        }
        const clears = (target, internal, lines, old) => {
          if (soft) {
            const copy = scratchOf(internal, held.side)
            blit(target, copy.target, held.side)
            reads(copy, old)
          }
          draws(programs.wipe, target, part.x0, part.y0, w, h, (at) => {
            gl.uniform2f(at("u_origin"), part.column * held.side, part.row * held.side)
            gl.uniform2f(at("u_a"), wipe.a.x, wipe.a.y)
            gl.uniform2f(at("u_b"), wipe.b.x, wipe.b.y)
            gl.uniform1f(at("u_reach"), wipe.reach)
            gl.uniform1f(at("u_opacity"), wipe.opacity)
            gl.uniform1i(at("u_old"), 0)
            gl.uniform1i(at("u_before"), 2)
            gl.uniform1i(at("u_lines"), lines ? 1 : 0)
          })
        }
        clears(held.target, gl.RGBA16F, false, before?.paint)
        if (held.dry) clears(held.dryTarget, gl.RGBA8, true, before?.dry)
      })
    })
  const moistens = ({ parts, a, b, reach, opacity }) =>
    keeps(() => {
      parts.forEach(({ handle: { held }, before, column, row, x0, y0, x1, y1 }) => {
        if (!held.dry) return
        const copies = (target, internal) => {
          const copy = scratchOf(internal, held.side)
          gl.bindFramebuffer(gl.READ_FRAMEBUFFER, target)
          gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, copy.target)
          gl.blitFramebuffer(x0, y0, x1 + 1, y1 + 1, x0, y0, x1 + 1, y1 + 1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
          return copy.texture
        }
        // The two copies come first: a new texture takes the unit in use, and the first smudge
        // read the colors of the lines as paint, a dark red (Anna, 2026-12-30).
        const paint = copies(held.target, gl.RGBA16F)
        const lines = copies(held.dryTarget, gl.RGBA8)
        bindsUnit(0, paint)
        bindsUnit(1, lines)
        bindsUnit(2, before && before.held !== held && before.held.dry ? before.held.dry : lines)
        for (const last of [0, 1])
          draws(programs.moist, last ? held.dryTarget : held.target, x0, y0, x1 - x0 + 1, y1 - y0 + 1, (at) => {
            gl.uniform2f(at("u_origin"), column * held.side, row * held.side)
            gl.uniform2f(at("u_a"), a.x, a.y)
            gl.uniform2f(at("u_b"), b.x, b.y)
            gl.uniform1f(at("u_reach"), reach)
            gl.uniform1f(at("u_traces"), tracesAt(opacity))
            gl.uniform1i(at("u_lines"), last)
            gl.uniform1i(at("u_old"), 0)
            gl.uniform1i(at("u_dry"), 1)
            gl.uniform1i(at("u_dryBefore"), 2)
          })
        // The spare takes these cells too.
        const { stale } = held
        if (stale) held.stale = { x0: Math.min(stale.x0, x0), y0: Math.min(stale.y0, y0), x1: Math.max(stale.x1, x1), y1: Math.max(stale.y1, y1) }
      })
    })
  // A picture on the GPU, rows from the bottom, goes into the cells of the
  // tiles, rows from the top: its paint, or its dry lines, or paint that covers them.
  const soaks = (parts, raster) =>
    keeps(() => {
      const picture = raster.picture
      if (raster.lays) {
        gl.enable(gl.BLEND)
        gl.blendFunc(raster.lays === "Dry" ? gl.ONE : gl.ZERO, gl.ONE_MINUS_SRC_ALPHA)
      }
      parts.forEach((part) => {
        const held = part.handle.held
        if (raster.lays === "Dry") dryOf(held, true)
        if (raster.lays && !held.dry) return
        if (!raster.lays) held.stale = null
        bindsUnit(0, picture.texture)
        draws(raster.lays ? programs.line : programs.soak, raster.lays ? held.dryTarget : held.target, part.x0, part.y0, part.x1 - part.x0 + 1, part.y1 - part.y0 + 1, (at) => {
          gl.uniform1i(at("u_picture"), 0)
          gl.uniform2i(at("u_from"), part.column * held.side - raster.x * held.scale, part.row * held.side - raster.y * held.scale)
          gl.uniform1i(at("u_high"), raster.rows * held.scale)
        })
      })
      gl.disable(gl.BLEND)
    })
  return { makes, copies, frees, reads, writes, texel, bytes, sends, brush, peeks, dabs, wipes, moistens, soaks, held: undefined }
}`)

/** The texture of a tile's cells, and of its dry lines, if it has some. */
let paintOf: Wet.handle => Gl.texture = %raw(`(handle) => handle.held.paint`)
let dryOf: Wet.handle => option<Gl.texture> = %raw(`(handle) => handle.held.dry ?? undefined`)

/** A picture drawn off screen that stays on the GPU: `binds` draws into
 * it, with depth and stencil, and `keeps` resolves it into a texture and
 * gives it as a picture for `Wet.raster`. Its texture goes with it. None
 * when the GPU refuses the size. */
type picture = {binds: unit => unit, keeps: unit => Wet.handle}

let picture: (Gl.t, int, int) => option<picture> = %raw(`(gl, w, h) => {
  if (w < 1 || h < 1 || Math.max(w, h) > Math.min(gl.getParameter(gl.MAX_RENDERBUFFER_SIZE), gl.getParameter(gl.MAX_TEXTURE_SIZE))) return undefined
  const samples = Math.min(4, gl.getParameter(gl.MAX_SAMPLES))
  const buffers = []
  const store = (format, attachment) => {
    const buffer = gl.createRenderbuffer()
    gl.bindRenderbuffer(gl.RENDERBUFFER, buffer)
    gl.renderbufferStorageMultisample(gl.RENDERBUFFER, samples, format, w, h)
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, attachment, gl.RENDERBUFFER, buffer)
    buffers.push(buffer)
  }
  const drawn = gl.createFramebuffer()
  gl.bindFramebuffer(gl.FRAMEBUFFER, drawn)
  store(gl.RGBA8, gl.COLOR_ATTACHMENT0)
  store(gl.DEPTH24_STENCIL8, gl.DEPTH_STENCIL_ATTACHMENT)
  const ok = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE
  gl.bindFramebuffer(gl.FRAMEBUFFER, null)
  const frees = () => {
    gl.bindRenderbuffer(gl.RENDERBUFFER, null)
    buffers.forEach((buffer) => gl.deleteRenderbuffer(buffer))
    gl.deleteFramebuffer(drawn)
  }
  if (!ok) {
    frees()
    return undefined
  }
  return {
    binds: () => gl.bindFramebuffer(gl.FRAMEBUFFER, drawn),
    keeps: () => {
      const texture = gl.createTexture()
      gl.bindTexture(gl.TEXTURE_2D, texture)
      gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, w, h)
      const target = gl.createFramebuffer()
      gl.bindFramebuffer(gl.FRAMEBUFFER, target)
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, drawn)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, target)
      gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      gl.bindFramebuffer(gl.FRAMEBUFFER, null)
      frees()
      const picture = { texture, target }
      pictures.register(picture, { texture, target, gl })
      return picture
    },
  }
}`)

%%raw(`
const pictures = new FinalizationRegistry(({ texture, target, gl }) => {
  if (gl.isContextLost()) return
  gl.deleteTexture(texture)
  gl.deleteFramebuffer(target)
})
`)
