// The gestures, as a pure state machine: a pointer event and the view in,
// a new state and the pad's actions out. The pen writes. One finger taps
// or drags, and from empty paper it chooses to scroll or to loop. A hold of
// the pen opens nothing: the tray holds the tools. Two fingers pan and zoom. A touch while the pen writes is a palm, and is ignored until it
// lifts. With `finger`, as on a phone, one finger draws,
// and a second one soon after takes its stroke back. The view's timer tells
// `rests` that a finger stays still.

type kind = EpureSurface.Pointer.kind = Pen | Touch

/** A pointer on the screen, in CSS pixels from the pad's top left. */
type pointer = EpureSurface.Pointer.pointer = {
  id: int,
  kind: kind,
  x: float,
  y: float,
  pressure: float,
  t?: float,
  altitude?: float,
  azimuth?: float,
  turn?: float,
  /** A mouse moves as the pen does, but it never hovers as a pencil. */
  mouse?: bool,
}

/** Cancel: the browser took the pointer back, as Safari can do with the
 * pen. */
type event = EpureSurface.Pointer.event = Down(pointer) | Move(pointer) | Up(pointer) | Cancel(pointer)

/** Where the pad looks, and how far it is turned: `View` in the surface. */
type view = EpureSurface.View.t = {x: float, y: float, zoom: float, angle?: float}

module View = EpureSurface.View

type spot = EpureSurface.Shape.spot = {x: float, y: float}

/** Two fingers, where they started and where they are, and the view
 * when they started. */
type pinch = {a: int, b: int, a0: spot, b0: spot, a1: spot, b1: spot, view: view}

type state =
  | Idle
  /** The pen writes. On wet paper, it is `still` until it moves `slop`
   * from `anchor`, where it rests since `waited` ms after its touch at
   * `since`, and a rest can load or empty the brush (Anna, 2026-12-23).
   * `taken`: a rest took its dot back; the pen then roams, as a picker. */
  | Writing({pen: int, since: option<float>, anchor: spot, waited: float, still: bool, taken: bool})
  /** With `finger`, one finger draws. `since` is the time it touched, and
   * `last` where it is. It is `still` until it moves `slop` from `anchor`,
   * where it rests since `waited` ms after its touch. While it rolls, in
   * its first `rolls` ms, the anchor goes with it, up to `drift` from
   * `start`, and the rest starts again.
   * `taken`: a rest took its dot back; the finger then roams, as a
   * picker. */
  | Drawing({
      finger: int,
      since: option<float>,
      start: spot,
      last: spot,
      anchor: spot,
      waited: float,
      still: bool,
      taken: bool,
    })
  /** One finger is down: a tap until it moves farther than a few pixels.
   * `at` is the time of `last`, and `speed` the finger's, in CSS pixels per
   * ms. `decided` is true once the finger chose to scroll or to loop. */
  | Pressing({
      finger: int,
      start: spot,
      last: spot,
      moved: bool,
      at: option<float>,
      speed: spot,
      decided: bool,
    })
  /** Two fingers: the view follows them from where they started. */
  | Pinching(pinch)
  /** A finger stays after a pinch: it does nothing until it lifts. */
  | Lingering({finger: int})

/** What a drag from empty paper does. */
type choice = Scroll | Loop

type action =
  /** The pen starts, extends or ends a stroke, in pad units. */
  | Starts(Ink.point)
  | Extends(Ink.point)
  | Ends
  /** The stroke goes, as if it never started: a second finger came soon
   * after the first, or a still finger rests. */
  | TakesBack
  /** A still finger on dry paper picks the color under it, at this point of
   * the pane. */
  | Picks(spot)
  /** After a rest, the pen or the finger moves to this point of the pane:
   * it draws nothing, and the brush keeps its level until it rests again
   * (Anna, 2026-12-23). */
  | Roams(spot)
  /** A still finger on wet paper loads the brush for that many ms, at this
   * point of the pane. */
  | Loads(spot, float)
  /** A still finger on wet paper with paint in the brush empties it for that
   * many ms, at this point of the pane, as fast as a load fills it. */
  | Empties(spot, float)
  /** One finger taps at a point of the pad. */
  | Taps(spot)
  /** One finger starts to drag from a point of the pad, then moves by a
   * distance in pad units, then lifts at a speed in CSS pixels per ms. */
  | Grabs(spot)
  /** The drag is far enough from its start to choose a scroll or a loop. */
  | Decides(choice)
  | Drags(spot)
  | Drops(spot)
  /** The view the fingers ask for. */
  | Views(view)

