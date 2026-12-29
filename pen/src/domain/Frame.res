// The frame of a preview: the part of the drawing that a small picture shows.
// The drawing is first a small map: for each spot, how much paint it has and
// how much happens there. A rule then tries every frame and keeps the best.

/** `Close` shows the place where the most happens. `Fill` keeps the most of
 * the drawing with the least empty paper. `Whole` keeps all the drawing, less
 * its stray touches. `Box` is a frame that a person or a host chose, in pad
 * units. On a turned drawing, a frame is turned by the same angle around its own
 * middle (Anna, 2026-12-29): with no angle, it still shows the same place. */
type t = Close | Fill | Whole | Box(Ink.bounds)

/** The longest side of the map, in spots. */
let long = 128

/** The shapes that a frame may take, wide over high. */
let shapes = [3. /. 4., 1., 4. /. 3., 3. /. 2., 16. /. 9.]

/** A patch of paint with less than this share of the drawing is a stray
 * touch: the frame does not count it. */
let stray = 0.01

/** With less paint than this in its best frame, a drawing is several small
 * ones: `Fill` then frames the one where the most happens. */
let loose = 0.6

/** `Whole` keeps this share of the drawing at least. */
let whole = 0.985

type map = {
  w: int,
  h: int,
  /** How much happens in each spot, with no stray touch. */
  interest: array<float>,
  /** The same, in the busiest patch alone. */
  alone: array<float>,
  /** The room that the drawing takes: its paint, and the small gaps between
   * its lines. */
  room: array<float>,
  /** The corner of the map, and the side of a spot, in pad units. */
  left: float,
  top: float,
  spot: float,
  /** How far the picture of the map was turned, in radians: `left` and `top` are
   * then on the drawing turned around (0,0). */
  angle: float,
}

/** The box around a box of the drawing, on the drawing turned around (0,0). */
let turnedBox = (box: Ink.bounds, ~angle) => Gesture.View.boxOn({x: 0., y: 0., zoom: 1., angle}, box)

/** A box on the drawing turned around (0,0), as a frame. */
let ofTurned = (box: Ink.bounds, ~angle): Ink.bounds =>
  if angle == 0. {
    box
  } else {
    let middle: Gesture.spot = {x: (box.left +. box.right) /. 2., y: (box.top +. box.bottom) /. 2.}
    let {x, y} = Gesture.View.turned(middle, -.angle)
    let (w, h) = ((box.right -. box.left) /. 2., (box.bottom -. box.top) /. 2.)
    {left: x -. w, top: y -. h, right: x +. w, bottom: y +. h}
  }

/** The point of the drawing at the top left corner of a frame. */
let cornerOf = ({left, top, right, bottom}: Ink.bounds, ~angle): Gesture.spot => {
  let way = Gesture.View.turned({x: (left -. right) /. 2., y: (top -. bottom) /. 2.}, -.angle)
  {x: (left +. right) /. 2. +. way.x, y: (top +. bottom) /. 2. +. way.y}
}

let get = (values: array<float>, index) => values->Array.getUnsafe(index)

/** The sum over any rectangle of a map, in four reads. */
let sums = (values: array<float>, w, h) => {
  let table = Array.make(~length=(w + 1) * (h + 1), 0.)
  for y in 0 to h - 1 {
    let row = ref(0.)
    for x in 0 to w - 1 {
      row := row.contents +. values->get(y * w + x)
      table->Array.setUnsafe((y + 1) * (w + 1) + x + 1, table->get(y * (w + 1) + x + 1) +. row.contents)
    }
  }
  let at = (x, y) =>
    table->get(Math.Int.max(0, Math.Int.min(h, y)) * (w + 1) + Math.Int.max(0, Math.Int.min(w, x)))
  (x, y, a, b) => at(x + a, y + b) -. at(x, y + b) -. at(x + a, y) +. at(x, y)
}

let linear = Array.fromInitializer(~length=256, Color.toLinear)

/** The map of a picture of the drawing: RGBA bytes on the color `paper`, with
 * `scale` pixels for a pad unit and its corner at (`left`, `top`). */
