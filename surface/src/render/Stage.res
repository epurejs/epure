// What a game shows, on the GPU: the holes in the content, the pictures of the
// places that act, and their grains. The painter takes the pictures, and
// calls this between the ground and the content.

/** Where a frame looks: the point at its top left corner, the pixels for one
 * unit, and its size in pixels. */
type frame = {x: float, y: float, k: float, w: float, h: float}

/** The picture of a place: its size in units and in pixels. */
type picture = {
  texture: Gl.texture,
  width: float,
  height: float,
  k: float,
  w: int,
  h: int,
  /** The version of its actor. */
  version: int,
  mutable full: option<Game.full>,
}

type program = {program: Gl.program, at: string => Gl.location}

/** A small texture that the glow is drawn in. */
type sheet = {texture: Gl.texture, target: Gl.framebuffer}

type t = {
  holes: program,
  bodies: program,
  grains: program,
  blur: program,
  halo: program,
  /** Two sheets, and their size: the blur goes from one to the other. */
  mutable sheets: option<(sheet, sheet, int, int)>,
  /** The glow of this frame is in the first sheet. */
  mutable glows: bool,
  vao: Gl.vao,
  buffer: Gl.buffer,
  empty: Gl.vao,
  pictures: Map.t<string, picture>,
  mutable data: Float32Array.t,
}

/** The bit of the stencil that marks a hole. The paint areas use the others. */
let hole = 128

/** The longest side of a picture, in pixels. */
let longest = 2048.

/** The grains of a break, and how long they show, in seconds. */
let grains = 260
let lasting = 1.5

let floats = 5

@send external copies: (Float32Array.t, Float32Array.t) => unit = "set"

let holeVertex = `#version 300 es
precision highp float;
uniform vec4 u_rect;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec2 clip = (u_rect.xy + corner * u_rect.zw - u_origin) * u_k / u_size * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, 0.0, 1.0);
}`

let holeFragment = `#version 300 es
precision mediump float;
out vec4 color;
void main() {
  color = vec4(0.0);
}`

let bodyVertex = `#version 300 es
precision highp float;
in vec2 a_at;
in vec2 a_uv;
in float a_alpha;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
out vec2 v_uv;
out float v_alpha;
void main() {
  vec2 clip = (a_at - u_origin) * u_k / u_size * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, 0.0, 1.0);
  v_uv = a_uv;
  v_alpha = a_alpha;
}`

/** The cracks run between the cells of a Voronoi pattern. They get longer,
 * then wider, as the crack goes from 0 to 1. */
let bodyFragment = `#version 300 es
precision highp float;
uniform sampler2D u_picture;
uniform vec2 u_place;
uniform float u_crack;
// The color of the look, and 1 when there is one. With a glow, only the
// shape is drawn, in that color.
uniform vec4 u_color;
uniform float u_glow;
in vec2 v_uv;
in float v_alpha;
out vec4 color;
vec2 hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.xx + q.yz) * q.zy);
}
float cracked(vec2 at) {
  vec2 cell = floor(at);
  float first = 9.0;
  float second = 9.0;
  vec2 owner = cell;
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 one = cell + vec2(float(x), float(y));
      float far = distance(at, one + hash(one));
      if (far < first) {
        second = first;
        first = far;
        owner = one;
      } else if (far < second) {
        second = far;
      }
    }
  }
  float open = smoothstep(0.0, 0.5, u_crack - hash(owner + 7.0).x * 0.5);
  float wide = open * (0.03 + 0.08 * u_crack);
  return open > 0.0 ? smoothstep(wide * 0.4, wide, second - first) : 1.0;
}
void main() {
  color = texture(u_picture, vec2(v_uv.x, 1.0 - v_uv.y)) * v_alpha;
  if (u_crack > 0.0) {
    float size = max(min(u_place.x, u_place.y) / 3.5, 1.0);
    color *= cracked(v_uv * u_place / size + 11.0);
  }
  // Black and gray ink take the color, and white stays white.
  if (u_color.a > 0.0) {
    float light = dot(color.rgb, vec3(0.299, 0.587, 0.114)) / max(color.a, 0.001);
    light = light * light * light * color.a;
    vec3 taken = u_color.rgb * (color.a - light) + vec3(light);
    // Ink that has a color of its own keeps it.
    float own = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
    taken = mix(taken, color.rgb, smoothstep(0.12, 0.35, own / max(color.a, 0.001)));
    color.rgb = u_glow > 0.0 ? u_color.rgb * color.a : taken;
  }
  if (u_glow > 0.0) color *= u_glow;
}`

