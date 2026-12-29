// The region of the preview, while the person chooses it: a box on the
// screen, over the drawing. One finger moves it, resizes it or draws a new one.
// Two fingers pan and zoom the paper, and the box keeps its place in the
// window (Anna, 2026-12-26). The places are in px of the pane.

type spot = Gesture.spot

/** The frames that the pen proposes. */
type kind = Close | Fill | Whole

let kinds = [Close, Fill, Whole]

let nameOf = kind =>
  switch kind {
  | Close => "close"
  | Fill => "fill"
  | Whole => "whole"
  }

let title = "Preview: drag the region, or draw a new one"

/** What undo gives back. */
type step = {
  box: Ink.bounds,
  /** The frame that the box shows as proposed: none after a drag. */
  choice: option<kind>,
  /** The box is a square, as wide as the smaller of its two sides. */
  square: bool,
  view: Gesture.view,
}

/** A drag moves the box, moves some of its edges (-1 for the left or the top, 1
 * for the right or the bottom, 0 for none), or draws a new box. */
type grip = Moves | Edges(int, int) | Draws

type act = Idle | Drags({grip: grip, start: spot}) | Pinches | Rests

type t = {
  now: step,
  /** The steps before, the last one at the end. */
  past: array<step>,
  /** The step at the first contact of this gesture. */
  before: step,
  held: array<(int, spot)>,
  act: act,
}

/** How near an edge a finger takes it, and the least side of a box. */
let reach = 22.
let least = 40.

/** The least drag that draws a new box. */
let slop = 6.

let wide = (box: Ink.bounds) => box.right -. box.left
let high = (box: Ink.bounds) => box.bottom -. box.top

/** The square in the middle of a box, as wide as its smaller side. */
let squared = (box: Ink.bounds): Ink.bounds => {
  let half = Math.min(wide(box), high(box)) /. 2.
  let (x, y) = ((box.left +. box.right) /. 2., (box.top +. box.bottom) /. 2.)
  {left: x -. half, top: y -. half, right: x +. half, bottom: y +. half}
}

let shifted = (box: Ink.bounds, dx, dy): Ink.bounds => {
  left: box.left +. dx,
  top: box.top +. dy,
  right: box.right +. dx,
  bottom: box.bottom +. dy,
}

/** A box moved into the pane. */
let inside = (box: Ink.bounds, pane: Tray.size) =>
  box->shifted(
    Math.max(0., -.box.left) -. Math.max(0., box.right -. pane.width),
    Math.max(0., -.box.top) -. Math.max(0., box.bottom -. pane.height),
  )

let gripAt = (box: Ink.bounds, p: spot) => {
  let side = (value, from, to_) => {
    let within = Math.min(reach, (to_ -. from) /. 4.)
    if value < from -. reach || value > to_ +. reach {
      None
    } else if value < from +. within {
      Some(-1)
    } else if value > to_ -. within {
      Some(1)
    } else {
      Some(0)
    }
  }
  switch (side(p.x, box.left, box.right), side(p.y, box.top, box.bottom)) {
  | (Some(0), Some(0)) => Moves
  | (Some(x), Some(y)) => Edges(x, y)
  | _ => Draws
  }
}

let clamp = (value, low, top) => Math.max(low, Math.min(top, value))

/** The box with some edges moved by a drag. As a square, a corner takes the
 * smaller of the two sides, from the corner across. An edge alone gives its
 * side, and the other side grows around its middle. */
let resized = (box: Ink.bounds, (x, y), dx, dy, ~square, ~pane: Tray.size): Ink.bounds => {
  let next: Ink.bounds = {
    left: x < 0 ? clamp(box.left +. dx, 0., box.right -. least) : box.left,
    right: x > 0 ? clamp(box.right +. dx, box.left +. least, pane.width) : box.right,
    top: y < 0 ? clamp(box.top +. dy, 0., box.bottom -. least) : box.top,
    bottom: y > 0 ? clamp(box.bottom +. dy, box.top +. least, pane.height) : box.bottom,
  }
  if !square {
    next
  } else {
    let side = if x != 0 && y != 0 {
      Math.min(wide(next), high(next))
    } else {
      Math.min(x != 0 ? wide(next) : high(next), Math.min(pane.width, pane.height))
    }
    let along = (at, from, to_, was, wasTo) =>
      if at < 0 {
        (to_ -. side, to_)
      } else if at > 0 {
        (from, from +. side)
      } else {
        let middle = (was +. wasTo) /. 2.
        (middle -. side /. 2., middle +. side /. 2.)
      }
    let (left, right) = along(x, next.left, next.right, box.left, box.right)
    let (top, bottom) = along(y, next.top, next.bottom, box.top, box.bottom)
    inside({left, top, right, bottom}, pane)
  }
}

/** The new box from a corner to the finger. */
let drawn = (from: spot, p: spot, ~square, ~pane: Tray.size): Ink.bounds => {
  let from: spot = {x: clamp(from.x, 0., pane.width), y: clamp(from.y, 0., pane.height)}
  let dx = clamp(p.x, 0., pane.width) -. from.x
  let dy = clamp(p.y, 0., pane.height) -. from.y
  let side = Math.min(Math.abs(dx), Math.abs(dy))
  let dx = square ? (dx < 0. ? -.side : side) : dx
  let dy = square ? (dy < 0. ? -.side : side) : dy
  {
    left: Math.min(from.x, from.x +. dx),
    right: Math.max(from.x, from.x +. dx),
    top: Math.min(from.y, from.y +. dy),
    bottom: Math.max(from.y, from.y +. dy),
  }
}

