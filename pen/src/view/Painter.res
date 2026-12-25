// Paints the ink with the GPU, as the Pen page's Painting part says. One
// canvas the size of the view, with 4 samples to a pixel, draws the ink that
// meets the view at each frame: the paint areas through the stencil, the
// finished lines in a few ranges of curves that the vertex shader cuts, the
// strokes that the finger moves or resizes, and the live stroke. A pan or a
// zoom changes a few uniforms. With the glaze on a backdrop, the ink is drawn
// alone first, copied, and laid once over the page. The painter watches the
// pad and owns the canvas and its context.

module Game = EpureSurface.Game
module Stage = EpureSurface.Stage

/** The paint areas' mesh. */
let vertex = `#version 300 es
in vec2 a_center;
in vec2 a_dir;
in float a_side;
in float a_half;
in float a_depth;
in vec4 a_color;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
uniform vec2 u_offset;
uniform vec2 u_anchor;
uniform float u_scale;
out vec4 v_color;
void main() {
  vec2 pad = u_anchor + (a_center - u_anchor) * u_scale + u_offset + a_dir * abs(a_side) * a_half * u_scale;
  vec2 clip = (pad - u_origin) * u_k / u_size * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, a_depth * 2.0 - 1.0, 1.0);
  v_color = a_color;
}`

let fragment = `#version 300 es
precision mediump float;
in vec4 v_color;
out vec4 color;
void main() {
  color = vec4(v_color.rgb * v_color.a, v_color.a);
}`

let attributes = ["a_center", "a_dir", "a_side", "a_half", "a_depth", "a_color"]

/** The curves of the lines, read from their textures. */
let lineVertex = `#version 300 es
precision highp float;
precision highp int;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
uniform vec2 u_offset;
uniform vec2 u_anchor;
uniform float u_scale;
${Curve.glsl}
out vec4 v_color;
void main() {
  Spot s = spot(gl_VertexID, u_k, 0.0, u_scale);
  vec2 pad = u_anchor + (s.center - u_anchor) * u_scale + u_offset + s.dir * s.halfWidth;
  vec2 clip = (pad - u_origin) * u_k / u_size * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, s.depth * 2.0 - 1.0, 1.0);
  v_color = s.color;
}`

let frame: (unit => unit) => unit = %raw(`callback => requestAnimationFrame(() => callback())`)

/** A mesh on the GPU: its vertex array, its buffers and their sizes. */
type gpu = {vao: Gl.vao, vbo: Gl.buffer, ibo: Gl.buffer, mutable vbytes: int, mutable ibytes: int}

type uniforms = {
  origin: Gl.location,
  k: Gl.location,
  size: Gl.location,
  offset: Gl.location,
  anchor: Gl.location,
  scale: Gl.location,
}

/** The places of a program's uniforms for the curves. */
type curving = {first: Gl.location, pieces: Gl.location, sides: Gl.location}

/** A table of `Lines` as a float texture, and the rows it holds. */
type table = {texture: Gl.texture, mutable rows: int}

/** The curves of some lines on the GPU, their strokes and their tiles. */
type tables = {curves: table, inks: table, tiles: table}

/** A range of curves to draw, with its widest half width. */
type drawn = Ribbons.drawn = {first: int, count: int, widest: float}

/** An effect's pass, compiled, with its uniforms' places. */
type compiled = {program: Gl.program, at: Dict.t<Gl.location>}

/** A texture of the size drawn, and the framebuffer that writes it. */
type copy = {texture: Gl.texture, target: Gl.framebuffer, mutable size: (int, int)}

/** What the shader effects need on the GPU: their programs by source, a
 * texture of the points written on this page, one of the strokes, a copy
 * that a screen pass reads, and a vertex array with no attributes. */
type effects = {
  programs: Dict.t<option<compiled>>,
  points: Gl.texture,
  strokes: Gl.texture,
  below: copy,
  empty: Gl.vao,
  mutable pointCount: int,
  mutable strokeCount: int,
  /** The strokes or the live stroke changed since the textures were sent. */
  mutable stale: bool,
}

/** What the backdrop needs on the GPU: its program, its uniforms' places,
 * the images sent by key, and the paper color it last read. */
type backs = {
  program: Gl.program,
  at: string => Gl.location,
  images: Dict.t<Gl.texture>,
  mutable paper: (string, array<float>),
}

/** The lines from the items to the ink that follows them: a texel for each
 * line, with its end at the ink and its end at the item. */
type links = {
  program: Gl.program,
  at: string => Gl.location,
  texture: Gl.texture,
  mutable sent: option<array<(EpureSurface.Surface.point, EpureSurface.Surface.point)>>,
}

/** The ink apart from the page, for the glaze on a backdrop: the program
 * that lays it, and its copy while a backdrop is glazed. */
type layer = {program: Gl.program, image: Gl.location, mutable copy: option<copy>}

type context = {
  program: Gl.program,
  u: uniforms,
  lineProgram: Gl.program,
  lu: uniforms,
  lc: curving,
  lines: tables,
  live: tables,
  areas: gpu,
  liveArea: gpu,
  fx: effects,
  back: backs,
  layer: layer,
  links: links,
  /** What a game shows, made with the first game. */
  mutable stage: option<Stage.t>,
  /** The pixel the eyedropper draws off screen, made at its first read. */
  mutable probe: option<Gl.probe>,
  /** Without an engine, the textures of the tiles of paint sent, by key,
   * with the version of the tile each holds. */
  paint: Dict.t<(Gl.texture, int)>,
  /** The textures of the pictures that a soak gave the tiles, by key. */
  crisp: Dict.t<(Gl.texture, int)>,
  /** The textures of the dry lines of the tiles, by key. */
  dry: Dict.t<(Gl.texture, int)>,
  /** The program that turns the cells of a tile into screen colors. */
  cells: backs,
  /** Wet paper on the GPU, when it can draw into float textures. */
  engine: option<Wet.engine>,
}

/** What a frame draws for a view, as the R-tree found it: the ranges of
 * lines that stay, those that move, and the paint areas. */
type seen = {
  view: Ink.bounds,
  changes: int,
  moving: array<string>,
  still: array<drawn>,
  moves: array<drawn>,
  areas: array<(Pad.stroke, Area.t)>,
}

/** What the painter measures of itself, for a meter on a dev page: the
 * start and the JS time of each draw in the last second, in ms, and the
 * curves the last frame drew. */
type meter = {
  mutable draws: array<(float, float)>,
  mutable curves: int,
  mutable total: int,
}

let meterOf = () => {draws: [], curves: 0, total: 0}

let clock: unit => float = %raw(`() => performance.now()`)

/** Keeps a draw, and lets go of the draws older than a second. */
let measures = (meter: meter, ~start, ~took) => {
  meter.draws->Array.push((start, took))
  while meter.draws->Array.get(0)->Option.mapOr(false, ((at, _)) => at < start -. 1000.) {
    meter.draws->Array.shift->ignore
  }
}

type t = {
  pad: Pad.t,
  meter: meter,
  host: Dom.element,
  canvas: Dom.element,
  gl: Gl.t,
  mutable context: option<context>,
  ribbons: Ribbons.t,
  live: Ribbons.live,
  /** The areas changed since they were last sent. */
  /** The mesh of the paint areas that the GPU has, with its vertices and its
   * indices: only those after them are sent. */
  mutable sent: option<(Ribbon.mesh, int, int)>,
  /** The last views asked, with what they draw. */
  mutable seen: array<seen>,
  mutable ratio: float,
  /** The content has holes now, in the stencil: the places of a game. */
  mutable holed: bool,
  mutable asked: bool,
  mutable stops: array<unit => unit>,
  /** The page's background under the canvas, red, green and blue from 0 to 1,
   * read with the theme. */
  mutable ground: array<float>,
  /** The frames drawn: a pixel read before the last one may be stale. */
  mutable drawn: int,
  /** The last pixel the eyedropper read, at a frame, and its color. */
  mutable sample: option<(int, int, int, option<string>)>,
  /** A pixel was read in this frame, and another was asked since. */
  mutable reading: bool,
  mutable again: bool,
  /** The picture of the host on the screen, under the vector lines, with the
   * count of its changes when it was sent. */
  mutable hostSent: option<(Gl.texture, int, Pad.hostPicture)>,
}

/** Where a frame looks: the pad point at its top left corner, and the
 * pixels for one pad unit. */
type frame = {x: float, y: float, k: float}

let viewed = (painter: t): frame => {
  let view = painter.pad.view
  {x: view.x, y: view.y, k: view.zoom *. painter.ratio}
}

/** The pad's rectangle that a frame of `w` by `h` pixels shows. */
let viewOf = (frame: frame, ~w, ~h): Ink.bounds => {
  left: frame.x,
  top: frame.y,
  right: frame.x +. Int.toFloat(w) /. frame.k,
  bottom: frame.y +. Int.toFloat(h) /. frame.k,
}

/** A frame, an effect's grown ribbons and a snapshot each ask their own
 * view: the painter keeps this many answers. */
let viewsKept = 4

/** What a frame draws for a view. The R-tree is asked again only when the
 * view, the canvas size, the strokes or the moving strokes change. */
let seenIn = (painter: t, view: Ink.bounds) => {
  let pad = painter.pad
  let ribbons = painter.ribbons
  let moving = pad.hand == Moving || pad.hand == Sizing ? pad.selection : []
  switch painter.seen->Array.find(seen =>
    seen.view == view && seen.changes == ribbons.changes && seen.moving == moving
  ) {
  | Some(seen) => seen
  | None => {
      let found = Pad.strokesIn(pad, view)
      let moved = moving == [] ? [] : Pad.selected(pad)
      let (still, moves) = Ribbons.parts(ribbons, ~seen=found, ~moving=moved)
      let seen = {
        view,
        changes: ribbons.changes,
        moving,
        still,
        moves,
        areas: Ribbons.areasIn(ribbons, Set.fromArray([...found, ...moved])->Set.values->Array.fromIterator),
      }
      painter.seen = [
        seen,
        ...painter.seen
        ->Array.filter(one => one.changes == ribbons.changes)
        ->Array.slice(~start=0, ~end=viewsKept - 1),
      ]
      seen
    }
  }
}