let mapOf = (bytes: Uint8Array.t, ~width, ~height, ~paper: (int, int, int), ~left, ~top, ~scale, ~angle=0.): map => {
  let per = Math.max(1., Int.toFloat(Math.Int.max(width, height)) /. Int.toFloat(long))
  let spots = pixels => Math.ceil(Int.toFloat(pixels) /. per)->Float.toInt
  let (w, h) = (spots(width), spots(height))
  let cover = Array.make(~length=w * h, 0.)
  let detail = Array.make(~length=w * h, 0.)
  let adds = (values, index, more) => values->Array.setUnsafe(index, values->get(index) +. more)
  let byte = index => bytes->Wet.byte(index)
  let lights = Array.fromInitializer(~length=width * height, index =>
    Math.cbrt(
      0.2126 *. linear->get(byte(4 * index)) +.
      0.7152 *. linear->get(byte(4 * index + 1)) +.
      0.0722 *. linear->get(byte(4 * index + 2)),
    )
  )
  let (red, green, blue) = paper
  let one = 1. /. (per *. per)
  let toSpot = pixel => Math.floor(Int.toFloat(pixel) /. per)->Float.toInt
  for y in 0 to height - 1 {
    let row = toSpot(y) * w
    for x in 0 to width - 1 {
      let index = y * width + x
      let at = 4 * index
      let spot = row + toSpot(x)
      let far = (k, value) => Math.Int.abs(byte(at + k) - value)
      if far(0, red) + far(1, green) + far(2, blue) > 24 {
        cover->adds(spot, one)
      }
      if x > 0 && y > 0 {
        let step = (k) => Int.toFloat(Math.Int.abs(byte(at + k) - byte(at - 4 + k))) /. 1530.
        let light = lights->get(index)
        let change =
          Math.abs(light -. lights->get(index - 1)) +.
          Math.abs(light -. lights->get(index - width)) +.
          step(0) +.
          step(1) +.
          step(2)
        detail->adds(spot, Math.min(0.5, change) *. one)
      }
    }
  }
  // The busiest spots count as one: a scribble does not hide the rest.
  let busy = detail->Array.filter(value => value > 0.002)->Array.toSorted((a, b) => a -. b)
  let most = busy[Math.floor(Int.toFloat(busy->Array.length) *. 0.85)->Float.toInt]->Option.getOr(1.)
  let interest = cover->Array.mapWithIndex((value, index) =>
    Math.min(1., value *. 2.) *. (0.3 +. 0.7 *. Math.min(1., detail->get(index) /. most))
  )
  // Patches of paint, with small gaps closed: the stray ones go.
  let all = interest->Array.reduce(0., (sum, value) => sum +. value)
  let seen = Array.make(~length=w * h, false)
  let kept = Array.make(~length=w * h, 0.)
  let heaviest = ref((0., []))
  for start in 0 to w * h - 1 {
    if cover->get(start) > 0.02 && !(seen->Array.getUnsafe(start)) {
      let patch = [start]
      seen->Array.setUnsafe(start, true)
      let weight = ref(0.)
      let next = ref(0)
      while next.contents < patch->Array.length {
        let spot = patch->Array.getUnsafe(next.contents)
        next := next.contents + 1
        weight := weight.contents +. interest->get(spot)
        let (x, y) = (mod(spot, w), spot / w)
        for v in Math.Int.max(0, y - 2) to Math.Int.min(h - 1, y + 2) {
          for u in Math.Int.max(0, x - 2) to Math.Int.min(w - 1, x + 2) {
            let near = v * w + u
            if cover->get(near) > 0.02 && !(seen->Array.getUnsafe(near)) {
              seen->Array.setUnsafe(near, true)
              patch->Array.push(near)
            }
          }
        }
      }
      if weight.contents >= stray *. all {
        patch->Array.forEach(spot => kept->Array.setUnsafe(spot, interest->get(spot)))
        if weight.contents > Pair.first(heaviest.contents) {
          heaviest := (weight.contents, patch)
        }
      }
    }
  }
  let near = sums(cover, w, h)
  let room = cover->Array.mapWithIndex((value, index) =>
    Math.min(1., Math.max(value, near(mod(index, w) - 2, index / w - 2, 5, 5) /. 5.))
  )
  let alone = Array.make(~length=w * h, 0.)
  Pair.second(heaviest.contents)->Array.forEach(spot => alone->Array.setUnsafe(spot, kept->get(spot)))
  {w, h, interest: kept, alone, room, left, top, spot: per /. scale, angle}
}

/** What a rule reads of a frame: the share of the drawing in it, the share of
 * the frame with paint, how much happens in each of its spots, and the share
 * of its border that crosses paint. */
type look = {kept: float, full: float, dense: float, cut: float}