/** A finger moves farther than this, in CSS pixels, to drag and not tap. */
let slop = 6.

/** With `finger`, a finger rolls as it presses: for this many ms after its
 * touch, it can slide `drift` CSS pixels and still rest there (Anna,
 * 2026-12-23: with `slop` from the touch, a long press was sometimes a
 * drag). Later, a move of `slop` is a line. Refused (Anna, 2026-12-23): the
 * drift at any time, which took small and slow strokes back. */
let rolls = 150.
let drift = 16.

/** The ms since the touch, at this pointer: with no clock, as before. */
let elapsed = (since, pointer: pointer, ~before) =>
  switch (since, pointer.t) {
  | (Some(since), Some(t)) => t -. since
  | _ => before
  }

/** A move is mostly up or down when it is this many times its move sideways. */
let upright = 2.

/** A drag chooses between a scroll and a loop this far from its start, in
 * CSS pixels: nearer, a wobble says nothing. */
let choose = 20.

/** A finger that rests this long, in ms, before it lifts has no speed. */
let rest = 80.

let still: spot = {x: 0., y: 0.}

/** With `finger`, a second finger this soon after the first, in ms, takes
 * the stroke back: it was the start of a pinch. */
let interrupt = 250.

/** What a long press does to the brush: `Board.restOf` says it from its
 * load. */
type rest = Filling | Emptying | Keeping

/** With `finger`, a still finger loads the brush after this many ms: a
 * shorter touch is a tap. The hold of a ring, as the pick on dry paper:
 * 180 ms was too fast (Anna, 2026-12-22). `Board.chargesAfter` is the
 * same. */
let loadsAfter = 330.

/** With `finger`, a still finger on dry paper picks after this many ms: the
 * hold of a ring, `Rings.hold`. */
let picksAfter = 330.

/** The view's timer of a still finger runs this long, in ms: past it, the
 * color is picked, and the brush full or empty after the 1000 ms of
 * `Board.full`. It covers the board's rest too. */
let restsFor = loadsAfter +. 1050.

let smallest = EpureSurface.Shape.smallest
let largest = EpureSurface.Shape.largest

/** The smallest zoom and the largest one. A host may give its own. */
type zooms = (float, float)

let anyZoom: zooms = (smallest, largest)

let within = (zoom, ~zooms as (least, most): zooms) => Math.max(least, Math.min(most, zoom))

/** The first zoom of a pad whose host gives none: 100%, or 3 times the smallest
 * zoom when that is closer, so a person has room to zoom out (Anna, 2026-12-29).
 * Refused: twice, too little room; 4 times, where wet paint looks softer. */
let startOf = ((least, _): zooms) => Math.max(1., 3. *. least)

let toPad = (view: view, x, y): spot => View.toPad(view, {x, y})

/** The place of a point of the ink on the screen. */
let toScreen = (view: view, point: Ink.point): spot => View.toScreen(view, {x: point.x, y: point.y})

let spotOf = (pointer: pointer): spot => {x: pointer.x, y: pointer.y}

/** The pen's point on the pad. The pen leans on the screen: on a turned pad, it
 * leans to another side of the paper. */
let pointOf = (view: view, pointer: pointer): Ink.point => {
  let at = toPad(view, pointer.x, pointer.y)
  {
    x: at.x,
    y: at.y,
    p: pointer.pressure,
    t: ?pointer.t,
    altitude: ?pointer.altitude,
    azimuth: ?(pointer.azimuth->Option.map(azimuth => View.angleOf(view) == 0. ? azimuth : azimuth -. View.angleOf(view))),
    turn: ?pointer.turn,
  }
}