let gpuOf = (gl: Gl.t) => {
  let vao = Gl.createVertexArray(gl)
  let vbo = Gl.createBuffer(gl)
  let ibo = Gl.createBuffer(gl)
  Gl.bindVertexArray(gl, vao)
  Gl.bindBuffer(gl, Gl.arrayBuffer, vbo)
  Gl.bindBuffer(gl, Gl.elementBuffer, ibo)
  let floatAt = (index, size, offset) => {
    Gl.enableAttrib(gl, index)
    Gl.attribPointer(gl, index, size, Gl.float, false, Ribbon.stride, offset)
  }
  floatAt(0, 2, 0)
  floatAt(1, 2, 8)
  floatAt(2, 1, 16)
  floatAt(3, 1, 20)
  floatAt(4, 1, 24)
  Gl.enableAttrib(gl, 5)
  Gl.attribPointer(gl, 5, 4, Gl.unsignedByte, true, Ribbon.stride, 28)
  {vao, vbo, ibo, vbytes: 0, ibytes: 0}
}

/** Sends a mesh's vertices and indices from these counts on. A mesh that
 * outgrew its buffers is sent whole. */
let sends = (gl: Gl.t, gpu: gpu, mesh: Ribbon.mesh, ~fromVertex, ~fromIndex) => {
  Gl.bindVertexArray(gl, gpu.vao)
  Gl.bindBuffer(gl, Gl.arrayBuffer, gpu.vbo)
  let vbytes = ArrayBuffer.byteLength(mesh.data)
  let ibytes = TypedArray.byteLength(mesh.indices)
  let (fromVertex, fromIndex) = if vbytes > gpu.vbytes || ibytes > gpu.ibytes {
    Gl.bufferSize(gl, Gl.arrayBuffer, vbytes, Gl.dynamicDraw)
    Gl.bufferSize(gl, Gl.elementBuffer, ibytes, Gl.dynamicDraw)
    gpu.vbytes = vbytes
    gpu.ibytes = ibytes
    (0, 0)
  } else {
    (fromVertex, fromIndex)
  }
  // A length of 0 would send the whole rest of the source.
  if mesh.vertices > fromVertex {
    let start = fromVertex * Ribbon.stride
    Gl.bufferSubData(gl, Gl.arrayBuffer, start, mesh.b, start, mesh.vertices * Ribbon.stride - start)
  }
  if mesh.count > fromIndex {
    Gl.bufferSubData(gl, Gl.elementBuffer, fromIndex * 4, mesh.indices, fromIndex, mesh.count - fromIndex)
  }
}

/** Sends the spans of a table that changed: the texels of one row, or the
 * whole rows. A table that outgrew its texture is sent whole. */
let sendsTableOf = (gl: Gl.t, table: table, lines: Lines.table) =>
  if lines.spans != [] {
    let data = lines.data
    let rows = TypedArray.length(data) / Lines.rowFloats
    let texels = lines.floats / 4
    Gl.bindTexture(gl, Gl.texture2d, table.texture)
    if rows != table.rows {
      Gl.texImageFloats(gl, 1024, rows, data)
      table.rows = rows
    } else {
      lines.spans->Array.forEach(((from, to)) => {
        let first = from * texels
        let end = to * texels
        let row = first / 1024
        if end > first {
          if (end - 1) / 1024 == row {
            let part = data->TypedArray.subarray(~start=first * 4, ~end=end * 4)
            Gl.texSubFloats(gl, mod(first, 1024), row, end - first, 1, part)
          } else {
            let last = (end + 1023) / 1024
            let part = data->TypedArray.subarray(~start=row * Lines.rowFloats, ~end=last * Lines.rowFloats)
            Gl.texSubFloats(gl, 0, row, 1024, last - row, part)
          }
        }
      })
    }
    lines.spans = []
  }

/** The curves, the strokes and the tiles of some lines that changed, sent. */
let sendsLines = (gl: Gl.t, tables: tables, lines: Lines.t) => {
  sendsTableOf(gl, tables.curves, lines.curves)
  sendsTableOf(gl, tables.inks, lines.strokes)
  sendsTableOf(gl, tables.tiles, lines.tiles)
}

/** The colors the page gives, read again when its theme changes. */
/** A CSS color as red, green and blue from 0 to 1, as the browser reads it. */
let rgbOf: string => array<float> = %raw(`css => {
  const canvas = document.createElement("canvas")
  canvas.width = canvas.height = 1
  const context = canvas.getContext("2d", {willReadFrequently: true})
  context.fillStyle = css
  context.fillRect(0, 0, 1, 1)
  const [r, g, b] = context.getImageData(0, 0, 1, 1).data
  return [r / 255, g / 255, b / 255]
}`)

/** The page's background under the canvas, read once for each theme. */
let readsGround = (painter: t) =>
  painter.ground = switch Canvas.cssVar(painter.host, "--bg") {
  | "" => [1., 1., 1.]
  | css => rgbOf(css)
  }

let readsTheme = (painter: t) => {
  let pad = painter.pad
  let read = name => Ink.readToken(Canvas.cssVar(painter.host, `--pen-teach-${name}`))
  let tokens: Ink.tokens = {
    main: read("main"),
    green: read("green"),
    purple: read("purple"),
    orange: read("orange"),
    contrast: read("contrast"),
  }
  if tokens != pad.tokens {
    pad.tokens = tokens
  }
  readsGround(painter)
}

let looks = (pad: Pad.t): Ribbons.looks =>
  (stroke, ~depth) => {
    let (theme, tokens) = Pad.inkTheme(pad, stroke)
    Look.make(stroke, ~theme, ~tokens, ~settings=pad.settings, ~depth)
  }

/** A texture read texel by texel, or smoothly. */
let textureOf = (gl: Gl.t, ~filter) => {
  let texture = Gl.createTexture(gl)
  Gl.bindTexture(gl, Gl.texture2d, texture)
  Gl.texParameteri(gl, Gl.texture2d, Gl.minFilter, filter)
  Gl.texParameteri(gl, Gl.texture2d, Gl.magFilter, filter)
  Gl.texParameteri(gl, Gl.texture2d, Gl.wrapS, Gl.clampToEdge)
  Gl.texParameteri(gl, Gl.texture2d, Gl.wrapT, Gl.clampToEdge)
  texture
}

let copyOf = (gl: Gl.t) => {
  texture: textureOf(gl, ~filter=Gl.linear),
  target: Gl.createFramebuffer(gl),
  size: (0, 0),
}

let effectsOf = (gl: Gl.t) => {
  programs: Dict.make(),
  points: textureOf(gl, ~filter=Gl.nearest),
  strokes: textureOf(gl, ~filter=Gl.nearest),
  below: copyOf(gl),
  empty: Gl.createVertexArray(gl),
  pointCount: 0,
  strokeCount: 0,
  stale: true,
}

/** A tile of the backdrop: a quad of the pad, with its image. */
let backVertex = `#version 300 es
uniform vec4 u_rect;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
out vec2 v_uv;
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec2 pad = u_rect.xy + corner * u_rect.zw;
  vec2 clip = (pad - u_origin) * u_k / u_size * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, 0.0, 1.0);
  v_uv = corner;
}`

let backFragment = `#version 300 es
precision mediump float;
uniform sampler2D u_image;
in vec2 v_uv;
out vec4 color;
void main() {
  color = texture(u_image, v_uv);
}`

let backsOf = (gl: Gl.t) => {
  let program = Gl.program(gl, ~vertex=backVertex, ~fragment=backFragment, ~attributes=[])
  {program, at: name => Gl.uniformLocation(gl, program, name), images: Dict.make(), paper: ("", [])}
}

/** The ink layer, one texel to a pixel. */
let layerVertex = `#version 300 es
void main() {
  gl_Position = vec4(float((gl_VertexID & 1) * 4 - 1), float((gl_VertexID >> 1) * 4 - 1), 0.0, 1.0);
}`

let layerFragment = `#version 300 es
precision mediump float;
uniform mediump sampler2D u_layer;
out vec4 color;
void main() {
  color = texelFetch(u_layer, ivec2(gl_FragCoord.xy), 0);
}`

let layerOf = (gl: Gl.t) => {
  let program = Gl.program(gl, ~vertex=layerVertex, ~fragment=layerFragment, ~attributes=[])
  {program, image: Gl.uniformLocation(gl, program, "u_layer"), copy: None}
}

/** The links keep their size on the screen between these two zooms. Farther
 * out and farther in, they scale with the page: a pin is never huge or tiny
 * beside the content. */
let linkZooms = (1.5, 3.)

let linkScale = (zoom: float) => {
  let (least, most) = linkZooms
  zoom /. Math.max(least, Math.min(zoom, most))
}

/** Far out, a line is still this wide, in CSS pixels, so that it shows. */
let thinnest = 0.75

/** One quad for each line, around the line and the disc at its end. The disc
 * is 8 CSS pixels wide, 24 before the ink, or in the middle of a short line. A
 * line shorter than the disc does not show. `u_unit` is the pixels for one of
 * these CSS pixels, at the scale of the zoom. A pan or a zoom changes only the
 * uniforms. */
let linkVertex = `#version 300 es
precision highp float;
uniform highp sampler2D u_links;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
uniform float u_unit;
out vec2 v_at;
flat out float v_end;
void main() {
  vec4 link = texelFetch(u_links, ivec2(gl_InstanceID % 1024, gl_InstanceID / 1024), 0);
  vec2 way = (link.xy - link.zw) * u_k;
  float far = length(way);
  float disc = 4.0 * u_unit;
  vec2 dir = far > 0.0 ? way / far : vec2(1.0, 0.0);
  v_end = far - min(24.0 * u_unit, far / 2.0);
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  v_at = vec2(mix(-1.0, v_end + disc + 1.0, corner.x), (corner.y * 2.0 - 1.0) * (disc + 1.0));
  vec2 pixel = (link.zw - u_origin) * u_k + dir * v_at.x + vec2(-dir.y, dir.x) * v_at.y;
  vec2 clip = pixel / u_size * 2.0 - 1.0;
  gl_Position = far < 2.0 * disc ? vec4(2.0, 2.0, 2.0, 1.0) : vec4(clip.x, -clip.y, 0.0, 1.0);
}`

/** The line and the disc are one shape, at 50 %: no pixel is darker where they
 * meet. */
let linkFragment = `#version 300 es
precision highp float;
uniform float u_unit;
uniform float u_wide;
uniform float u_light;
in vec2 v_at;
flat in float v_end;
out vec4 color;
void main() {
  float line = min(u_wide / 2.0 + 0.5 - abs(v_at.y), min(v_at.x, v_end - v_at.x) + 0.5);
  float disc = 4.0 * u_unit + 0.5 - distance(v_at, vec2(v_end, 0.0));
  float alpha = clamp(max(line, disc), 0.0, 1.0) * 0.5;
  color = vec4(vec3(u_light * alpha), alpha);
}`

