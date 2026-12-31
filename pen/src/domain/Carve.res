// The eraser on a line (Anna, 2026-12-31: "Exact"). A line keeps its curves and its widths,
// and remembers the bands of the eraser, its cuts. A cut hides what lies under it, and
// changes no other pixel: `Ribbons` draws it as a curve with no color, right before the ink
// of its line, and the depth test then keeps the ink out of it.
//
// A line is split where nothing of it shows any more: where the circle that the pen drew at
// a place lies wholly under the cuts. What goes was hidden, so the split changes no pixel
// either. An eraser thinner than the line leaves one line, until the gap is as long as the
// line is wide.
// Refused: cuts across the middle of the line, with one width for the whole line: they took
// too much where the pen pressed lightly. Refused: a path of circles that fit in what
// remains. It moved edges beside the band, and rounded fast changes of the pressure.

/** The two controls of a cubic, in the way of the path. */
type bend = {ax: float, ay: float, bx: float, by: float}

/** A place of a path. `bend` is the curve that comes to it from the place before: with none,
 * the way is straight. The radius goes straight along the `t` of the curve. */
type spot = {x: float, y: float, r: float, t?: float, bend?: bend}

/** A line as the GPU draws it: its curves, one place after the other. */
type path = array<spot>

/** A band that the eraser went over, with half its width. */
type band = {from: spot, to: spot, radius: float}

let mix = (a, b, k) => a +. (b -. a) *. k

let between = (a: spot, b: spot, k) => {
  x: mix(a.x, b.x, k),
  y: mix(a.y, b.y, k),
  r: mix(a.r, b.r, k),
  t: ?switch (a.t, b.t) {
  | (Some(a), Some(b)) => Some(mix(a, b, k))
  | (Some(t), None) | (None, Some(t)) => Some(t)
  | _ => None
  },
}

let far = (a: spot, b: spot) => Math.hypot(a.x -. b.x, a.y -. b.y)

/** The place of the nearest point of the segment, from 0 to 1. */
let placeOn = (x, y, a: spot, b: spot) => {
  let (dx, dy) = (b.x -. a.x, b.y -. a.y)
  let length = dx *. dx +. dy *. dy
  length > 0. ? Math.max(0., Math.min(1., ((x -. a.x) *. dx +. (y -. a.y) *. dy) /. length)) : 0.
}

let away = (x, y, a: spot, b: spot) => {
  let k = placeOn(x, y, a, b)
  Math.hypot(x -. mix(a.x, b.x, k), y -. mix(a.y, b.y, k))
}

/** The point at `k` of the way from a to b. */
let onWay = (a: spot, b: spot, bend: option<bend>, k) =>
  switch bend {
  | None => between(a, b, k)
  | Some({ax, ay, bx, by}) => {
      let u = 1. -. k
      let (p, q, r, s) = (u *. u *. u, 3. *. u *. u *. k, 3. *. u *. k *. k, k *. k *. k)
      {
        ...between(a, b, k),
        x: p *. a.x +. q *. ax +. r *. bx +. s *. b.x,
        y: p *. a.y +. q *. ay +. r *. by +. s *. b.y,
      }
    }
  }

/** The curve of the part of a way from `k` to `l`: the same curve. */
let partOf = (a: spot, b: spot, {ax, ay, bx, by}: bend, k, l) => {
  // The curve's polar form gives the controls of each part.
  let polar = (p, q, r, s, u, v, w) => {
    let (pq, qr, rs) = (mix(p, q, u), mix(q, r, u), mix(r, s, u))
    mix(mix(pq, qr, v), mix(qr, rs, v), w)
  }
  {
    ax: polar(a.x, ax, bx, b.x, k, k, l),
    ay: polar(a.y, ay, by, b.y, k, k, l),
    bx: polar(a.x, ax, bx, b.x, k, l, l),
    by: polar(a.y, ay, by, b.y, k, l, l),
  }
}

/** No shorter than the way. */
let longOf = (a: spot, b: spot, bend: option<bend>) =>
  switch bend {
  | None => far(a, b)
  | Some({ax, ay, bx, by}) =>
    Math.hypot(ax -. a.x, ay -. a.y) +. Math.hypot(bx -. ax, by -. ay) +. Math.hypot(b.x -. bx, b.y -. by)
  }

/** A part of a way with its curve, or none when it is straight. */
let cutWay = (a: spot, b: spot, k, l) =>
  switch b.bend {
  | None => None
  | Some(bend) => Some(k == 0. && l == 1. ? bend : partOf(a, b, bend, k, l))
  }