let middle = (a: spot, b: spot): spot => {x: (a.x +. b.x) /. 2., y: (a.y +. b.y) /. 2.}

/** Two fingers that only pan tremble, and the line between them turns by about a
 * degree: the pad does not follow. From `trembles` on, it follows more and more,
 * and from `turning` on, it turns as the fingers do, with no jump (Anna,
 * 2026-12-29: the pan was jittery). In radians. */
let trembles = 1.5 *. Math.Constants.pi /. 180.
let turning = 4. *. Math.Constants.pi /. 180.
let steadied = turn => {
  let turn = View.normal(turn)
  let t = Math.max(0., Math.min(1., (Math.abs(turn) -. trembles) /. (turning -. trembles)))
  turn *. t *. t *. (3. -. 2. *. t)
}

/** The view that keeps the pad point under the fingers' first middle
 * under their middle now, at the zoom their spread gives. With `turns`, the
 * line between the fingers turns the pad too. */
let pinched = (view: view, a0: spot, b0: spot, a1: spot, b1: spot, ~zooms: zooms=anyZoom, ~turns=false) => {
  let around = (a: spot, b: spot) => Math.atan2(~y=b.y -. a.y, ~x=b.x -. a.x)
  let apart = (a: spot, b: spot) => Math.max(1., Math.hypot(a.x -. b.x, a.y -. b.y))
  let zoom = within(view.zoom *. apart(a1, b1) /. apart(a0, b0), ~zooms)
  let turn = turns ? steadied(around(a1, b1) -. around(a0, b0)) : 0.
  View.holding(~pad=View.toPad(view, middle(a0, b0)), ~at=middle(a1, b1), ~zoom, ~angle=View.angleOf(view) +. turn)
}

/** The view after two fingers on a trackpad, or a wheel: they slide the paper by
 * `way`, in CSS pixels, or pinch it by the factor `by` around the pointer `at`. */
let rolled = (view: view, ~at: spot, ~way: spot, ~by, ~zooms: zooms=anyZoom) =>
  by == 1. ? View.moved(view, way) : View.about(view, ~at, ~zoom=within(view.zoom *. by, ~zooms))

/** The view inside the limits of the zoom, with the same middle in the pane. */
let limited = (view: view, ~pane as (width, height), ~zooms) => {
  let zoom = within(view.zoom, ~zooms)
  zoom == view.zoom ? view : View.about(view, ~at={x: width /. 2., y: height /. 2.}, ~zoom)
}

/** The finger's speed after a move, smoothed over the moves before. */
let sped = (speed: spot, last: spot, at, now: spot, t) =>
  switch (at, t) {
  | (Some(at), Some(t)) if t > at => {
      let ms = t -. at
      {x: 0.8 *. (now.x -. last.x) /. ms +. 0.2 *. speed.x, y: 0.8 *. (now.y -. last.y) /. ms +. 0.2 *. speed.y}
    }
  | _ => speed
  }

/** The speed a finger lifts at: none after a rest, or with no clock. */
let liftSpeed = (speed, at, t) =>
  switch (at, t) {
  | (Some(at), Some(t)) if t -. at <= rest => speed
  | _ => still
  }

let writes = (pen: pointer) =>
  Writing({pen: pen.id, since: pen.t, anchor: spotOf(pen), waited: 0., still: true, taken: false})

let draws = (finger: pointer) =>
  Drawing({
    finger: finger.id,
    since: finger.t,
    start: spotOf(finger),
    last: spotOf(finger),
    anchor: spotOf(finger),
    waited: 0.,
    still: true,
    taken: false,
  })

/** The pen touches the paper: a move of the pen with no pressure is a hover. */
let touches = EpureSurface.Pointer.touches