let wholeScore = ({kept, full}) => kept < whole ? kept -. 2. : full
let fillScore = ({kept, full, cut}) => kept *. full *. (1. -. 0.15 *. cut)
let closeScore = ({kept, full, dense}) => dense *. Math.sqrt(kept) *. full

/** The best frame of these spots, in spots, with the share of it that has
 * paint. None for a drawing with nothing. */
let search = (map: map, interest, score, ~narrow) => {
  let {w, h} = map
  let kept = sums(interest, w, h)
  let room = sums(map.room, w, h)
  let all = kept(0, 0, w, h)
  let best = ref(None)
  // A frame may go out of the drawing by this much.
  let beyond = 6
  let places = (side, length) =>
    if side >= length {
      [Math.round(Int.toFloat(length - side) /. 2.)->Float.toInt]
    } else {
      []
    }
  let widest = Int.toFloat(w)
  if all > 0. {
    shapes->Array.forEach(shape => {
      let wide = ref(Math.max(widest, Int.toFloat(h) *. shape) *. 1.05)
      while wide.contents >= Math.min(narrow, widest) {
        let a = Math.round(wide.contents)->Float.toInt
        let b = Math.Int.max(1, Math.round(wide.contents /. shape)->Float.toInt)
        let step = Math.Int.max(1, Math.round(Int.toFloat(a) /. 40.)->Float.toInt)
        let starts = (side, length) => {
          let found = places(side, length)
          if side < length {
            let at = ref(-beyond)
            while at.contents <= length - side + beyond {
              found->Array.push(at.contents)
              at := at.contents + step
            }
          }
          found
        }
        let xs = starts(a, w)
        let area = Int.toFloat(a * b)
        starts(b, h)->Array.forEach(y =>
          xs->Array.forEach(x => {
            let held = kept(x, y, a, b)
            if held > 0. {
              let border = room(x, y, a, 1) +. room(x, y + b - 1, a, 1) +. room(x, y, 1, b) +. room(x + a - 1, y, 1, b)
              let full = room(x, y, a, b) /. area
              let value = score({kept: held /. all, full, dense: held /. area, cut: border /. Int.toFloat(2 * (a + b))})
              switch best.contents {
              | Some((most, _, _)) if most >= value => ()
              | _ => best := Some((value, full, (x, y, a, b)))
              }
            }
          })
        )
        wide := wide.contents /. 1.07
      }
    })
  }
  best.contents->Option.map(((_, full, box)) => (full, box))
}

/** The frame of a drawing, in pad units. It is never narrower than `narrow`
 * units, unless the drawing is, so the preview is not blurred. */
let choose = (map: map, frame: t, ~narrow): option<Ink.bounds> => {
  let narrow = narrow /. map.spot
  let found = switch frame {
  | Box(_) => None
  | Close => search(map, map.interest, closeScore, ~narrow)
  | Whole => search(map, map.interest, wholeScore, ~narrow)
  | Fill =>
    switch search(map, map.interest, fillScore, ~narrow) {
    | Some((full, _)) if full < loose => search(map, map.alone, fillScore, ~narrow)
    | found => found
    }
  }
  switch (frame, found) {
  | (Box(box), _) => Some(box)
  | (_, Some((_, (x, y, a, b)))) => {
      let left = map.left +. Int.toFloat(x) *. map.spot
      let top = map.top +. Int.toFloat(y) *. map.spot
      let box: Ink.bounds = {left, top, right: left +. Int.toFloat(a) *. map.spot, bottom: top +. Int.toFloat(b) *. map.spot}
      Some(ofTurned(box, ~angle=map.angle))
    }
  | (_, None) => None
  }
}

/** The zoom that shows a frame whole in a window, or with `fill`, the one that
 * covers the window with it. */
let zoomOf = (box: Ink.bounds, ~width, ~height, ~fill=false) => {
  let (x, y) = (width /. (box.right -. box.left), height /. (box.bottom -. box.top))
  fill ? Math.max(x, y) : Math.min(x, y)
}

/** The view that shows a frame in the middle of a window, at `zoomOf`. */
let viewOf = (box: Ink.bounds, ~width, ~height, ~angle=0., ~fill=false): Gesture.view =>
  Gesture.View.holding(
    ~pad={x: (box.left +. box.right) /. 2., y: (box.top +. box.bottom) /. 2.},
    ~at={x: width /. 2., y: height /. 2.},
    ~zoom=zoomOf(box, ~width, ~height, ~fill),
    ~angle,
  )
