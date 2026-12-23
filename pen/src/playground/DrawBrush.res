// The brush Draw, to draw clean details on wet paper: the first try, on
// brushes.html. A hard round tip runs along the line with no gap, so it
// leaves no beads. A stroke first covers a mask, where a cell keeps its
// largest cover: it has one tone where it crosses itself. Then the paint
// goes over the paper once, in Oklab, at the opacity of the stroke. It takes
// no paint from the paper.
//
// The paper here is one texture for the box of the case, of `cells` cells on
// a side of a pad unit, and not the tiles of `Wet`.

/** A stroke for the GPU: x, y and radius of each point, in pad units, its
 * color in Oklab, and its opacity. */
type stroke = {points: Float32Array.t, count: int, lab: array<float>, opacity: float}

/** A stripe of paint of the ground, from the top to the bottom. */
type stripe = {x: float, width: float, lab: array<float>}

let labOf = (color: Color.t) => {
  let radians = color.h *. Math.Constants.pi /. 180.
  [color.l, color.c *. Math.cos(radians), color.c *. Math.sin(radians)]
}

/** The longest piece of a smoothed line, in pad units. */
let piece = 2.

type point = {x: float, y: float, r: float}

/** The points of a smooth line: a curve goes from the middle of each piece to
 * the middle of the next, with the point between them as its handle. The
 * radius goes with it. */
let smoothed = (points: array<point>) => {
  let middle = (a, b) => {x: (a.x +. b.x) /. 2., y: (a.y +. b.y) /. 2., r: (a.r +. b.r) /. 2.}
  let last = points->Array.length - 1
  if last < 2 {
    points
  } else {
    let out = [points->Array.getUnsafe(0)]
    for index in 1 to last - 1 {
      let handle = points->Array.getUnsafe(index)
      let from = out->Array.getUnsafe(out->Array.length - 1)
      let to = index == last - 1
        ? points->Array.getUnsafe(last)
        : middle(handle, points->Array.getUnsafe(index + 1))
      let length =
        Math.hypot(handle.x -. from.x, handle.y -. from.y) +. Math.hypot(to.x -. handle.x, to.y -. handle.y)
      let count = Math.Int.max(1, Math.ceil(length /. piece)->Float.toInt)
      for k in 1 to count {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        let u = 1. -. t
        let at = (a, b, c) => u *. u *. a +. 2. *. u *. t *. b +. t *. t *. c
        out->Array.push({
          x: at(from.x, handle.x, to.x),
          y: at(from.y, handle.y, to.y),
          r: at(from.r, handle.r, to.r),
        })
      }
    }
    out
  }
}

/** The stroke that the pen wrote, for the brush: its width follows the
 * pressure as the pen's does. */
let strokeOf = (stroke: Pad.stroke, settings: Ink.settings): stroke => {
  let pressure = stroke.pressure == Some(true)
  let settings = {...settings, pressure, width: stroke.width->Option.getOr(settings.width)}
  let felt = Ink.felt(stroke.raw)
  let points = smoothed(
    stroke.raw->Array.mapWithIndex((point, index) => {
      x: point.x,
      y: point.y,
      r: Ink.width(settings, felt->Array.getUnsafe(index)) /. 2.,
    }),
  )
  let hex = switch stroke.ink {
  | Some(Plain(hex)) => hex
  | Some(Cell({light})) | Some(Lane({light})) => light
  | None => "#222222ff"
  }
  {
    points: Float32Array.fromArray(points->Array.flatMap(({x, y, r}) => [x, y, r])),
    count: points->Array.length,
    lab: labOf(Color.ofHex(hex)),
    opacity: hex->String.length == 9 ? Int.toFloat(Color.channel(hex, 7)) /. 255. : 1.,
  }
}

