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
module Placed = EpureSurface.Placed
module View = EpureSurface.View

/** The paint areas' mesh. */
let vertex = `#version 300 es
in vec2 a_center;
in vec2 a_dir;
in float a_side;
in float a_half;
in float a_depth;
in vec4 a_color;
${Placed.glsl}
uniform vec2 u_offset;
uniform vec2 u_anchor;
uniform float u_scale;
out vec4 v_color;
out vec2 v_pad;
void main() {
  vec2 pad = u_anchor + (a_center - u_anchor) * u_scale + u_offset + a_dir * abs(a_side) * a_half * u_scale;
  gl_Position = placed(pad, a_depth * 2.0 - 1.0);
  v_pad = pad;
  v_color = a_color;
}`

let fragment = `#version 300 es
precision mediump float;
in vec4 v_color;
out vec4 color;
void main() {
  color = vec4(v_color.rgb * v_color.a, v_color.a);
}`

/** A line or an area that mixes with the picture under it, which `u_below` holds. */
let mixFragment = `#version 300 es
precision highp float;
precision highp int;
${WetGpu.common}
${Mix.glsl}
${Mix.line}
uniform highp sampler2D u_below;
uniform int u_mode;
uniform float u_cells;
in vec4 v_color;
in vec2 v_pad;
out vec4 color;
void main() {
  color = mixLine(u_mode, texelFetch(u_below, ivec2(gl_FragCoord.xy), 0), v_color, v_pad * u_cells);
}`

/** The texture unit of the picture under a line that mixes. */
let belowUnit = 3

let attributes = ["a_center", "a_dir", "a_side", "a_half", "a_depth", "a_color"]

/** The curves of the lines, read from their textures. */
let lineVertex = `#version 300 es
precision highp float;
precision highp int;
${Placed.glsl}
uniform vec2 u_offset;
uniform vec2 u_anchor;
uniform float u_scale;
${Curve.glsl}
out vec4 v_color;
out vec2 v_pad;
void main() {
  Spot s = spot(gl_VertexID, u_k, 0.0, u_scale);
  vec2 pad = u_anchor + (s.center - u_anchor) * u_scale + u_offset + s.dir * s.halfWidth;
  gl_Position = placed(pad, s.depth * 2.0 - 1.0);
  v_pad = pad;
  v_color = s.color;
}`

let frame: (unit => unit) => unit = %raw(`callback => requestAnimationFrame(() => callback())`)

/** A mesh on the GPU: its vertex array, its buffers and their sizes. */
type gpu = {vao: Gl.vao, vbo: Gl.buffer, ibo: Gl.buffer, mutable vbytes: int, mutable ibytes: int}

type uniforms = {
  at: string => Gl.location,
  offset: Gl.location,
  anchor: Gl.location,
  scale: Gl.location,
}

/** The places of a program's uniforms for the curves. */
type curving = {first: Gl.location, pieces: Gl.location, sides: Gl.location}

/** A program that mixes, for the lines or for the areas. */
type mixer = {program: Gl.program, u: uniforms, c: curving, mode: Gl.location, cells: Gl.location}

/** A table of `Lines` as a float texture, and the rows it holds. */
type table = {texture: Gl.texture, mutable rows: int}

/** The curves of some lines on the GPU, their strokes and their tiles. */
/** The vector line in hand: the line of a brush that paints is paint. */
let vectorIn = (pad: Pad.t) => pad.live->Option.filter(live => live.painted != Some(true))

type tables = {curves: table, inks: table, tiles: table}

/** A range of curves to draw, with its widest half width. */
type drawn = Ribbons.drawn = {first: int, count: int, widest: float}

/** The program that lays a picture of one view in another view. */
type carry = {program: Gl.program, at: string => Gl.location}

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

/** The changes of the ink, of the paint and of the looks: a picture shows them as they were. */
type content = {changes: int, wetted: int, looked: int}

/** What a picture of the finished ink shows: the line in hand, the view and the content. `heavy` when it took long to draw: see `Carried`. */
type held = {
  id: option<string>,
  frame: Placed.frame,
  size: (int, int),
  content: content,
  /** The pixels that the picture holds, and whether they hold the whole drawing. */
  box: Carried.box,
  whole: bool,
  heavy: bool,
}

/** A picture of the screen and of a ring around it, with the parts of it still to draw: see `Carried`. */
type ring = {copy: copy, frame: Placed.frame, content: content, mutable parts: array<Carried.part>}

/** What the lines that mix need on the GPU: their programs, a copy of what is under a
 * line, and the picture of the paint and the finished ink with no ground, since a line
 * does not mix with the paper. `held` tells what the picture shows, while the line in hand
 * goes on: only that line is then drawn again. While the view moves, `carry` lays a
 * picture of another view in its place, `laid`: the `ring`, or the picture of the screen.
 * `making` is the next ring. `carried` is the last view that a picture was laid for, and
 * `rests` waits for the view to rest. */
type mixing = {
  lines: mixer,
  areas: mixer,
  below: copy,
  mutable picture: option<copy>,
  mutable held: option<held>,
  carry: carry,
  mutable laid: option<(copy, Placed.frame)>,
  /** Where a small drawing is drawn, apart from the canvas. */
  mutable corner: option<Gl.corner>,
  /** The boxes of the lines, for the content that they were read of. */
  mutable boxes: (option<content>, Map.t<Pad.stroke, Ink.bounds>),
  mutable ring: option<ring>,
  mutable making: option<ring>,
  mutable carried: option<Placed.frame>,
  mutable rests: option<timeoutId>,
}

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
  mixing: mixing,
  links: links,
  /** What a game shows, made with the first game. */
  mutable stage: option<Stage.t>,
  /** The pixel the eyedropper draws off screen, made at its first read. */
  mutable probe: option<Gl.probe>,
  /** Without an engine, the textures of the tiles of paint sent, by key,
   * with the version of the tile each holds. */
  paint: Dict.t<(Gl.texture, int)>,
  /** The textures of the pictures that a soak gave the tiles, by key. */
  /** The textures of the dry lines of the tiles, by key. */
  dry: Dict.t<(Gl.texture, int)>,
  /** The program that turns the cells of a tile into screen colors. */
  cells: backs,
  /** Wet paper on the GPU, when it can draw into float textures. */
  engine: option<Wet.engine>,
  /** The paint of the brush in hand, on the same GPU. */
  tips: option<TipGpu.t>,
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
  /** The lines that stay and those that move, in runs, when one of them mixes. */
  runs: option<(array<Ribbons.run>, array<Ribbons.run>)>,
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
  /** Something asked for this frame, not only the next part of the ring. */
  mutable stirred: bool,
  /** The times that the ink took its look again. */
  mutable looked: int,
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
}

/** Where a frame looks: a view, at the scale of its pixels. */
type frame = Placed.frame = {x: float, y: float, k: float, angle?: float}

let viewed = (painter: t): frame => Placed.frameOf(painter.pad.view, ~ratio=painter.ratio)

/** The box of the pad around what a frame of `w` by `h` pixels shows. */
let viewOf = (frame: frame, ~w, ~h): Ink.bounds =>
  View.seen(Placed.viewOf(frame), ~width=Int.toFloat(w), ~height=Int.toFloat(h))

/** A program draws in this frame. */
let places = (gl: Gl.t, at, frame: frame, ~w, ~h) =>
  Placed.sets(gl, at, frame, ~w=Int.toFloat(w), ~h=Int.toFloat(h))

/** A frame, an effect's grown ribbons and a snapshot each ask their own
 * view: the painter keeps this many answers. */
let viewsKept = 4

let isHeld = (pad: Pad.t, stroke: Pad.stroke) => Pad.owned(pad).ink->EpureSurface.Tiles.holdOf(stroke.id) != None

