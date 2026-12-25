// The brushes that paint: their rules, with no GPU. Oil, Ink, Pencil, and on
// the bench only, Ink that
// flows and dries (Anna, 2026-12-23: colors that mix, and one try with drying
// and physics).
//
// Oil is wet on wet (Anna, 2026-12-23: Acrylic, before it, looked like
// glazing). Its tip is a row of bristles across the line. Each bristle has a
// tip, which touches the paper, and a belly, the reserve behind it. A bristle
// takes a share of the paint under it and lays as much of its own, so over a
// full layer only its color changes. The paint it takes goes up the bristle
// and comes down later: the tip keeps its color for a while, turns gently to
// the color of the paper, and carries it farther on. The belly gives only the
// paint that the tip lost, so on bare paper the tip turns to the color of the
// pen again. A
// bristle holds more paint in the middle of the brush than at its sides, as
// the chord of a round brush: the sides change color first, and run out first.
//
// Ink moves the wet paint of the paper (Anna, 2026-12-23: the first
// ones felt like a layer laid over it, with a texture that hid what happens).
// The tip is a disc that holds paint at each of its places, and it travels
// with the hand. At each step, each place of the tip and the paper under it
// exchange a share of their paint: what one gives, the other takes. So the
// tip carries the red it crosses, lays it farther on, and its reserve fills
// only the room that this leaves: the line turns yellow again.
//
// Each cell takes the same exchange in one pass, whatever its place across the
// line: the exchange is stronger where the tip is short. So a line is flat.
//
// Ink that flows and dries has a tip of bristles: a half circle that sweeps the
// paper, one strip for each step. Then the water carries its ink.
//
// A color is its density: minus the log of its linear red, green and blue.
// Mixed there, yellow and blue give green, as paints do and as light does not.
// The paper keeps, for each cell, its density times its amount of paint, and
// its amount. The second texture is the water of the ink that flows.

//
// The mixing modes of `Mix` work on ink and on oil (Anna, 2026-12-24). As on wet
// paper, a mode reads the paper as it was before the line (`base`), so the
// steps of one line do not pile up: the tip lays the color that the mode makes
// of its paint and of the paint there. On bare paper, it lays its own paint.
// The tip then takes its paint from `base` too: else it takes back the color
// that the mode just made, and the mode goes over its own result.

//
// The pencil draws over the paint and takes none of it (Anna, 2026-12-24: a
// brush as Procreate makes them). A stroke first covers a mask, where a cell
// keeps its largest cover, then the paint goes over the paper as it was before
// the stroke, once: a line that crosses itself keeps one tone. The tip sweeps
// the line with no gap, so it needs no stamps and leaves no beads. Two textures
// make its cover (Anna, 2026-12-24): the grain of the paper, which stays in
// place under all the lines, and a chance of the pen, new for each line. The
// tip presses less at its side, so the textures break the edge: a clean edge
// looked like paint. A hard pressure keeps some of the hollows.

type kind = Oil | Oil2 | Ink | Flow | Pencil

/** A stroke for the GPU: x, y, radius, time and flow of each point, the density of
 * its color, the paint in the brush at its start, and its opacity. */
type stroke = {
  mutable points: Float32Array.t,
  mutable count: int,
  /** The hand still draws it: more points come, and the tip stays down. */
  mutable live: bool,
  density: array<float>,
  load: float,
  /** The brush never runs out. */
  endless: bool,
  /** The tip keeps the paint it had at the end of the line before. */
  keeps: bool,
  opacity: float,
  /** The mixing mode, by its index in `Mix.modes`. */
  mode: int,
}

type stripe = {x: float, width: float, density: array<float>}

let densityOf = (color: Color.t) =>
  Color.linear(color.l, color.c, color.h)->Array.map(value =>
    -.Math.log(Math.max(0.004, Math.min(1., value)))
  )

/** `flow` is the strength of the tip there, from 0 to 1. Only the pencil
 * reads it. */
type point = {x: float, y: float, r: float, t: float, flow: float}

/** The settings of a brush that draws over the paint, each from 0 to 1. */
type tips = {
  /** 1 for a sharp edge, 0 for a tip that fades from its center. */
  hardness: float,
  /** How much the hollows of the paper show under a light pressure. */
  grain: float,
  /** The chance of the pen: its share of the texture, and how much it eats
   * the edge of the line. */
  loose: float,
  /** The width at no pressure, as a share of the width of the pen. */
  thin: float,
  /** The flow that no pressure takes away. */
  fade: float,
}

/** A smooth line through the middles of the pieces, in pieces of 2 units,
 * and how many of its points stay as they are when the line gets longer: all
 * but its last piece. */
