// The ring of hues, the square of lightness and strength, and the short
// strokes of Compass. Everything here is pure: a pen's place in, a color
// out. The numbers are the Pen page's.

type spot = Gesture.spot

let hold = 330
let cell = 18.
let hop = cell *. Math.sqrt(3.)
let double = 36.

/** The thinnest line. */
let thinnest = 0.0625
let leastOpacity = 0.1

/** The radius of the center of the ring, the width of its band, and its
 * outer radius. */
let inner = 18.
let depth = 56.
let outer = inner +. depth

/** The pen starts halfway between the center and the outer edge. */
let start =
  outer /. 2.

/** The side of the square of lightness and strength. */
let side =
  2. *. outer

let grey = 0.02
let tint = 0.15
let tintLight = 0.55

/** The lightest hue that a grey shows on the band, so a white shows a tint. */
let tintLightest = 0.8

type searched = {sl: float, sc: float, sh: float}

let searched = [
  {sl: 0.223, sc: 0.1263, sh: 45.43},
  {sl: 0.1013, sc: 0.0874, sh: 31.92},
  {sl: 0.0607, sc: 0.0641, sh: 20.82},
  {sl: 0.0348, sc: 0.0485, sh: 6.8},
  {sl: 0.0191, sc: 0.0233, sh: 4.},
]

let clamp = (value, low, high) => Math.max(low, Math.min(high, value))
let add = (a: spot, b: spot): spot => {x: a.x +. b.x, y: a.y +. b.y}
let sub = (a: spot, b: spot): spot => {x: a.x -. b.x, y: a.y -. b.y}
let scale = (a: spot, k): spot => {x: a.x *. k, y: a.y *. k}
let dot = (a: spot, b: spot) => a.x *. b.x +. a.y *. b.y
let cross = (a: spot, b: spot) => a.x *. b.y -. a.y *. b.x
let dist = (a: spot, b: spot) => Math.hypot(a.x -. b.x, a.y -. b.y)
let magnitude = (a: spot) => Math.hypot(a.x, a.y)
let unit = (a: spot) => {
  let l = magnitude(a)
  scale(a, 1. /. (l == 0. ? 1. : l))
}
let turned = (u: spot, a): spot => {
  x: u.x *. Math.cos(a) -. u.y *. Math.sin(a),
  y: u.x *. Math.sin(a) +. u.y *. Math.cos(a),
}

/** Flat-top hexagons, with one center on the point. */
let snap = (x, y, r) => {
  let q = 2. /. 3. *. x /. r
  let k = (-.x /. 3. +. Math.sqrt(3.) /. 3. *. y) /. r
  let rq = ref(Math.round(q))
  let rk = ref(Math.round(k))
  let rs = Math.round(-.q -. k)
  let dq = Math.abs(rq.contents -. q)
  let dk = Math.abs(rk.contents -. k)
  let ds = Math.abs(rs +. q +. k)
  if dq > dk && dq > ds {
    rq := -.rk.contents -. rs
  } else if dk > ds {
    rk := -.rq.contents -. rs
  }
  (r *. 1.5 *. rq.contents, r *. Math.sqrt(3.) *. (rk.contents +. rq.contents /. 2.))
}

let hexOffset = (x, y) => {
  let (sx, sy) = snap(x, y, cell)
  Math.hypot(sx, sy)
}

let pi = Math.Constants.pi

let compassDir = (i: int): spot => {
  x: Math.sin(Int.toFloat(i) *. pi /. 3.),
  y: -.Math.cos(Int.toFloat(i) *. pi /. 3.),
}
let compassSector = (v: spot) => {
  let sector = Math.Int.floor(Math.round(Math.atan2(~y=v.x, ~x=-.v.y) /. (pi /. 3.)))
  mod(mod(sector, 6) + 6, 6)
}

/** The direction of the hexagon under p from a center, or none in the
 * center's own hexagon. */
let compassCell = (node: spot, p: spot) => {
  let v = sub(p, node)
  let (sx, sy) = snap(v.x, v.y, cell)
  Math.hypot(sx, sy) < 1. ? None : Some(compassSector({x: sx, y: sy}))
}

/** The strongest strength that fits a lightness and a hue. */
let strongest = (l, h) => Color.fit(l, 0.37, h)