let linksOf = (gl: Gl.t) => {
  let program = Gl.program(gl, ~vertex=linkVertex, ~fragment=linkFragment, ~attributes=[])
  {
    program,
    at: name => Gl.uniformLocation(gl, program, name),
    texture: textureOf(gl, ~filter=Gl.nearest),
    sent: None,
  }
}

let freesLayer = (gl: Gl.t, layer: layer) =>
  layer.copy->Option.forEach(copy => {
    Gl.deleteFramebuffer(gl, copy.target)
    Gl.deleteTexture(gl, copy.texture)
    layer.copy = None
  })

let paperOf = (back: backs, paper: string) => {
  let (read, rgb) = back.paper
  if read == paper {
    rgb
  } else {
    let rgb = rgbOf(paper)
    back.paper = (paper, rgb)
    rgb
  }
}

/** An image sent to the GPU once, with its smaller levels: a far zoom reads
 * them, so the print does not shimmer. */
let imageOf = (gl: Gl.t, back: backs, tile: Backdrop.tile) =>
  switch back.images->Dict.get(tile.key) {
  | Some(texture) => texture
  | None => {
      let texture = Gl.createTexture(gl)
      Gl.bindTexture(gl, Gl.texture2d, texture)
      Gl.pixelStorei(gl, Gl.unpackPremultiply, true)
      Gl.texImageOf(gl, tile.image)
      Gl.pixelStorei(gl, Gl.unpackPremultiply, false)
      Gl.generateMipmap(gl)
      Gl.texParameteri(gl, Gl.texture2d, Gl.minFilter, Gl.linearMipmapLinear)
      Gl.texParameteri(gl, Gl.texture2d, Gl.magFilter, Gl.linear)
      Gl.texParameteri(gl, Gl.texture2d, Gl.wrapS, Gl.clampToEdge)
      Gl.texParameteri(gl, Gl.texture2d, Gl.wrapT, Gl.clampToEdge)
      back.images->Dict.set(tile.key, texture)
      texture
    }
  }

/** Tiles of the backdrop, in order. The ground has no holes. */
let drawsTiles = (painter: t, context: context, tiles: array<Backdrop.tile>, ~holed, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let back = context.back
  Gl.useProgram(gl, back.program)
  Gl.uniform2f(gl, back.at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, back.at("u_k"), frame.k)
  Gl.uniform2f(gl, back.at("u_size"), Int.toFloat(w), Int.toFloat(h))
  Gl.uniform1i(gl, back.at("u_image"), 0)
  Gl.disable(gl, Gl.depthTest)
  Stage.masks(gl, holed)
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  Gl.activeTexture(gl, Gl.textureUnit0)
  Gl.bindVertexArray(gl, context.fx.empty)
  let view = viewOf(frame, ~w, ~h)
  tiles
  ->Array.filter(tile =>
    Rtree.touches(view, {left: tile.x, top: tile.y, right: tile.x +. tile.width, bottom: tile.y +. tile.height})
  )
  ->Array.forEach(tile => {
    Gl.bindTexture(gl, Gl.texture2d, imageOf(gl, back, tile))
    Gl.uniform4f(gl, back.at("u_rect"), tile.x, tile.y, tile.width, tile.height)
    Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
  })
}

/** The images that the backdrop no longer keeps go. */
let keepsImages = (painter: t, context: context, backdrop: Backdrop.t) => {
  let keeps = Backdrop.keeps(backdrop)
  let images = context.back.images
  images
  ->Dict.toArray
  ->Array.forEach(((key, texture)) =>
    if !(keeps->Set.has(key)) {
      Gl.deleteTexture(painter.gl, texture)
      images->Dict.delete(key)
    }
  )
}

/** The images of a backdrop taken away. */
let dropsBackdrop = (painter: t, context: context) =>
  context.back.images
  ->Dict.toArray
  ->Array.forEach(((key, texture)) => {
    Gl.deleteTexture(painter.gl, texture)
    context.back.images->Dict.delete(key)
  })

/** The paint of wet paper, after the backdrop: each tile is a quad of the
 * pad, with a texel for each cell, read texel by texel, so a zoom shows
 * square cells, and turned into screen colors by the shader. Then the
 * picture that a soak gave it, smooth, over it: its cells that a brush
 * touched are clear. With an engine, the tiles live on the GPU. Without
 * one, only a tile that changed is sent again, and the texture of a tile
 * that went goes too. With `dry` false, the dry lines do not show. */
let drawsPaint = (painter: t, context: context, ~dry=true, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let tiles = painter.pad.paper.tiles
  let sent = context.paint
  sent
  ->Dict.toArray
  ->Array.forEach(((key, (texture, _))) =>
    if tiles->Dict.get(key)->Option.isNone || context.engine != None {
      Gl.deleteTexture(gl, texture)
      sent->Dict.delete(key)
    }
  )
  let frees = (store, pictureOf) =>
    store
    ->Dict.toArray
    ->Array.forEach(((key, (texture, _))) =>
      if tiles->Dict.get(key)->Option.flatMap(pictureOf)->Option.isNone || context.engine != None {
        Gl.deleteTexture(gl, texture)
        store->Dict.delete(key)
      }
    )
  frees(context.crisp, (tile: Wet.tile) => tile.crisp)
  frees(context.dry, (tile: Wet.tile) => tile.dry)
  if tiles->Dict.keysToArray->Array.length > 0 {
    let view = viewOf(frame, ~w, ~h)
    let shown =
      tiles
      ->Dict.toArray
      ->Array.filter(((_, tile)) => {
        let left = Int.toFloat(tile.column) *. Wet.side
        let top = Int.toFloat(tile.row) *. Wet.side
        Rtree.touches(view, {left, top, right: left +. Wet.side, bottom: top +. Wet.side})
      })
    // The textures of each tile: its cells and its picture.
    let textures = shown->Array.map(((key, tile)) =>
      switch context.engine {
      | Some(engine) => {
          let handle = Wet.gpuOf(engine, tile).handle
          (tile, WetGpu.paintOf(handle), WetGpu.crispOf(handle)->Option.map(texture => (texture, WetGpu.scaleOf(handle))), WetGpu.dryOf(handle))
        }
      | None => {
          Wet.cpu(tile)
          let (texture, version) = switch sent->Dict.get(key) {
          | Some(known) => known
          | None => (textureOf(gl, ~filter=Gl.nearest), 0)
          }
          Gl.bindTexture(gl, Gl.texture2d, texture)
          if version != tile.version {
            Gl.texImageFloats(gl, Wet.size, Wet.size, tile.cells)
            sent->Dict.set(key, (texture, tile.version))
          }
          let sends = (store, picture: option<Wet.crisp>) => picture->Option.map(({scale, pixels}) => {
            let (texture, version) = switch store->Dict.get(key) {
            | Some(known) => known
            | None => (textureOf(gl, ~filter=Gl.linear), 0)
            }
            Gl.bindTexture(gl, Gl.texture2d, texture)
            if version != tile.version {
              Gl.texImageBytes(gl, Wet.size * scale, Wet.size * scale, pixels)
              store->Dict.set(key, (texture, tile.version))
            }
            (texture, scale)
          })
          (tile, texture, sends(context.crisp, tile.crisp), sends(context.dry, tile.dry)->Option.map(Pair.first))
        }
      }
    )
    let uses = (one: backs) => {
      Gl.useProgram(gl, one.program)
      Gl.uniform2f(gl, one.at("u_origin"), frame.x, frame.y)
      Gl.uniform1f(gl, one.at("u_k"), frame.k)
      Gl.uniform2f(gl, one.at("u_size"), Int.toFloat(w), Int.toFloat(h))
      Gl.uniform1i(gl, one.at("u_image"), 0)
    }
    let rect = (one: backs, tile: Wet.tile) =>
      Gl.uniform4f(
        gl,
        one.at("u_rect"),
        Int.toFloat(tile.column) *. Wet.side,
        Int.toFloat(tile.row) *. Wet.side,
        Wet.side,
        Wet.side,
      )
    Gl.disable(gl, Gl.depthTest)
    Stage.masks(gl, painter.holed)
    Gl.enable(gl, Gl.blend)
    Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
    Gl.activeTexture(gl, Gl.textureUnit0)
    Gl.bindVertexArray(gl, context.fx.empty)
    textures->Array.forEach(((tile, cells, crisp, line)) => {
      uses(context.cells)
      rect(context.cells, tile)
      Gl.uniform1i(gl, context.cells.at("u_crisp"), 1)
      Gl.uniform1i(gl, context.cells.at("u_scale"), crisp->Option.mapOr(0, Pair.second))
      crisp->Option.forEach(((texture, _)) => {
        Gl.activeTexture(gl, Gl.textureUnit0 + 1)
        Gl.bindTexture(gl, Gl.texture2d, texture)
        Gl.activeTexture(gl, Gl.textureUnit0)
      })
      let line = dry ? line : None
      Gl.uniform1i(gl, context.cells.at("u_dried"), line == None ? 0 : 1)
      Gl.uniform1i(gl, context.cells.at("u_dry"), line == None ? 0 : 2)
      line->Option.forEach(texture => {
        Gl.activeTexture(gl, Gl.textureUnit0 + 2)
        Gl.bindTexture(gl, Gl.texture2d, texture)
        Gl.activeTexture(gl, Gl.textureUnit0)
      })
      // One pass draws the paint, the picture and the dry lines, cell by cell.
      Gl.bindTexture(gl, Gl.texture2d, cells)
      Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
    })
  }
}

let tablesOf = (gl: Gl.t) => {
  curves: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
  inks: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
  tiles: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
}

let uniformsOf = (gl: Gl.t, program) => {
  let at = name => Gl.uniformLocation(gl, program, name)
  {
    origin: at("u_origin"),
    k: at("u_k"),
    size: at("u_size"),
    offset: at("u_offset"),
    anchor: at("u_anchor"),
    scale: at("u_scale"),
  }
}

/** The strokes that the finger moves or resizes take its shift. */
let shifts = (gl: Gl.t, ~offset, ~anchor, ~scale, shift: Ink.shift) => {
  Gl.uniform2f(gl, offset, shift.offset.x, shift.offset.y)
  Gl.uniform2f(gl, anchor, shift.anchor.x, shift.anchor.y)
  Gl.uniform1f(gl, scale, shift.k)
}

