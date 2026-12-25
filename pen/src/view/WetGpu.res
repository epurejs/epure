// Wet paper on the GPU: the engine that `Wet` calls when a view gives it
// one. It runs the rules of `Wet` in shaders, so their numbers stay those
// of `Wet.dab`, `Wet.wipe` and `Board.blend`: a change there changes here.
//
// Each tile is a texture of 256 by 256 in RGBA16F: the lightness, the
// chroma, the hue in degrees and the amount, as the cells hold them, rows
// from the top. A soaked tile has its picture in an RGBA8 texture beside it,
// and its dry lines in another.
// The brush is one texel of RGBA32F: its color, -1 in the lightness for no
// color, and its load. Two brush texels take turns, and a scratch texture
// holds the cells as they were under a touch.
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
const float WET = ${glsl(Board.wet)};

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
 * as alpha, multiplied in, as `Wet.screenBytes` gives it, or its picture
 * while a pixel of it shows. The picture is smooth inside its cell, and
 * reads no pixel of the cells beside it: a cell that a brush touched has
 * no pixels, and their blend showed the paper as a light seam along the
 * touch (Anna, 2026-12-23). */
let displayFragment = `#version 300 es
precision highp float;
${common}
uniform highp sampler2D u_image;
uniform highp sampler2D u_crisp;
uniform int u_scale;
uniform highp sampler2D u_dry;
uniform int u_dried;
in vec2 v_uv;
out vec4 color;
void paints() {
  vec4 cell = texture(u_image, v_uv);
  bool crisped = false;
  ivec2 at = ivec2(0);
  if (u_scale > 0) {
    at = clamp(ivec2(floor(v_uv * 256.0)), ivec2(0), ivec2(255)) * u_scale;
    for (int v = 0; v < u_scale; v++) {
      for (int u = 0; u < u_scale; u++) {
        if (texelFetch(u_crisp, at + ivec2(u, v), 0) != vec4(0.0)) crisped = true;
      }
    }
  }
  if (crisped) {
    vec2 side = vec2(textureSize(u_crisp, 0));
    vec2 low = (vec2(at) + 0.5) / side;
    vec2 high = (vec2(at + u_scale) - 0.5) / side;
    color = texture(u_crisp, clamp(v_uv, low, high));
    return;
  }
  if (cell.w <= 0.0) {
    color = vec4(0.0);
    return;
  }
  vec3 lin = clamp(toLinear(cell.x, fitChroma(cell.x, cell.y, cell.z), cell.z), 0.0, 1.0);
  vec3 shown = mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
  color = vec4(shown * cell.w, cell.w);
}
// The dry lines are over the paint.
void main() {
  paints();
  if (u_dried == 1) {
    vec4 line = texture(u_dry, v_uv);
    color = line + color * (1.0 - line.a);
  }
}`

let quad = `#version 300 es
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  gl_Position = vec4(corner * 2.0 - 1.0, 0.0, 1.0);
}`

/** The touches of a piece, at most `most` at once. `u_dabs` holds two
 * texels for each: its center, radius and cost; the cell under its center,
 * and the center of the touch before it. `u_lays` holds, for each, the brush as it lays: its
 * color, -1 in the lightness for none, and its load before the touch. */
let most = 32