/** The bands that come near a way. */
let nearOf = (bands: array<band>, p: spot, q: spot) => {
  let reach = longOf(p, q, q.bend) /. 2. +. Math.max(p.r, q.r)
  let (x, y) = ((p.x +. q.x) /. 2., (p.y +. q.y) /. 2.)
  bands->Array.filter(({from, to, radius}) => away(x, y, from, to) < reach +. radius)
}

/** The ways of a path, each with the place before it. A path of one place is a dot. */
let ways = (path: path) =>
  switch path {
  | [one] => [(one, one)]
  | _ => path->Array.slice(~start=1)->Array.mapWithIndex((q, index) => (path->Array.getUnsafe(index), q))
  }

/** A band touches the ink of a path. */
let touches = (path: path, band: band) =>
  ways(path)->Array.some(((p, q)) =>
    nearOf([band], p, q) != [] && {
      let long = longOf(p, q, q.bend)
      let count = Math.Int.max(1, Math.ceil(long /. Math.max(0.1, 0.2 *. Math.max(p.r, q.r)))->Float.toInt)
      let found = ref(false)
      let k = ref(0)
      while !found.contents && k.contents <= count {
        let on = onWay(p, q, q.bend, Int.toFloat(k.contents) /. Int.toFloat(count))
        found := away(on.x, on.y, band.from, band.to) < on.r +. band.radius
        k := k.contents + 1
      }
      found.contents
    }
  )

/** The whole circle lies under the bands, for sure: a grid of places covers it, and each lies
 * in a band by more than the grid leaves open. */
let hides = (bands: array<band>, x, y, r) =>
  bands->Array.some(({from, to, radius}) => away(x, y, from, to) +. r <= radius) ||
    (bands->Array.length > 1 && {
      let step = Math.max(r /. 7., 1e-3)
      let open_ = 0.72 *. step
      let covered = (u, v) =>
        bands->Array.some(({from, to, radius}) => away(u, v, from, to) +. open_ <= radius)
      let count = Math.ceil(r /. step)->Float.toInt
      let all = ref(true)
      // From the edge on, where the ink shows first.
      let row = ref(-count)
      while all.contents && row.contents <= count {
        let column = ref(-count)
        while all.contents && column.contents <= count {
          let (u, v) = (Int.toFloat(column.contents) *. step, Int.toFloat(row.contents) *. step)
          if Math.hypot(u, v) <= r +. open_ && !covered(x +. u, y +. v) {
            all := false
          }
          column := column.contents + 1
        }
        row := row.contents + 1
      }
      all.contents
    })

/** The parts of a path that show, less what the bands hide wholly. None when all of it
 * still holds together. Each part starts and ends where nothing shows. */
let parts = (path: path, bands: array<band>): option<array<path>> => {
  let made = []
  let current = ref([])
  let gone = ref(false)
  let closes = () => {
    if current.contents != [] {
      made->Array.push(current.contents)
    }
    current := []
  }
  ways(path)->Array.forEach(((p, q)) => {
    let near = nearOf(bands, p, q)
    // The part of the way from k to l shows.
    let shows = (k, l) => {
      let place = k => k == 0. ? {...p, bend: ?None} : k == 1. ? {...q, bend: ?None} : onWay(p, q, q.bend, k)
      if current.contents == [] {
        current := [place(k)]
      }
      if longOf(p, q, q.bend) > 0. {
        current.contents->Array.push({...place(l), bend: ?cutWay(p, q, k, l)})
      }
    }
    if near == [] {
      shows(0., 1.)
    } else {
      let long = longOf(p, q, q.bend)
      let count = Math.Int.max(1, Math.ceil(long /. Math.max(0.1, 0.1 *. Math.max(p.r, q.r)))->Float.toInt)
      let step = 1. /. Int.toFloat(count)
      // Between two places, no circle leaves these two, a little larger.
      let more = (long +. Math.abs(q.r -. p.r)) *. step
      let hidden = Array.fromInitializer(~length=count + 1, k => {
        let on = onWay(p, q, q.bend, Int.toFloat(k) *. step)
        hides(near, on.x, on.y, on.r +. (count == 1 && long == 0. ? 0. : more))
      })
      let from = ref(0)
      for k in 0 to count - 1 {
        if hidden->Array.getUnsafe(k) && hidden->Array.getUnsafe(k + 1) {
          gone := true
          if k > from.contents {
            shows(Int.toFloat(from.contents) *. step, Int.toFloat(k) *. step)
          }
          closes()
          from := k + 1
        }
      }
      if from.contents < count {
        shows(Int.toFloat(from.contents) *. step, 1.)
      }
    }
  })
  closes()
  gone.contents ? Some(made) : None
}
