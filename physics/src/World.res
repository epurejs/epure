// A world of bodies for the content of a surface. A place of the content is a
// rectangle with a key. It can break into pieces, fall whole, fall as a soft
// body, or wobble where it is. The world draws nothing: `draws` gives the
// triangles of a place, with where each corner is in the picture of the place.
//
// This module has no engine: `RapierWorld` makes a world. The surface loads it
// when a game starts, and calls only the functions of that world.

type point = {x: float, y: float}
type rect = {x: float, y: float, width: float, height: float}

/** A corner of a triangle: where it is, where it is in the picture from (0,0)
 * at the top left to (1,1), and its opacity. */
type corner = (float, float, float, float, float) => unit

type t = {
  /** The place breaks into pieces. They fly away from `from`, at `force`
   * units a second, and fade after about `life` seconds. `full` tells if the
   * picture shows something at a point of it: a piece that shows nothing is
   * left out. */
  breaks: (
    string,
    rect,
    ~from: point,
    ~force: float,
    ~seed: int,
    ~pieces: int,
    ~life: float,
    ~full: option<(float, float) => bool>,
  ) => unit,
  /** The place falls whole: `soft` from 0, hard, to 1. */
  throws: (string, rect, ~push: point, ~spin: float, ~soft: float, ~life: option<float>) => unit,
  /** The place wobbles where it is, pushed at `from`. */
  pokes: (string, rect, ~push: point, ~from: point) => unit,
  /** A finger, with its number, takes the body at a point, or one at most
   * `reach` away. It answers the key of its place. */
  grabs: (int, point, ~reach: float) => option<string>,
  /** The body follows the finger. */
  drags: (int, point) => unit,
  /** The finger lets the body go: it keeps its speed. */
  lets: int => unit,
  /** The bodies of the place go. */
  drops: string => unit,
  /** The bodies of the place get this much more speed. */
  pushes: (string, point) => unit,
  /** The gravity of the bodies of the place: 1 is all of it, 0 none, and less
   * than 0 makes them rise. */
  weighs: (string, float) => unit,
  /** The bodies of the place stop where they are, and hit nothing, or go on.
   * What pushes them in the meantime is lost. */
  holds: (string, bool) => unit,
  /** A body of the place has something under it now. */
  lands: string => bool,
  /** The bodies bounce on this line of ink, with its width. */
  inks: (string, option<(array<point>, float)>) => unit,
  /** The bodies bounce on this rectangle. */
  stands: (string, option<rect>) => unit,
  /** The bodies stay in this rectangle. */
  walls: option<rect> => unit,
  gravity: point => unit,
  /** The time goes on by that many seconds. */
  steps: float => unit,
  /** The place has bodies. */
  acts: string => bool,
  /** The pieces that show now, of all the places. */
  count: unit => int,
  draws: (string, corner) => unit,
  /** The world is used no more. */
  ends: unit => unit,
}

/** A corner of a body: from its center, and in the picture. */
type pin = {dx: float, dy: float, u: float, v: float}

let tick = 1. /. 60.

/** At most this many pieces at once: the oldest go first. */
let most = 400

/** The last part of a life, in seconds, when a body fades. */
let fading = 0.5

/** A poke is over after this many seconds. */
let poking = 1.6

/** A body that falls this far under its place is gone. */
let far = 6000.

/** Numbers from 0 to 1, the same ones for the same seed. */
let random = (seed: int): (unit => float) =>
  %raw(`(seed => {
    let a = (seed ^ 0x6d2b79f5) | 0
    return () => {
      a = (a + 0x6d2b79f5) | 0
      let t = Math.imul(a ^ (a >>> 15), 1 | a)
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296
    }
  })`)(seed)

let areaOf = (points: array<point>) => {
  let last = points->Array.length
  Math.abs(
    points->Array.reduceWithIndex(0., (sum, a, index) => {
      let b = points->Array.getUnsafe(mod(index + 1, last))
      sum +. a.x *. b.y -. b.x *. a.y
    }),
  ) /. 2.
}

/** A point is in a convex polygon. */
let within = (pins: array<pin>, u, v) => {
  let count = pins->Array.length
  let sides = pins->Array.mapWithIndex((a, index) => {
    let b = pins->Array.getUnsafe(mod(index + 1, count))
    (b.u -. a.u) *. (v -. a.v) -. (b.v -. a.v) *. (u -. a.u)
  })
  sides->Array.every(side => side >= 0.) || sides->Array.every(side => side <= 0.)
}

/** The picture shows something in this piece. */
let shows = (pins: array<pin>, full: (float, float) => bool) => {
  let steps = 32
  let cell = index => (Int.toFloat(index) +. 0.5) /. Int.toFloat(steps)
  let cells = Array.fromInitializer(~length=steps, cell)
  cells->Array.some(v => cells->Array.some(u => full(u, v) && within(pins, u, v)))
}

/** How far a point is from what a body draws: 0 when it is in one of the
 * triangles, else the way to the closest corner. */