/** The strength of a color as a share of the strongest one that fits its
 * lightness and its hue, from 0 to 1. */
let share = (color: Color.t) => {
  let top = strongest(color.l, color.h)
  top <= 0. ? 0. : clamp(Color.fit(color.l, color.c, color.h) /. top, 0., 1.)
}

/** The color a turn `f` of the hue away. A new hue keeps the share of the
 * strongest strength, so a full color stays full. A grey takes a tint at a
 * lightness of 0.8 at most, so the band of a white shows hues too. */
let around = (color: Color.t, f) => {
  let h = Float.mod(Float.mod(color.h +. f *. 360., 360.) +. 360., 360.)
  color.c < grey && Math.abs(f) > 0.03
    ? {Color.h, c: tint, l: clamp(color.l, tintLight, tintLightest)}
    : {...color, h, c: share(color) *. strongest(color.l, h)}
}

/** The turn closest to `f` where the hue fits. */
let nearestFit = (color, f) => {
  let step = 1. /. 720.
  let ok = x => Color.inRange(around(color, x))
  let found = ref(None)
  let index = ref(0.)
  while found.contents == None && index.contents *. step <= 1. {
    if ok(f +. index.contents *. step) {
      found := Some(f +. index.contents *. step)
    } else if ok(f -. index.contents *. step) {
      found := Some(f -. index.contents *. step)
    }
    index := index.contents +. 1.
  }
  found.contents->Option.getOr(0.)
}

let valueAt = (color, f, gaps) => around(color, gaps ? nearestFit(color, f) : f)

/** Pure red: it lies at 3 o'clock on every ring. */
let red = Color.ofHex("#ff0000ff")

/** The color a ring turns from: a grey has no hue of its own, so it starts
 * on red. */
let rooted = (color: Color.t) => color.c < grey ? {...color, h: red.h} : color

/** The way of a hue from the center of a ring, on the screen: red at 3
 * o'clock, and a larger hue counterclockwise. The hues never turn. */
let wayOf = (h): spot => {
  let a = (h -. red.h) *. pi /. 180.
  {x: Math.cos(a), y: -.Math.sin(a)}
}

/** The ring of hues: its center, and the color it opens on. */
type ring = {center: spot, base: Color.t}

/** The way from the center to the base hue. */
let baseWay = (ring: ring) => wayOf(rooted(ring.base).h)

type zone = Inside | Band | Outside

/** Where the pen is: in the center, in the band, or past the outer edge. */
let zoneOf = (ring: ring, p: spot) => {
  let r = dist(p, ring.center)
  r < inner ? Inside : r > outer ? Outside : Band
}

/** The share of a whole turn from the base hue to the pen, counterclockwise
 * on the screen. */
let turnOf = (ring: ring, p: spot) => {
  let v = sub(p, ring.center)
  let w = baseWay(ring)
  Math.atan2(~y=cross(v, w), ~x=dot(w, v)) /. (2. *. pi)
}

/** The hue under the pen: only its angle around the center counts. */
let hueAt = (ring: ring, p: spot, ~gaps) => valueAt(rooted(ring.base), turnOf(ring, p), gaps)

/** The place of the start, where the base color lies. */
let startOf = (ring: ring) => add(ring.center, scale(baseWay(ring), start))

/** The square of lightness and strength for a hue: up is lighter, and
 * right is stronger. `corner` is its top left corner. The selector was at
 * `start` when it opened. A square moved into the window lies `shift` away
 * from there, and the selector moves on it with a gain on each side of the
 * start, so it reaches each edge of the square from inside the window. */
type square = {
  corner: spot,
  h: float,
  start: spot,
  shift: spot,
  left: float,
  right: float,
  up: float,
  down: float,
}

/** The square that puts the pen on the lightness and the strength of a
 * color. */
let squareAt = (color: Color.t, p: spot): square => {
  corner: {x: p.x -. share(color) *. side, y: p.y -. (1. -. color.l) *. side},
  h: color.h,
  start: p,
  shift: {x: 0., y: 0.},
  left: 1.,
  right: 1.,
  up: 1.,
  down: 1.,
}