let touches = `
${Mix.glsl}
${Tune.glsl}
const int MOST = ${most->Int.toString};
uniform highp sampler2D u_dabs;
uniform int u_count;
uniform float u_opacity;
uniform int u_mode;
uniform vec3 u_tune;
uniform float u_rim;
uniform float u_point;
uniform vec4 u_within;

vec4 dabAt(int j) { return texelFetch(u_dabs, ivec2(j, 0), 0); }
vec2 fromAt(int j) { return texelFetch(u_dabs, ivec2(j, 1), 0).zw; }
vec2 cellAt(int j) { return texelFetch(u_dabs, ivec2(j, 1), 0).xy; }

// The share of the last touch that a cell took: Wet.hides covers the dry
// lines by it.
float share = 0.0;

// A touch on one cell, as the loop of Wet.dab, by the rule of the board:
// the cell as it is after it. before is the cell as it was before the
// stroke, for Wet.capped. touched says that the touch changed it.
vec4 lays(vec4 old, vec4 before, vec2 mid, vec4 dab, vec2 from, vec4 b, inout bool touched) {
  share = 0.0;
  if (b.x < 0.0) return old;
  float load = b.w;
  float dpx = max(0.0, distance(mid, dab.xy) - 0.5);
  float d = dpx / dab.z;
  float had = old.w;
  float dry = tunePointed(u_point, load, dab.z);
  bool inside = mid.x > u_within.x && mid.x < u_within.z && mid.y > u_within.y && mid.y < u_within.w;
  // The rule of the board has a rim, as Tune.covers: the disc over paint,
  // the band on bare paper.
  bool rimmed = u_rim > 0.0 && u_tune.y == 0.0;
  float disc = !rimmed ? 1.0 : clamp((dab.z - dpx) / u_rim + 0.5, 0.0, 1.0);
  float bandRadius = dab.z * dry;
  vec2 way = dab.xy - from;
  float along = clamp(dot(mid - from, way) / max(dot(way, way), 1e-9), 0.0, 1.0);
  float bandPx = max(0.0, distance(mid, from + along * way) - 0.5);
  float band = !rimmed ? 1.0 : bandRadius <= 0.0 ? 0.0 : clamp((bandRadius - bandPx) / u_rim + 0.5, 0.0, 1.0);
  bool touches = rimmed ? (had >= TRACE && disc > 0.0) || band > 0.0 : d <= 1.0 && (had >= TRACE || d < dry);
  if (!touches || !inside) return old;
  touched = true;
  d = min(d, 1.0);
  float k = disc * (had >= TRACE ? tuneLays(u_tune.x, u_tune.y, load, d) : 1.0) * u_opacity
    * mixShare(u_mode, floor(mid.x), floor(mid.y));
  // With the rim, as Wet.dab: the fresh paint of the band on what the cell
  // lacks, and the mix of the disc over what it had.
  float fresh = rimmed ? (1.0 - had) * band * u_opacity : 0.0;
  if (rimmed && had < TRACE) k = 0.0;
  float amount = rimmed ? had + fresh : had + (1.0 - had) * k;
  if (rimmed && amount > 0.0) k = min(1.0, (fresh + had * k) / amount) * amount;
  share = k;
  // The mode mixes toward what it makes of the paint and of the cell as it
  // was before the stroke: on paint only.
  vec3 paint = u_mode == 0 || before.w < TRACE ? b.xyz : mixTarget(u_mode, before.xyz, b.xyz);
  vec3 mixed = had < TRACE ? paint : blend(old.xyz, paint, k / amount);
  if (u_opacity < 1.0) {
    amount = min(amount, max(had, before.w + (1.0 - before.w) * u_opacity));
    vec3 allowed = blend(before.xyz, paint, u_opacity);
    // As Wet.capped: a brush that took the paint of the ground has a lower
    // cap, and the cap never takes back what the line laid (Anna, 2026-12-24:
    // the way back over a purple line on yellow erased it).
    if (had >= TRACE && gap(before.xyz, old.xyz) > gap(before.xyz, allowed)) allowed = old.xyz;
    if (before.w >= TRACE && gap(before.xyz, mixed) > gap(before.xyz, allowed)) mixed = allowed;
  }
  return vec4(mixed, amount);
}
`

/** The cells under the centers of the touches, as they were, from one
 * tile: a texel for each touch. A cell of another tile stays
 * as the clear made it. */
let probeFragment = `#version 300 es
precision highp float;
${common}
${touches}
uniform highp sampler2D u_tile;
uniform vec2 u_origin;
out vec4 o;
void main() {
  vec2 cell = cellAt(int(gl_FragCoord.x)) - u_origin;
  if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, vec2(256.0)))) discard;
  o = texelFetch(u_tile, ivec2(cell), 0);
}`

/** The brush through the touches, as Wet.dab takes it: at each, it takes
 * the paint under its center, lays, then spends its load and takes some
 * from the paint that was there before the stroke. The paint under a center is the probe's,
 * with the touches before laid on it. Texel j is the brush as touch j lays;
 * texel u_count is the brush after the last touch. */
