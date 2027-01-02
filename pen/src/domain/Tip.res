// The brushes that paint: their rules, with no GPU. Ink and the pencil (Anna,
// 2026-12-23: colors that mix). Refused: ink that flows and dries. Oil went
// (Anna, 2026-12-26): too many bugs, and much more work to do.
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
// A color is its density: minus the log of its linear red, green and blue.
// Mixed there, yellow and blue give green, as paints do and as light does not.
// The paper keeps, for each cell, its density times its amount of paint, and
// its amount.

//
// The mixing modes of `Mix` work on ink (Anna, 2026-12-24). As on wet
// paper, a mode reads the paper as it was before the line (`base`), so the
// steps of one line do not pile up: the tip lays the color that the mode makes
// of its paint and of the paint there. On bare paper, it lays its own paint.
// The tip then takes its paint from `base` too: else it takes back the color
// that the mode just made, and the mode goes over its own result.

//
// The pencil draws over the paint and takes none of it (Anna, 2026-12-24: a
// brush as Procreate makes them). A stroke first covers a mask, then the paint goes over
// the paper as it was before the stroke, once. The mask counts the passes of the tip: a
// pencil that goes up and down on one place ends black at 100%, with no pressure too, and at the opacity
// of the pen under it. Refused: one tone for a line that crosses itself
// (Anna, 2026-12-30). The tip sweeps
// the line with no gap, so it needs no stamps and leaves no beads. Two textures
// make its cover (Anna, 2026-12-24): the grain of the paper, which stays in
// place under all the lines, and a chance of the pen, new for each line and along it. The
// tip presses less at its side, so the textures break the edge: a clean edge
// looked like paint. A hard pressure keeps some of the hollows.

type kind = Ink | Pencil

/** The brushes of every pen (Anna, 2026-12-29: no setting limits what people can
 * do). Gouache is the wet paper of the pad, with no kind here. */
let names = ["pencil", "ink", "gouache"]

let kindOf = (name: string) =>
  switch name {
  | "ink" => Some(Ink)
  | "pencil" => Some(Pencil)
  | _ => None
  }

/** The color of a paint as its density. */
let densityOf = (color: Color.t) =>
  Color.linear(color.l, color.c, color.h)->Array.map(value =>
    -.Math.log(Math.max(0.004, Math.min(1., value)))
  )

/** `flow` is the strength of the tip there, from 0 to 1. Only the pencil
 * reads it.
 * `turn` is how the pen turns the tip, in radians. */
type point = {x: float, y: float, r: float, t: float, flow: float, turn: float}

/** The settings of a brush that draws over the paint, each from 0 to 1. */
type tips = {
  /** 1 for a sharp edge, 0 for a tip that fades from its center. */
  hardness: float,
  /** How much the hollows of the paper show under a light pressure. */
  grain: float,
  /** How much the chance of the pen eats the edge of the line. */
  loose: float,
  /** The share of the pen in the texture, over that of the paper. The texture of the
   * paper stays in place: with 60% of it, a pencil that went up and down showed the paper as
   * a coin under a sheet (Anna, 2026-12-30). */
  own: float,
  /** The width at no pressure, as a share of the width of the pen. Refused for the pencil:
   * 0.15, so thin at a light touch and so wide at a hard one (Anna, 2026-12-30). */
  thin: float,
  /** The flow that no pressure takes away. */
  fade: float,
  /** The noise of the pressure, over the pressure itself, and its length in pad
   * units. A hand never presses the same twice, so lines on one spot fill the
   * hollows of the paper one after the other, and end black (Anna, 2026-12-26).
   * Refused: 0.7 for the pencil, whose dark and light parts looked like Morse code
   * (Anna, 2026-12-30). */
  bump: float,
  wave: float,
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
              turn: (b.turn +. next.turn) /. 2.,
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
          turn: at(a.turn, b.turn, c.turn),
        })
      }
    }
    (out, steady.contents)
  }
}

/** The pressure of the full flow, over the normal one. In the cases of Anna, a
 * light touch is 0.7 times the normal, most of a line 1.8 times, and a hard
 * one 3 times: with the full flow at 1.5, a light touch looked like a middle
 * one (Anna, 2026-12-24). */
let fullFlow = 3.2

/** The pressure that gives the width of the pen, over the normal one: the middle of a
 * hand (Anna, 2026-12-24). */
let middleForce = 1.8

/** The pressure of a line that feels none, as a mouse's, for its flow. Refused: 1.8, the
 * middle of a hand, which was too dark (Anna, 2026-12-30). */
let calmForce = 1.3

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
 * hold the width of the line, and say if it feels the pressure. The thinnest tip
 * is one cell of the paper wide, with `scale` cells for a pad unit. */
let pointsOf = (raw: array<Ink.point>, settings: Ink.settings, ~scale=1, ~tips: option<tips>=?) => {
  let thinnest = 0.5 /. Int.toFloat(scale)
  let felt = Ink.felt(raw)
  let turns = Nib.turns(raw)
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
        let (_, flow) = pressedTip(tips, ~force=calmForce)
        (width, flow)
      }
    | None => (width, 1.)
    }
    {
      x: point.x,
      y: point.y,
      r: Math.max(thinnest, width /. 2.),
      t: point.t->Option.getOr(start),
      flow,
      turn: turns->Array.getUnsafe(index),
    }
  })
}

let opacityOf = hex => hex->String.length == 9 ? Int.toFloat(Color.channel(hex, 7)) /. 255. : 1.