/** The box of a line on the pad, to copy what is under it. An item can hold the line in
 * another place: the box is then the whole view. */
let mixBox = (pad: Pad.t, view: Ink.bounds) => (stroke: Pad.stroke) =>
  isHeld(pad, stroke) ? view : Pad.widthBox(pad, stroke)

/** The runs of the lines, none when no line mixes. */
let runsOf = (painter: t, view, still, moves) =>
  [...still, ...moves]->Array.some(stroke => Pad.modeOf(stroke) != 0)
    ? {
        let runs = Ribbons.runs(painter.ribbons, _, ~isHeld=isHeld(painter.pad, _), ~boxOf=mixBox(painter.pad, view))
        Some((runs(still), runs(moves)))
      }
    : None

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
        runs: {
          let away = Set.fromArray(moved)
          runsOf(painter, view, found->Array.filter(stroke => !(away->Set.has(stroke))), moved)
        },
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
  let tokensOf = (prefix): Ink.tokens => {
    let read = name => Ink.readToken(Canvas.cssVar(painter.host, `--${prefix}-${name}`))
    {
      main: read("main"),
      green: read("green"),
      purple: read("purple"),
      orange: read("orange"),
      contrast: read("contrast"),
    }
  }
  let tokens = tokensOf("pen-teach")
  if tokens != pad.tokens {
    pad.tokens = tokens
  }
  let paperTokens = tokensOf("pen-paper")
  if paperTokens != pad.paperTokens {
    pad.paperTokens = paperTokens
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
${Placed.glsl}
out vec2 v_uv;
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec2 pad = u_rect.xy + corner * u_rect.zw;
  gl_Position = placed(pad, 0.0);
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

/** A picture of another view: see `Carried.place`. It is clear past its edges. */
let carryFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_layer;
uniform vec2 u_size;
uniform vec2 u_start;
uniform vec2 u_right;
uniform vec2 u_up;
out vec4 color;
void main() {
  vec2 share = gl_FragCoord.xy / u_size;
  vec2 at = u_start + u_right * share.x + u_up * share.y;
  bool within = all(greaterThanEqual(at, vec2(0.0))) && all(lessThanEqual(at, vec2(1.0)));
  color = within ? textureLod(u_layer, at, 0.0) : vec4(0.0);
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
${Placed.glsl}
uniform float u_unit;
out vec2 v_at;
flat out float v_end;
void main() {
  vec4 link = texelFetch(u_links, ivec2(gl_InstanceID % 1024, gl_InstanceID / 1024), 0);
  vec2 way = turned(link.xy - link.zw) * u_k;
  float far = length(way);
  float disc = 4.0 * u_unit;
  vec2 dir = far > 0.0 ? way / far : vec2(1.0, 0.0);
  v_end = far - min(24.0 * u_unit, far / 2.0);
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  v_at = vec2(mix(-1.0, v_end + disc + 1.0, corner.x), (corner.y * 2.0 - 1.0) * (disc + 1.0));
  vec2 pixel = pixelOf(link.zw) + dir * v_at.x + vec2(-dir.y, dir.x) * v_at.y;
  gl_Position = far < 2.0 * disc ? vec4(2.0, 2.0, 2.0, 1.0) : onPixel(pixel, 0.0);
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
  places(gl, back.at, frame, ~w, ~h)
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
 * square cells, and turned into screen colors by the shader, with the dry lines
 * over them. With an engine, the tiles live on the GPU. Without
 * one, only a tile that changed is sent again, and the texture of a tile
 * that went goes too. With `dry` false, the dry lines do not show. */
let drawsTilesOfPaint = (painter: t, context: context, ~dry=true, ~frame: frame, ~w, ~h) => {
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
  context.dry
  ->Dict.toArray
  ->Array.forEach(((key, (texture, _))) =>
    if tiles->Dict.get(key)->Option.flatMap(tile => tile.dry)->Option.isNone || context.engine != None {
      Gl.deleteTexture(gl, texture)
      context.dry->Dict.delete(key)
    }
  )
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
    // The textures of each tile: its cells and its dry lines.
    let textures = shown->Array.map(((key, tile)) =>
      switch context.engine {
      | Some(engine) => {
          let handle = Wet.gpuOf(engine, tile).handle
          (tile, WetGpu.paintOf(handle), WetGpu.dryOf(handle))
        }
      | None => {
          Wet.cpu(tile)
          let (texture, version) = switch sent->Dict.get(key) {
          | Some(known) => known
          | None => (textureOf(gl, ~filter=Gl.nearest), 0)
          }
          Gl.bindTexture(gl, Gl.texture2d, texture)
          if version != tile.version {
            let wide = Wet.wideOf(tile.scale)
            Gl.texImageFloats(gl, wide, wide, tile.cells)
            sent->Dict.set(key, (texture, tile.version))
          }
          let dry = tile.dry->Option.map(({pixels}) => {
            let (texture, version) = switch context.dry->Dict.get(key) {
            | Some(known) => known
            | None => (textureOf(gl, ~filter=Gl.nearest), 0)
            }
            Gl.bindTexture(gl, Gl.texture2d, texture)
            if version != tile.version {
              let wide = Wet.wideOf(tile.scale)
              Gl.texImageBytes(gl, wide, wide, pixels)
              context.dry->Dict.set(key, (texture, tile.version))
            }
            texture
          })
          (tile, texture, dry)
        }
      }
    )
    let uses = (one: backs) => {
      Gl.useProgram(gl, one.program)
      places(gl, one.at, frame, ~w, ~h)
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
    textures->Array.forEach(((tile, cells, line)) => {
      uses(context.cells)
      rect(context.cells, tile)
      let line = dry ? line : None
      Gl.uniform1i(gl, context.cells.at("u_dried"), line == None ? 0 : 1)
      Gl.uniform1i(gl, context.cells.at("u_dry"), line == None ? 0 : 2)
      line->Option.forEach(texture => {
        Gl.activeTexture(gl, Gl.textureUnit0 + 2)
        Gl.bindTexture(gl, Gl.texture2d, texture)
        Gl.activeTexture(gl, Gl.textureUnit0)
      })
      // One pass draws the paint and the dry lines, cell by cell.
      Gl.bindTexture(gl, Gl.texture2d, cells)
      Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
    })
  }
}

/** The paint of the brush in hand, over the wet paper. Ink reads the paper under it, unless
 * it is drawn `alone`; `dry` says if the dry lines show there. */
let drawsFreshPaint = (painter: t, context: context, ~alone=false, ~dry=true, ~frame: frame, ~w, ~h) =>
  if Pad.freshly(painter.pad) {
    context.tips->Option.forEach(tips => {
      let gl = painter.gl
      Gl.disable(gl, Gl.depthTest)
      Stage.masks(gl, painter.holed)
      Gl.enable(gl, Gl.blend)
      Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
      Gl.bindVertexArray(gl, context.fx.empty)
      let wet = key =>
        switch context.engine {
        | Some(engine) if !alone =>
          painter.pad.paper.tiles
          ->Dict.get(key)
          ->Option.filter(tile => tile.scale == painter.pad.paper.scale.contents)
          ->Option.map((tile): TipGpu.wet => {
            let handle = Wet.gpuOf(engine, tile).handle
            {paint: WetGpu.paintOf(handle), dry: dry ? WetGpu.dryOf(handle) : None}
          })
        | _ => None
        }
      tips.draws({frame, turn: Placed.turnOf(frame.angle), box: viewOf(frame, ~w, ~h), w, h, wet})
    })
  }

/** All the paint: the wet paper, then the paint of the brush in hand. */
let drawsPaint = (painter: t, context: context, ~frame: frame, ~w, ~h) => {
  drawsTilesOfPaint(painter, context, ~frame, ~w, ~h)
  drawsFreshPaint(painter, context, ~frame, ~w, ~h)
}

let tablesOf = (gl: Gl.t) => {
  curves: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
  inks: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
  tiles: {texture: textureOf(gl, ~filter=Gl.nearest), rows: 0},
}

let uniformsOf = (gl: Gl.t, program) => {
  let places = ["u_origin", "u_k", "u_size", "u_turn"]->Array.map(name => (name, Gl.uniformLocation(gl, program, name)))->Dict.fromArray
  let at = name =>
    switch places->Dict.get(name) {
    | Some(place) => place
    | None => Gl.uniformLocation(gl, program, name)
    }
  {
    at,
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

let mixerOf = (gl: Gl.t, ~vertex, ~attributes): mixer => {
  let program = Gl.program(gl, ~vertex, ~fragment=mixFragment, ~attributes)
  let at = name => Gl.uniformLocation(gl, program, name)
  Gl.useProgram(gl, program)
  Gl.uniform1i(gl, at("u_curves"), 0)
  Gl.uniform1i(gl, at("u_inks"), 1)
  Gl.uniform1i(gl, at("u_tiles"), 2)
  Gl.uniform1i(gl, at("u_below"), belowUnit)
  {
    program,
    u: uniformsOf(gl, program),
    c: {first: at("u_first"), pieces: at("u_pieces"), sides: at("u_sides")},
    mode: at("u_mode"),
    cells: at("u_cells"),
  }
}

let mixingOf = (gl: Gl.t): mixing => {
  lines: mixerOf(gl, ~vertex=lineVertex, ~attributes=[]),
  areas: mixerOf(gl, ~vertex, ~attributes),
  below: copyOf(gl),
  picture: None,
  held: None,
  carry: {
    let program = Gl.program(gl, ~vertex=layerVertex, ~fragment=carryFragment, ~attributes=[])
    let places = Dict.fromArray(
      ["u_layer", "u_size", "u_start", "u_right", "u_up"]->Array.map(name => (name, Gl.uniformLocation(gl, program, name))),
    )
    {program, at: name => places->Dict.getUnsafe(name)}
  },
  laid: None,
  corner: None,
  boxes: (None, Map.make()),
  ring: None,
  making: None,
  carried: None,
  rests: None,
}

let setsUp = (painter: t) => if !Gl.isContextLost(painter.gl) {
  let gl = painter.gl
  let program = Gl.program(gl, ~vertex, ~fragment, ~attributes)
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
    mixing: mixingOf(gl),
    links: linksOf(gl),
    paint: Dict.make(),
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
      let engine = WetGpu.make(gl, ~lanes=painter.pad.paper.lanes)
      painter.pad.paper.engine := engine
      engine
    },
    tips: {
      let tips = TipGpu.make(gl, () => painter.pad.paper.scale.contents)
      // The paint of a brush went with the old context, and undo with it.
      if painter.pad.box.kept.tips != None {
        painter.pad.forgets()
      }
      painter.pad.box.kept.tips = tips->Option.map(tips => tips.engine)
      tips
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
  | Some({painted: true}) => []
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
  places(gl, u.at, frame, ~w, ~h)
  shiftsBy(gl, u, Ink.noShift)
}

/** What is drawn so far, copied to a texture of its size: a screen pass
 * reads it, and the glaze lays the ink from it. The copy reads the
 * multisampled pixels down to one each, so the edges stay smooth. With `parts`, only
 * these pixels are copied: left, bottom, right and top, from the bottom of the picture.
 * With `grows`, a larger copy keeps its size: a program reads it pixel by pixel. */
let copies = (gl: Gl.t, copy: copy, ~parts=?, ~grows=false, ~w, ~h) => {
  let drawn = Gl.drawnFramebuffer(gl)
  let (wide, high) = copy.size
  if grows ? wide < w || high < h : copy.size != (w, h) {
    let (w, h) = grows ? (Math.Int.max(wide, w), Math.Int.max(high, h)) : (w, h)
    Gl.bindTexture(gl, Gl.texture2d, copy.texture)
    Gl.texImageEmpty(gl, w, h)
    Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(copy.target))
    Gl.framebufferTexture2D(gl, copy.texture)
    copy.size = (w, h)
  }
  Gl.bindFramebuffer(gl, Gl.readFramebuffer, drawn)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(copy.target))
  parts
  ->Option.getOr([(0, 0, w, h)])
  ->Array.forEach(((x0, y0, x1, y1)) =>
    if x1 > x0 && y1 > y0 {
      Gl.blitFramebuffer(gl, x0, y0, x1, y1, x0, y0, x1, y1)
    }
  )
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, drawn)
}

/** The pixels that hold a box of the pad, from the bottom of a frame of `w` by `h`. */
let pixelsOf = (box: Ink.bounds, frame: frame, ~w, ~h) => {
  let view = Placed.viewOf(frame)
  let corners =
    [(box.left, box.top), (box.right, box.top), (box.left, box.bottom), (box.right, box.bottom)]->Array.map(((x, y)) =>
      View.toScreen(view, {x, y})
    )
  let xs = corners->Array.map(({x}) => x)
  let ys = corners->Array.map(({y}) => y)
  let within = (value, most) => Math.max(0., Math.min(Int.toFloat(most), value))->Float.toInt
  (
    within(Math.floor(Math.minMany(xs)) -. 1., w),
    within(Int.toFloat(h) -. Math.ceil(Math.maxMany(ys)) -. 1., h),
    within(Math.ceil(Math.maxMany(xs)) +. 1., w),
    within(Int.toFloat(h) -. Math.floor(Math.minMany(ys)) +. 1., h),
  )
}

/** The most boxes copied apart: 64 was the fastest of 16, 64 and no limit (2026-12-30). */
let mostParts = 64

/** The boxes to copy: each one, or the one that holds them all when they are many or
 * cover a large part of it. */
let partsOf = (boxes: array<(int, int, int, int)>) => {
  let area = ((x0, y0, x1, y1)) => Int.toFloat(Math.Int.max(0, x1 - x0)) *. Int.toFloat(Math.Int.max(0, y1 - y0))
  let shown = boxes->Array.filter(box => area(box) > 0.)
  let whole = shown->Array.reduce(None, (whole, (x0, y0, x1, y1)) =>
    switch whole {
    | None => Some((x0, y0, x1, y1))
    | Some((a, b, c, d)) => Some((Math.Int.min(a, x0), Math.Int.min(b, y0), Math.Int.max(c, x1), Math.Int.max(d, y1)))
    }
  )
  switch whole {
  | None => []
  | Some(whole) =>
    shown->Array.length <= mostParts && shown->Array.reduce(0., (sum, box) => sum +. area(box)) < area(whole) /. 2.
      ? shown
      : [whole]
  }
}

/** Draws in this mode. A flat line can take away from the picture under it, so it takes its
 * place, where the others lie over it. */
let inMode = (gl: Gl.t, mode: int, draws) =>
  if mode == Mix.flat {
    Gl.blendFunc(gl, Gl.one, 0)
    draws()
    Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  } else {
    draws()
  }

/** A program that mixes reads this picture. */
let mixesOver = (painter: t, mixer: mixer, below: copy, ~frame, ~w, ~h) => {
  let gl = painter.gl
  Gl.activeTexture(gl, Gl.textureUnit0 + belowUnit)
  Gl.bindTexture(gl, Gl.texture2d, below.texture)
  Gl.activeTexture(gl, Gl.textureUnit0)
  Gl.useProgram(gl, mixer.program)
  frames(gl, mixer.u, ~frame, ~w, ~h)
  Gl.uniform1f(gl, mixer.cells, Int.toFloat(painter.pad.paper.scale.contents))
}

/** Runs of lines: those that cover, with their program, and those that mix, each run over
 * a copy of what is drawn before it. */
let drawsRuns = (painter: t, context: context, runs: array<Ribbons.run>, ~shift=Ink.noShift, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let {lines, below} = context.mixing
  runs->Array.forEach(run =>
    switch run {
    | Plain(parts) => {
        Gl.useProgram(gl, context.lineProgram)
        shiftsBy(gl, context.lu, shift)
        drawsCurves(gl, context.lc, parts, ~k=frame.k, ~scale=shift.k)
      }
    | Mixed({boxes, lines: parts}) => {
        let copied = shift == Ink.noShift ? partsOf(boxes->Array.map(box => pixelsOf(box, frame, ~w, ~h))) : [(0, 0, w, h)]
        copies(gl, below, ~parts=copied, ~grows=true, ~w, ~h)
        // A copy of a new size takes the first texture unit.
        binds(gl, context.lines, ~unit=0)
        mixesOver(painter, lines, below, ~frame, ~w, ~h)
        shiftsBy(gl, lines.u, shift)
        parts->Array.forEach(((mode, {first, count, widest} as part, cuts)) => {
          Gl.uniform1i(gl, lines.mode, mode)
          let draws = drawsCurves(gl, lines.c, _, ~k=frame.k, ~scale=shift.k)
          if mode == Mix.flat {
            // A cut has no color, but it would write the picture that the lines of its run
            // share over the ones just drawn. It writes the depth alone.
            if cuts > 0 {
              Gl.colorMask(gl, false, false, false, false)
              draws([{first, count: cuts, widest}])
              Gl.colorMask(gl, true, true, true, true)
            }
            inMode(gl, mode, () => draws([{first: first + cuts, count: count - cuts, widest}]))
          } else {
            draws([part])
          }
        })
      }
    }
  )
  Gl.useProgram(gl, context.lineProgram)
  shiftsBy(gl, context.lu, Ink.noShift)
}

/** The live stroke, on top. It shows in the holes of a game too. A line that mixes reads
 * the picture `below`, or what is drawn so far. */
let drawsLive = (painter: t, context: context, ~below: option<copy>=?, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let mode = vectorIn(painter.pad)->Option.mapOr(0, Pad.modeOf)
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  let mixes = mixer => {
    let below = switch below {
    | Some(below) => below
    | None => {
        copies(gl, context.mixing.below, ~grows=true, ~w, ~h)
        context.mixing.below
      }
    }
    mixesOver(painter, mixer, below, ~frame, ~w, ~h)
    Gl.uniform1i(gl, mixer.mode, mode)
  }
  switch painter.live.area {
  | Some(area) => {
      if mode == 0 {
        Gl.useProgram(gl, context.program)
        frames(gl, context.u, ~frame, ~w, ~h)
      } else {
        mixes(context.mixing.areas)
      }
      Gl.bindVertexArray(gl, context.liveArea.vao)
      Gl.disable(gl, Gl.depthTest)
      Gl.enable(gl, Gl.stencilTest)
      inMode(gl, mode, () => drawsArea(gl, area))
      Gl.disable(gl, Gl.stencilTest)
    }
  | None =>
    let parts = liveDrawn(painter)
    if parts->Array.some(({count}) => count > 0) {
      let c = if mode == 0 {
        Gl.useProgram(gl, context.lineProgram)
        frames(gl, context.lu, ~frame, ~w, ~h)
        context.lc
      } else {
        mixes(context.mixing.lines)
        context.mixing.lines.c
      }
      Gl.bindVertexArray(gl, context.fx.empty)
      Gl.enable(gl, Gl.depthTest)
      Gl.depthFunc(gl, Gl.less)
      binds(gl, context.live, ~unit=0)
      inMode(gl, mode, () => drawsCurves(gl, c, parts, ~k=frame.k))
      Gl.disable(gl, Gl.depthTest)
    }
  }
}

/** The pen's own ink: the paint areas, the finished lines, the strokes that
 * move and the live stroke. */
let drawsInk = (painter: t, context: context, ~only: option<Set.t<string>>=?, ~live=true, ~frame: frame, ~w, ~h) => {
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
      // No range here can hold a stroke that is not asked: each line that covers is a run.
      let runs = found->Array.some(stroke => Pad.modeOf(stroke) != 0)
        ? Some((Ribbons.runs(ribbons, found, ~joins=false, ~isHeld=isHeld(pad, _), ~boxOf=mixBox(pad, view)), []))
        : None
      {view, changes: 0, moving: [], still, moves: [], areas: Ribbons.areasIn(ribbons, found), runs}
    }
  }
  let shift = Pad.shiftOf(pad)
  // The place of a paint area comes before the finger's shift.
  let shiftsArea = (u, stroke: Pad.stroke) => {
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
    switch Pad.modeOf(stroke) {
    | 0 => {
        Gl.useProgram(gl, context.program)
        shiftsArea(u, stroke)
      }
    | mode => {
        let {areas, below} = context.mixing
        copies(gl, below, ~grows=true, ~w, ~h)
        mixesOver(painter, areas, below, ~frame, ~w, ~h)
        Gl.uniform1i(gl, areas.mode, mode)
        shiftsArea(areas.u, stroke)
      }
    }
    inMode(gl, Pad.modeOf(stroke), () => drawsArea(gl, area))
  })
  Stage.masks(gl, painter.holed)
  Gl.useProgram(gl, context.program)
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
  switch seen.runs {
  | None => drawsCurves(gl, context.lc, seen.still, ~k=frame.k)
  | Some((runs, _)) => drawsRuns(painter, context, runs, ~frame, ~w, ~h)
  }
  let counted = (sum, part: drawn) => sum + part.count
  painter.meter.curves =
    seen.still->Array.reduce(0, counted) + seen.moves->Array.reduce(0, counted) + painter.live.lines.curves.count
  painter.meter.total = painter.ribbons.lines.curves.count
  if seen.moves != [] {
    Gl.clear(gl, Gl.depthBit)
    switch seen.runs {
    | None => {
        shiftsBy(gl, lu, shift)
        drawsCurves(gl, context.lc, seen.moves, ~k=frame.k, ~scale=shift.k)
        shiftsBy(gl, lu, Ink.noShift)
      }
    | Some((_, runs)) => drawsRuns(painter, context, runs, ~shift, ~frame, ~w, ~h)
    }
  }
  Gl.disable(gl, Gl.stencilTest)
  Gl.disable(gl, Gl.depthTest)
  if live && only == None {
    drawsLive(painter, context, ~frame, ~w, ~h)
  }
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
    places(gl, links.at, frame, ~w, ~h)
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
  vectorIn(pad)->Option.forEach(live => rows->Array.set(seed, rowOf(live, painter.live.total)))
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
  vectorIn(pad)->Option.forEach(live => adds(live, seed))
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
let drawsPass = (painter: t, context: context, compiled: compiled, pass: Effect.pass, ~frame: frame, ~w, ~h, ~now) => {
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
  let tip = vectorIn(pad)->Option.flatMap(live => live.raw->Array.at(-1))
  Gl.uniform1f(gl, at("u_time"), now)
  Gl.uniform1f(gl, at("u_start"), start->Option.getOr(0.))
  Gl.uniform2f(gl, at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, at("u_zoom"), view.zoom)
  let (cos, sin) = Placed.turnOf(frame.angle)
  Gl.uniform2f(gl, at("u_turn"), cos, sin)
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
  angle: ?frame.angle,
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
  places(gl, back.at, frame, ~w, ~h)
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

/** A line that shows, or the line in hand, mixes with what is under it. The paint and the
 * finished ink are then drawn with no ground first, since a line does not mix with the
 * paper: `picturesInk`. With the glaze, the ink has a layer of its own already. */
let mixesIn = (painter: t, ~frame, ~w, ~h) => {
  let pad = painter.pad
  Pad.glazes(pad) == None && {
      let seen = seenIn(painter, viewOf(frame, ~w, ~h))
      vectorIn(pad)->Option.mapOr(false, live => Pad.modeOf(live) != 0) ||
      seen.runs != None ||
      seen.areas->Array.some(((stroke, _)) => Pad.modeOf(stroke) != 0)
    }
}

let contentOf = (painter: t): content => {
  changes: painter.ribbons.changes,
  wetted: painter.pad.wetted,
  looked: painter.looked,
}

/** The picture is of this drawing, at this view or another: nothing but the view changed,
 * and the drawing takes long to draw. */
let steady = (painter: t, context: context, ~w, ~h) => {
  let pad = painter.pad
  switch context.mixing.held {
  | Some({id: None, heavy: true, size, content}) =>
    size == (w, h) &&
    content == contentOf(painter) &&
    pad.live == None &&
    pad.hand != Moving &&
    pad.hand != Sizing &&
    pad.box.kept.game == None &&
    Pad.glazes(pad) == None
  | _ => false
  }
}

let freesCopy = (gl: Gl.t, {texture, target}: copy) => {
  Gl.deleteTexture(gl, texture)
  Gl.deleteFramebuffer(gl, target)
}

/** The picture to lay for this view: the ring, or the picture of the screen when the ring
 * leaves more of the screen bare. None when both leave too much. */
let carriedIn = (painter: t, context: context, ~frame: frame, ~w, ~h) => {
  let {ring, picture, held} = context.mixing
  let content = contentOf(painter)
  let (w, h) = (Int.toFloat(w), Int.toFloat(h))
  let found = (copy: copy, from, ~whole=false) => {
    let (wide, high) = copy.size
    let size = (Int.toFloat(wide), Int.toFloat(high))
    Carried.serves(~from, ~to=frame, ~size, ~whole, ~w, ~h)
      ? Some((whole ? 0. : Carried.bareOf(Carried.placeOf(~from, ~to=frame, ~size, ~w, ~h)), (copy, from)))
      : None
  }
  let ring = switch ring {
  | Some({copy, frame, content: known}) if known == content => found(copy, frame)
  | _ => None
  }
  let picture = switch (picture, held) {
  | (Some(copy), Some({frame, box, whole})) => found(copy, Carried.shifted(frame, box.x, box.y), ~whole)
  | _ => None
  }
  switch (ring, picture) {
  | (Some((bare, _)), Some((less, laid))) if less < bare => Some(laid)
  | (Some((_, laid)), _) | (None, Some((_, laid))) => Some(laid)
  | (None, None) => None
  }
}

let stopsRest = (mixing: mixing) => {
  mixing.rests->Option.forEach(clearTimeout)
  mixing.rests = None
  mixing.carried = None
}

/** Waits for the view to rest, then `asks` for the drawing itself. */
let waitsRest = (mixing: mixing, ~frame, ~asks) =>
  if mixing.carried != Some(frame) {
    stopsRest(mixing)
    mixing.carried = Some(frame)
    mixing.rests = Some(setTimeout(() => {
        stopsRest(mixing)
        mixing.held = None
        asks()
      }, Carried.rest))
  }

/** The pixels that hold ink or paint, and whether they hold the whole drawing. With a line
 * in hand, a selection that moves or a game, it is the screen. */
let inkedBox = (painter: t, context: context, ~screen, ~frame: frame, ~w, ~h): (Carried.box, bool) => {
  let pad = painter.pad
  let all: Carried.box = {x: 0, y: 0, w, h}
  if !screen || painter.holed || pad.live != None || pad.hand == Moving || pad.hand == Sizing || Pad.freshly(pad) {
    (all, false)
  } else {
    let view = viewOf(frame, ~w, ~h)
    let strokes = Pad.strokesIn(pad, view)
    if strokes->Array.some(stroke => isHeld(pad, stroke)) {
      (all, false)
    } else {
      let mixing = context.mixing
      let content = contentOf(painter)
      let boxes = switch mixing.boxes {
      | (Some(known), boxes) if known == content => boxes
      | _ => {
          let boxes = Map.make()
          mixing.boxes = (Some(content), boxes)
          boxes
        }
      }
      let joins = (a: Ink.bounds, b: Ink.bounds): Ink.bounds => {
        left: Math.min(a.left, b.left),
        top: Math.min(a.top, b.top),
        right: Math.max(a.right, b.right),
        bottom: Math.max(a.bottom, b.bottom),
      }
      let inked = strokes->Array.reduce(Ink.empty, (sum, stroke) =>
        joins(
          sum,
          switch boxes->Map.get(stroke) {
          | Some(box) => box
          | None => {
              let box = Pad.widthBox(pad, stroke)
              boxes->Map.set(stroke, box)
              box
            }
          },
        )
      )
      let tiles = pad.paper.tiles->Dict.valuesToArray
      let painted = tiles->Array.reduce(inked, (sum, tile) => {
        let left = Int.toFloat(tile.column) *. Wet.side
        let top = Int.toFloat(tile.row) *. Wet.side
        joins(sum, {left, top, right: left +. Wet.side, bottom: top +. Wet.side})
      })
      switch Carried.boxOf(painted, frame, ~w, ~h) {
      | Some((box, whole)) => (box, whole && strokes->Array.length == pad.strokes->Array.length)
      | None => (all, false)
      }
    }
  }
}

/** Draws a picture of `w` by `h` pixels: in the corner when it is small, since each copy
 * for a line that mixes costs the whole target on an iPad, else on the canvas. */
let inCorner = (painter: t, mixing: mixing, ~w, ~h, ~most, draws) => {
  let gl = painter.gl
  if 2 * w * h > most {
    draws()
  } else {
    let corner = switch mixing.corner {
    | Some(corner) if corner.w >= w && corner.h >= h && corner.w * corner.h <= 4 * w * h => Some(corner)
    | known => {
        known->Option.forEach(corner => corner.frees())
        mixing.corner = Gl.corner(gl, w, h)
        mixing.corner
      }
    }
    switch corner {
    | Some({target}) => {
        let drawn = Gl.drawnFramebuffer(gl)
        Gl.bindFramebuffer(gl, Gl.framebuffer, Nullable.make(target))
        draws()
        Gl.bindFramebuffer(gl, Gl.framebuffer, drawn)
      }
    | None => draws()
    }
  }
}

/** The paint and the finished ink on a clear ground, copied to `mixing.picture`. While a
 * line is in hand and the view is still, the picture stays: no paint changes meanwhile.
 * Only a picture of the `screen` is held. */
let picturesInk = (painter: t, context: context, ~screen, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let pad = painter.pad
  let mixing = context.mixing
  let picture = switch mixing.picture {
  | Some(picture) => picture
  | None => {
      let picture = copyOf(gl)
      mixing.picture = Some(picture)
      picture
    }
  }
  let (box, whole) = inkedBox(painter, context, ~screen, ~frame, ~w, ~h)
  let now = if !screen || painter.holed {
    None
  } else {
    let {runs, areas} = seenIn(painter, viewOf(frame, ~w, ~h))
    let mixed = areas->Array.filter(((stroke, _)) => Pad.modeOf(stroke) != 0)->Array.length
    let cost = mixed + runs->Option.mapOr(0, ((still, moves)) => Carried.costOf(still) + Carried.costOf(moves))
    Some({
      id: vectorIn(pad)->Option.map(({id}) => id),
      frame,
      size: (w, h),
      content: contentOf(painter),
      box,
      whole,
      heavy: Carried.weightOf(cost, ~share=Int.toFloat(box.w * box.h) /. Int.toFloat(w * h)) >= Carried.heavy && pad.hand != Moving && pad.hand != Sizing,
    })
  }
  stopsRest(mixing)
  let stays = now != None && vectorIn(pad) != None && now == mixing.held
  if !stays {
    let draws = (~frame, ~w, ~h) => {
      clears(gl, ~w, ~h, (0., 0., 0., 0.))
      digs(painter, context, ~frame, ~w, ~h)
      drawsPaint(painter, context, ~frame, ~w, ~h)
      drawsInk(painter, context, ~live=false, ~frame, ~w, ~h)
      copies(gl, picture, ~w, ~h)
    }
    if box.w == w && box.h == h {
      draws(~frame, ~w, ~h)
    } else {
      inCorner(painter, mixing, ~w=box.w, ~h=box.h, ~most=w * h, () =>
        draws(~frame=Carried.shifted(frame, box.x, box.y), ~w=box.w, ~h=box.h)
      )
    }
    mixing.held = now
  }
}

/** The picture of `picturesInk` over the ground, then the line in hand. */
let laysPicture = (painter: t, context: context, picture: copy, ~frame, ~w, ~h) => {
  let gl = painter.gl
  Gl.disable(gl, Gl.depthTest)
  Gl.disable(gl, Gl.stencilTest)
  Gl.activeTexture(gl, Gl.textureUnit0)
  Gl.bindTexture(gl, Gl.texture2d, picture.texture)
  Gl.bindVertexArray(gl, context.fx.empty)
  switch context.mixing.laid {
  | Some((copy, from)) => {
      Gl.bindTexture(gl, Gl.texture2d, copy.texture)
      let {program, at} = context.mixing.carry
      let (w, h) = (Int.toFloat(w), Int.toFloat(h))
      let (wide, high) = copy.size
      let {start, right, up} = Carried.placeOf(~from, ~to=frame, ~size=(Int.toFloat(wide), Int.toFloat(high)), ~w, ~h)
      let sets = (name, (x, y)) => Gl.uniform2f(gl, at(name), x, y)
      Gl.useProgram(gl, program)
      Gl.uniform1i(gl, at("u_layer"), 0)
      sets("u_size", (w, h))
      sets("u_start", start)
      sets("u_right", right)
      sets("u_up", up)
    }
  | _ => {
      Gl.useProgram(gl, context.layer.program)
      Gl.uniform1i(gl, context.layer.image, 0)
    }
  }
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  Gl.drawArrays(gl, Gl.triangles, 0, 3)
  Gl.clear(gl, Gl.depthBit)
  drawsLive(painter, context, ~below=picture, ~frame, ~w, ~h)
}

/** The pen's ink on the page: its layer with the glaze on a backdrop, its picture with
 * the paint when a line mixes, or the strokes straight on the canvas. */
let inks = (painter: t, context: context, ~only=?, ~frame, ~w, ~h) =>
  switch (Pad.glazes(painter.pad), context.mixing.picture) {
  | (Some(blend), _) => laysLayer(painter, context, blend, ~frame, ~w, ~h)
  | (None, Some(picture)) if only == None => laysPicture(painter, context, picture, ~frame, ~w, ~h)
  | _ => drawsInk(painter, context, ~only?, ~frame, ~w, ~h)
  }

/** The paint under the ink, unless the picture of the ink holds it. */
let paints = (painter: t, context: context, ~frame, ~w, ~h) =>
  if context.mixing.picture == None {
    drawsPaint(painter, context, ~frame, ~w, ~h)
  }

let freesPicture = (gl: Gl.t, mixing: mixing) => {
  mixing.picture->Option.forEach(freesCopy(gl, _))
  mixing.ring->Option.forEach(({copy}) => freesCopy(gl, copy))
  mixing.making->Option.forEach(({copy}) => freesCopy(gl, copy))
  stopsRest(mixing)
  mixing.corner->Option.forEach(corner => corner.frees())
  mixing.corner = None
  mixing.laid = None
  mixing.ring = None
  mixing.making = None
  mixing.picture = None
  mixing.held = None
}

/** Copies pixels from one picture to a place in another. */
let moves = (gl: Gl.t, from: copy, to: copy, ~w, ~h, ~at=(0, 0), ~place as (x, y)) => {
  let (left, bottom) = at
  let drawn = Gl.drawnFramebuffer(gl)
  Gl.bindFramebuffer(gl, Gl.readFramebuffer, Nullable.make(from.target))
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(to.target))
  Gl.blitFramebuffer(gl, left, bottom, left + w, bottom + h, x, y, x + w, y + h)
  Gl.bindFramebuffer(gl, Gl.readFramebuffer, drawn)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, drawn)
}

