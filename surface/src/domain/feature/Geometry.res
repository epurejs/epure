open Model

/** The distance from a point to a rect: 0 inside it or on its edge. */
let distance = (p: point, r: rect) => {
  let dx = Math.max(Math.max(r.x -. p.x, 0.), p.x -. (r.x +. r.width))
  let dy = Math.max(Math.max(r.y -. p.y, 0.), p.y -. (r.y +. r.height))
  Math.sqrt(dx *. dx +. dy *. dy)
}

/** The rect around the points: an empty rect at 0 when there are none. */
let bounds = (points: array<point>): rect =>
  switch points[0] {
  | None => {x: 0., y: 0., width: 0., height: 0.}
  | Some(first) =>
    let (left, top, right, bottom) =
      points->Array.reduce((first.x, first.y, first.x, first.y), (
        (left, top, right, bottom),
        p,
      ) => (Math.min(left, p.x), Math.min(top, p.y), Math.max(right, p.x), Math.max(bottom, p.y)))
    {x: left, y: top, width: right -. left, height: bottom -. top}
  }

/** Whether two rects meet, edges included. */
let meets = (a: rect, b: rect) =>
  a.x <= b.x +. b.width && b.x <= a.x +. a.width && a.y <= b.y +. b.height && b.y <= a.y +. a.height
