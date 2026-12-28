// `View` for the shaders: the one way from the plane to the clip space. A
// frame is a view at the scale of its pixels.

/** `k` is the pixels for one unit. */
type frame = {x: float, y: float, k: float, angle?: float}

let viewOf = ({x, y, k, ?angle}: frame): View.t => {x, y, zoom: k, ?angle}

/** The frame of a view on a screen of this many pixels for a CSS pixel. */
let frameOf = ({x, y, zoom, ?angle}: View.t, ~ratio): frame => {x, y, k: zoom *. ratio, ?angle}

/** `u_turn` is the cosine less 1, and the sine: a program that does not set it
 * turns nothing. */
let turning = `
uniform vec2 u_turn;
vec2 turned(vec2 way) {
  return way + u_turn.x * way + u_turn.y * vec2(-way.y, way.x);
}
vec2 unturned(vec2 way) {
  return way + u_turn.x * way + u_turn.y * vec2(way.y, -way.x);
}
`

/** A point of the plane, as a pixel from the top left corner, and in the clip
 * space. */
let glsl = `
uniform vec2 u_origin;
uniform float u_k;
uniform vec2 u_size;
${turning}
vec2 pixelOf(vec2 pad) {
  return turned(pad - u_origin) * u_k;
}
vec4 onPixel(vec2 pixel, float depth) {
  vec2 clip = pixel / u_size * 2.0 - 1.0;
  return vec4(clip.x, -clip.y, depth, 1.0);
}
vec4 placed(vec2 pad, float depth) {
  return onPixel(pixelOf(pad), depth);
}
`

let turnOf = (angle: option<float>) =>
  switch angle {
  | None => (0., 0.)
  | Some(angle) => (Math.cos(angle) -. 1., Math.sin(angle))
  }

/** Where a program draws, for a target of `w` by `h` pixels. */
let sets = (gl: Gl.t, at: string => Gl.location, frame: frame, ~w: float, ~h: float) => {
  let (cos, sin) = turnOf(frame.angle)
  Gl.uniform2f(gl, at("u_origin"), frame.x, frame.y)
  Gl.uniform1f(gl, at("u_k"), frame.k)
  Gl.uniform2f(gl, at("u_size"), w, h)
  Gl.uniform2f(gl, at("u_turn"), cos, sin)
}