/** Draws a part of the ring and puts it in its place. The canvas holds the part, then the
 * frame, which clears it. */
let drawsPart = (painter: t, context: context, ring: ring, ~w, ~h) =>
  ring.parts
  ->Array.shift
  ->Option.forEach(part => {
    let gl = painter.gl
    let {below} = context.mixing
    let (frame, (wide, high), place) = Carried.partOf(ring.frame, part, ~w, ~h)
    clears(gl, ~w=wide, ~h=high, (0., 0., 0., 0.))
    drawsPaint(painter, context, ~frame, ~w=wide, ~h=high)
    drawsInk(painter, context, ~live=false, ~frame, ~w=wide, ~h=high)
    // Smooth edges are copied only to the same place: so by way of `below`.
    copies(gl, below, ~grows=true, ~w=wide, ~h=high)
    moves(gl, below, ring.copy, ~w=wide, ~h=high, ~place)
  })

/** The next ring around this view, with what the last one holds. */
let startsRing = (painter: t, context: context, ~content, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let (wide, high) = Carried.ringSize(~w, ~h)
  let copy = copyOf(gl)
  Gl.bindTexture(gl, Gl.texture2d, copy.texture)
  Gl.texImageEmpty(gl, wide, high)
  let drawn = Gl.drawnFramebuffer(gl)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, Nullable.make(copy.target))
  Gl.framebufferTexture2D(gl, copy.texture)
  Gl.bindFramebuffer(gl, Gl.drawFramebuffer, drawn)
  copy.size = (wide, high)
  let last = switch context.mixing.ring {
  | Some(ring) if ring.content == content && ring.copy.size == copy.size =>
    Carried.panned(~from=ring.frame, ~to=frame, ~w, ~h)->Option.map(pan => (ring, pan))
  | _ => None
  }
  switch last {
  | Some((ring, (columns, rows, parts))) => {
      let (tileWide, tileHigh) = Carried.tileOf(~w, ~h)
      let (x, y) = (columns * tileWide, rows * tileHigh)
      // From the bottom left: a ring lower on the paper starts lower in the last one.
      moves(
        gl,
        ring.copy,
        copy,
        ~w=wide - Math.Int.abs(x),
        ~h=high - Math.Int.abs(y),
        ~at=(Math.Int.max(0, x), Math.Int.max(0, -y)),
        ~place=(Math.Int.max(0, -x), Math.Int.max(0, y)),
      )
      {copy, frame: Carried.shifted(ring.frame, x, y), content, parts}
    }
  | None => {copy, frame: Carried.ringOf(frame, ~w, ~h), content, parts: Carried.wholeRing->Array.copy}
  }
}

