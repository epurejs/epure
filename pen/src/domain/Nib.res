// The footprint of the brush on wet paper (Anna, 2026-12-26): an ellipse, more or
// less flat, with a direction, and an outline that is a little irregular. Each touch
// has an outline of its own, from the time of the touch, so an undo and a redo give
// it again. Refused (Anna, 2026-12-26): an outline that changes slowly with the
// clock, where the touches that follow one another looked alike. A nib is that of
// one piece of a stroke: the pen turns it along the line.

type t = {
  /** The short side over the long one: 1 is round. */
  ratio: float,
  /** The direction of the long side, in radians, from the right, clockwise on
   * the screen. */
  angle: float,
  /** The waves 2 to 5 around the outline: for each, its cosine and its sine. */
  waves: array<float>,
  /** The farthest the outline goes, in radii. */
  reach: float,
}

let round = {ratio: 1., angle: 0., waves: [0., 0., 0., 0., 0., 0., 0., 0.], reach: 1.}

/** The flattest brush: its short side is a fifth of the long one. */
let flattest = 0.2

/** The form of a brush is one value, from 0 to 1 (Anna, 2026-12-26). At 0 it is a
 * circle. Up to `flatFrom`, its outline gets more and more irregular. From there to
 * 1 it gets flat, as irregular as before. */
let flatFrom = 0.3

/** The most that a wave moves the outline, in radii: the first wave, and each
 * higher one less. */
let uneven = 0.26

/** The outline never moves farther than this. */
let limit = 0.3

/** The most that chance turns the brush, in degrees. */
let sways = 6.

/** A value from -1 to 1 by chance, the same for the same touch. */
let noise = (~time, ~of_) => {
  let s = Math.sin(Math.round(time) *. 127.1 +. Int.toFloat(of_) *. 311.7) *. 43758.5453
  (s -. Math.floor(s)) *. 2. -. 1.
}

/** The nib of a touch: `form` from 0 to 1, `angle` in degrees, and the time of
 * the touch in ms. With no time, the outline is even. */
let make = (~form, ~angle, ~time: option<float>) => {
  let form = Math.max(0., Math.min(1., form))
  if form == 0. {
    round
  } else {
    let amount = uneven *. Math.min(1., form /. flatFrom)
    let flat = Math.max(0., (form -. flatFrom) /. (1. -. flatFrom))
    let value = of_ => time->Option.mapOr(0., time => noise(~time, ~of_))
    {
      ratio: 1. -. flat *. (1. -. flattest),
      angle: (angle +. sways *. value(8)) *. Math.Constants.pi /. 180.,
      waves: Array.fromInitializer(~length=8, index => value(index) *. amount /. Int.toFloat(index / 2 + 1)),
      reach: time == None ? 1. : 1. +. limit,
    }
  }
}

/** The outline at an angle around the brush, in radii. */
let outline = (nib: t, around) => {
  let sum = ref(0.)
  for index in 0 to 3 {
    let turn = Int.toFloat(index + 2) *. around
    sum :=
      sum.contents +.
      nib.waves->Array.getUnsafe(2 * index) *. Math.cos(turn) +.
      nib.waves->Array.getUnsafe(2 * index + 1) *. Math.sin(turn)
  }
  1. +. limit *. Math.tanh(sum.contents /. limit)
}

/** What the pen told of its turn until now. `rolls`: the pen gives its rotation. */
type hand = {mutable rolls: bool, mutable last: option<float>}
let hand = (): hand => {rolls: false, last: None}

/** Over this angle to the paper, the pen stands nearly straight, and the direction
 * of its tilt jumps: the brush keeps the one before. */
let steep = 80. *. Math.Constants.pi /. 180.

/** How the pen turns the brush, in radians (Anna, 2026-12-26): its rotation, as the
 * Apple Pencil Pro gives it when Safari lets it, else the direction of its tilt.
 * Safari gives a rotation of 0 when it lets nothing out, so the first other value says
 * that the pen gives it. */
let turnOf = (hand: hand, ~twist: option<float>, ~altitude: option<float>, ~azimuth: option<float>) => {
  let twist = twist->Option.getOr(0.)
  if twist != 0. {
    hand.rolls = true
  }
  if hand.rolls {
    Some(twist *. Math.Constants.pi /. 180.)
  } else {
    switch (altitude, azimuth) {
    | (Some(altitude), Some(azimuth)) if altitude < steep => hand.last = Some(azimuth)
    | _ => ()
    }
    hand.last
  }
}

/** The ms that the brush takes to follow the pen: the tilt trembles. */
let follows = 30.