/** The square moved inside `low` and `high`, with the selector still on the
 * color it opened on. The selector reaches from `reachLow` to `reachHigh`:
 * on each side of the start, a gain makes that way reach the edge of the
 * square, and never slows the selector. */
let squareWithin = (square: square, ~low: spot, ~high: spot, ~reachLow: spot, ~reachHigh: spot) => {
  let corner: spot = {
    x: clamp(square.corner.x, low.x, high.x -. side),
    y: clamp(square.corner.y, low.y, high.y -. side),
  }
  let shift = sub(corner, square.corner)
  let dot = add(square.start, shift)
  let gain = (need, room) => room <= 0. ? 1. : Math.max(1., need /. room)
  {
    ...square,
    corner,
    shift,
    left: gain(dot.x -. corner.x, square.start.x -. reachLow.x),
    right: gain(corner.x +. side -. dot.x, reachHigh.x -. square.start.x),
    up: gain(dot.y -. corner.y, square.start.y -. reachLow.y),
    down: gain(corner.y +. side -. dot.y, reachHigh.y -. square.start.y),
  }
}

/** Where the selector at `p` lies on the square. */
let dotOf = (square: square, p: spot): spot => {
  let d = sub(p, square.start)
  add(
    add(square.start, square.shift),
    {
      x: d.x *. (d.x < 0. ? square.left : square.right),
      y: d.y *. (d.y < 0. ? square.up : square.down),
    },
  )
}

/** The color at a place of the square. The values stop at its edges. */
let squareColor = (square: square, p: spot): Color.t => {
  let l = clamp(1. -. (p.y -. square.corner.y) /. side, 0., 1.)
  let s = clamp((p.x -. square.corner.x) /. side, 0., 1.)
  // White and black hold no strength.
  {l, c: l <= 0. || l >= 1. ? 0. : s *. strongest(l, square.h), h: square.h}
}

// Compass: short strokes across glued hexagons.

type group = {at: spot, level: int, color: Color.t}

/** The color that direction i of a group gives: each direction moves one
 * value. Past the searched strokes, each stroke moves half as far. */
let compassNext = (group: group, i: int) => {
  let count = searched->Array.length
  let step = searched->Array.getUnsafe(Math.Int.min(group.level, count) - 1)
  let k = group.level > count ? Math.pow(2., ~exp=Int.toFloat(count - group.level)) : 1.
  let sign = i < 3 ? 1. : -1.
  let axis = mod(i, 3)
  let dl = axis == 0 ? sign *. step.sl : 0.
  let dc = axis == 1 ? sign *. step.sc : 0.
  let dh = axis == 2 ? sign *. step.sh : 0.
  let l = clamp(group.color.l +. dl *. k, 0.12, 0.98)
  let h = Float.mod(group.color.h +. dh *. k +. 360., 360.)
  ({l, c: Color.fit(l, clamp(group.color.c +. dc *. k, 0., 0.37), h), h}: Color.t)
}

/** The start colors of the palette, clockwise from the top: red, yellow,
 * green, cyan, blue and magenta, each at the full strength of its hue. */
let starts: array<Color.t> = [
  {l: 0.6491, c: 0.2367, h: 27.},
  {l: 0.8863, c: 0.1801, h: 95.},
  {l: 0.8817, c: 0.2226, h: 150.},
  {l: 0.8707, c: 0.1481, h: 200.},
  {l: 0.6065, c: 0.1998, h: 255.},
  {l: 0.6652, c: 0.3033, h: 330.},
]

/** The color of the hexagon in direction i of a group. The palette opens a
 * group at level 0, whatever the well holds: it gives the start colors, so
 * every color stays in reach. The group that a stroke opens from it is at
 * level 1. */
let compassColor = (group: group, i: int) =>
  group.level == 0 ? starts->Array.getUnsafe(mod(i, starts->Array.length)) : compassNext(group, i)

let rec compass = (stack: array<group>, p: spot): (array<group>, Color.t) => {
  let top = stack->Array.getUnsafe(stack->Array.length - 1)
  switch compassCell(top.at, p) {
  | Some(pick) =>
    compass(
      [
        ...stack,
        {
          at: add(top.at, scale(compassDir(pick), hop)),
          level: top.level + 1,
          color: compassColor(top, pick),
        },
      ],
      p,
    )
  | None => (stack, top.color)
  }
}
