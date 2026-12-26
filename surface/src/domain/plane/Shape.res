// The shapes that the rendering reads: a spot, a point of a stroke, a box,
// a cubic curve and a line, and the zoom limits. They come from the pen's
// `Ink`, `Gesture` and `Color`, which keep their names and re-export them.

type spot = {x: float, y: float}

/** Altitude and azimuth, in radians, exist only when a brush asks for tilt, and
 * `turn` only while a brush with a shape paints: how the pen turns it. */
type point = {x: float, y: float, p: float, t?: float, altitude?: float, azimuth?: float, turn?: float}

/** One cut of a paint area: a stretch the eraser went along, and its width. */
type cut = {a: point, b: point, width: float}

// The box and the size of a stroke.

type bounds = {left: float, top: float, right: float, bottom: float}

let bounds = (points: array<point>) =>
  points->Array.reduce(
    {
      left: Float.Constants.positiveInfinity,
      top: Float.Constants.positiveInfinity,
      right: Float.Constants.negativeInfinity,
      bottom: Float.Constants.negativeInfinity,
    },
    (box, point) => {
      left: Math.min(box.left, point.x),
      top: Math.min(box.top, point.y),
      right: Math.max(box.right, point.x),
      bottom: Math.max(box.bottom, point.y),
    },
  )

/** A cubic Bézier, and the resampled points it stands for. */
type cubic = {p0: point, c1: point, c2: point, p3: point, from: int, to: int}

let bezier = (c: cubic, t: float) => {
  let u = 1. -. t
  let a = u *. u *. u
  let b = 3. *. u *. u *. t
  let d = 3. *. u *. t *. t
  let e = t *. t *. t
  {
    x: a *. c.p0.x +. b *. c.c1.x +. d *. c.c2.x +. e *. c.p3.x,
    y: a *. c.p0.y +. b *. c.c1.y +. d *. c.c2.y +. e *. c.p3.y,
    p: 1.,
  }
}

// What the file keeps of a stroke.

/** A stroke as the file keeps it: one dot, curves, or straight pieces. */
type line =
  | Single(point)
  | Bezier(array<cubic>)
  | Straight(array<point>)

let spread = (box: bounds, point: point) => {
  left: Math.min(box.left, point.x),
  top: Math.min(box.top, point.y),
  right: Math.max(box.right, point.x),
  bottom: Math.max(box.bottom, point.y),
}

let empty = {
  left: Float.Constants.positiveInfinity,
  top: Float.Constants.positiveInfinity,
  right: Float.Constants.negativeInfinity,
  bottom: Float.Constants.negativeInfinity,
}

/** The box of a line: its control points bound its curves. */
let lineBox = (line: line) =>
  switch line {
  | Single(one) => spread(empty, one)
  | Straight(points) => points->Array.reduce(empty, spread)
  | Bezier(curves) =>
    curves->Array.reduce(empty, (box, c) => box->spread(c.p0)->spread(c.c1)->spread(c.c2)->spread(c.p3))
  }

// The zoom limits.

let smallest = 0.1
let largest = 32.

// A byte of a color as "#rrggbbaa".

let channel = (text, start) =>
  Int.fromString(text->String.slice(~start, ~end=start + 2), ~radix=16)->Option.getOr(0)