/** Goes on with the ring, by one part. `true` when it is not whole yet. A view that is
 * `still` wants a ring at its own zoom and angle, so the first move changes no line; a view
 * that moves wants room around the screen. */
let rings = (painter: t, context: context, ~still, ~draws, ~frame: frame, ~w, ~h) => {
  let gl = painter.gl
  let mixing = context.mixing
  let content = contentOf(painter)
  let size = Carried.ringSize(~w, ~h)
  let current = (ring: ring) =>
    ring.content == content &&
    ring.copy.size == size &&
    (!still || (ring.frame.k == frame.k && ring.frame.angle == frame.angle))
  let drops = () => {
    mixing.making->Option.forEach(({copy}) => freesCopy(gl, copy))
    mixing.making = None
  }
  switch mixing.ring {
  // Past a picture of the whole drawing there is nothing: it needs no ring.
  | _ if mixing.held->Option.mapOr(false, held => held.whole) => {
      drops()
      mixing.ring->Option.forEach(({copy}) => freesCopy(gl, copy))
      mixing.ring = None
      false
    }
  | Some(ring) if current(ring) && Carried.roomy(~from=ring.frame, ~to=frame, ~w, ~h) => {
      drops()
      false
    }
  | _ if !draws => true
  | _ => {
      let (wide, high) = size
      let making = switch mixing.making {
      | Some(making)
        if current(making) &&
        (still
          ? Carried.roomy(~from=making.frame, ~to=frame, ~w, ~h)
          : Carried.serves(
              ~from=making.frame,
              ~to=frame,
              ~size=(Int.toFloat(wide), Int.toFloat(high)),
              ~w=Int.toFloat(w),
              ~h=Int.toFloat(h),
            )) => making
      | _ => {
          drops()
          let making = startsRing(painter, context, ~content, ~frame, ~w, ~h)
          mixing.making = Some(making)
          making
        }
      }
      drawsPart(painter, context, making, ~w, ~h)
      if making.parts == [] {
        mixing.ring->Option.forEach(({copy}) => freesCopy(gl, copy))
        mixing.ring = Some(making)
        mixing.making = None
        false
      } else {
        true
      }
    }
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

/** The ink drawn before the page, when the page is glazed or a line mixes. Else its
 * layers are let go. With `apart`, there is no ground, so the ink mixes where it is. With
 * `asks`, for the screen, a view that moves or rests can keep the picture that is there:
 * `asks(true)` wants the drawing itself, and `asks(false)` the next part of the ring. */
let prepares = (painter: t, context: context, ~apart=false, ~asks=?, ~frame, ~w, ~h) => {
  switch Pad.glazes(painter.pad) {
  | Some(_) => drawsLayer(painter, context, ~frame, ~w, ~h)
  | None => freesLayer(painter.gl, context.layer)
  }
  let mixing = context.mixing
  mixing.laid = None
  let draws = () =>
    if !apart && mixesIn(painter, ~frame, ~w, ~h) {
      picturesInk(painter, context, ~screen=asks != None, ~frame, ~w, ~h)
    } else {
      freesPicture(painter.gl, mixing)
    }
  switch asks {
  | None => draws()
  | Some(asks) => {
      let steady = () => steady(painter, context, ~w, ~h)
      let still = mixing.held->Option.mapOr(false, held => held.frame == frame)
      let laid = steady() && !still ? carriedIn(painter, context, ~frame, ~w, ~h) : None
      let stays = laid != None || (still && !painter.stirred && steady())
      if stays {
        laid->Option.forEach(_ => waitsRest(mixing, ~frame, ~asks=() => asks(true)))
      } else {
        draws()
      }
      // A frame that draws the drawing leaves the ring for the next one.
      if steady() && rings(painter, context, ~still=laid == None, ~draws=stays, ~frame, ~w, ~h) {
        asks(false)
      }
      // The part can end a ring, which frees the one before it: the picture is chosen again.
      mixing.laid = switch (laid, mixing.picture, mixing.held) {
      | (Some(_), _, _) => carriedIn(painter, context, ~frame, ~w, ~h)
      | (None, Some(picture), Some({box})) if picture.size != (w, h) =>
        Some((picture, Carried.shifted(frame, box.x, box.y)))
      | _ => None
      }
    }
  }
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

/** One color around the canvas, over all that was drawn there: as far as the `margin`,
 * or all that the frame shows. "" is a clear ground. With no canvas, nothing. */
let fillsAround = (painter: t, context: context, ~color, ~margin: option<float>=?, ~frame, ~w, ~h) =>
  Pad.canvasBox(painter.pad)->Option.forEach(({right, bottom}) => {
    let gl = painter.gl
    let back = context.back
    let view = viewOf(frame, ~w, ~h)
    let color = color == "" ? "transparent" : color
    let ground: Backdrop.tile = {key: `pen-page:${color}`, image: plain(color), x: 0., y: 0., width: 1., height: 1.}
    Gl.useProgram(gl, back.program)
    places(gl, back.at, frame, ~w, ~h)
    Gl.uniform1i(gl, back.at("u_image"), 0)
    Gl.disable(gl, Gl.depthTest)
    Gl.disable(gl, Gl.stencilTest)
    // It replaces what is there.
    Gl.disable(gl, Gl.blend)
    Gl.activeTexture(gl, Gl.textureUnit0)
    Gl.bindVertexArray(gl, context.fx.empty)
    Gl.bindTexture(gl, Gl.texture2d, imageOf(gl, back, ground))
    let (left, top, far, low) = switch margin {
    | Some(margin) => (-.margin, -.margin, right +. margin, bottom +. margin)
    | None => (
        Math.min(view.left, 0.) -. 1.,
        Math.min(view.top, 0.) -. 1.,
        Math.max(view.right, right) +. 1.,
        Math.max(view.bottom, bottom) +. 1.,
      )
    }
    [
      (left, top, far -. left, -.top),
      (left, bottom, far -. left, low -. bottom),
      (left, 0., -.left, bottom),
      (right, 0., far -. right, bottom),
    ]->Array.forEach(((x, y, width, height)) => {
      Gl.uniform4f(gl, back.at("u_rect"), x, y, width, height)
      Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
    })
    Gl.enable(gl, Gl.blend)
  })

/** The margin of the canvas is bare again, over the lines that cross it. Who only looks
 * at the drawing sees the paper alone, with no sketch. */
let baresMargin = (painter: t, context: context, ~frame, ~w, ~h) => {
  let margin = painter.pad.sketches ? Some(Pad.safeMargin) : None
  fillsAround(painter, context, ~color=Pad.aroundOf(painter.pad), ~margin?, ~frame, ~w, ~h)
}

/** The paper, then the backdrop: its ground, then its tiles. When the host
 * lays no image, the pad lays its own: the desk, or a clear ground on the
 * theme's ground, then the pages. A game shows `between` the ground and the
 * tiles. With `clear`, the desk color does not come. On the `screen`, the canvas has
 * its color around it: a picture never holds that color. */
let drawsGround = (painter: t, context: context, ~between=() => (), ~clear=false, ~screen=false, ~frame, ~w, ~h) => {
  let gl = painter.gl
  let pad = painter.pad
  let view = viewOf(frame, ~w, ~h)
  let backdrop = Pad.holdsPdf(pad) ? pad.backdrop : Pad.groundOf(pad, ~view)->Option.map(backdropOf)
  let ground = switch backdrop {
  | Some({paper}) if paper != "" && !clear =>
    switch paperOf(context.back, paper) {
    | [r, g, b] => (r, g, b, 1.)
    | _ => (1., 1., 1., 1.)
    }
  | _ => (0., 0., 0., 0.)
  }
  clears(gl, ~w, ~h, ground)
  if screen {
    fillsAround(painter, context, ~color=Pad.aroundOf(pad), ~frame, ~w, ~h)
  }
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
      painter.pad.brushing()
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
      prepares(painter, context, ~asks=stirs => asks(painter, ~stirs), ~frame, ~w, ~h)
      painter.stirred = false
      drawsGround(painter, context, ~screen=true, ~frame, ~w, ~h, ~between=() => {
        if behind {
          acts()
        }
        digs(painter, context, ~frame, ~w, ~h)
      })
      paints(painter, context, ~frame, ~w, ~h)
      let passes = pad.effect
      if Effect.animates(passes) {
        let fx = context.fx
        if fx.stale {
          sendsData(painter, fx)
        }
        let time = now()
        passes->Array.forEach(pass =>
          switch pass {
          | Ink => inks(painter, context, ~frame, ~w, ~h)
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
        inks(painter, context, ~frame, ~w, ~h)
      }
      baresMargin(painter, context, ~frame, ~w, ~h)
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

/** Asks for one frame: several asks in a frame draw once. Without `stirs`, only the ring
 * around the screen goes on. */
and asks = (painter: t, ~stirs=true) => {
  if stirs {
    painter.stirred = true
  }
  if !painter.asked {
    painter.asked = true
    frame(() => {
      painter.asked = false
      draws(painter)
    })
  }
}

/** A picture of a shot's rectangle: the ground, the paint and the ink drawn
 * again off screen, with no effect, as a PNG in base64. */
let shoots = (painter: t, shot: Pad.shot): option<string> =>
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) =>
    Gl.offscreen(painter.gl, shot.w, shot.h)->Option.map(off => {
      sendsMeshes(painter, context)
      let frame = {x: shot.x, y: shot.y, k: shot.k, angle: ?shot.angle}
      off.binds()
      prepares(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      drawsGround(painter, context, ~clear=shot.clear, ~frame, ~w=shot.w, ~h=shot.h)
      paints(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      inks(painter, context, ~frame, ~w=shot.w, ~h=shot.h)
      // A picture holds the canvas alone, with no sketch.
      fillsAround(painter, context, ~color=shot.clear ? "" : Pad.paperOf(painter.pad), ~frame, ~w=shot.w, ~h=shot.h)
      let picture = off.reads()
      asks(painter)
      picture
    })
  | _ => None
  }

/** The paint and the ink of a box of whole pad units, drawn again off
 * screen on a clear ground, with a pixel for each cell of the paper, whatever the
 * zoom. With `only`, the ink is
 * these strokes alone. With `alone`, there is no
 * wet paper, and with `fresh`, the paint of the brush in hand comes too. The paint comes
 * without its dry lines, which stay in their own layer. */
let rasters = (painter: t, ~x, ~y, ~columns, ~rows, ~only: option<array<string>>, ~alone, ~fresh): option<Wet.raster> =>
  switch painter.context {
  | Some(context) if !Gl.isContextLost(painter.gl) => {
      let gl = painter.gl
      let scale = painter.pad.paper.scale.contents
      let only = only->Option.map(Set.fromArray)
      let (w, h) = (columns * scale, rows * scale)
      let frame = {x: Int.toFloat(x), y: Int.toFloat(y), k: Int.toFloat(scale)}
      let draws = binds => {
        sendsMeshes(painter, context)
        binds()
        prepares(painter, context, ~apart=true, ~frame, ~w, ~h)
        clears(gl, ~w, ~h, (0., 0., 0., 0.))
        if !alone {
          drawsTilesOfPaint(painter, context, ~dry=false, ~frame, ~w, ~h)
        }
        if fresh {
          drawsFreshPaint(painter, context, ~alone, ~dry=false, ~frame, ~w, ~h)
        }
        inks(painter, context, ~only?, ~frame, ~w, ~h)
        fillsAround(painter, context, ~color="", ~margin=Pad.safeMargin, ~frame, ~w, ~h)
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
    let whole = viewed(painter)
    let {x, y} = View.toPad(Placed.viewOf(whole), {x: Int.toFloat(px), y: Int.toFloat(py)})
    let frame = {...whole, x, y}
    probe.binds()
    prepares(painter, context, ~frame, ~w=1, ~h=1)
    drawsGround(painter, context, ~screen=true, ~frame, ~w=1, ~h=1)
    paints(painter, context, ~frame, ~w=1, ~h=1)
    inks(painter, context, ~frame, ~w=1, ~h=1)
    baresMargin(painter, context, ~frame, ~w=1, ~h=1)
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
    painter.looked = painter.looked + 1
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
/** The device took the GPU away. Most times it gives it back at once. Else the person reads it,
 * as the paper shows nothing. */
let rec saysLost = (painter: t) =>
  setTimeout(() =>
    if painter.pad.shoots != None && Gl.isContextLost(painter.gl) {
      painter.pad.notice = Some("The device gives the pen no graphics. Close the app or the tab, and open it again.")
      saysLost(painter)
    }
  , 3000)->ignore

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
      stirred: true,
      looked: 0,
      stops: [],
      ground: [1., 1., 1.],
      drawn: 0,
      sample: None,
      reading: false,
      again: false,
    }
    readsTheme(painter)
    setsUp(painter)
    syncsStrokes(painter)
    pad.shoots = Some(shot => shoots(painter, shot))
    pad.rasters = Some((~x, ~y, ~columns, ~rows, ~only, ~alone, ~fresh) => rasters(painter, ~x, ~y, ~columns, ~rows, ~only, ~alone, ~fresh))
    pad.frames = Some(frame)
    pad.samples = Some((at, ~exact) => samples(painter, at, ~exact))
    let dark = () => Canvas.setClass(host, "scribble__ink--dark", pad.theme == "dark")
    dark()
    painter.stops = [
      Tilia.watch(() => (pad.strokes, pad.placed, pad.settings), _ => syncsStrokes(painter)),
      Tilia.watch(() => (pad.theme, pad.tokens, pad.paperTokens), _ => {
        dark()
        readsGround(painter)
        syncsStrokes(painter, ~recolors=true)
      }),
      Tilia.watch(() => (pad.live, pad.points, pad.tail, pad.theme, pad.tokens, pad.paperTokens, pad.settings), _ => {
        // A stroke the pen writes now keeps the times of its points.
        pad.live->Option.forEach(live => painter.ribbons.fresh->Set.add(live.id))
        Ribbons.lives(
          painter.live,
          vectorIn(pad),
          ~tail=pad.tail,
          ~looks=looks(pad),
          ~normal=pad.settings.normal,
          ~seed=Ribbons.nextRow(painter.ribbons),
        )
        painter.context->Option.forEach(context => context.fx.stale = true)
        asks(painter)
      }),
      Tilia.watch(() => (pad.effect, pad.host, pad.playing), _ => asks(painter)),
      Tilia.watch(() => pad.paintsWith, kind =>
        switch (kind, painter.context->Option.flatMap(context => context.tips)) {
        | (Some(kind), Some(tips)) => tips.warms(kind)
        | _ => ()
        }
      ),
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
      Tilia.watch(() => (pad.backdrop, pad.glaze, pad.page, pad.pages, pad.wetted, pad.canvas), _ => asks(painter)),
      Tilia.watch(() => (pad.view, pad.hand, pad.moved, pad.selection, pad.links), _ => asks(painter)),
      Canvas.resizes(host, () => resizes(painter)),
      // The app may set the page's theme after the pad heard of it.
      Canvas.themeChanges(() => readsTheme(painter)),
      listens(canvas, "webglcontextlost", () => saysLost(painter)),
      listens(canvas, "webglcontextrestored", () => {
        setsUp(painter)
        draws(painter)
      }),
    ]
    // Safari gives a context that is lost from its start, after its GPU process fell. The pen
    // waits for the GPU then. Before, it threw, and the whole page went (Anna, 2027-01-02).
    if Gl.isContextLost(gl) {
      saysLost(painter)
    }
    painter
  })

let dispose = (painter: t) => {
  // The paint comes back to the CPU before the context goes. The paint of the
  // brush in hand goes into the wet paper first, at once.
  let {pad} = painter
  if pad.box.kept.tips != None {
    pad.frames = None
    pad.flattens(() => ())
    pad.forgets()
    pad.box.kept.tips = None
  }
  Wet.leaves(painter.pad.paper)
  painter.pad.shoots = None
  painter.pad.rasters = None
  painter.pad.frames = None
  painter.pad.samples = None
  painter.stops->Array.forEach(stop => stop())
  painter.context->Option.forEach(context => {
    freesLayer(painter.gl, context.layer)
    stopsRest(context.mixing)
    context.probe->Option.forEach(probe => probe.frees())
  })
  Gl.releases(painter.gl)
  Canvas.setWidth(painter.canvas, 1)
  Canvas.setHeight(painter.canvas, 1)
}