/** With `finger`, one finger draws as the pen does. With `rubs`, it smudges
 * from its first `slop` on, and a shorter touch is a tap. With `turns`, two
 * fingers turn the pad. */
let rec moves = (state: state, event: event, view: view, ~finger=false, ~rubs=false, ~zooms=anyZoom, ~turns=false): (state, array<action>) =>
  switch (state, event) {
  // Safari on the iPad sometimes gives the moves of a pencil contact with no
  // down. A move of the pen with pressure, from a pen that does not write,
  // is that contact's down, so its ink is not lost. The stroke ends when
  // the pressure goes, since its up may never come either.
  | (Writing({pen}), Move(pointer)) if pointer.id == pen && pointer.kind == Pen && !touches(pointer) => (
      Idle,
      [Ends],
    )
  | (Writing({pen}), Move(pointer)) if pointer.id != pen && touches(pointer) =>
    moves(state, Down(pointer), view, ~finger, ~rubs, ~zooms, ~turns)
  | (Idle | Pressing(_) | Pinching(_) | Lingering(_), Move(pointer)) if touches(pointer) =>
    moves(state, Down(pointer), view, ~finger, ~rubs, ~zooms, ~turns)
  | (Drawing(drawing), Move(pointer)) if pointer.id != drawing.finger && touches(pointer) =>
    moves(state, Down(pointer), view, ~finger, ~rubs, ~zooms, ~turns)
  // The pen always writes, and ends whatever the fingers did. A new touch
  // of the pen ends the stroke before it, even when that stroke's up has
  // not come yet: Safari can send it late, or as a cancel.
  | (Writing(_) | Drawing(_), Down({kind: Pen} as pen)) => (writes(pen), [Ends, Starts(pointOf(view, pen))])
  | (Pressing({moved: true}), Down({kind: Pen} as pen)) => (writes(pen), [Drops(still), Starts(pointOf(view, pen))])
  | (_, Down({kind: Pen} as pen)) => (writes(pen), [Starts(pointOf(view, pen))])
  // After a rest, a move of `slop` roams: the rest starts again there.
  | (Writing({taken: true} as writing), Move(pointer)) if pointer.id == writing.pen => {
      let now = spotOf(pointer)
      Math.hypot(now.x -. writing.anchor.x, now.y -. writing.anchor.y) < slop
        ? (state, [])
        : (
            Writing({...writing, anchor: now, waited: elapsed(writing.since, pointer, ~before=writing.waited)}),
            [Roams(now)],
          )
    }
  | (Writing(writing), Move(pointer)) if pointer.id == writing.pen => {
      let now = spotOf(pointer)
      let far = Math.hypot(now.x -. writing.anchor.x, now.y -. writing.anchor.y)
      (Writing({...writing, still: writing.still && far < slop}), [Extends(pointOf(view, pointer))])
    }
  | (Writing({pen}), Up(pointer)) if pointer.id == pen => (Idle, [Ends])
  | (Writing(_), _) => (state, [])

  // With `finger`, one finger draws. A rest took its dot back: a move
  // starts the line again from there.
  | (Idle, Down({kind: Touch} as one)) if finger => (draws(one), [Starts(pointOf(view, one))])
  | (Drawing({taken: true} as drawing), Move(pointer)) if pointer.id == drawing.finger => {
      let now = spotOf(pointer)
      Math.hypot(now.x -. drawing.anchor.x, now.y -. drawing.anchor.y) < slop
        ? (Drawing({...drawing, last: now}), [])
        : (
            Drawing({
              ...drawing,
              last: now,
              anchor: now,
              waited: elapsed(drawing.since, pointer, ~before=drawing.waited),
            }),
            [Roams(now)],
          )
    }
  | (Drawing(drawing), Move(pointer)) if pointer.id == drawing.finger => {
      let now = spotOf(pointer)
      let from = (spot: spot) => Math.hypot(now.x -. spot.x, now.y -. spot.y)
      let after = switch (drawing.since, pointer.t) {
      | (Some(since), Some(t)) => Some(t -. since)
      | _ => None
      }
      let moved = from(drawing.anchor) >= slop
      let rolling =
        from(drawing.start) < drift && after->Option.mapOr(false, after => after <= rolls)
      let still = drawing.still && (!moved || rolling)
      // A finger that rolled past `slop` rests where it is now, and its rest
      // starts again. A slow move does not roll: it measures from its start.
      let rolled = rolling && from(drawing.start) >= slop && from(drawing.anchor) >= 1.
      let waited = rolled ? after->Option.getOr(drawing.waited) : drawing.waited
      let next = Drawing({
        ...drawing,
        last: now,
        anchor: rolled ? now : drawing.anchor,
        waited,
        still,
      })
      (next, [Extends(pointOf(view, pointer))])
    }
  | (Drawing({finger}), Up(pointer)) if pointer.id == finger => (Idle, [Ends])
  // A second finger: the stroke goes when it came soon after the first, and
  // stays when it came later. With no clock, it was soon.
  | (Drawing({finger, since, last}), Down({kind: Touch} as second)) => {
      let soon = switch (since, second.t) {
      | (Some(since), Some(t)) => t -. since < interrupt
      | _ => true
      }
      let b0 = spotOf(second)
      (
        Pinching({a: finger, b: second.id, a0: last, b0, a1: last, b1: b0, view}),
        [soon ? TakesBack : Ends],
      )
    }
  | (Drawing(_), _) => (state, [])

  // One finger.
  | (Idle, Down({kind: Touch} as finger)) =>
    let at = spotOf(finger)
    (
      Pressing({
        finger: finger.id,
        start: at,
        last: at,
        moved: false,
        at: finger.t,
        speed: still,
        decided: false,
      }),
      [],
    )
  // With `rubs`, the finger that leaves its place smudges from there. It never
  // rests: a rest loads a brush, and this one has no paint.
  | (Pressing({finger, start, moved: false, at}), Move(pointer))
    if rubs && pointer.id == finger => {
      let now = spotOf(pointer)
      if Math.hypot(now.x -. start.x, now.y -. start.y) > slop {
        let first = {...pointer, x: start.x, y: start.y, t: ?at}
        (
          Drawing({finger, since: at, start, last: now, anchor: start, waited: 0., still: false, taken: false}),
          [Starts(pointOf(view, first)), Extends(pointOf(view, pointer))],
        )
      } else {
        (state, [])
      }
    }
  | (Pressing({finger, start, last, moved, at, speed, decided}), Move(pointer))
    if pointer.id == finger => {
      let now = spotOf(pointer)
      let speed = sped(speed, last, at, now, pointer.t)
      let (dx, dy) = (now.x -. start.x, now.y -. start.y)
      let far = Math.hypot(dx, dy)
      if moved || far > slop {
        let from = moved ? last : start
        let delta = View.wayToPad(view, {x: now.x -. from.x, y: now.y -. from.y})
        let decides = !decided && far >= choose
        let choice = Math.abs(dy) > upright *. Math.abs(dx) ? Scroll : Loop
        (
          Pressing({finger, start, last: now, moved: true, at: pointer.t, speed, decided: decided || decides}),
          [
            ...(moved ? [] : [Grabs(toPad(view, start.x, start.y))]),
            Drags(delta),
            ...(decides ? [Decides(choice)] : []),
          ],
        )
      } else {
        (state, [])
      }
    }
  | (Pressing({finger, start, moved, at, speed}), Up(pointer)) if pointer.id == finger =>
    (Idle, moved ? [Drops(liftSpeed(speed, at, pointer.t))] : [Taps(toPad(view, start.x, start.y))])
  | (Pressing({finger, last, moved}), Down({kind: Touch} as second)) => {
      let a0 = last
      let b0 = spotOf(second)
      (
        Pinching({a: finger, b: second.id, a0, b0, a1: a0, b1: b0, view}),
        moved ? [Drops(still)] : [],
      )
    }

  // Two fingers.
  | (Pinching(pinch), Move(pointer)) if pointer.id == pinch.a || pointer.id == pinch.b => {
      let next =
        pointer.id == pinch.a
          ? {...pinch, a1: spotOf(pointer)}
          : {...pinch, b1: spotOf(pointer)}
      (Pinching(next), [Views(pinched(next.view, next.a0, next.b0, next.a1, next.b1, ~zooms, ~turns))])
    }
  | (Pinching({a, b}), Up(pointer)) if pointer.id == a => (Lingering({finger: b}), [])
  | (Pinching({a, b}), Up(pointer)) if pointer.id == b => (Lingering({finger: a}), [])
  | (Lingering({finger}), Up(pointer)) if pointer.id == finger => (Idle, [])

  | _ => (state, [])
  }