let packed = (points: array<point>) =>
  Float32Array.fromArray(points->Array.flatMap(({x, y, r, t, flow, turn}) => [x, y, r, t, flow, turn]))

/** The settings of a brush that moves the paint. */
type moves = {
  /** The exchanges of one whole pass of the tip: 3 changes 95% of the paint. */
  mixes: float,
  /** The amount of paint in a full tip. The paper takes about as much. */
  full: float,
  /** The amount that one line of a full tip lays on bare paper, as measured on lines 6, 30 and
   * 60 wide (2026-12-31). The flat mode lays no more. */
  lays: float,
  /** The length of line that fills an empty tip, over its radius. */
  fills: float,
  /** The units of line that take the reserve down to a third of its paint. */
  reach: float,
  /** How easily the paint leaves the paper: 1, as easily as it leaves the tip.
   * Under 1, the paper keeps more than the tip, so a clean tip leaves no hole
   * where it lands, and a line over old paint shows more of its own color. */
  takes: float,
}

type rule = {moves?: moves, tips?: tips}

/** The share of the paint of the wet paper that one pass of ink lifts into the fresh ink
 * (Anna, 2027-01-02: ink "takes some of the pigments into the fresh layer at each passing of
 * the brush"). The tip then moves it as fresh ink. Refused: old paint that ink does not see,
 * with a rule that nobody could guess, a lift of all the paint at the first touch, and 50%
 * (Anna, 2027-01-02: "15% is good"). */
let lifted = ref(0.15)

/** The paper that a line lifts from. Only on the GPU: with none, the line lifts nothing. */
type lifts = {
  share: float,
  /** The paint of a tile, if the paper has one there. */
  at: string => option<Wet.handle>,
  /** The same tile, for a change: the step of undo keeps it as it was. */
  opens: string => option<Wet.handle>,
  /** The same tile as it was before the line, if the line changed it. */
  was: string => option<Wet.handle>,
}

/** What stays of the paint after this part of a pass: the same after one long step and after
 * many short ones, so a slow pen lifts as much as a fast one. */
let stays = (~share, ~part) => Math.pow(1. -. Math.min(share, 0.98), ~exp=part)

let ruleOf = kind =>
  switch kind {
  | Ink => {moves: {mixes: 2.5, full: 0.8, lays: 0.91, fills: 0.25, reach: 2600., takes: 0.45}}
  | Pencil => {tips: {hardness: 0.1, grain: 1., loose: 0.3, own: 0.85, thin: 0.7, fade: 0.9, bump: 0.1, wave: 6.}}
  }

/** The eraser of ink: a smudge with the force `share`, whose ink never comes back. `fresh` is the
 * share of the fresh ink that it takes, over the smudge. */
type takes = {share: float, fresh: float}

/** At one width and one opacity, the brush, the smudge and the eraser of ink do about as much: the
 * force of the smudge and of the eraser on fresh ink, and the width of the eraser over the brush.
 * Anna tuned them on the iPad, 2027-01-02. Refused: 1 for each, where the eraser "feels too edgy"
 * and took a smaller opacity and width than the brush to work. */
let smudgeForce = ref(0.3)
let eraserForce = ref(0.5)
let eraserWide = ref(0.8)

/** How a line starts. */
type start = {
  kind: kind,
  /** The shape of the tip, for the whole line. */
  nib: Nib.t,
  /** The mixing mode, by its index in `Mix.modes`. */
  mode: int,
  /** The density of its color, the paint in the brush and the opacity. */
  density: array<float>,
  load: float,
  opacity: float,
  /** The tip keeps the paint it had at the end of the line before. */
  keeps: bool,
  /** The line may make this tile, by its key: false once the paper has no room. */
  allows?: string => bool,
  lifts?: lifts,
  /** How much of the exchange with the paper an empty brush makes, from 0 to 1: its opacity. A full
   * brush makes all of it, as its opacity is in its color, and between the two the level says it. */
  force?: float,
  /** The line is the eraser of ink: a smudge whose ink never comes back. */
  takes?: takes,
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
  /** The pen is up: the line lays and gives back its last ink. Before `packs` and `ends`. */
  rests: unit => unit,
  /** What the line in hand took from the wet paper, as a change that holds only the blocks it
   * touched, not whole tiles. None when the GPU cannot give it. */
  packs: (array<string>, lifts) => option<EpureSurface.Paint.change>,
  /** The lift, or the end of the eraser: none when nothing changed. */
  ends: unit => option<patch>,
  /** The eraser from a to b, of this radius and opacity, as `Wet.wipe`: a stroke takes at most
   * its opacity off. The last one gives a tile of the wet paper as it was before the stroke, so
   * the ink and the paper under it lose that share together. */
  wipes: (Gesture.spot, Gesture.spot, float, float, string => option<Wet.handle>) => unit,
  /** The lift of a finished line alone, on a paper that is laid again: see `Pad.laysAgain`.
   * The fresh ink stays as it is. */
  lifts: (start, Float32Array.t) => unit,
  swaps: patch => patch,
  /** All the tiles go: the patch holds them. */
  clears: unit => option<patch>,
  bytes: patch => float,
  /** Paint laid flat in rectangles, each with its density, as the ground of the
   * paint of this brush: for a bench. No step of undo holds it. */
  floods: (kind, array<(EpureSurface.Model.rect, array<float>)>) => unit,
  /** The paint at a point: red, green and blue from 0 to 255. */
  at: Gesture.spot => option<(int, int, int)>,
  /** How many steps of a brush the GPU ran: undo and a pan add none. */
  steps: unit => int,
}