let chainFragment = `#version 300 es
precision highp float;
${common}
${touches}
uniform highp sampler2D u_start;
uniform ivec2 u_startAt;
uniform highp sampler2D u_probe;
uniform highp sampler2D u_probeBefore;
out vec4 o;
vec4 picks(vec4 b, vec4 under) {
  float load = b.w;
  if (under.w > THICK && b.x >= 0.0 && load > 0.0) return vec4(blend(b.xyz, under.xyz, tunePicks(u_tune.y, u_tune.z, load) * under.w), load);
  if (under.w > THICK) return vec4(under.xyz, load);
  return load > 0.0 ? b : vec4(-1.0, 0.0, 0.0, load);
}
vec4 spends(vec4 b, float met, float cost) {
  if (b.x < 0.0) return b;
  float load = max(0.0, b.w - cost);
  if (met > THICK) load = max(load, min(WET, load + 0.03));
  return vec4(b.xyz, load);
}
void main() {
  int index = int(gl_FragCoord.x);
  vec4 brush = texelFetch(u_start, u_startAt, 0);
  vec4 laid[MOST];
  bool touched = false;
  int last = min(index, u_count - 1);
  for (int j = 0; j <= last; j++) {
    vec4 dab = dabAt(j);
    vec2 cell = cellAt(j);
    vec4 under = texelFetch(u_probe, ivec2(j, 0), 0);
    vec4 underBefore = texelFetch(u_probeBefore, ivec2(j, 0), 0);
    for (int m = 0; m < j; m++) under = lays(under, underBefore, cell + 0.5, dabAt(m), fromAt(m), laid[m], touched);
    laid[j] = picks(brush, under);
    brush = spends(laid[j], underBefore.w, dab.w);
  }
  o = index < u_count ? laid[index] : brush;
}`

/** The touches lay their paint on a tile, in their order. With `u_crisp`,
 * the cells of the picture that a touch changed go clear, as
 * `Wet.uncrisps`. With 2, the touches cover the dry lines, as `Wet.hides`. */
let layFragment = `#version 300 es
precision highp float;
${common}
${touches}
uniform highp sampler2D u_old;
uniform highp sampler2D u_before;
uniform int u_bare;
uniform highp sampler2D u_lays;
uniform vec2 u_origin;
uniform int u_crisp;
uniform int u_scale;
uniform highp sampler2D u_dry;
uniform highp sampler2D u_dryBefore;
out vec4 o;
void main() {
  ivec2 texel = ivec2(gl_FragCoord.xy);
  ivec2 at = u_crisp >= 1 ? texel / u_scale : texel;
  vec2 mid = u_origin + vec2(at) + 0.5;
  vec4 cell = texelFetch(u_old, at, 0);
  vec4 before = u_bare == 1 ? vec4(0.0) : texelFetch(u_before, at, 0);
  bool touched = false;
  float left = 1.0;
  for (int j = 0; j < u_count; j++) {
    cell = lays(cell, before, mid, dabAt(j), fromAt(j), texelFetch(u_lays, ivec2(j, 0), 0), touched);
    if (share >= TRACE) left *= 1.0 - share;
  }
  if (!touched) discard;
  if (u_crisp == 2) {
    if (left >= 1.0) discard;
    vec4 had = texelFetch(u_dry, texel, 0);
    vec4 kept = max(had * left, texelFetch(u_dryBefore, texel, 0) * (1.0 - u_opacity));
    o = min(had, floor(kept * 255.0 + 0.001) / 255.0);
    return;
  }
  o = u_crisp == 1 ? vec4(0.0) : cell;
}`

/** A soaked cell takes the mean of its pixels in the picture, as
 * `Wet.soaks`: the color unmultiplied, in OKLCH as `Color.ofBytes`, and the
 * amount from the alpha. */