let wholeVertex = `#version 300 es
out vec2 v_uv;
void main() {
  vec2 corner = vec2(float((gl_VertexID & 1) * 4 - 1), float((gl_VertexID >> 1) * 4 - 1));
  gl_Position = vec4(corner, 0.0, 1.0);
  v_uv = corner * 0.5 + 0.5;
}`

let blurFragment = `#version 300 es
precision mediump float;
uniform sampler2D u_picture;
uniform vec2 u_step;
in vec2 v_uv;
out vec4 color;
void main() {
  color = texture(u_picture, v_uv) * 0.1964825501511404;
  color += (texture(u_picture, v_uv + u_step * 1.411764705882353) + texture(u_picture, v_uv - u_step * 1.411764705882353)) * 0.2969069646728344;
  color += (texture(u_picture, v_uv + u_step * 3.2941176470588234) + texture(u_picture, v_uv - u_step * 3.2941176470588234)) * 0.09447039785044732;
  color += (texture(u_picture, v_uv + u_step * 5.176470588235294) + texture(u_picture, v_uv - u_step * 5.176470588235294)) * 0.010381362401148057;
}`

/** Thin ink glows too: a little of it already gives much of the halo. */
let haloFragment = `#version 300 es
precision mediump float;
uniform sampler2D u_picture;
uniform float u_most;
in vec2 v_uv;
out vec4 color;
void main() {
  vec4 seen = texture(u_picture, v_uv);
  float alpha = (1.0 - exp(-4.0 * seen.a)) * u_most;
  color = vec4(seen.a > 0.002 ? seen.rgb / seen.a * alpha : vec3(0.0), alpha);
}`

/** A grain starts at a point of the place, with the color of its picture
 * there, and only falls: it hits nothing. */
let grainVertex = `#version 300 es
precision highp float;
uniform sampler2D u_picture;
uniform vec4 u_rect;
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
uniform vec2 u_from;
uniform vec2 u_pull;
uniform float u_force;
uniform float u_seed;
uniform float u_age;
uniform float u_grain;
out vec4 v_color;
float hash(float n) {
  return fract(sin(n * 12.9898 + u_seed * 78.233) * 43758.5453);
}
void main() {
  float id = float(gl_InstanceID) + 1.0;
  vec2 uv = vec2(hash(id), hash(id + 0.31));
  vec2 start = u_rect.xy + uv * u_rect.zw;
  vec4 seen = textureLod(u_picture, vec2(uv.x, 1.0 - uv.y), 1.0);
  vec2 away = start - u_from;
  float turn = atan(away.y, away.x) + (hash(id + 0.57) - 0.5) * 1.6;
  float speed = u_force * (0.2 + 1.2 * hash(id + 0.73));
  float slow = (1.0 - exp(-1.5 * u_age)) / 1.5;
  vec2 at = start + vec2(cos(turn), sin(turn)) * speed * slow + u_pull * u_age * u_age * 0.35;
  float left = 1.0 - u_age / (0.6 + 0.9 * hash(id + 0.91));
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) - 0.5;
  vec2 pixel = (at - u_origin) * u_k + corner * u_grain * (0.5 + hash(id + 0.17));
  vec2 clip = pixel / u_size * 2.0 - 1.0;
  gl_Position = seen.a > 0.15 && left > 0.0 ? vec4(clip.x, -clip.y, 0.0, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
  v_color = seen * clamp(left * 2.0, 0.0, 1.0);
}`

let grainFragment = `#version 300 es
precision mediump float;
in vec4 v_color;
out vec4 color;
void main() {
  color = v_color;
}`