let middleOf = (box: Ink.bounds): spot => {x: (box.left +. box.right) /. 2., y: (box.top +. box.bottom) /. 2.}

let sized = ({x, y}: spot, w, h): Ink.bounds => {
  left: x -. w /. 2.,
  top: y -. h /. 2.,
  right: x +. w /. 2.,
  bottom: y +. h /. 2.,
}

/** A frame of the drawing on the screen, and the frame of a box. A frame is turned
 * around its middle as the view is, so on the screen it is always straight. */
let onScreen = (frame: Ink.bounds, view: Gesture.view): Ink.bounds =>
  Gesture.View.toScreen(view, middleOf(frame))->sized(wide(frame) *. view.zoom, high(frame) *. view.zoom)

let frameOf = ({box, view}: step): Ink.bounds =>
  Gesture.View.toPad(view, middleOf(box))->sized(wide(box) /. view.zoom, high(box) /. view.zoom)

/** The step that shows a proposed frame whole in the `area`, which the tray
 * does not cover. The view moves only when the frame goes out of it, or is
 * too small to take. */
let proposes = (kind, frame: Ink.bounds, ~view: Gesture.view, ~square, ~area: Ink.bounds): step => {
  let box = onScreen(frame, view)
  let fits =
    box.left >= area.left &&
    box.top >= area.top &&
    box.right <= area.right &&
    box.bottom <= area.bottom &&
    Math.min(wide(box), high(box)) >= 2. *. least
  let view = if fits {
    view
  } else {
    let zoom = clamp(
      Math.min(wide(area) /. wide(frame), high(area) /. high(frame)),
      Gesture.smallest,
      Gesture.largest,
    )
    Gesture.View.holding(~pad=middleOf(frame), ~at=middleOf(area), ~zoom, ~angle=Gesture.View.angleOf(view))
  }
  let box = onScreen(frame, view)
  {box: square ? squared(box) : box, choice: Some(kind), square, view}
}

let start = (now: step): t => {now, past: [], before: now, held: [], act: Idle}

/** The zone goes to another step, which undo takes back. */
let goes = (zone: t, now: step) =>
  now == zone.now ? zone : {now, before: now, past: [...zone.past, zone.now], held: [], act: Idle}

let undoes = (zone: t) =>
  switch zone.past->Array.at(-1) {
  | Some(now) => {now, before: now, past: zone.past->Array.slice(~start=0, ~end=-1), held: [], act: Idle}
  | None => zone
  }

/** One pointer on the zone. A second finger gives back what the first one did
 * to the box, then the two move the paper under it. */
let takes = (zone: t, event: Gesture.event, ~pane: Tray.size): t => {
  let has = id => zone.held->Array.some(((one, _)) => one == id)
  let lifts = id => {
    let held = zone.held->Array.filter(((one, _)) => one != id)
    if held != [] {
      {...zone, held, act: Rests}
    } else {
      let box = zone.now.box
      let small = wide(box) < least || high(box) < least
      let now = small ? zone.before : zone.now
      {
        now,
        before: now,
        held,
        act: Idle,
        past: now == zone.before ? zone.past : [...zone.past, zone.before],
      }
    }
  }
  switch event {
  | Down({id, x, y}) if !has(id) && zone.held->Array.length < 2 => {
      let at: spot = {x, y}
      let held = [...zone.held, (id, at)]
      switch (held, zone.act) {
      | ([_], _) => {...zone, held, before: zone.now, act: Drags({grip: gripAt(zone.now.box, at), start: at})}
      | (_, Drags(_)) => {...zone, held, now: zone.before, act: Pinches}
      | _ => {...zone, held, act: Pinches}
      }
    }
  | Move({id, x, y}) if has(id) => {
      let at: spot = {x, y}
      let held = zone.held->Array.map(((one, was)) => one == id ? (one, at) : (one, was))
      switch (zone.act, zone.held, held) {
      | (Drags({grip, start}), _, _) => {
          let {box, square} = zone.before
          let (dx, dy) = (x -. start.x, y -. start.y)
          let box = switch grip {
          | Moves => box->shifted(dx, dy)->inside(pane)
          | Edges(a, b) => resized(box, (a, b), dx, dy, ~square, ~pane)
          | Draws => Math.hypot(dx, dy) < slop ? box : drawn(start, at, ~square, ~pane)
          }
          {...zone, held, now: box == zone.before.box ? zone.before : {...zone.now, box, choice: None}}
        }
      | (Pinches, [(_, a0), (_, b0)], [(_, a1), (_, b1)]) =>
        let view = Gesture.pinched(zone.now.view, a0, b0, a1, b1)
        {...zone, held, now: {...zone.now, view, choice: None}}
      | _ => {...zone, held}
      }
    }
  | Up({id}) if has(id) => lifts(id)
  // The system took the pointer: its drag did nothing.
  | Cancel({id}) if has(id) =>
    let held = zone.held->Array.filter(((one, _)) => one != id)
    {...zone, held, now: zone.before, act: held == [] ? Idle : Rests}
  | _ => zone
  }
}
