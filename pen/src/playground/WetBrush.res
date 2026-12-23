// The wet brush on the GPU, on the brush bench (Anna, 2026-12-23): the rule
// of `WetRule`, with its three settings, fill, point and width. A touch is three small draws, with
// no copy of the paper.

type settings = {
  /** The paint in the brush at the start, 0 to 1. */
  fill: float,
  /** 0: a flat brush that presses the same everywhere. 1: a pointed one,
   * that presses at its center. */
  point: float,
  /** The width of the brush, px. */
  width: float,
}

/** The load after `walked` px of line. */
let loadAt = (settings, walked) =>
  Math.max(0., settings.fill -. walked /. (WetRule.reach *. Math.max(settings.width, 1.) /. 2.))

let quad = `#version 300 es
uniform vec4 u_rect; // in clip space: left, bottom, width, height
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  gl_Position = vec4(u_rect.xy + corner * u_rect.zw, 0.0, 1.0);
}`

/** What a texel does at a touch: how fresh it is, and the share it
 * exchanges with its cell. */
let rule = `#version 300 es
precision highp float;
uniform highp sampler2D u_brush;
uniform highp sampler2D u_paper;
uniform ivec2 u_base;   // the cell of the paper under the texel (0, 0)
uniform vec2 u_center;  // px of the paper
uniform float u_radius;
uniform float u_power;
uniform float u_load;
uniform float u_step;   // the step over the carry length
uniform vec4 u_paint;
out vec4 o;

${WetRule.glsl}
float pressureAt(ivec2 cell) { return pressure(distance(vec2(cell) + 0.5, u_center), u_radius, u_power); }
`

let brushFragment = `${rule}
uniform int u_first;
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy);
  ivec2 cell = at + u_base;
  ivec2 size = textureSize(u_paper, 0);
  bool inside = all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, size));
  vec4 under = inside ? texelFetch(u_paper, cell, 0) : vec4(0.0);
  float w = pressureAt(cell);
  float f = fresh(u_load, w);
  // The first touch soaks the brush: it takes the paint under it, and the
  // paper keeps its own, so an empty brush leaves no hole at its start.
  if (u_first == 1) { o = mix(under, u_paint, f); return; }
  vec4 held = mix(texelFetch(u_brush, at, 0), under, share(u_step, w, f) * (1.0 - f));
  o = mix(held, u_paint, feed(u_step, f));
}`

/** The paper takes its share in two draws: the first keeps 1 - k of the
 * cell, the second adds k of the texel. */
let paperFragment = `${rule}
uniform int u_adds;
void main() {
  ivec2 cell = ivec2(gl_FragCoord.xy);
  float w = pressureAt(cell);
  float k = share(u_step, w, fresh(u_load, w));
  o = u_adds == 1 ? k * texelFetch(u_brush, cell - u_base, 0) : vec4(0.0, 0.0, 0.0, k);
}`