let away = (draws: corner => unit, p: point) => {
  let corners: array<point> = []
  draws((x, y, _, _, _) => corners->Array.push({x, y}))
  corners->Array.reduceWithIndex(Float.Constants.positiveInfinity, (least, a, index) => {
    let least = Math.min(least, Math.hypot(a.x -. p.x, a.y -. p.y))
    switch (mod(index, 3), corners[index + 1], corners[index + 2]) {
    | (0, Some(b), Some(c)) => {
        let side = (a: point, b: point) => (b.x -. a.x) *. (p.y -. a.y) -. (b.y -. a.y) *. (p.x -. a.x)
        let (d, e, f) = (side(a, b), side(b, c), side(c, a))
        (d >= 0. && e >= 0. && f >= 0.) || (d <= 0. && e <= 0. && f <= 0.) ? 0. : least
      }
    | _ => least
    }
  })
}

/** The pull of a finger on the point that it holds, as a change of speed in
 * one tick: a strong spring that does not swing. A finger far away pulls no
 * more than one at `longest`, so a body does not go through a wall. */
let pull = (~at: point, ~speed: point, ~to: point): point => {
  let turn = 2. *. Math.Constants.pi *. 5.
  let longest = 120.
  let (dx, dy) = (to.x -. at.x, to.y -. at.y)
  let k = Math.min(1., longest /. Math.max(Math.hypot(dx, dy), 1.))
  {
    x: (dx *. k *. turn *. turn -. 2. *. turn *. speed.x) *. tick,
    y: (dy *. k *. turn *. turn -. 2. *. turn *. speed.y) *. tick,
  }
}

/** The points that a line needs to keep its shape: no point of it is farther
 * than `loose` from the new line. */
let rec simpler = (points: array<point>, ~loose): array<point> =>
  switch (points[0], points->Array.at(-1)) {
  | (Some(a), Some(b)) if points->Array.length > 2 => {
      let long = Math.hypot(b.x -. a.x, b.y -. a.y)
      let off = (p: point) =>
        long < 0.01
          ? Math.hypot(p.x -. a.x, p.y -. a.y)
          : Math.abs((b.x -. a.x) *. (p.y -. a.y) -. (b.y -. a.y) *. (p.x -. a.x)) /. long
      let (far, at) = points->Array.reduceWithIndex((0., 0), ((far, at), p, index) => {
        let one = off(p)
        one > far ? (one, index) : (far, at)
      })
      if far <= loose {
        [a, b]
      } else {
        let first = points->Array.slice(~start=0, ~end=at + 1)->simpler(~loose)
        let rest = points->Array.slice(~start=at)->simpler(~loose)
        [...first, ...rest->Array.slice(~start=1)]
      }
    }
  | _ => points
  }

/** A point in the walls, if there are some. */
let inside = (p: point, walls: option<rect>): point =>
  switch walls {
  | Some({x, y, width, height}) => {
      x: Math.max(x, Math.min(p.x, x +. width)),
      y: Math.max(y, Math.min(p.y, y +. height)),
    }
  | None => p
  }

/** How much each part of a soft body feels a finger: all of it a little, so
 * the body hangs on the finger and does not only stretch. */
let feels = (parts: array<point>, p: point, rect: rect) => {
  let reach = Math.hypot(rect.width, rect.height) *. 0.25
  parts->Array.map(one => 0.1 +. 0.9 *. Math.exp(-.Math.hypot(one.x -. p.x, one.y -. p.y) /. reach))
}

/** The middle of some points, each with its weight. */
let weighted = (points: array<point>, weights: array<float>): point => {
  let sum = weights->Array.reduce(0., (sum, one) => sum +. one)
  points->Array.reduceWithIndex(({x: 0., y: 0.}: point), (all, p, index) => {
    let k = weights->Array.getUnsafe(index) /. sum
    {x: all.x +. p.x *. k, y: all.y +. p.y *. k}
  })
}

/** Four thick walls around a rectangle: a fast piece does not go through. */
let around = ({x, y, width, height}: rect) => {
  let t = 400.
  [
    {x: x -. t, y: y -. t, width: t, height: height +. 2. *. t},
    {x: x +. width, y: y -. t, width: t, height: height +. 2. *. t},
    {x, y: y -. t, width, height: t},
    {x, y: y +. height, width, height: t},
  ]
}

/** A world ready to play. The first break of a page is slow, so another world
 * breaks a place first. */
let warmed = (make: unit => t) => {
  let other = make()
  let rect = {x: 0., y: 0., width: 120., height: 80.}
  other.walls(Some({x: -200., y: -200., width: 600., height: 400.}))
  other.breaks("a", rect, ~from={x: 60., y: 40.}, ~force=400., ~seed=1, ~pieces=60, ~life=1., ~full=None)
  other.throws("b", rect, ~push={x: 0., y: 0.}, ~spin=1., ~soft=0.5, ~life=None)
  for _ in 1 to 40 {
    other.steps(tick)
  }
  other.ends()
  make()
}