let tipVertex = `#version 300 es
layout(location = 0) in vec3 a_from; // x, y, radius, in pad units
layout(location = 1) in vec3 a_to;
uniform vec4 u_box; // left, top, width, height
uniform float u_cells;
out vec2 v_at;
flat out vec3 v_from;
flat out vec3 v_to;
void main() {
  float edge = 1.0 / u_cells;
  vec2 low = min(a_from.xy - a_from.z, a_to.xy - a_to.z) - edge;
  vec2 high = max(a_from.xy + a_from.z, a_to.xy + a_to.z) + edge;
  v_at = mix(low, high, vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)));
  v_from = a_from;
  v_to = a_to;
  gl_Position = vec4((v_at - u_box.xy) / u_box.zw * 2.0 - 1.0, 0.0, 1.0);
}`

/** The cover of the tip between two points: a round shape with the radius of
 * each point at its ends. Its edge fades over one cell. */
let tipFragment = `#version 300 es
precision highp float;
in vec2 v_at;
flat in vec3 v_from;
flat in vec3 v_to;
uniform float u_cells;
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
void main() { o = vec4(clamp(0.5 - away() * u_cells, 0.0, 1.0)); }`

let wholeVertex = `#version 300 es
void main() {
  gl_Position = vec4(vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0, 0.0, 1.0);
}`

let layFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_mask;
uniform vec3 u_lab;
uniform float u_opacity;
out vec4 o;
void main() {
  float k = texelFetch(u_mask, ivec2(gl_FragCoord.xy), 0).r * u_opacity;
  o = vec4(u_lab * k, k);
}`

/** The paper on the screen. Row 0 of the paper is its top. */
let showFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_paper;
uniform float u_pixels; // the pixels on a side of a cell
uniform float u_high;
out vec4 o;
void main() {
  vec2 at = vec2(gl_FragCoord.x, u_high - gl_FragCoord.y) / u_pixels;
  vec4 cell = texelFetch(u_paper, min(ivec2(at), textureSize(u_paper, 0) - 1), 0);
  vec3 lab = cell.a > 0.001 ? cell.rgb / cell.a : vec3(1.0, 0.0, 0.0);
  float l = lab.x + 0.3963377774 * lab.y + 0.2158037573 * lab.z;
  float m = lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z;
  float s = lab.x - 0.0894841775 * lab.y - 1.2914855480 * lab.z;
  l = l * l * l; m = m * m * m; s = s * s * s;
  vec3 lin = clamp(vec3(
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s), 0.0, 1.0);
  vec3 shown = mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
  o = vec4(mix(vec3(255.0, 253.0, 247.0) / 255.0, shown, clamp(cell.a, 0.0, 1.0)), 1.0);
}`

/** The size of what the brush paints: the box in pad units, the cells on a
 * side of a unit, and the pixels of the picture for one unit. */
type sheet = {box: EpureSurface.Model.rect, cells: int, scale: float}

/** The GPU of the brush: `paints` draws the strokes on the ground into
 * `canvas`, waits for the GPU, and answers the ms and the MB of its paper and
 * its mask. */
type t = {
  canvas: Dom.element,
  paints: (sheet, array<stripe>, array<stroke>) => (float, float),
}