let shiftsBy = (gl: Gl.t, u: uniforms, shift) =>
  shifts(gl, ~offset=u.offset, ~anchor=u.anchor, ~scale=u.scale, shift)

let setsUp = (painter: t) => {
  let gl = painter.gl
  let program = Gl.program(gl, ~vertex, ~fragment, ~attributes)
  painter.hostSent = None
  let lineProgram = Gl.program(gl, ~vertex=lineVertex, ~fragment, ~attributes=[])
  let at = name => Gl.uniformLocation(gl, lineProgram, name)
  Gl.useProgram(gl, lineProgram)
  Gl.uniform1i(gl, at("u_curves"), 0)
  Gl.uniform1i(gl, at("u_inks"), 1)
  Gl.uniform1i(gl, at("u_tiles"), 2)
  painter.context = Some({
    program,
    u: uniformsOf(gl, program),
    lineProgram,
    lu: uniformsOf(gl, lineProgram),
    lc: {first: at("u_first"), pieces: at("u_pieces"), sides: at("u_sides")},
    lines: tablesOf(gl),
    live: tablesOf(gl),
    areas: gpuOf(gl),
    liveArea: gpuOf(gl),
    fx: effectsOf(gl),
    back: backsOf(gl),
    layer: layerOf(gl),
    links: linksOf(gl),
    paint: Dict.make(),
    crisp: Dict.make(),
    dry: Dict.make(),
    cells: {
      let program = Gl.program(gl, ~vertex=backVertex, ~fragment=WetGpu.displayFragment, ~attributes=[])
      let places = Dict.make()
      let at = name =>
        switch places->Dict.get(name) {
        | Some(place) => place
        | None => {
            let place = Gl.uniformLocation(gl, program, name)
            places->Dict.set(name, place)
            place
          }
        }
      {program, at, images: Dict.make(), paper: ("", [])}
    },
    engine: {
      // A new context loses the textures of the old one: their paint goes.
      Wet.forgets(painter.pad.paper)
      let engine = WetGpu.make(gl)
      painter.pad.paper.engine := engine
      engine
    },
    probe: None,
    stage: None,
  })
  Lines.marksAll(painter.ribbons.lines)
  Lines.marksAll(painter.live.lines)
  painter.sent = None
}

/** The textures of some lines, on three units. */
let binds = (gl: Gl.t, tables: tables, ~unit) => {
  Gl.activeTexture(gl, Gl.textureUnit0 + unit)
  Gl.bindTexture(gl, Gl.texture2d, tables.curves.texture)
  Gl.activeTexture(gl, Gl.textureUnit0 + unit + 1)
  Gl.bindTexture(gl, Gl.texture2d, tables.inks.texture)
  Gl.activeTexture(gl, Gl.textureUnit0 + unit + 2)
  Gl.bindTexture(gl, Gl.texture2d, tables.tiles.texture)
  Gl.activeTexture(gl, Gl.textureUnit0)
}

/** Ranges of curves, one call each, with the program in use and its
 * textures bound. A range takes as many sides as its widest half disc
 * needs, `grown` pad units wider, at the `scale` of a resize. */
let drawsCurves = (gl: Gl.t, c: curving, parts: array<drawn>, ~k, ~grown=0., ~scale=1.) => {
  let pieces = Curve.piecesAt(~scale=k *. scale)
  Gl.uniform1i(gl, c.pieces, pieces)
  parts->Array.forEach(part =>
    if part.count > 0 {
      let sides = Curve.sidesOf((part.widest *. scale +. grown) *. k)
      Gl.uniform1i(gl, c.first, part.first)
      Gl.uniform1i(gl, c.sides, sides)
      Gl.drawArrays(gl, Gl.triangleStrip, 0, part.count * Curve.vertices(~pieces, ~sides))
    }
  )
}

/** The live stroke's curves, as one range. A stroke whose width follows
 * the pressure shows nothing until its first pressure is settled, so the
 * browser's placeholder does not blink as a dot. */
let liveDrawn = (painter: t) => {
  let live = painter.live
  let count = live.lines.curves.count
  switch painter.pad.live {
  | Some({pressure: true, raw}) if !Ink.settled(raw) => []
  | Some(live) if Pad.hostPaints(painter.pad, live) => []
  | _ => [{first: 0, count, widest: Ribbons.widestIn(live.lines, (0, count))}]
  }
}

let draw = (gl: Gl.t, (start, count)) =>
  if count > 0 {
    Gl.drawElements(gl, Gl.triangles, count, Gl.unsignedInt, start * 4)
  }

/** A paint area through the stencil: its fan inverts the stencil, its cuts
 * clear it, and its quad lays the color where it is set, and clears it. The
 * bit of the holes stays, and an area is not drawn in them. */
let drawsArea = (gl: Gl.t, area: Area.t) => {
  let bits = 255 - Stage.hole
  Gl.stencilMask(gl, bits)
  Gl.colorMask(gl, false, false, false, false)
  Gl.stencilFunc(gl, Gl.equal, 0, Stage.hole)
  Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.invert)
  draw(gl, area.fan)
  Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.zero)
  draw(gl, area.cuts)
  Gl.colorMask(gl, true, true, true, true)
  Gl.stencilFunc(gl, Gl.notEqual, 0, bits)
  draw(gl, area.quad)
  Gl.stencilMask(gl, 255)
}

/** Where a program draws, with no shift. */
let frames = (gl: Gl.t, u: uniforms, ~frame: frame, ~w, ~h) => {
  Gl.uniform2f(gl, u.origin, frame.x, frame.y)
  Gl.uniform1f(gl, u.k, frame.k)
  Gl.uniform2f(gl, u.size, Int.toFloat(w), Int.toFloat(h))
  shiftsBy(gl, u, Ink.noShift)
}

/** The pen's own ink: the paint areas, the finished lines, the strokes that
 * move and the live stroke. */
let drawsInk = (painter: t, context: context, ~only: option<Set.t<string>>=?, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let pad = painter.pad
  let u = context.u
  Gl.useProgram(gl, context.program)
  frames(gl, u, ~frame, ~w, ~h)
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  let seen = switch only {
  | None => seenIn(painter, viewOf(frame, ~w, ~h))
  | Some(ids) => {
      let view = viewOf(frame, ~w, ~h)
      let found = Pad.strokesIn(pad, view)->Array.filter(stroke => ids->Set.has(stroke.id))
      let ribbons = painter.ribbons
      let (_, still) = Ribbons.parts(ribbons, ~seen=[], ~moving=found)
      {view, changes: 0, moving: [], still, moves: [], areas: Ribbons.areasIn(ribbons, found)}
    }
  }
  let shift = Pad.shiftOf(pad)
  // The place of a paint area comes before the finger's shift.
  let shiftsArea = (stroke: Pad.stroke) => {
    let {offset, anchor, k} = seen.moving->Array.includes(stroke.id) ? shift : Ink.noShift
    let at = Pad.placeOf(pad, stroke)
    shiftsBy(
      gl,
      u,
      {
        offset: {x: offset.x +. at.x, y: offset.y +. at.y},
        anchor: {x: anchor.x -. at.x, y: anchor.y -. at.y},
        k,
      },
    )
  }
  // The paint areas, behind every line.
  Gl.disable(gl, Gl.depthTest)
  Gl.enable(gl, Gl.stencilTest)
  Gl.bindVertexArray(gl, context.areas.vao)
  seen.areas->Array.forEach(((stroke, area)) => {
    shiftsArea(stroke)
    drawsArea(gl, area)
  })
  Stage.masks(gl, painter.holed)
  shiftsBy(gl, u, Ink.noShift)
  // The finished lines: each pixel of a stroke is written once.
  let lu = context.lu
  Gl.useProgram(gl, context.lineProgram)
  frames(gl, lu, ~frame, ~w, ~h)
  Gl.clear(gl, Gl.depthBit)
  Gl.enable(gl, Gl.depthTest)
  Gl.depthFunc(gl, Gl.less)
  Gl.bindVertexArray(gl, context.fx.empty)
  binds(gl, context.lines, ~unit=0)
  drawsCurves(gl, context.lc, seen.still, ~k=frame.k)
  let counted = (sum, part: drawn) => sum + part.count
  painter.meter.curves =
    seen.still->Array.reduce(0, counted) + seen.moves->Array.reduce(0, counted) + painter.live.lines.curves.count
  painter.meter.total = painter.ribbons.lines.curves.count
  if seen.moves != [] {
    Gl.clear(gl, Gl.depthBit)
    shiftsBy(gl, lu, shift)
    drawsCurves(gl, context.lc, seen.moves, ~k=frame.k, ~scale=shift.k)
    shiftsBy(gl, lu, Ink.noShift)
  }
  // The live stroke, on top. It shows in the holes of a game too.
  Gl.disable(gl, Gl.stencilTest)
  switch painter.live.area {
  | _ if only != None => ()
  | Some(area) => {
      Gl.useProgram(gl, context.program)
      Gl.bindVertexArray(gl, context.liveArea.vao)
      Gl.disable(gl, Gl.depthTest)
      Gl.enable(gl, Gl.stencilTest)
      drawsArea(gl, area)
      Gl.disable(gl, Gl.stencilTest)
    }
  | None => {
      binds(gl, context.live, ~unit=0)
      drawsCurves(gl, context.lc, liveDrawn(painter), ~k=frame.k)
    }
  }
  Gl.disable(gl, Gl.stencilTest)
}

/** The effect's program for a pass, compiled once for each source. A pass
 * that does not compile draws nothing, and says why once. */
let compiledOf = (painter: t, fx: effects, pass: Effect.pass) =>
  Effect.sources(pass)->Option.flatMap(((vertex, fragment)) => {
    let key = vertex ++ "\n//\n" ++ fragment
    switch fx.programs->Dict.get(key) {
    | Some(known) => known
    | None => {
        let made = try {
          let program = Gl.program(painter.gl, ~vertex, ~fragment, ~attributes=[])
          Some({program, at: Dict.make()})
        } catch {
        | JsExn(error) => {
            Console.error2("pen: an effect's pass does not compile", error)
            None
          }
        }
        fx.programs->Dict.set(key, made)
        made
      }
    }
  })