/** A cancel keeps what the pointer did: the stroke stays, a drag is
 * dropped, and a finger that did not move does not tap. */
let cancels = (state: state, pointer: pointer) =>
  switch state {
  | Writing({pen}) if pointer.id == pen => (Idle, [Ends])
  | Drawing({finger}) if pointer.id == finger => (Idle, [Ends])
  | Pressing({finger, moved}) if pointer.id == finger => (Idle, moved ? [Drops(still)] : [])
  | Pinching({a, b}) if pointer.id == a => (Lingering({finger: b}), [])
  | Pinching({a, b}) if pointer.id == b => (Lingering({finger: a}), [])
  | Lingering({finger}) if pointer.id == finger => (Idle, [])
  | _ => (state, [])
  }

let step = (state: state, event: event, view: view, ~finger=false, ~rubs=false, ~zooms=anyZoom, ~turns=false): (state, array<action>) =>
  switch event {
  | Cancel(pointer) => cancels(state, pointer)
  | _ => moves(state, event, view, ~finger, ~rubs, ~zooms, ~turns)
  }

/** The view's timer: the finger `id` has stayed down `ms`. A finger that
 * rests within `slop` takes its dot back; the ms count from the start of
 * that rest. On dry paper, at `picksAfter`, it picks a
 * color and draws nothing until it lifts. On wet paper, after `loadsAfter`,
 * it fills the brush or empties it, the longer the more, until it moves,
 * as `rest` says from the brush at the start of the rest; a brush between
 * lays its dot, as a tap. The pen rests on wet paper as a finger, from its
 * touch. */