let make = (gl: Gl.t): t => {
  let compiled = (~vertex, ~fragment, ~attributes=[]) => {
    let program = Gl.program(gl, ~vertex, ~fragment, ~attributes)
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
    {program, at}
  }
  let vao = Gl.createVertexArray(gl)
  let buffer = Gl.createBuffer(gl)
  Gl.bindVertexArray(gl, vao)
  Gl.bindBuffer(gl, Gl.arrayBuffer, buffer)
  let stride = floats * 4
  [(2, 0), (2, 8), (1, 16)]->Array.forEachWithIndex(((size, offset), index) => {
    Gl.enableAttrib(gl, index)
    Gl.attribPointer(gl, index, size, Gl.float, false, stride, offset)
  })
  {
    holes: compiled(~vertex=holeVertex, ~fragment=holeFragment),
    bodies: compiled(~vertex=bodyVertex, ~fragment=bodyFragment, ~attributes=["a_at", "a_uv", "a_alpha"]),
    grains: compiled(~vertex=grainVertex, ~fragment=grainFragment),
    blur: compiled(~vertex=wholeVertex, ~fragment=blurFragment),
    halo: compiled(~vertex=wholeVertex, ~fragment=haloFragment),
    sheets: None,
    glows: false,
    vao,
    buffer,
    empty: Gl.createVertexArray(gl),
    pictures: Map.make(),
    data: Float32Array.fromLength(0),
  }
}

let uses = (gl: Gl.t, {program, at}: program, frame: frame) => {
  Gl.useProgram(gl, program)
  Gl.uniform2f(gl, at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, at("u_k"), frame.k)
  Gl.uniform2f(gl, at("u_size"), frame.w, frame.h)
}

/** Marks the holes in the stencil. What is drawn after `masks` leaves them
 * out. */
let digs = (gl: Gl.t, stage: t, rects: array<Model.rect>, frame: frame) =>
  if rects != [] {
    uses(gl, stage.holes, frame)
    Gl.disable(gl, Gl.depthTest)
    Gl.enable(gl, Gl.stencilTest)
    Gl.colorMask(gl, false, false, false, false)
    Gl.stencilMask(gl, hole)
    Gl.stencilFunc(gl, Gl.always, hole, 255)
    Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.replace)
    Gl.bindVertexArray(gl, stage.empty)
    rects->Array.forEach(({x, y, width, height}) => {
      Gl.uniform4f(gl, stage.holes.at("u_rect"), x, y, width, height)
      Gl.drawArrays(gl, Gl.triangleStrip, 0, 4)
    })
    Gl.stencilMask(gl, 255)
    Gl.colorMask(gl, true, true, true, true)
    Gl.disable(gl, Gl.stencilTest)
  }

/** The next draws leave the holes out, or draw everywhere. */
let masks = (gl: Gl.t, holed) =>
  if holed {
    Gl.enable(gl, Gl.stencilTest)
    Gl.stencilFunc(gl, Gl.equal, 0, hole)
    Gl.stencilOp(gl, Gl.keep, Gl.keep, Gl.keep)
  } else {
    Gl.disable(gl, Gl.stencilTest)
  }

let drops = (gl: Gl.t, stage: t, key) =>
  stage.pictures
  ->Map.get(key)
  ->Option.forEach(picture => {
    Gl.deleteTexture(gl, picture.texture)
    ignore(stage.pictures->Map.delete(key))
  })

/** The pictures of the places that act no more go. */
let keeps = (gl: Gl.t, stage: t, keys: string => bool) =>
  stage.pictures
  ->Map.keys
  ->Array.fromIterator
  ->Array.forEach(key =>
    if !keys(key) {
      drops(gl, stage, key)
    }
  )

let fullOf = (gl: Gl.t, picture: picture) =>
  switch picture.full {
  | Some(full) => full
  | None => {
      let full = Gl.shown(gl, picture.texture, picture.w, picture.h)
      picture.full = Some(full)
      full
    }
  }

/** A still place whose size changed, or that the view now shows much larger,
 * needs a new picture. */
let stale = (picture: picture, actor: Game.actor, ~k) =>
  picture.version != actor.version ||
  actor.act == Still &&
    (Math.abs(picture.width -. actor.rect.width) > 0.01 ||
    Math.abs(picture.height -. actor.rect.height) > 0.01 ||
    (k > picture.k *. 1.5 && Math.max(actor.rect.width, actor.rect.height) *. picture.k < longest *. 0.9))

/** "#rrggbb" as red, green and blue from 0 to 1. */
let rgb = (color: string) => {
  let at = start =>
    Int.fromString(color->String.slice(~start, ~end=start + 2), ~radix=16)->Option.getOr(0)->Int.toFloat /. 255.
  (at(1), at(3), at(5))
}

/** The pixels of the screen for one of a sheet, on each side. */
let coarse = 4