/** A float texture 1024 texels wide, a row of 4 floats in each texel. */
let sendsTable = (gl: Gl.t, texture, rows: array<array<float>>) => {
  let count = rows->Array.length
  let width = Math.Int.max(1, Math.Int.min(1024, count))
  let height = Math.Int.max(1, (count + 1023) / 1024)
  let data = Float32Array.fromLength(width * height * 4)
  rows->Array.forEachWithIndex((row, index) =>
    row->Array.forEachWithIndex((value, k) => TypedArray.set(data, index * 4 + k, value))
  )
  Gl.bindTexture(gl, Gl.texture2d, texture)
  Gl.texImageFloats(gl, width, height, data)
}

/** The lines to the items, over the ink. They are sent only when they change.
 * They are not ink: a snapshot and the eyedropper do not draw them. */
let drawsLinks = (painter: t, context: context, ~frame: frame, ~w, ~h) => {
  let {gl, pad} = painter
  let {links} = context
  let lines = pad.lines
  if lines != [] {
    if links.sent !== Some(lines) {
      sendsTable(gl, links.texture, lines->Array.map(((ink, item)) => [ink.x, ink.y, item.x, item.y]))
      links.sent = Some(lines)
    }
    Gl.useProgram(gl, links.program)
    Gl.uniform2f(gl, links.at("u_origin"), frame.x, frame.y)
    Gl.uniform1f(gl, links.at("u_k"), frame.k)
    Gl.uniform2f(gl, links.at("u_size"), Int.toFloat(w), Int.toFloat(h))
    let scale = linkScale(pad.view.zoom)
    Gl.uniform1f(gl, links.at("u_unit"), scale *. painter.ratio)
    Gl.uniform1f(gl, links.at("u_wide"), Math.max(scale, thinnest) *. painter.ratio)
    Gl.uniform1f(gl, links.at("u_light"), Pad.linkTheme(pad) == "dark" ? 1. : 0.)
    Gl.uniform1i(gl, links.at("u_links"), 0)
    Gl.disable(gl, Gl.depthTest)
    Gl.disable(gl, Gl.stencilTest)
    Gl.enable(gl, Gl.blend)
    Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
    Gl.activeTexture(gl, Gl.textureUnit0)
    Gl.bindTexture(gl, Gl.texture2d, links.texture)
    Gl.bindVertexArray(gl, context.fx.empty)
    Gl.drawArraysInstanced(gl, Gl.triangleStrip, 0, 4, lines->Array.length)
  }
}

/** A particle reads at most this many points, the last written. */
let pointsKept = 16384

/** The strokes, and the points the pen wrote on this page, for the
 * effects. The live stroke comes after the finished ones. */
let sendsData = (painter: t, fx: effects) => {
  let pad = painter.pad
  let ribbons = painter.ribbons
  let timeOf = (stroke: Pad.stroke, point: option<Ink.point>) =>
    ribbons.fresh->Set.has(stroke.id)
      ? point->Option.flatMap(point => point.t)->Option.mapOr(Ribbons.never, t => t /. 1000.)
      : Ribbons.never
  let rowOf = (stroke: Pad.stroke, total) => [total, timeOf(stroke, stroke.raw[0]), timeOf(stroke, stroke.raw->Array.at(-1)), 0.]
  let rows = ribbons.rows->Array.mapWithIndex((entry, row) =>
    entry->Option.mapOr([0., Ribbons.never, Ribbons.never, 0.], ({stroke}) =>
      rowOf(stroke, Lines.totalOf(ribbons.lines, row))
    )
  )
  let seed = Ribbons.nextRow(ribbons)
  pad.live->Option.forEach(live => rows->Array.set(seed, rowOf(live, painter.live.total)))
  sendsTable(painter.gl, fx.strokes, rows)
  fx.strokeCount = rows->Array.length
  let points = []
  let adds = (stroke: Pad.stroke, seed) =>
    if ribbons.fresh->Set.has(stroke.id) {
      let at = Pad.placeOf(pad, stroke)
      stroke.raw->Array.forEach(point =>
        point.t->Option.forEach(t => {
          let {x, y} = Pad.movedPoint(point, at)
          points->Array.push([x, y, t /. 1000., Int.toFloat(seed)])
        })
      )
    }
  ribbons.rows->Array.forEachWithIndex((entry, row) => entry->Option.forEach(({stroke}) => adds(stroke, row)))
  pad.live->Option.forEach(live => adds(live, seed))
  let sorted = points->Array.toSorted((a, b) => a->Array.getUnsafe(2) -. b->Array.getUnsafe(2))
  let kept = sorted->Array.slice(~start=Math.Int.max(0, sorted->Array.length - pointsKept))
  sendsTable(painter.gl, fx.points, kept)
  fx.pointCount = kept->Array.length
  fx.stale = false
}

let blends = (gl: Gl.t, blend: option<Effect.blend>) =>
  switch blend {
  | Some(Add) => Gl.blendFunc(gl, Gl.one, Gl.one)
  | Some(Multiply) => Gl.blendFunc(gl, Gl.dstColor, Gl.oneMinusSrcAlpha)
  | Some(Screen) => Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcColor)
  | Some(Over) | None => Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  }

/** One pass of an effect, after its program is in use. */
let drawsPass = (painter: t, context: context, compiled: compiled, pass: Effect.pass, ~frame, ~w, ~h, ~now) => {
  let gl = painter.gl
  let pad = painter.pad
  let fx = context.fx
  let view = pad.view
  let at = name =>
    switch compiled.at->Dict.get(name) {
    | Some(place) => place
    | None => {
        let place = Gl.uniformLocation(gl, compiled.program, name)
        compiled.at->Dict.set(name, place)
        place
      }
    }
  let (start, grow) = switch pass {
  | Ribbon({?start, ?grow}) => (start, grow)
  | Particles({?start}) | Screen({?start}) => (start, None)
  | Ink => (None, None)
  }
  let tip = pad.live->Option.flatMap(live => live.raw->Array.at(-1))
  Gl.uniform1f(gl, at("u_time"), now)
  Gl.uniform1f(gl, at("u_start"), start->Option.getOr(0.))
  Gl.uniform2f(gl, at("u_origin"), view.x, view.y)
  Gl.uniform1f(gl, at("u_zoom"), view.zoom)
  Gl.uniform1f(gl, at("u_ratio"), painter.ratio)
  Gl.uniform2f(gl, at("u_size"), Int.toFloat(w), Int.toFloat(h))
  let shiftsFx = shift => shifts(gl, ~offset=at("u_offset"), ~anchor=at("u_anchor"), ~scale=at("u_scale"), shift)
  shiftsFx(Ink.noShift)
  Gl.uniform1f(gl, at("u_grow"), grow->Option.getOr(0.))
  switch tip {
  | Some(tip) => Gl.uniform3f(gl, at("u_pointer"), tip.x, tip.y, 1.)
  | None => Gl.uniform3f(gl, at("u_pointer"), 0., 0., 0.)
  }
  Gl.uniform1f(gl, at("u_dark"), pad.theme == "dark" ? 1. : 0.)
  let (h0, h1, h2, h3) = pad.host
  Gl.uniform4f(gl, at("u_host"), h0, h1, h2, h3)
  Gl.uniform1i(gl, at("u_pointCount"), fx.pointCount)
  Gl.uniform1i(gl, at("u_strokeCount"), fx.strokeCount)
  [(fx.points, "u_points"), (fx.strokes, "u_strokes"), (fx.below.texture, "u_below")]->Array.forEachWithIndex((
    (texture, name),
    unit,
  ) => {
    Gl.activeTexture(gl, Gl.textureUnit0 + unit)
    Gl.bindTexture(gl, Gl.texture2d, texture)
    Gl.uniform1i(gl, at(name), unit)
  })
  Gl.activeTexture(gl, Gl.textureUnit0)
  switch pass {
  | Ribbon({?blend}) => {
      Gl.enable(gl, Gl.blend)
      blends(gl, blend)
      Gl.clear(gl, Gl.depthBit)
      Gl.enable(gl, Gl.depthTest)
      Gl.depthFunc(gl, Gl.less)
      Stage.masks(gl, painter.holed)
      Gl.bindVertexArray(gl, fx.empty)
      let grown = grow->Option.getOr(0.) /. view.zoom
      let seen = seenIn(painter, Ribbons.grown(viewOf(frame, ~w, ~h), grown))
      let c = {first: at("u_first"), pieces: at("u_pieces"), sides: at("u_sides")}
      Gl.uniform1i(gl, at("u_curves"), 3)
      Gl.uniform1i(gl, at("u_inks"), 4)
      Gl.uniform1i(gl, at("u_tiles"), 5)
      binds(gl, context.lines, ~unit=3)
      drawsCurves(gl, c, seen.still, ~k=frame.k, ~grown)
      if seen.moves != [] {
        Gl.clear(gl, Gl.depthBit)
        let shift = Pad.shiftOf(pad)
        shiftsFx(shift)
        drawsCurves(gl, c, seen.moves, ~k=frame.k, ~grown, ~scale=shift.k)
        shiftsFx(Ink.noShift)
      }
      if painter.live.area == None {
        binds(gl, context.live, ~unit=3)
        drawsCurves(gl, c, liveDrawn(painter), ~k=frame.k, ~grown)
      }
      Gl.disable(gl, Gl.depthTest)
      Gl.disable(gl, Gl.stencilTest)
    }
  | Particles({count, ?blend}) => {
      Gl.enable(gl, Gl.blend)
      blends(gl, blend)
      Gl.disable(gl, Gl.depthTest)
      Gl.bindVertexArray(gl, fx.empty)
      Gl.drawArraysInstanced(gl, Gl.triangleStrip, 0, 4, count)
    }
  | Screen(_) => {
      Gl.disable(gl, Gl.blend)
      Gl.disable(gl, Gl.depthTest)
      Gl.bindVertexArray(gl, fx.empty)
      Gl.drawArrays(gl, Gl.triangles, 0, 3)
    }
  | Ink => ()
  }
}

/** What is drawn so far, copied to a texture of its size: a screen pass
 * reads it, and the glaze lays the ink from it. The copy reads the
 * multisampled pixels down to one each, so the edges stay smooth. */
let copies = (gl: Gl.t, copy: copy, ~w, ~h) => {
  let drawn = Gl.drawnFramebuffer(gl)
  if copy.size != (w, h) {
    Gl.bindTexture(gl, Gl.texture2d, copy.texture)
    Gl.texImageEmpty(gl, w, h)
    Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(copy.target))
    Gl.framebufferTexture2D(gl, copy.texture)
    copy.size = (w, h)
  }
  Gl.bindFramebuffer(gl, Gl.readFramebuffer, drawn)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(copy.target))
  Gl.blitFramebuffer(gl, 0, 0, w, h, 0, 0, w, h)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, drawn)
}