/** None without a GPU that draws into float textures. */
let make: unit => option<t> = %raw(`() => {
  const canvas = document.createElement("canvas")
  const gl = canvas.getContext("webgl2", { antialias: false, alpha: false, preserveDrawingBuffer: true })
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
  const tips = compile(tipVertex, tipFragment)
  const lays = compile(wholeVertex, layFragment)
  const shows = compile(wholeVertex, showFragment)
  const target = (format, width, height) => {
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
  const frees = ({ texture, frame }) => { gl.deleteTexture(texture); gl.deleteFramebuffer(frame) }
  const plain = gl.createVertexArray()
  const lines = gl.createVertexArray()
  const buffer = gl.createBuffer()
  gl.bindVertexArray(lines)
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
  for (const place of [0, 1]) {
    gl.enableVertexAttribArray(place)
    gl.vertexAttribPointer(place, 3, gl.FLOAT, false, 12, 12 * place)
    gl.vertexAttribDivisor(place, 1)
  }
  let held
  const sheetOf = (wide, high) => {
    if (held && held.wide === wide && held.high === high) return held
    if (held) { frees(held.paper); frees(held.mask) }
    held = { wide, high, paper: target(gl.RGBA16F, wide, high), mask: target(gl.R8, wide, high) }
    return held
  }
  const paints = ({ box, cells, scale }, stripes, strokes) => {
    const start = performance.now()
    const { wide, high, paper, mask } = sheetOf(Math.ceil(box.width * cells), Math.ceil(box.height * cells))
    gl.viewport(0, 0, wide, high)
    gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
    gl.disable(gl.BLEND)
    gl.clearColor(0, 0, 0, 0)
    gl.clear(gl.COLOR_BUFFER_BIT)
    gl.enable(gl.SCISSOR_TEST)
    for (const { x, width, lab } of stripes) {
      const left = Math.round((x - box.x) * cells)
      gl.scissor(left, 0, Math.round((x + width - box.x) * cells) - left, high)
      gl.clearColor(lab[0], lab[1], lab[2], 1)
      gl.clear(gl.COLOR_BUFFER_BIT)
    }
    gl.clearColor(0, 0, 0, 0)
    for (const { points, count, lab, opacity } of strokes) {
      if (count === 0) continue
      // The part of the paper that the stroke touches, in cells.
      let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
      for (let i = 0; i < 3 * count; i += 3) {
        left = Math.min(left, points[i] - points[i + 2])
        right = Math.max(right, points[i] + points[i + 2])
        top = Math.min(top, points[i + 1] - points[i + 2])
        bottom = Math.max(bottom, points[i + 1] + points[i + 2])
      }
      const x0 = Math.max(0, Math.floor((left - box.x) * cells) - 1)
      const y0 = Math.max(0, Math.floor((top - box.y) * cells) - 1)
      const x1 = Math.min(wide, Math.ceil((right - box.x) * cells) + 1)
      const y1 = Math.min(high, Math.ceil((bottom - box.y) * cells) + 1)
      if (x1 <= x0 || y1 <= y0) continue
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.bindFramebuffer(gl.FRAMEBUFFER, mask.frame)
      gl.clear(gl.COLOR_BUFFER_BIT)
      gl.useProgram(tips.program)
      gl.uniform4f(tips.at("u_box"), box.x, box.y, wide / cells, high / cells)
      gl.uniform1f(tips.at("u_cells"), cells)
      gl.bindVertexArray(lines)
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
      // A dot is a piece from a point to itself.
      const data = count === 1 ? new Float32Array([...points, ...points]) : points
      gl.bufferData(gl.ARRAY_BUFFER, data, gl.STREAM_DRAW)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.MAX)
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, Math.max(1, count - 1))
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.useProgram(lays.program)
      gl.bindVertexArray(plain)
      gl.bindTexture(gl.TEXTURE_2D, mask.texture)
      gl.uniform3f(lays.at("u_lab"), lab[0], lab[1], lab[2])
      gl.uniform1f(lays.at("u_opacity"), opacity)
      gl.blendEquation(gl.FUNC_ADD)
      gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    }
    gl.disable(gl.SCISSOR_TEST)
    gl.disable(gl.BLEND)
    // One pixel read makes the GPU finish.
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, new Float32Array(4))
    const ms = performance.now() - start
    const w = Math.ceil(box.width * scale)
    const h = Math.ceil(box.height * scale)
    if (canvas.width !== w) canvas.width = w
    if (canvas.height !== h) canvas.height = h
    gl.bindFramebuffer(gl.FRAMEBUFFER, null)
    gl.viewport(0, 0, w, h)
    gl.useProgram(shows.program)
    gl.bindVertexArray(plain)
    gl.bindTexture(gl.TEXTURE_2D, paper.texture)
    gl.uniform1f(shows.at("u_pixels"), scale / cells)
    gl.uniform1f(shows.at("u_high"), h)
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    return [ms, (wide * high * 9) / 1e6]
  }
  return { canvas, paints }
}`)