let sheetsOf = (gl: Gl.t, stage: t, frame: frame) => {
  let size = long => Math.Int.max(1, Float.toInt(long) / coarse)
  let (w, h) = (size(frame.w), size(frame.h))
  switch stage.sheets {
  | Some((a, b, wide, high)) if wide == w && high == h => (a, b, w, h)
  | before => {
      before->Option.forEach(((a, b, _, _)) =>
        [a, b]->Array.forEach(({texture, target}) => {
          Gl.deleteFramebuffer(gl, target)
          Gl.deleteTexture(gl, texture)
        })
      )
      let make = () => {
        let texture = Gl.createTexture(gl)
        Gl.bindTexture(gl, Gl.texture2d, texture)
        Gl.texImageEmpty(gl, w, h)
        Gl.texParameteri(gl, Gl.texture2d, Gl.minFilter, Gl.linear)
        Gl.texParameteri(gl, Gl.texture2d, Gl.magFilter, Gl.linear)
        Gl.texParameteri(gl, Gl.texture2d, Gl.wrapS, Gl.clampToEdge)
        Gl.texParameteri(gl, Gl.texture2d, Gl.wrapT, Gl.clampToEdge)
        let target = Gl.createFramebuffer(gl)
        Gl.bindFramebuffer(gl, Gl.framebuffer, Nullable.make(target))
        Gl.framebufferTexture2D(gl, texture)
        {texture, target}
      }
      let sheets = (make(), make(), w, h)
      stage.sheets = Some(sheets)
      sheets
    }
  }
}

/** The places that act, with their looks, then the grains of the new breaks.
 * With `glowing`, only the shapes of those that glow. */
let bodies = (gl: Gl.t, stage: t, game: Game.t, frame: frame, ~ratio, ~glowing) => {
  let actors =
    Game.acting(game)->Array.filter(({look}) => !glowing || look.glow->Option.getOr(0.) > 0.)
  Gl.disable(gl, Gl.depthTest)
  Gl.disable(gl, Gl.stencilTest)
  Gl.enable(gl, Gl.blend)
  Gl.blendFunc(gl, Gl.one, Gl.oneMinusSrcAlpha)
  Gl.activeTexture(gl, Gl.textureUnit0)
  uses(gl, stage.bodies, frame)
  Gl.uniform1i(gl, stage.bodies.at("u_picture"), 0)

  // The corners of all the places, in one buffer.
  let count = ref(0)
  let corner = (x, y, u, v, a) => {
    let from = count.contents * floats
    if from + floats > TypedArray.length(stage.data) {
      let more = Float32Array.fromLength(Math.Int.max(4096, TypedArray.length(stage.data) * 2))
      more->copies(stage.data)
      stage.data = more
    }
    let data = stage.data
    data->TypedArray.set(from, x)
    data->TypedArray.set(from + 1, y)
    data->TypedArray.set(from + 2, u)
    data->TypedArray.set(from + 3, v)
    data->TypedArray.set(from + 4, a)
    count := count.contents + 1
  }
  let parts = actors->Array.filterMap(actor =>
    stage.pictures
    ->Map.get(actor.key)
    ->Option.map(picture => {
      let first = count.contents
      Game.draws(game, actor, corner)
      (actor, picture, first, count.contents - first)
    })
  )
  if count.contents > 0 {
    Gl.bindVertexArray(gl, stage.vao)
    Gl.bindBuffer(gl, Gl.arrayBuffer, stage.buffer)
    Gl.bufferSize(gl, Gl.arrayBuffer, count.contents * floats * 4, Gl.dynamicDraw)
    Gl.bufferSubData(gl, Gl.arrayBuffer, 0, stage.data, 0, count.contents * floats)
    parts->Array.forEach(((actor, picture, first, corners)) =>
      if corners > 0 {
        Gl.bindTexture(gl, Gl.texture2d, picture.texture)
        Gl.uniform2f(gl, stage.bodies.at("u_place"), picture.width, picture.height)
        // The pieces of a break have their own edges.
        let crack = actor.burst == None ? actor.look.crack->Option.getOr(0.) : 0.
        Gl.uniform1f(gl, stage.bodies.at("u_crack"), crack)
        let (r, g, b) = actor.look.color->Option.mapOr((0., 0., 0.), rgb)
        Gl.uniform4f(gl, stage.bodies.at("u_color"), r, g, b, actor.look.color == None ? 0. : 1.)
        Gl.uniform1f(gl, stage.bodies.at("u_glow"), glowing ? actor.look.glow->Option.getOr(0.) : 0.)
        Gl.drawArrays(gl, Gl.triangles, first, corners)
      }
    )
  }
  let fresh = parts->Array.filterMap(((actor, picture, _, _)) =>
    switch actor.burst {
    | Some(burst) if !glowing && game.now -. burst.at < lasting => Some((actor, picture, burst))
    | _ => None
    }
  )
  if fresh != [] {
    let {at} = stage.grains
    uses(gl, stage.grains, frame)
    Gl.uniform1i(gl, at("u_picture"), 0)
    Gl.bindVertexArray(gl, stage.empty)
    let pull = game.pull()
    Gl.uniform2f(gl, at("u_pull"), pull.x, pull.y)
    Gl.uniform1f(gl, at("u_grain"), 2.2 *. ratio)
    fresh->Array.forEach((({rect}, picture, burst)) => {
      Gl.bindTexture(gl, Gl.texture2d, picture.texture)
      Gl.uniform4f(gl, at("u_rect"), rect.x, rect.y, rect.width, rect.height)
      Gl.uniform2f(gl, at("u_from"), burst.from.x, burst.from.y)
      Gl.uniform1f(gl, at("u_force"), burst.force)
      Gl.uniform1f(gl, at("u_seed"), Int.toFloat(mod(burst.seed, 1000)) /. 1000.)
      Gl.uniform1f(gl, at("u_age"), game.now -. burst.at)
      Gl.drawArraysInstanced(gl, Gl.triangleStrip, 0, 4, grains)
    })
  }
}