let clears = (gl: Gl.t, ~w, ~h, (r, g, b, a)) => {
  Gl.viewport(gl, 0, 0, w, h)
  Gl.clearColor(gl, r, g, b, a)
  Gl.clearDepth(gl, 1.)
  Gl.clearStencil(gl, 0)
  Gl.clear(gl, Gl.colorBit + Gl.depthBit + Gl.stencilBit)
}

let stageFrame = (frame: frame, ~w, ~h): Stage.frame => {
  x: frame.x,
  y: frame.y,
  k: frame.k,
  w: Int.toFloat(w),
  h: Int.toFloat(h),
}

/** The places of a game, marked in the stencil: the content leaves them out. */
let digs = (painter: t, context: context, ~frame, ~w, ~h) =>
  switch (painter.holed, context.stage, painter.pad.box.kept.game) {
  | (true, Some(stage), Some(game)) =>
    Stage.digs(painter.gl, stage, Game.hidden(game), stageFrame(frame, ~w, ~h))
  | _ => ()
  }

/** The pen's ink alone on a clear ground, with the normal blend, copied to
 * the layer: an opaque stroke covers the strokes under it. */
let drawsLayer = (painter: t, context: context, ~frame, ~w, ~h) => {
  let gl = painter.gl
  let copy = switch context.layer.copy {
  | Some(copy) => copy
  | None => {
      let copy = copyOf(gl)
      context.layer.copy = Some(copy)
      copy
    }
  }
  clears(gl, ~w, ~h, (0., 0., 0., 0.))
  digs(painter, context, ~frame, ~w, ~h)
  drawsInk(painter, context, ~frame, ~w, ~h)
  copies(gl, copy, ~w, ~h)
}

/** The bit of the stencil that marks the pages, while the layer is laid. */
let paged = 1

/** Marks the pages in the stencil. No color is written. */
let marksPages = (painter: t, context: context, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let back = context.back
  Gl.enable(gl, Gl.stencilTest)
  Gl.stencilMask(gl, paged)
  Gl.clearStencil(gl, 0)
  Gl.clear(gl, Gl.stencilBit)
  Gl.stencilFunc(gl, Gl.always, paged, paged)
  Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.replace)
  Gl.colorMask(gl, false, false, false, false)
  Gl.useProgram(gl, back.program)
  Gl.uniform2f(gl, back.at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, back.at("u_k"), frame.k)
  Gl.uniform2f(gl, back.at("u_size"), Int.toFloat(w), Int.toFloat(h))
  Gl.uniform1i(gl, back.at("u_image"), 0)
  Pad.pagesIn(painter.pad, ~view=viewOf(frame, ~w, ~h))->Array.forEach(({x, y, width, height}) => {
    Gl.uniform4f(gl, back.at("u_rect"), x, y, width, height)
    Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
  })
  Gl.colorMask(gl, true, true, true, true)
  Gl.stencilMask(gl, 255)
  Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.keep)
}

/** The ink layer laid over the page: with the glaze's blend on the pages,
 * and with the normal blend around them. Each sample takes one of the two,
 * so the edge of a page has no seam. */
let laysLayer = (painter: t, context: context, blend: Effect.blend, ~frame, ~w, ~h) =>
  context.layer.copy->Option.forEach(copy => {
    let gl = painter.gl
    Gl.disable(gl, Gl.depthTest)
    Gl.activeTexture(gl, Gl.textureUnit0)
    Gl.bindTexture(gl, Gl.texture2d, copy.texture)
    Gl.bindVertexArray(gl, context.fx.empty)
    marksPages(painter, context, ~frame, ~w, ~h)
    Gl.useProgram(gl, context.layer.program)
    Gl.uniform1i(gl, context.layer.image, 0)
    Gl.enable(gl, Gl.blend)
    [(paged, blend), (0, Effect.Over)]->Array.forEach(((bits, blend)) => {
      Gl.stencilFunc(gl, Gl.equal, bits, paged)
      blends(gl, Some(blend))
      Gl.drawArrays(gl, Gl.triangles, 0, 3)
    })
    Gl.disable(gl, Gl.stencilTest)
  })

/** The canvas of a host, as a texture. */
let sendsHost = (gl: Gl.t, picture: Pad.hostPicture) => {
  let texture = Gl.createTexture(gl)
  Gl.activeTexture(gl, Gl.textureUnit0)
  Gl.bindTexture(gl, Gl.texture2d, texture)
  Gl.pixelStorei(gl, Gl.unpackPremultiply, true)
  Gl.texImageOf(gl, picture.canvas)
  Gl.pixelStorei(gl, Gl.unpackPremultiply, false)
  Gl.texParameteri(gl, Gl.texture2d, Gl.minFilter, Gl.linear)
  Gl.texParameteri(gl, Gl.texture2d, Gl.magFilter, Gl.linear)
  Gl.texParameteri(gl, Gl.texture2d, Gl.wrapS, Gl.clampToEdge)
  Gl.texParameteri(gl, Gl.texture2d, Gl.wrapT, Gl.clampToEdge)
  texture
}

/** The picture of a host that paints the lines itself, in the place of these
 * lines: its canvas, over its box of the pad. It is sent at each call, and for
 * the screen, only when the host changed it. */
let drawsHost = (painter: t, context: context, asks: unit => option<Pad.hostPicture>, ~screen, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let back = context.back
  let drawn = painter.pad.hostDrawn
  let sent = switch painter.hostSent {
  | Some((texture, at, picture)) if screen && at == drawn => Some((texture, picture))
  | _ =>
    asks()->Option.map(picture => {
      let texture = sendsHost(gl, picture)
      if screen {
        painter.hostSent->Option.forEach(((old, _, _)) => Gl.deleteTexture(gl, old))
        painter.hostSent = Some((texture, drawn, picture))
      }
      (texture, picture)
    })
  }
  sent->Option.forEach(((texture, picture)) => {
  Gl.activeTexture(gl, Gl.textureUnit0)
  Gl.bindTexture(gl, Gl.texture2d, texture)
  Gl.useProgram(gl, back.program)
  Gl.uniform2f(gl, back.at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, back.at("u_k"), frame.k)
  Gl.uniform2f(gl, back.at("u_size"), Int.toFloat(w), Int.toFloat(h))
  Gl.uniform1i(gl, back.at("u_image"), 0)
  Gl.disable(gl, Gl.depthTest)
  Stage.masks(gl, false)
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  Gl.bindVertexArray(gl, context.fx.empty)
  Gl.uniform4f(gl, back.at("u_rect"), picture.x, picture.y, picture.width, picture.height)
  Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
  if !screen {
    Gl.deleteTexture(gl, texture)
  }
  })
}

/** The pen's ink on the page: its layer with the glaze on a backdrop, or
 * the strokes straight on the canvas. A host that paints lines itself shows
 * them on the `screen`, over the canvas; elsewhere, and under vector lines, its
 * picture is drawn here first. With `only`, its picture comes with one of its
 * strokes. */
let inks = (painter: t, context: context, ~only=?, ~screen=false, ~frame, ~w, ~h) => {
  let pad = painter.pad
  switch (pad.hostLayer, Pad.glazes(pad)) {
  | (Some(asks), _) => {
      let over = Pad.vectorsOver(pad)
      let shows =
        only->Option.mapOr(true, only =>
          pad.strokes->Array.some(stroke => Pad.hostPaints(pad, stroke) && only->Set.has(stroke.id))
        )
      if shows && (over || !screen) {
        drawsHost(painter, context, asks, ~screen, ~frame, ~w, ~h)
      }
      if over {
        drawsInk(painter, context, ~only?, ~frame, ~w, ~h)
      }
    }
  | (None, Some(blend)) => laysLayer(painter, context, blend, ~frame, ~w, ~h)
  | (None, None) => drawsInk(painter, context, ~only?, ~frame, ~w, ~h)
  }
}

/** The strokes written in the place of a hidden content, since it is hidden:
 * they show in the holes, and the rest of the ink does not. */
let drawsFresh = (painter: t, context: context, game: Game.t, ~frame, ~w, ~h) => {
  let gl = painter.gl
  let pad = painter.pad
  let hiding = Game.hiding(game)
  let fresh = Set.make()
  hiding->Array.forEach(({rect: {x, y, width, height}}) =>
    Pad.strokesIn(pad, {left: x, top: y, right: x +. width, bottom: y +. height})->Array.forEach(stroke =>
      if !(hiding->Array.some(({known}) => known->Set.has(stroke.id))) {
        fresh->Set.add(stroke)
      }
    )
  )
  if fresh->Set.size > 0 {
    let (_, parts) = Ribbons.parts(painter.ribbons, ~seen=[], ~moving=fresh->Set.values->Array.fromIterator)
    Gl.useProgram(gl, context.lineProgram)
    frames(gl, context.lu, ~frame, ~w, ~h)
    Gl.enable(gl, Gl.blend)
    Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
    Gl.clear(gl, Gl.depthBit)
    Gl.enable(gl, Gl.depthTest)
    Gl.depthFunc(gl, Gl.less)
    Gl.enable(gl, Gl.stencilTest)
    Gl.stencilFunc(gl, Gl.equal, Stage.hole, Stage.hole)
    Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.keep)
    Gl.bindVertexArray(gl, context.fx.empty)
    binds(gl, context.lines, ~unit=0)
    drawsCurves(gl, context.lc, parts, ~k=frame.k)
    Gl.disable(gl, Gl.stencilTest)
    Gl.disable(gl, Gl.depthTest)
  }
}

/** The ink layer drawn before the page when the page is glazed, and let go
 * when it is not. */
let prepares = (painter: t, context: context, ~frame, ~w, ~h) =>
  switch Pad.glazes(painter.pad) {
  | Some(_) => drawsLayer(painter, context, ~frame, ~w, ~h)
  | None => freesLayer(painter.gl, context.layer)
  }

let now: unit => float = %raw(`() => performance.now() / 1000`)