/** The paint over the paper, in sRGB. Row 0 is the top. */
let showFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_paper;
out vec4 o;
void main() {
  vec4 cell = texelFetch(u_paper, ivec2(gl_FragCoord.xy), 0);
  vec3 lin = cell.w > 0.0005 ? clamp(exp(-cell.rgb / cell.w), 0.0, 1.0) : vec3(1.0);
  vec3 shown = mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
  o = vec4(mix(vec3(255.0, 253.0, 247.0) / 255.0, shown, clamp(cell.w, 0.0, 1.0)), 1.0);
}`

/** One stroke, ready for the GPU. */
type stroke = {
  /** The touches: x and y of each, px, and the load there. */
  touches: array<(float, float, float)>,
  radius: float,
  power: float,
  /** The step between two touches over the carry length. */
  share: float,
  paint: array<float>,
}

let strokeOf = (settings, points: array<Gesture.spot>, paint) => {
  let step = WetRule.spacing(settings.width)
  let radius = settings.width /. 2.
  {
    touches: points->Array.mapWithIndex((p, i) => (
      p.x,
      p.y,
      loadAt(settings, Int.toFloat(i) *. step),
    )),
    radius,
    power: WetRule.powerOf(settings.point),
    share: step /. (WetRule.carry *. radius),
    paint: WetRule.density(paint),
  }
}

/** The GPU's paper of `side` px: it draws a stroke on a ground, by its name
 * and its texels (rows from the top), and gives the pixels. None without a
 * GPU that draws into float textures. */
let make: int => option<
  (string, unit => Float32Array.t, stroke) => Uint8ClampedArray.t,
> = %raw(`(side) => {
  const gl = document.createElement("canvas").getContext("webgl2", { antialias: false })
  if (!gl || !gl.getExtension("EXT_color_buffer_float")) return undefined
  const compile = (fragment) => {
    const program = gl.createProgram()
    for (const [kind, source] of [[gl.VERTEX_SHADER, quad], [gl.FRAGMENT_SHADER, fragment]]) {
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
  const target = (width, height, format = gl.RGBA16F) => {
    const texture = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, width, height)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST)
    const frame = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
    return { texture, frame }
  }
  const brushes = compile(brushFragment)
  const papers = compile(paperFragment)
  const shows = compile(showFragment)
  const paper = target(side, side)
  const screen = target(side, side, gl.RGBA8)
  let held = []
  let across = 0
  const grounds = {}
  gl.bindVertexArray(gl.createVertexArray())
  const reads = (unit, texture) => { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, texture) }

  return (ground, texels, stroke) => {
    if (!grounds[ground]) {
      const laid = target(side, side)
      gl.bindTexture(gl.TEXTURE_2D, laid.texture)
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, side, side, gl.RGBA, gl.FLOAT, texels())
      grounds[ground] = laid
    }
    gl.disable(gl.BLEND)
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, grounds[ground].frame)
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, paper.frame)
    gl.blitFramebuffer(0, 0, side, side, 0, 0, side, side, gl.COLOR_BUFFER_BIT, gl.NEAREST)

    const half = Math.ceil(stroke.radius) + 1
    if (across !== 2 * half) {
      held.forEach(({ texture, frame }) => { gl.deleteTexture(texture); gl.deleteFramebuffer(frame) })
      across = 2 * half
      held = [target(across, across), target(across, across)]
    }
    for (const { program, at } of [brushes, papers]) {
      gl.useProgram(program)
      gl.uniform1i(at("u_brush"), 0)
      gl.uniform1i(at("u_paper"), 1)
      gl.uniform1f(at("u_radius"), stroke.radius)
      gl.uniform1f(at("u_power"), stroke.power)
      gl.uniform1f(at("u_step"), stroke.share)
      gl.uniform4f(at("u_paint"), stroke.paint[0], stroke.paint[1], stroke.paint[2], 1)
    }
    const places = ({ at }, x, y, load, left, top) => {
      gl.uniform2i(at("u_base"), left, top)
      gl.uniform2f(at("u_center"), x, y)
      gl.uniform1f(at("u_load"), load)
    }
    // The brush takes from the paper, then the paper takes from the brush
    // as it was before.
    const fills = (x, y, load, left, top, first) => {
      gl.useProgram(brushes.program)
      places(brushes, x, y, load, left, top)
      gl.uniform1i(brushes.at("u_first"), first)
      gl.uniform4f(brushes.at("u_rect"), -1, -1, 2, 2)
      reads(0, held[0].texture)
      reads(1, paper.texture)
      gl.bindFramebuffer(gl.FRAMEBUFFER, held[1].frame)
      gl.viewport(0, 0, across, across)
      gl.disable(gl.BLEND)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    }
    stroke.touches.forEach(([x, y, load], index) => {
      const left = Math.floor(x) - half
      const top = Math.floor(y) - half
      if (index === 0) { fills(x, y, load, left, top, 1); held.reverse() }
      fills(x, y, load, left, top, 0)
      gl.useProgram(papers.program)
      places(papers, x, y, load, left, top)
      gl.uniform4f(papers.at("u_rect"), (left / side) * 2 - 1, (top / side) * 2 - 1, (across / side) * 2, (across / side) * 2)
      reads(0, held[0].texture)
      reads(1, null)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.viewport(0, 0, side, side)
      gl.enable(gl.BLEND)
      gl.uniform1i(papers.at("u_adds"), 0)
      gl.blendFunc(gl.ZERO, gl.ONE_MINUS_SRC_ALPHA)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      gl.uniform1i(papers.at("u_adds"), 1)
      gl.blendFunc(gl.ONE, gl.ONE)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      held.reverse()
    })

    gl.disable(gl.BLEND)
    gl.useProgram(shows.program)
    gl.uniform4f(shows.at("u_rect"), -1, -1, 2, 2)
    gl.uniform1i(shows.at("u_paper"), 1)
    reads(1, paper.texture)
    gl.bindFramebuffer(gl.FRAMEBUFFER, screen.frame)
    gl.viewport(0, 0, side, side)
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    const pixels = new Uint8Array(side * side * 4)
    gl.readPixels(0, 0, side, side, gl.RGBA, gl.UNSIGNED_BYTE, pixels)
    return new Uint8ClampedArray(pixels.buffer)
  }
}`)