let rests = (state: state, ~id, ~ms, ~wet, ~rest=Filling) =>
  switch state {
  // The pen rests on wet paper alone: on dry paper, it only writes.
  | Writing({pen, still: true, anchor, waited, taken} as writing)
    if pen == id && wet && rest != Keeping && ms -. waited > loadsAfter => {
      let loaded = ms -. waited -. loadsAfter
      (
        Writing({...writing, taken: true}),
        [...taken ? [] : [TakesBack], rest == Filling ? Loads(anchor, loaded) : Empties(anchor, loaded)],
      )
    }
  | Drawing({finger, still: true, last, waited}) if finger == id && !wet && ms -. waited >= picksAfter => (
      Lingering({finger: finger}),
      [TakesBack, Picks(last)],
    )
  | Drawing({finger, still: true, last, waited, taken} as drawing)
    if finger == id && wet && rest != Keeping && ms -. waited > loadsAfter => {
      let loaded = ms -. waited -. loadsAfter
      (
        Drawing({...drawing, taken: true}),
        [...taken ? [] : [TakesBack], rest == Filling ? Loads(last, loaded) : Empties(last, loaded)],
      )
    }
  | _ => (state, [])
  }

/** The finger or the pen `id` can still rest, `ms` after its touch: the
 * view's timer goes on. After a rest, it goes on until the lift: the
 * pointer roams, and rests again. */
let resting = (state: state, id, ~ms) =>
  switch state {
  | Drawing({finger, still, waited, taken}) => finger == id && (taken || still && ms -. waited < restsFor)
  | Writing({pen, still, waited, taken}) => pen == id && (taken || still && ms -. waited < restsFor)
  | _ => false
  }