/** The meshes that changed, sent to the GPU. */
let sendsMeshes = (painter: t, context: context) => {
  let gl = painter.gl
  let ribbons = painter.ribbons
  sendsLines(gl, context.lines, ribbons.lines)
  let areas = ribbons.areas
  let (fromVertex, fromIndex) = switch painter.sent {
  | Some((mesh, vertices, count)) if mesh === areas => (vertices, count)
  | _ => (0, 0)
  }
  if areas.vertices > fromVertex || areas.count > fromIndex {
    sends(gl, context.areas, areas, ~fromVertex, ~fromIndex)
  }
  painter.sent = Some((areas, areas.vertices, areas.count))
  switch painter.live.area {
  | Some(_) => sends(gl, context.liveArea, painter.live.mesh, ~fromVertex=0, ~fromIndex=0)
  | None => sendsLines(gl, context.live, painter.live.lines)
  }
}

/** A canvas of one pixel of a color, kept for each color. */
let plain: string => Backdrop.image = {
  let made = Dict.make()
  %raw(`(made) => color => {
    let canvas = made[color]
    if (!canvas) {
      canvas = document.createElement("canvas")
      canvas.width = canvas.height = 1
      const context = canvas.getContext("2d")
      context.fillStyle = color
      context.fillRect(0, 0, 1, 1)
      made[color] = canvas
    }
    return canvas
  }`)(made)
}

/** The pad's own ground as a backdrop: the desk, and the pages and their
 * guides that meet the frame. */
let backdropOf = (ground: Pages.ground): Backdrop.t => {
  paper: ground.desk,
  ground: ground.rects->Array.map((rect): Backdrop.tile => {
    key: `pen-page:${rect.color}`,
    image: plain(rect.color),
    x: rect.x,
    y: rect.y,
    width: rect.width,
    height: rect.height,
  }),
  tiles: [],
  kept: [],
}

/** The paper, then the backdrop: its ground, then its tiles. When the host
 * lays no image, the pad lays its own: the desk, or a clear ground on the
 * theme's ground, then the pages. A game shows `between` the ground and the
 * tiles. */
let drawsGround = (painter: t, context: context, ~between=() => (), ~frame, ~w, ~h) => {
  let gl = painter.gl
  let pad = painter.pad
  let view: Ink.bounds = {
    left: frame.x,
    top: frame.y,
    right: frame.x +. Int.toFloat(w) /. frame.k,
    bottom: frame.y +. Int.toFloat(h) /. frame.k,
  }
  let backdrop = Pad.holdsPdf(pad) ? pad.backdrop : Pad.groundOf(pad, ~view)->Option.map(backdropOf)
  let ground = switch backdrop {
  | Some({paper}) if paper != "" =>
    switch paperOf(context.back, paper) {
    | [r, g, b] => (r, g, b, 1.)
    | _ => (1., 1., 1., 1.)
    }
  | _ => (0., 0., 0., 0.)
  }
  clears(gl, ~w, ~h, ground)
  let under = backdrop->Option.flatMap(backdrop => backdrop.ground)->Option.getOr([])
  let tiles = backdrop->Option.mapOr([], backdrop => backdrop.tiles)
  if under->Array.length > 0 {
    drawsTiles(painter, context, under, ~holed=false, ~frame, ~w, ~h)
  }
  between()
  if tiles->Array.length > 0 {
    drawsTiles(painter, context, tiles, ~holed=painter.holed, ~frame, ~w, ~h)
  }
  switch backdrop {
  | Some(backdrop) if under->Array.length + tiles->Array.length > 0 => keepsImages(painter, context, backdrop)
  | _ => dropsBackdrop(painter, context)
  }
}

/** The picture of a place: its content, its paint and its ink on a clear
 * ground. The places that act already are not in it. */
let pictures = (painter: t, context: context, stage: Stage.t, game: Game.t, actor: Game.actor) => {
  let gl = painter.gl
  let {x, y, width, height} = actor.rect
  let k = Math.min(viewed(painter).k, Stage.longest /. Math.max(width, height))
  let w = Math.Int.max(1, Math.ceil(width *. k)->Float.toInt)
  let h = Math.Int.max(1, Math.ceil(height *. k)->Float.toInt)
  Gl.taken(gl, w, h)->Option.forEach(off => {
    sendsMeshes(painter, context)
    let frame = {x, y, k}
    let others =
      Game.acting(game)
      ->Array.filter(other =>
        other.there &&
        other.place.copy == None &&
        Game.baseOf(other.place) != Game.baseOf(actor.place) &&
        stage.pictures->Map.has(other.key)
      )
      ->Array.map(other => other.rect)
    let holed = painter.holed
    off.binds()
    clears(gl, ~w, ~h, (0., 0., 0., 0.))
    painter.holed = others != []
    Stage.digs(gl, stage, others, stageFrame(frame, ~w, ~h))
    if Pad.holdsPdf(painter.pad) {
      painter.pad.backdrop->Option.forEach(({tiles}) =>
        drawsTiles(painter, context, tiles, ~holed=painter.holed, ~frame, ~w, ~h)
      )
    }
    drawsPaint(painter, context, ~frame, ~w, ~h)
    drawsInk(painter, context, ~only=actor.known, ~frame, ~w, ~h)
    painter.holed = holed
    Stage.drops(gl, stage, actor.key)
    let texture = off.gives()
    // The last row and column of pixels can go over the edge of the place.
    let (width, height) = (actor.rect.width, actor.rect.height)
    stage.pictures->Map.set(actor.key, {texture, width, height, k, w, h, version: actor.version, full: None})
  })
}

/** The game takes its turn, then each place that acts gets its picture. */
let turns = (painter: t, context: context, game: Game.t) => {
  let gl = painter.gl
  let stage = switch context.stage {
  | Some(stage) => stage
  | None => {
      let stage = Stage.make(gl)
      context.stage = Some(stage)
      stage
    }
  }
  let takes = (actor: Game.actor) => {
    let k = viewed(painter).k
    switch stage.pictures->Map.get(actor.key) {
    | Some(picture) if !Stage.stale(picture, actor, ~k) => ()
    | _ => pictures(painter, context, stage, game, actor)
    }
  }
  game.pictures = Some(
    actor => {
      takes(actor)
      stage.pictures->Map.get(actor.key)->Option.map(picture => Stage.fullOf(gl, picture))
    },
  )
  game.frame(now())
  Stage.keeps(gl, stage, key => game.actors->Map.has(key))
  Game.acting(game)->Array.forEach(takes)
  stage
}

let rec draws = (painter: t) =>
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) => {
      let start = clock()
      painter.drawn = painter.drawn + 1
      let gl = painter.gl
      let pad = painter.pad
      let w = Canvas.getWidth(painter.canvas)
      let h = Canvas.getHeight(painter.canvas)
      // The game comes first: the frame then has the view that it sets.
      let game = pad.box.kept.game->Option.map(game => (game, turns(painter, context, game)))
      // `stop` can come in the turn of the game.
      let game = pad.box.kept.game == None ? None : game
      if game == None {
        context.stage->Option.forEach(stage => Stage.keeps(gl, stage, _ => false))
      }
      painter.holed = game->Option.mapOr(false, ((game, _)) => Game.hidden(game) != [])
      sendsMeshes(painter, context)
      let frame = viewed(painter)
      let acts = () =>
        game->Option.forEach(((game, stage)) =>
          Stage.draws(
            gl,
            stage,
            game,
            stageFrame(frame, ~w, ~h),
            ~ratio=painter.ratio,
            ~dark=Pad.linkTheme(pad) == "dark",
          )
        )
      game->Option.forEach(((game, stage)) =>
        Stage.glows(gl, stage, game, stageFrame(frame, ~w, ~h), ~ratio=painter.ratio)
      )
      // With a ground, what falls is behind the content. Without one, the
      // content has the paper, so what falls is over it.
      let behind = !Pad.holdsPdf(pad) || pad.backdrop->Option.mapOr(false, ({?ground}) => ground != None)
      prepares(painter, context, ~frame, ~w, ~h)
      drawsGround(painter, context, ~frame, ~w, ~h, ~between=() => {
        if behind {
          acts()
        }
        digs(painter, context, ~frame, ~w, ~h)
      })
      drawsPaint(painter, context, ~frame, ~w, ~h)
      let passes = pad.effect
      if Effect.animates(passes) {
        let fx = context.fx
        if fx.stale {
          sendsData(painter, fx)
        }
        let time = now()
        passes->Array.forEach(pass =>
          switch pass {
          | Ink => inks(painter, context, ~screen=true, ~frame, ~w, ~h)
          | _ =>
            compiledOf(painter, fx, pass)->Option.forEach(compiled => {
              switch pass {
              | Screen(_) => copies(gl, fx.below, ~w, ~h)
              | _ => ()
              }
              Gl.useProgram(gl, compiled.program)
              drawsPass(painter, context, compiled, pass, ~frame, ~w, ~h, ~now=time)
            })
          }
        )
        asks(painter)
      } else {
        inks(painter, context, ~screen=true, ~frame, ~w, ~h)
      }
      switch game {
      | Some((game, _)) if painter.holed => drawsFresh(painter, context, game, ~frame, ~w, ~h)
      | _ => ()
      }
      if !behind {
        acts()
      }
      painter.holed = false
      if pad.playing {
        asks(painter)
      } else {
        drawsLinks(painter, context, ~frame, ~w, ~h)
      }
      measures(painter.meter, ~start, ~took=clock() -. start)
    }
  | _ => ()
  }

/** Asks for one frame: several asks in a frame draw once. */
and asks = (painter: t) =>
  if !painter.asked {
    painter.asked = true
    frame(() => {
      painter.asked = false
      draws(painter)
    })
  }

/** A picture of a shot's rectangle: the ground, the paint and the ink drawn
 * again off screen, with no effect, as a PNG in base64. */