let pieces = (points: array<point>) => {
  let last = points->Array.length - 1
  if last < 2 {
    (points, Math.Int.min(1, last + 1))
  } else {
    let out = [points->Array.getUnsafe(0)]
    let steady = ref(1)
    for index in 1 to last - 1 {
      if index == last - 1 {
        steady := out->Array.length
      }
      let b = points->Array.getUnsafe(index)
      let a = out->Array.getUnsafe(out->Array.length - 1)
      let next = points->Array.getUnsafe(index + 1)
      let c =
        index == last - 1
          ? next
          : {
              x: (b.x +. next.x) /. 2.,
              y: (b.y +. next.y) /. 2.,
              r: (b.r +. next.r) /. 2.,
              t: (b.t +. next.t) /. 2.,
              flow: (b.flow +. next.flow) /. 2.,
            }
      let length = Math.hypot(b.x -. a.x, b.y -. a.y) +. Math.hypot(c.x -. b.x, c.y -. b.y)
      let count = Math.Int.max(1, Math.ceil(length /. 2.)->Float.toInt)
      for k in 1 to count {
        let s = Int.toFloat(k) /. Int.toFloat(count)
        let u = 1. -. s
        let at = (a, b, c) => u *. u *. a +. 2. *. u *. s *. b +. s *. s *. c
        out->Array.push({
          x: at(a.x, b.x, c.x),
          y: at(a.y, b.y, c.y),
          r: at(a.r, b.r, c.r),
          t: at(a.t, b.t, c.t),
          flow: at(a.flow, b.flow, c.flow),
        })
      }
    }
    (out, steady.contents)
  }
}

let smoothed = (points: array<point>) => {
  let (out, _) = pieces(points)
  out
}

/** The pressure of the full flow, over the normal one. In the cases of Anna, a
 * light touch is 0.7 times the normal, most of a line 1.8 times, and a hard
 * one 3 times: with the full flow at 1.5, a light touch looked like a middle
 * one (Anna, 2026-12-24). */
let fullFlow = 3.2

/** The pressure of a line with no pressure, as a finger's, over the normal
 * one: the middle of a hand, not the full flow (Anna, 2026-12-24). */
let middleForce = 1.8

/** The width, over that of the pen, and the flow of a tip where the pen
 * presses `force` times the normal pressure. The middle pressure gives the
 * width of the pen, as a finger does. Both grow up to the full flow: the
 * width stopped at 1.5 times the normal, so most of a line had one width
 * (Anna, 2026-12-24). */
let pressedTip = (tips: tips, ~force) => {
  let force = Math.min(fullFlow, force)
  (
    tips.thin +. (1. -. tips.thin) *. Math.pow(force /. middleForce, ~exp=1.3),
    1. -. tips.fade *. (1. -. force /. fullFlow),
  )
}

/** The points of a line, with the radius of the tip at each. The settings
 * hold the width of the line, and say if it feels the pressure. */
let pointsOf = (raw: array<Ink.point>, settings: Ink.settings, ~tips: option<tips>=?) => {
  let felt = Ink.felt(raw)
  let start = raw[0]->Option.flatMap(point => point.t)->Option.getOr(0.)
  // A pointer that feels no pressure, as a mouse or a finger, presses at the
  // normal pressure at each point.
  let feels = settings.pressure && raw->Array.some(point => point.p != settings.normal)
  raw->Array.mapWithIndex((point, index) => {
    let pressure = felt->Array.getUnsafe(index)
    let width = Ink.width(settings, pressure)
    let (width, flow) = switch tips {
    | Some(tips) if feels && settings.width > 0. => {
        let (share, flow) = pressedTip(tips, ~force=pressure /. settings.normal)
        (settings.width *. share, flow)
      }
    | Some(tips) => {
        let (_, flow) = pressedTip(tips, ~force=middleForce)
        (width, flow)
      }
    | None => (width, 1.)
    }
    {
      x: point.x,
      y: point.y,
      r: Math.max(0.5, width /. 2.),
      t: point.t->Option.getOr(start),
      flow,
    }
  })
}

let opacityOf = hex => hex->String.length == 9 ? Int.toFloat(Color.channel(hex, 7)) /. 255. : 1.

let packed = (points: array<point>) =>
  Float32Array.fromArray(points->Array.flatMap(({x, y, r, t, flow}) => [x, y, r, t, flow]))

/** The settings of a brush that moves the paint. */
type moves = {
  /** The exchanges of one whole pass of the tip: 3 changes 95% of the paint. */
  mixes: float,
  /** The amount of paint in a full tip. The paper takes about as much. */
  full: float,
  /** The length of line that fills an empty tip, over its radius. */
  fills: float,
  /** The units of line that take the reserve down to a third of its paint. */
  reach: float,
  /** How easily the paint leaves the paper: 1, as easily as it leaves the tip.
   * Under 1, the paper keeps more than the tip, so a clean tip leaves no hole
   * where it lands, and a line over old paint shows more of its own color. */
  takes: float,
}