/** The turn of the brush at each point of a line, from the turn and the time of the
 * points. It goes the short way round, and a point more changes none before it. */
let turns = (points: array<EpureSurface.Shape.point>) => {
  let now = ref(points[0]->Option.flatMap(point => point.turn)->Option.getOr(0.))
  points->Array.mapWithIndex((point, index) => {
    let before = points[index - 1]
    switch (point.turn, before) {
    | (Some(turn), Some(before)) => {
        let whole = 2. *. Math.Constants.pi
        let gap = turn -. now.contents
        let gap = gap -. whole *. Math.round(gap /. whole)
        let share = switch (before.t, point.t) {
        | (Some(from), Some(to)) => 1. -. Math.exp((from -. to) /. follows)
        | _ => 1.
        }
        now := now.contents +. gap *. share
      }
    | _ => ()
    }
    now.contents
  })
}

/** The nib, turned by the pen. */
let turned = (nib: t, turn) => turn == 0. ? nib : {...nib, angle: nib.angle +. turn}

/** Points along the outline, for a radius of 1, to draw it. */
let drawn = (nib: t) =>
  Array.fromInitializer(~length=60, index => {
    let around = Int.toFloat(index) *. Math.Constants.pi /. 30.
    let far = outline(nib, around)
    let (u, v) = (far *. Math.cos(around), far *. Math.sin(around) *. nib.ratio)
    let (c, s) = (Math.cos(nib.angle), Math.sin(nib.angle))
    (c *. u -. s *. v, s *. u +. c *. v)
  })

/** The short side for this radius: a thin brush never gets thinner than a cell. */
let ratioOf = (nib: t, ~radius) => Math.max(nib.ratio, Math.min(1., 0.8 /. radius))

/** An offset from the center, turned and stretched so that the ellipse is a
 * circle. */
let evened = (nib: t, ~radius, x, y) => {
  let (c, s) = (Math.cos(nib.angle), Math.sin(nib.angle))
  (c *. x +. s *. y, (c *. y -. s *. x) /. ratioOf(nib, ~radius))
}

/** The radius of the brush toward this offset, in the units of `radius`. */
let toward = (nib: t, ~radius, x, y) =>
  if nib.reach == 1. && nib.ratio == 1. {
    radius
  } else {
    let (u, v) = evened(nib, ~radius, x, y)
    let far = Math.hypot(u, v)
    far < 1e-6 ? radius *. ratioOf(nib, ~radius) : radius *. outline(nib, Math.atan2(~y=v, ~x=u)) *. Math.hypot(x, y) /. far
  }

/** The place of the piece from `from`, along (wx, wy), whose brush lies the
 * nearest to the point: from 0 to 1. (x, y) is the point from `from`. */
let along = (nib: t, ~radius, x, y, wx, wy) => {
  let (u, v) = evened(nib, ~radius, x, y)
  let (a, b) = evened(nib, ~radius, wx, wy)
  Math.max(0., Math.min(1., (u *. a +. v *. b) /. Math.max(a *. a +. b *. b, 1e-9)))
}

/** The space between two touches: a flat brush that goes toward its short side
 * leaves no gap. */
let spacing = (nib: t, spacing) => Math.min(spacing, nib.ratio *. 0.5)

/** The same rules in GLSL. */
let glsl = `
// The ratio, the cosine and the sine of the angle, and the reach.
uniform vec4 u_nib;
uniform vec2 u_waves[4];
vec2 nibEvened(float radius, vec2 at) {
  float ratio = max(u_nib.x, min(1.0, 0.8 / radius));
  return vec2(u_nib.y * at.x + u_nib.z * at.y, (u_nib.y * at.y - u_nib.z * at.x) / ratio);
}
float nibToward(float radius, vec2 at) {
  if (u_nib.x == 1.0 && u_nib.w == 1.0) return radius;
  vec2 even = nibEvened(radius, at);
  float far = length(even);
  if (far < 1e-6) return radius * max(u_nib.x, min(1.0, 0.8 / radius));
  float around = atan(even.y, even.x);
  float sum = 0.0;
  for (int k = 0; k < 4; k++) sum += dot(u_waves[k], vec2(cos(float(k + 2) * around), sin(float(k + 2) * around)));
  return radius * (1.0 + ${limit->Float.toString} * tanh(sum / ${limit->Float.toString})) * length(at) / far;
}
float nibAlong(float radius, vec2 at, vec2 way) {
  vec2 one = nibEvened(radius, at);
  vec2 other = nibEvened(radius, way);
  return clamp(dot(one, other) / max(dot(other, other), 1e-9), 0.0, 1.0);
}
`