/** The glow of this frame, in a small sheet: the shapes that glow, blurred four
 * times. It comes before the frame, so the screen is the target only once. */
let glows = (gl: Gl.t, stage: t, game: Game.t, frame: frame, ~ratio) => {
  stage.glows = Game.acting(game)->Array.some(({look}) => look.glow->Option.getOr(0.) > 0.)
  if stage.glows {
    let (a, b, w, h) = sheetsOf(gl, stage, frame)
    let into = ({target}: sheet) => Gl.bindFramebuffer(gl, Gl.framebuffer, Nullable.make(target))
    Gl.viewport(gl, 0, 0, w, h)
    into(a)
    Gl.clearColor(gl, 0., 0., 0., 0.)
    Gl.clear(gl, Gl.colorBit)
    bodies(gl, stage, game, frame, ~ratio, ~glowing=true)
    Gl.disable(gl, Gl.blend)
    Gl.useProgram(gl, stage.blur.program)
    Gl.uniform1i(gl, stage.blur.at("u_picture"), 0)
    Gl.bindVertexArray(gl, stage.empty)
    let blurs = (from: sheet, to, x, y) => {
      into(to)
      Gl.bindTexture(gl, Gl.texture2d, from.texture)
      Gl.uniform2f(gl, stage.blur.at("u_step"), x /. Int.toFloat(w), y /. Int.toFloat(h))
      Gl.drawArrays(gl, Gl.triangles, 0, 3)
    }
    // A narrow blur, then a wide one.
    [0.6 *. ratio, 1.3 *. ratio]->Array.forEach(far => {
      blurs(a, b, far, 0.)
      blurs(b, a, 0., far)
    })
    Gl.bindFramebuffer(gl, Gl.framebuffer, Nullable.null)
  }
}

/** The halo under the places, then the places. On a light page, light that is
 * added does not show: the halo is then a pale color over the paper. */
let draws = (gl: Gl.t, stage: t, game: Game.t, frame: frame, ~ratio, ~dark) => {
  switch stage.sheets {
  | Some((sheet, _, _, _)) if stage.glows => {
      Gl.useProgram(gl, stage.halo.program)
      Gl.uniform1i(gl, stage.halo.at("u_picture"), 0)
      Gl.uniform1f(gl, stage.halo.at("u_most"), dark ? 0.9 : 0.6)
      Gl.disable(gl, Gl.depthTest)
      Gl.disable(gl, Gl.stencilTest)
      Gl.enable(gl, Gl.blend)
      Gl.blendFunc(gl, Gl.one, dark ? Gl.one : Gl.oneMinusSrcAlpha)
      Gl.activeTexture(gl, Gl.textureUnit0)
      Gl.bindTexture(gl, Gl.texture2d, sheet.texture)
      Gl.bindVertexArray(gl, stage.empty)
      Gl.drawArrays(gl, Gl.triangles, 0, 3)
    }
  | _ => ()
  }
  bodies(gl, stage, game, frame, ~ratio, ~glowing=false)
}