/** The settings of oil. Lengths are in radii of the widest tip of a line. */
type oils = {
  /** The share of the paint under it that a wet bristle takes. */
  wets: float,
  /** The paint in a full bristle in the middle of the brush, as the length of
   * line that it covers. Over paint, the tip keeps its color for a third of
   * this length, and is half of the color of the paper after about this
   * length. */
  holds: float,
  /** The share of the paint of its lowest part under which the tip lays a
   * thinner layer. */
  thin: float,
  /** The share of `wets` that a dry tip takes. Over 0, a clean brush takes
   * paint and lays it farther on. At 0, a bristle with no paint does nothing
   * (Anna, 2026-12-23: it must not leave white). */
  takes: float,
  /** The length of bare paper that a full belly covers. */
  carries: float,
  /** The length of line that a full brush draws, in pad units, as the wet
   * brush of today: it takes the place of `carries`. The belly is then this
   * length: it goes down over paint too, and a bristle with none left does
   * not touch the paper (Anna, 2026-12-23: a line over paint must end in a
   * point too). 0 for none. */
  reach: float,
  /** The paint of a bristle at the side of the brush, as a share of one in
   * the middle. The sides lose their color and run out this much sooner. */
  sides: float,
  /** The shape of the paint across the brush: 1 less the place to the power
   * `round`, to the power `slope`. 2 and 0.5 give the chord of a round brush,
   * where most bristles hold as much. 1 and 1 give a straight slope, so a
   * line that runs out gets narrow at a constant rate, to a point. */
  round: float,
  slope: float,
}

/** The settings of the ink that flows. */
type flows = {
  /** How fast a bristle takes the ink of the paper, for each radius. */
  pick: float,
  /** How fast the reserve fills the bristles, for each radius. */
  feed: float,
  reach: float,
}

type rule = {moves?: moves, flows?: flows, oils?: oils, tips?: tips}

let ruleOf = kind =>
  switch kind {
  | Oil => {
      oils: {wets: 0.95, holds: 10., thin: 0.5, takes: 0.5, carries: 50., reach: 0., sides: 0.25, round: 2., slope: 0.5},
    }
  // Anna, 2026-12-23: the paint stays in the middle, and a brush that runs out
  // ends in a long point.
  | Oil2 => {
      oils: {wets: 0.95, holds: 10., thin: 0.15, takes: 0., carries: 50., reach: 900., sides: 0.3, round: 1., slope: 0.8},
    }
  | Ink => {moves: {mixes: 2.5, full: 0.8, fills: 0.25, reach: 2600., takes: 0.45}}
  | Flow => {flows: {pick: 0.25, feed: 1.2, reach: 2400.}}
  | Pencil => {tips: {hardness: 0.5, grain: 1., loose: 0.4, thin: 0.15, fade: 0.9}}
  }

/** How a line starts. */
type start = {
  kind: kind,
  /** The mixing mode, by its index in `Mix.modes`. */
  mode: int,
  /** The density of its color, the paint in the brush and the opacity. */
  density: array<float>,
  load: float,
  opacity: float,
  /** The tip keeps the paint it had at the end of the line before. */
  keeps: bool,
}

/** What an act changed, as it was: the GPU holds it. */
type patch

/** The paint of the brush in hand, in tiles of `Wet.size` units: the painter
 * gives it, on the GPU. It lies over the wet paper and under the vector lines.
 * At a change of brush it goes into the wet paper. No act paints a line again:
 * `ends` answers what the line changed, and `swaps` puts it back. */
type engine = {
  /** The brush whose paint the tiles hold, and the keys of the tiles. */
  held: unit => option<kind>,
  keys: unit => array<string>,
  begins: start => unit,
  /** The points of the line, `packed`, and how many of them stay as they are. */
  goes: (Float32Array.t, int) => unit,
  /** The reserve of the brush, from 1 to 0. */
  level: unit => float,
  /** The lift, or the end of the eraser: none when nothing changed. */
  ends: unit => option<patch>,
  /** The eraser from a to b, as `Wet.wipe`. */
  wipes: (Gesture.spot, Gesture.spot, float) => unit,
  swaps: patch => patch,
  /** All the tiles go: the patch holds them. */
  clears: unit => option<patch>,
  bytes: patch => float,
  /** The paint at a point: red, green and blue from 0 to 255. */
  at: Gesture.spot => option<(int, int, int)>,
  /** How many steps of a brush the GPU ran: undo and a pan add none. */
  steps: unit => int,
}