let shoots = (painter: t, shot: Pad.shot): option<string> =>
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) =>
    Gl.offscreen(painter.gl, shot.w, shot.h)->Option.map(off => {
      sendsMeshes(painter, context)
      let frame = {x: shot.x, y: shot.y, k: shot.k}
      off.binds()
      prepares(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      drawsGround(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      drawsPaint(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      inks(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      let picture = off.reads()
      asks(painter)
      picture
    })
  | _ => None
  }

/** The paint and the ink of a box of whole pad units, drawn again off
 * screen on a clear ground, at the sharpness of the screen at zoom 1: a
 * whole number of pixels on a side of a unit, from 1 to 3, whatever the
 * zoom, so a tile has the same cost everywhere. With `only`, the ink is
 * these strokes alone. With `alone`, there is no paint. The paint comes
 * without its dry lines, which stay in their own picture. */
let rasters = (painter: t, ~x, ~y, ~columns, ~rows, ~only: option<array<string>>, ~alone): option<Wet.raster> =>
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) => {
      let gl = painter.gl
      let sharp = Math.ceil(painter.ratio -. 0.01)->Float.toInt
      let scale = Math.Int.max(1, Math.Int.min(3, sharp))
      let only = only->Option.map(Set.fromArray)
      let (w, h) = (columns * scale, rows * scale)
      let frame = {x: Int.toFloat(x), y: Int.toFloat(y), k: Int.toFloat(scale)}
      let draws = binds => {
        sendsMeshes(painter, context)
        binds()
        prepares(painter, context, ~frame, ~w, ~h)
        clears(gl, ~w, ~h, (0., 0., 0., 0.))
        if !alone {
          drawsPaint(painter, context, ~dry=false, ~frame, ~w, ~h)
        }
        inks(painter, context, ~only?, ~frame, ~w, ~h)
      }
      // With an engine, the picture stays on the GPU: no read back.
      switch context.engine {
      | Some(_) =>
        WetGpu.picture(gl, w, h)->Option.map(off => {
          draws(off.binds)
          let picture = off.keeps()
          asks(painter)
          ({x, y, columns, rows, scale, pixels: Uint8Array.fromLength(0), picture}: Wet.raster)
        })
      | None =>
        Gl.bytesOff(gl, w, h)->Option.map(off => {
          draws(off.binds)
          let pixels = off.reads()
          asks(painter)
          ({x, y, columns, rows, scale, pixels}: Wet.raster)
        })
      }
    }
  | _ => None
  }

/** A color from 0 to 1 as "#rrggbbff". */
let hexOf = (rgb: array<float>) =>
  "#" ++
  rgb
  ->Array.map(value => Math.round(Math.max(0., Math.min(1., value)) *. 255.)->Float.toInt->Int.toString(~radix=16)->String.padStart(2, "0"))
  ->Array.join("") ++ "ff"

/** The color the screen shows at a point of the window, as "#rrggbbff": the
 * ground, the paint and the ink that meet that one pixel, drawn again off
 * screen with no effect, as `shoots` draws them. The canvas is not read
 * itself: WebGL clears its buffer after each frame. What the canvas leaves
 * clear shows the page's background under it, with the glaze's blend when
 * the layer glazes the page. None off the pane. */
let reads = (painter: t, context: context, ~px, ~py) => {
  let pad = painter.pad
  let probe = switch context.probe {
  | Some(probe) => Some(probe)
  | None => {
      context.probe = Gl.probe(painter.gl)
      context.probe
    }
  }
  probe->Option.map(probe => {
    sendsMeshes(painter, context)
    let k = pad.view.zoom *. painter.ratio
    let frame = {x: pad.view.x +. Int.toFloat(px) /. k, y: pad.view.y +. Int.toFloat(py) /. k, k}
    probe.binds()
    prepares(painter, context, ~frame, ~w=1, ~h=1)
    drawsGround(painter, context, ~frame, ~w=1, ~h=1)
    drawsPaint(painter, context, ~frame, ~w=1, ~h=1)
    inks(painter, context, ~frame, ~w=1, ~h=1)
    let pixel = probe.pixel()->Array.map(value => Int.toFloat(value) /. 255.)
    // The glaze's layer was drawn one pixel wide: the next frame draws it again.
    if Pad.glazes(pad) != None {
      asks(painter)
    }
    let alpha = pixel[3]->Option.getOr(0.)
    let glazed = pad.glaze && pad.backdrop->Option.isNone
    hexOf(
      [0, 1, 2]->Array.map(index => {
        let ink = pixel[index]->Option.getOr(0.)
        let page = painter.ground[index]->Option.getOr(1.)
        switch (glazed, pad.theme) {
        | (true, "dark") => page +. ink -. page *. ink
        | (true, _) => page *. (1. -. alpha +. ink)
        | (false, _) => ink +. page *. (1. -. alpha)
        }
      }),
    )
  })
}

/** The color under a point of the window. A pixel read once is not read
 * again until a frame changes it. The disc reads at most one pixel a frame:
 * a read asked later in the frame answers the last color, and the pad asks
 * again at the next frame. The lift always reads its pixel. */
let samples = (painter: t, at: Gesture.spot, ~exact): option<string> => {
  let pad = painter.pad
  let x = at.x -. pad.paneAt.x
  let y = at.y -. pad.paneAt.y
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) && x >= 0. && y >= 0. && x < pad.pane.width && y < pad.pane.height => {
      let px = Math.floor(x *. painter.ratio)->Float.toInt
      let py = Math.floor(y *. painter.ratio)->Float.toInt
      switch painter.sample {
      | Some((sx, sy, drawn, color)) if sx == px && sy == py && drawn == painter.drawn => color
      | Some((_, _, _, color)) if painter.reading && !exact => {
          painter.again = true
          color
        }
      | _ => {
          let color = reads(painter, context, ~px, ~py)
          painter.sample = Some((px, py, painter.drawn, color))
          if !painter.reading {
            painter.reading = true
            frame(() => {
              painter.reading = false
              if painter.again {
                painter.again = false
                pad.resamples()
              }
            })
          }
          color
        }
      }
    }
  | _ => None
  }
}

/** Follows the strokes, the tiles and the settings. With `recolors`, the
 * theme changed, and each stroke may have another color. */
let syncsStrokes = (painter: t, ~recolors=false) => {
  painter.context->Option.forEach(context => context.fx.stale = true)
  Ribbons.syncs(painter.ribbons, painter.pad, ~looks=looks(painter.pad))
  if recolors {
    Ribbons.recolors(painter.ribbons, ~looks=looks(painter.pad))
  }
  asks(painter)
}

/** A canvas whose size is set, even to the same size, makes its pixels
 * again: only a new size is set. */
let resizes = (painter: t) => {
  let box = painter.canvas->Browser.rect
  painter.ratio = Canvas.devicePixelRatio()
  let w = Math.ceil(box.width *. painter.ratio)->Float.toInt
  let h = Math.ceil(box.height *. painter.ratio)->Float.toInt
  if w != Canvas.getWidth(painter.canvas) || h != Canvas.getHeight(painter.canvas) {
    Canvas.setWidth(painter.canvas, w)
    Canvas.setHeight(painter.canvas, h)
  }
  draws(painter)
}

let listens: (Dom.element, string, unit => unit) => (unit => unit) = %raw(`(element, name, callback) => {
  const heard = event => { event.preventDefault(); callback() }
  element.addEventListener(name, heard)
  return () => element.removeEventListener(name, heard)
}`)

/** The painter, or none where the browser has no WebGL2. */
let make = (pad: Pad.t, ~host, ~canvas, ~meter=meterOf()): option<t> =>
  Gl.context(
    canvas,
    {"antialias": true, "alpha": true, "premultipliedAlpha": true, "depth": true, "stencil": true},
  )->Option.map(gl => {
    let painter = {
      pad,
      meter,
      host,
      canvas,
      gl,
      context: None,
      ribbons: Ribbons.make(),
      live: Ribbons.live(),
      sent: None,
      seen: [],
      ratio: 1.,
      holed: false,
      asked: false,
      stops: [],
      ground: [1., 1., 1.],
      drawn: 0,
      sample: None,
      reading: false,
      again: false,
      hostSent: None,
    }
    readsTheme(painter)
    setsUp(painter)
    syncsStrokes(painter)
    pad.shoots = Some(shot => shoots(painter, shot))
    pad.rasters = Some((~x, ~y, ~columns, ~rows, ~only, ~alone) => rasters(painter, ~x, ~y, ~columns, ~rows, ~only, ~alone))
    pad.frames = Some(frame)
    pad.samples = Some((at, ~exact) => samples(painter, at, ~exact))
    let dark = () => Canvas.setClass(host, "scribble__ink--dark", pad.theme == "dark")
    dark()
    painter.stops = [
      Tilia.watch(() => (pad.strokes, pad.placed, pad.settings, pad.hostLayer, pad.hostLines), _ => syncsStrokes(painter)),
      Tilia.watch(() => (pad.theme, pad.tokens), _ => {
        dark()
        readsGround(painter)
        syncsStrokes(painter, ~recolors=true)
      }),
      Tilia.watch(() => (pad.live, pad.points, pad.tail, pad.theme, pad.tokens, pad.settings), _ => {
        // A stroke the pen writes now keeps the times of its points.
        pad.live->Option.forEach(live => painter.ribbons.fresh->Set.add(live.id))
        Ribbons.lives(
          painter.live,
          pad.live->Option.filter(live => !Pad.hostPaints(pad, live)),
          ~tail=pad.tail,
          ~looks=looks(pad),
          ~normal=pad.settings.normal,
          ~seed=Ribbons.nextRow(painter.ribbons),
        )
        painter.context->Option.forEach(context => context.fx.stale = true)
        asks(painter)
      }),
      Tilia.watch(() => (pad.effect, pad.host, pad.playing), _ => asks(painter)),
      {
        // The page or the desk takes another theme, the pages turn on or
        // off, or a PDF comes: the ink takes its look again.
        let key = ref(Pad.inkKey(pad))
        Tilia.watch(() => Pad.inkKey(pad), now =>
          if now != key.contents {
            key := now
            syncsStrokes(painter, ~recolors=true)
          }
        )
      },
      Tilia.watch(() => (pad.backdrop, pad.glaze, pad.page, pad.pages, pad.wetted, pad.hostLayer, pad.hostDrawn), _ => asks(painter)),
      Tilia.watch(() => (pad.view, pad.hand, pad.moved, pad.selection, pad.links), _ => asks(painter)),
      Canvas.resizes(host, () => resizes(painter)),
      // The app may set the page's theme after the pad heard of it.
      Canvas.themeChanges(() => readsTheme(painter)),
      listens(canvas, "webglcontextlost", () => ()),
      listens(canvas, "webglcontextrestored", () => {
        setsUp(painter)
        draws(painter)
      }),
    ]
    painter
  })

let dispose = (painter: t) => {
  // The paint comes back to the CPU before the context goes.
  Wet.leaves(painter.pad.paper)
  painter.pad.shoots = None
  painter.pad.rasters = None
  painter.pad.frames = None
  painter.pad.samples = None
  painter.stops->Array.forEach(stop => stop())
  painter.context->Option.forEach(context => {
    freesLayer(painter.gl, context.layer)
    context.probe->Option.forEach(probe => probe.frees())
  })
  Gl.releases(painter.gl)
  Canvas.setWidth(painter.canvas, 1)
  Canvas.setHeight(painter.canvas, 1)
}