let meanFragment = `#version 300 es
precision highp float;
${common}
uniform highp sampler2D u_crisp;
uniform int u_scale;
out vec4 o;
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy) * u_scale;
  vec4 sum = vec4(0.0);
  for (int v = 0; v < u_scale; v++) {
    for (int u = 0; u < u_scale; u++) sum += texelFetch(u_crisp, at + ivec2(u, v), 0);
  }
  float amount = sum.a / float(u_scale * u_scale);
  if (amount < TRACE) {
    o = vec4(0.0);
    return;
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
  o = vec4(l, c, h < 0.0 ? h + 360.0 : h, amount);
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

/** The eraser: `Wet.wipe`, with `Board.toSegment`. */
let wipeFragment = `#version 300 es
precision highp float;
uniform vec2 u_origin;
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_reach;
uniform int u_crisp;
uniform int u_scale;
out vec4 o;
void main() {
  ivec2 texel = ivec2(gl_FragCoord.xy);
  ivec2 at = u_crisp == 1 ? texel / u_scale : texel;
  vec2 mid = u_origin + vec2(at) + 0.5;
  vec2 ab = u_b - u_a;
  float length2 = dot(ab, ab);
  float t = length2 > 0.0 ? clamp(dot(mid - u_a, ab) / length2, 0.0, 1.0) : 0.0;
  if (distance(mid, u_a + t * ab) > u_reach) discard;
  o = vec4(0.0);
}`

/** The engine for this context, if the GPU draws into float textures. */
let make: Gl.t => option<Wet.engine> = %raw(`(gl) => {
  if (!gl.getExtension("EXT_color_buffer_float")) return undefined
  const SIZE = 256
  const compile = (fragment) => {
    const shader = (kind, source) => {
      const made = gl.createShader(kind)
      gl.shaderSource(made, source)
      gl.compileShader(made)
      if (!gl.getShaderParameter(made, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(made))
      return made
    }
    const program = gl.createProgram()
    gl.attachShader(program, shader(gl.VERTEX_SHADER, quad))
    gl.attachShader(program, shader(gl.FRAGMENT_SHADER, fragment))
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program))
    const places = {}
    return { program, at: (name) => (name in places ? places[name] : (places[name] = gl.getUniformLocation(program, name))) }
  }
  let programs
  try {
    programs = {
      probe: compile(probeFragment),
      chain: compile(chainFragment),
      lay: compile(layFragment),
      wipe: compile(wipeFragment),
      mean: compile(meanFragment),
      line: compile(lineFragment),
    }
  } catch (error) {
    console.warn("@epure/pen: wet paper stays on the CPU:", error)
    return undefined
  }
  // The GL state that the engine changes, shadowed: the context's setters
  // note each change, so a read needs no round trip to the GPU. The engine
  // keeps that state and gives it back around each act.
  const UNITS = [0, 1, 2, 3, 4, 5]
  const CAPS = [gl.BLEND, gl.SCISSOR_TEST, gl.STENCIL_TEST, gl.DEPTH_TEST, gl.CULL_FACE]
  const STORES = [gl.UNPACK_FLIP_Y_WEBGL, gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, gl.UNPACK_ALIGNMENT, gl.PACK_ALIGNMENT]
  const shadow = {
    draw: gl.getParameter(gl.DRAW_FRAMEBUFFER_BINDING),
    read: gl.getParameter(gl.READ_FRAMEBUFFER_BINDING),
    viewport: Array.from(gl.getParameter(gl.VIEWPORT)),
    program: gl.getParameter(gl.CURRENT_PROGRAM),
    vao: gl.getParameter(gl.VERTEX_ARRAY_BINDING),
    unit: gl.getParameter(gl.ACTIVE_TEXTURE),
    textures: {},
    caps: new Map(CAPS.map((cap) => [cap, gl.isEnabled(cap)])),
    stores: new Map(STORES.map((name) => [name, gl.getParameter(name)])),
    clear: Array.from(gl.getParameter(gl.COLOR_CLEAR_VALUE)),
  }
  UNITS.forEach((unit) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    shadow.textures[gl.TEXTURE0 + unit] = gl.getParameter(gl.TEXTURE_BINDING_2D)
  })
  gl.activeTexture(shadow.unit)
  const notes = (name, note) => {
    const original = gl[name].bind(gl)
    gl[name] = (...args) => {
      note(...args)
      return original(...args)
    }
  }
  notes("bindFramebuffer", (target, framebuffer) => {
    if (target !== gl.READ_FRAMEBUFFER) shadow.draw = framebuffer
    if (target !== gl.DRAW_FRAMEBUFFER) shadow.read = framebuffer
  })
  notes("viewport", (x, y, w, h) => (shadow.viewport = [x, y, w, h]))
  notes("useProgram", (program) => (shadow.program = program))
  notes("bindVertexArray", (vao) => (shadow.vao = vao))
  notes("activeTexture", (unit) => (shadow.unit = unit))
  notes("bindTexture", (target, texture) => {
    if (target === gl.TEXTURE_2D) shadow.textures[shadow.unit] = texture
  })
  notes("enable", (cap) => shadow.caps.set(cap, true))
  notes("disable", (cap) => shadow.caps.set(cap, false))
  notes("pixelStorei", (name, value) => shadow.stores.set(name, value))
  notes("clearColor", (r, g, b, a) => (shadow.clear = [r, g, b, a]))
  const vao = gl.createVertexArray()
  const keeps = (act) => {
    const kept = {
      ...shadow,
      viewport: [...shadow.viewport],
      textures: { ...shadow.textures },
      caps: new Map(shadow.caps),
      stores: new Map(shadow.stores),
      clear: [...shadow.clear],
    }
    CAPS.forEach((cap) => gl.disable(cap))
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false)
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
    gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
    gl.pixelStorei(gl.PACK_ALIGNMENT, 4)
    gl.bindVertexArray(vao)
    try {
      return act()
    } finally {
      kept.caps.forEach((on, cap) => (on ? gl.enable(cap) : gl.disable(cap)))
      kept.stores.forEach((value, name) => gl.pixelStorei(name, value))
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, kept.draw)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, kept.read)
      gl.viewport(...kept.viewport)
      gl.useProgram(kept.program)
      gl.bindVertexArray(kept.vao)
      UNITS.forEach((unit) => {
        gl.activeTexture(gl.TEXTURE0 + unit)
        gl.bindTexture(gl.TEXTURE_2D, kept.textures[gl.TEXTURE0 + unit] ?? null)
      })
      gl.activeTexture(kept.unit)
      gl.clearColor(...kept.clear)
    }
  }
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
  const floatsOf = (w, h) => {
    const texture = textureOf(gl.RGBA32F, w, h, gl.NEAREST)
    return { texture, target: targetOf(texture) }
  }
  // The scratch, the brush that a host sends, the brushes through the
  // touches of a piece, in turns, the paint under them, and the touches.
  const { scratch, scratchTarget, sent, chains, probe, probeBefore, dabsTexture } = keeps(() => {
    const scratch = textureOf(gl.RGBA16F, SIZE, SIZE, gl.NEAREST)
    return {
      scratch,
      scratchTarget: targetOf(scratch),
      sent: floatsOf(1, 1),
      chains: [floatsOf(MOST + 1, 1), floatsOf(MOST + 1, 1)],
      probe: floatsOf(MOST, 1),
      probeBefore: floatsOf(MOST, 1),
      dabsTexture: textureOf(gl.RGBA32F, MOST, 2, gl.NEAREST),
    }
  })
  let turn = 0
  const data = new Float32Array(MOST * 2 * 4)
  // Where the brush is now: a texel of one of these textures.
  let brushAt = { ...sent, x: 0 }

  // A tile's textures go with its tile.
  const gone = new FinalizationRegistry((held) => {
    if (gl.isContextLost()) return
    gl.deleteTexture(held.paint)
    gl.deleteFramebuffer(held.target)
    if (held.crisp) {
      gl.deleteTexture(held.crisp)
      gl.deleteFramebuffer(held.crispTarget)
    }
    if (held.dry) {
      gl.deleteTexture(held.dry)
      gl.deleteFramebuffer(held.dryTarget)
    }
  })
  const blit = (read, draw, side, wide = side, filter = gl.NEAREST) => {
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, read)
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, draw)
    gl.blitFramebuffer(0, 0, side, side, 0, 0, wide, wide, gl.COLOR_BUFFER_BIT, filter)
  }
  // The dry lines of a tile at this sharpness: with others there, they
  // change to it. A new texture is clear.
  const dryOf = (held, scale) => {
    if (held.dryScale === (scale ?? 0)) return
    const old = { dry: held.dry, target: held.dryTarget, scale: held.dryScale }
    held.dry = scale ? textureOf(gl.RGBA8, SIZE * scale, SIZE * scale, gl.LINEAR) : null
    held.dryTarget = scale ? targetOf(held.dry) : null
    held.dryScale = scale ?? 0
    if (!old.dry) return
    if (scale) blit(old.target, held.dryTarget, SIZE * old.scale, SIZE * scale, gl.LINEAR)
    gl.deleteTexture(old.dry)
    gl.deleteFramebuffer(old.target)
  }
  // The dry lines as they were under a piece, one texture for each scale.
  const dryScratches = {}
  const dryScratch = (scale) => {
    if (!dryScratches[scale]) {
      const texture = textureOf(gl.RGBA8, SIZE * scale, SIZE * scale, gl.NEAREST)
      dryScratches[scale] = { texture, target: targetOf(texture) }
    }
    return dryScratches[scale]
  }
  const crispOf = (held, scale) => {
    if (held.crisp) {
      gl.deleteTexture(held.crisp)
      gl.deleteFramebuffer(held.crispTarget)
      held.crisp = null
      held.crispTarget = null
    }
    held.scale = scale ?? 0
    if (scale) {
      held.crisp = textureOf(gl.RGBA8, SIZE * scale, SIZE * scale, gl.LINEAR)
      held.crispTarget = targetOf(held.crisp)
    }
  }
  const makes = (scale, dry) =>
    keeps(() => {
      const paint = textureOf(gl.RGBA16F, SIZE, SIZE, gl.NEAREST)
      const held = { paint, target: targetOf(paint), crisp: null, crispTarget: null, scale: 0, dry: null, dryTarget: null, dryScale: 0 }
      crispOf(held, scale)
      dryOf(held, dry)
      const handle = { held }
      gone.register(handle, held)
      return handle
    })
  const copies = (handle) =>
    keeps(() => {
      const from = handle.held
      const made = makes(from.scale || undefined, from.dryScale || undefined)
      blit(from.target, made.held.target, SIZE)
      if (from.crisp) blit(from.crispTarget, made.held.crispTarget, SIZE * from.scale)
      if (from.dry) blit(from.dryTarget, made.held.dryTarget, SIZE * from.dryScale)
      return made
    })
  const reads = (handle, cells, crisp, dry) =>
    keeps(() => {
      const held = handle.held
      gl.bindFramebuffer(gl.FRAMEBUFFER, held.target)
      gl.readPixels(0, 0, SIZE, SIZE, gl.RGBA, gl.FLOAT, cells)
      if (crisp && held.crisp && held.scale === crisp.scale) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, held.crispTarget)
        gl.readPixels(0, 0, SIZE * held.scale, SIZE * held.scale, gl.RGBA, gl.UNSIGNED_BYTE, crisp.pixels)
      }
      if (dry && held.dry && held.dryScale === dry.scale) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, held.dryTarget)
        gl.readPixels(0, 0, SIZE * dry.scale, SIZE * dry.scale, gl.RGBA, gl.UNSIGNED_BYTE, dry.pixels)
      }
    })
  const writes = (handle, cells, crisp, dry) =>
    keeps(() => {
      const held = handle.held
      gl.activeTexture(gl.TEXTURE0)
      gl.bindTexture(gl.TEXTURE_2D, held.paint)
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, SIZE, SIZE, gl.RGBA, gl.FLOAT, cells)
      if ((crisp?.scale ?? 0) !== held.scale) crispOf(held, crisp?.scale)
      if (crisp) {
        gl.bindTexture(gl.TEXTURE_2D, held.crisp)
        const side = SIZE * crisp.scale
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, side, side, gl.RGBA, gl.UNSIGNED_BYTE, crisp.pixels)
      }
      dryOf(held, dry?.scale)
      if (dry) {
        gl.bindTexture(gl.TEXTURE_2D, held.dry)
        const side = SIZE * dry.scale
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, side, side, gl.RGBA, gl.UNSIGNED_BYTE, dry.pixels)
      }
    })
  const texel = (handle, x, y) =>
    keeps(() => {
      const out = new Float32Array(4)
      gl.bindFramebuffer(gl.FRAMEBUFFER, handle.held.target)
      gl.readPixels(x, y, 1, 1, gl.RGBA, gl.FLOAT, out)
      return Array.from(out)
    })
  const bytes = ({ held }) => SIZE * SIZE * (8 + 4 * held.scale * held.scale + 4 * held.dryScale * held.dryScale)
  // A glimpse of the brush while a stroke paints, read back with no wait:
  // a read into a buffer, and a fence; a later call takes it when the GPU
  // is done. It answers the last glimpse it took.
  const pack = gl.createBuffer()
  gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
  gl.bufferData(gl.PIXEL_PACK_BUFFER, 16, gl.STREAM_READ)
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
        const out = new Float32Array(4)
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
        gl.getBufferSubData(gl.PIXEL_PACK_BUFFER, 0, out)
        gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null)
        gl.deleteSync(fence)
        fence = null
        glimpse = { color: out[0] < 0 ? undefined : { l: out[0], c: out[1], h: out[2] }, load: out[3] }
      }
      gl.bindFramebuffer(gl.FRAMEBUFFER, brushAt.target)
      gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack)
      gl.readPixels(brushAt.x, 0, 1, 1, gl.RGBA, gl.FLOAT, 0)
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
      const value = color ? [color.l, color.c, color.h, brush.load] : [-1, 0, 0, brush.load]
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 1, 1, gl.RGBA, gl.FLOAT, new Float32Array(value))
      brushAt = { ...sent, x: 0 }
    })
  const brush = () =>
    keeps(() => {
      const out = new Float32Array(4)
      gl.bindFramebuffer(gl.FRAMEBUFFER, brushAt.target)
      gl.readPixels(brushAt.x, 0, 1, 1, gl.RGBA, gl.FLOAT, out)
      return { color: out[0] < 0 ? undefined : { l: out[0], c: out[1], h: out[2] }, load: out[3] }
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
    gl.uniform1f(at("u_point"), first.point)
    const within = first.within
    gl.uniform4f(at("u_within"), within.left, within.top, within.right, within.bottom)
  }
  // At most MOST touches: the probe, the chain of the brush, then each tile.
  const piece = (list) => {
    const count = list.length
    const first = list[0]
    data.fill(0)
    list.forEach((dab, j) => {
      data.set([dab.p.x, dab.p.y, dab.radius, dab.cost], 4 * j)
      data.set([dab.center.cx, dab.center.cy, dab.from.x, dab.from.y], 4 * (MOST + j))
    })
    bindsUnit(3, dabsTexture)
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, MOST, 2, gl.RGBA, gl.FLOAT, data)
    // The paint under the centers, from each tile that holds one:
    // as it is, and as it was before the stroke.
    const probes = (into, tileOf) => {
      gl.bindFramebuffer(gl.FRAMEBUFFER, into.target)
      gl.viewport(0, 0, count, 1)
      gl.clearColor(0, 0, 0, 0)
      gl.clear(gl.COLOR_BUFFER_BIT)
      // Each tile once, with the cell of its top left corner.
      const probed = new Map()
      list.forEach(({ center }) => tileOf(center) && probed.set(tileOf(center), [center.cx - center.x, center.cy - center.y]))
      probed.forEach((origin, handle) => {
        bindsUnit(0, handle.held.paint)
        draws(programs.probe, into.target, 0, 0, count, 1, (at) => {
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
    draws(programs.chain, chain.target, 0, 0, count + 1, 1, (at) => {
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
      const w = part.x1 - part.x0 + 1
      const h = part.y1 - part.y0 + 1
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, held.target)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, scratchTarget)
      gl.blitFramebuffer(part.x0, part.y0, part.x1 + 1, part.y1 + 1, part.x0, part.y0, part.x1 + 1, part.y1 + 1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      bindsUnit(0, scratch)
      bindsUnit(1, chain.texture)
      // The tile before the stroke: the scratch when it is the tile itself,
      // which the lay below changes.
      const before = part.before === part.handle ? scratch : part.before?.held.paint
      bindsUnit(2, before ?? scratch)
      const lays = (target, crisp, scale) =>
        draws(programs.lay, target, part.x0 * scale, part.y0 * scale, w * scale, h * scale, (at) => {
          touchUniforms(at, count, first)
          gl.uniform1i(at("u_old"), 0)
          gl.uniform1i(at("u_before"), 2)
          gl.uniform1i(at("u_bare"), before ? 0 : 1)
          gl.uniform1i(at("u_lays"), 1)
          gl.uniform2f(at("u_origin"), part.column * SIZE, part.row * SIZE)
          gl.uniform1i(at("u_crisp"), crisp)
          gl.uniform1i(at("u_scale"), scale)
          gl.uniform1i(at("u_dry"), 4)
          gl.uniform1i(at("u_dryBefore"), 5)
        })
      // The modes that mix with what is under them leave the dry lines. The
      // units 4 and 5 always hold a picture that no lay draws into.
      const covers = held.dry && (first.mode === 0 || first.mode === 9)
      const under = dryScratch(held.dryScale || 1)
      if (covers) blit(held.dryTarget, under.target, SIZE * held.dryScale)
      const old = part.before === part.handle ? null : part.before?.held
      bindsUnit(4, under.texture)
      bindsUnit(5, covers && old?.dry && old.dryScale === held.dryScale ? old.dry : under.texture)
      lays(held.target, 0, 1)
      if (held.crisp) lays(held.crispTarget, 1, held.scale)
      if (covers) lays(held.dryTarget, 2, held.dryScale)
    })
    turn = 1 - turn
    brushAt = { ...chain, x: count }
  }
  const dabs = (all) =>
    keeps(() => {
      for (let start = 0; start < all.length; start += MOST) piece(all.slice(start, start + MOST))
    })
  const wipes = (wipe) =>
    keeps(() => {
      wipe.parts.forEach((part) => {
        const held = part.handle.held
        const w = part.x1 - part.x0 + 1
        const h = part.y1 - part.y0 + 1
        const clears = (target, crisp, scale) =>
          draws(programs.wipe, target, part.x0 * scale, part.y0 * scale, w * scale, h * scale, (at) => {
            gl.uniform2f(at("u_origin"), part.column * SIZE, part.row * SIZE)
            gl.uniform2f(at("u_a"), wipe.a.x, wipe.a.y)
            gl.uniform2f(at("u_b"), wipe.b.x, wipe.b.y)
            gl.uniform1f(at("u_reach"), wipe.reach)
            gl.uniform1i(at("u_crisp"), crisp ? 1 : 0)
            gl.uniform1i(at("u_scale"), scale)
          })
        clears(held.target, false, 1)
        if (held.crisp) clears(held.crispTarget, true, held.scale)
        if (held.dry) clears(held.dryTarget, true, held.dryScale)
      })
    })
  // A picture on the GPU, rows from the bottom, goes into the pictures of
  // the tiles, rows from the top; then each cell takes its mean.
  const soaks = (parts, raster) =>
    keeps(() => {
      const picture = raster.picture
      const scale = raster.scale
      const high = raster.rows * scale
      // The dry lines go over those of the tiles, or paint covers them.
      if (raster.lays) {
        const blends = [gl.BLEND_SRC_RGB, gl.BLEND_DST_RGB, gl.BLEND_SRC_ALPHA, gl.BLEND_DST_ALPHA].map((name) => gl.getParameter(name))
        gl.enable(gl.BLEND)
        gl.blendFunc(raster.lays === "Dry" ? gl.ONE : gl.ZERO, gl.ONE_MINUS_SRC_ALPHA)
        parts.forEach((part) => {
          const held = part.handle.held
          if (raster.lays === "Dry") dryOf(held, scale)
          // At another sharpness, the paint covers nothing.
          if (held.dryScale !== scale) return
          bindsUnit(0, picture.texture)
          draws(programs.line, held.dryTarget, part.x0 * scale, part.y0 * scale, (part.x1 - part.x0 + 1) * scale, (part.y1 - part.y0 + 1) * scale, (at) => {
            gl.uniform1i(at("u_picture"), 0)
            gl.uniform2i(at("u_from"), (part.column * SIZE - raster.x) * scale, (part.row * SIZE - raster.y) * scale)
            gl.uniform1i(at("u_high"), high)
          })
        })
        gl.disable(gl.BLEND)
        gl.blendFuncSeparate(...blends)
        return
      }
      parts.forEach((part) => {
        const held = part.handle.held
        if (held.scale !== scale) crispOf(held, scale)
        const x0 = part.column * SIZE + part.x0 - raster.x
        const y0 = part.row * SIZE + part.y0 - raster.y
        const x1 = part.column * SIZE + part.x1 + 1 - raster.x
        const y1 = part.row * SIZE + part.y1 + 1 - raster.y
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER, picture.target)
        gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, held.crispTarget)
        gl.blitFramebuffer(x0 * scale, high - y0 * scale, x1 * scale, high - y1 * scale,
          part.x0 * scale, part.y0 * scale, (part.x1 + 1) * scale, (part.y1 + 1) * scale, gl.COLOR_BUFFER_BIT, gl.NEAREST)
        bindsUnit(0, held.crisp)
        draws(programs.mean, held.target, part.x0, part.y0, part.x1 - part.x0 + 1, part.y1 - part.y0 + 1, (at) => {
          gl.uniform1i(at("u_crisp"), 0)
          gl.uniform1i(at("u_scale"), scale)
        })
      })
    })
  return { makes, copies, reads, writes, texel, bytes, sends, brush, peeks, dabs, wipes, soaks, held: undefined }
}`)

/** The texture of a tile's cells, and of its picture, if it has one. */
let paintOf: Wet.handle => Gl.texture = %raw(`(handle) => handle.held.paint`)
let crispOf: Wet.handle => option<Gl.texture> = %raw(`(handle) => handle.held.crisp ?? undefined`)
let dryOf: Wet.handle => option<Gl.texture> = %raw(`(handle) => handle.held.dry ?? undefined`)
let scaleOf: Wet.handle => int = %raw(`(handle) => handle.held.scale`)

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
