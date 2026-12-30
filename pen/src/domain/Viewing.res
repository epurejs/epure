// A drawing that only shows: a finger moves it, with a glide after a quick
// one, and two fingers zoom it and turn it. Nothing draws on it. The view is
// `Viewer`.

/** What a pen file gives back. */
type drawing = {
  strokes: array<Pad.stroke>,
  page: option<Pages.t>,
  paper: Wet.t,
  preview: option<File.preview>,
  /** How far the person left it turned, in radians. */
  angle: float,
  /** Nothing shows out of it. */
  canvas: option<Pad.canvas>,
}

let drawingOf = async (bytes: File.bytes): drawing => {
  strokes: File.decode(bytes),
  page: File.pageOf(bytes),
  paper: await File.paperOf(bytes),
  preview: File.previewOf(bytes),
  angle: File.angleOf(bytes),
  canvas: File.canvasOf(bytes),
}

/** The paint of the drawing lies on the pad. */
let lays = (pad: Pad.t, drawing: drawing) =>
  drawing.paper.tiles->Dict.forEachWithKey((tile, key) => pad.paper.tiles->Dict.set(key, tile))

/** A pad that shows the drawing, in the frame of its preview, at the
 * angle that the person left. The sketches around the canvas and the color there are
 * only for the person who draws: here the paper fills the box. The tiles do not
 * go through `loads`: it copies them for undo, and nobody draws here. */
let shows = (drawing: drawing, ~window: Case.screen, ~fill=false): Pad.t => {
  let {width, height} = window
  let pad = Pad.make(~page=?drawing.page, ~canvas=?drawing.canvas)
  pad.sketches = false
  pad.fits({width, height})
  pad.loads(drawing.strokes, ~angle=drawing.angle)
  lays(pad, drawing)
  drawing.preview->Option.forEach(({frame}) => pad.view = Frame.viewOf(frame, ~width, ~height, ~angle=drawing.angle, ~fill))
  pad
}

/** The view after the box took another size, as when a phone turns: the middle
 * and the angle stay, and the zoom keeps its ratio to the one that the frame had at the
 * start. So a drawing that nobody moved shows its frame again. */
let resized = (view: Gesture.view, frame: option<Ink.bounds>, ~before: Case.screen, ~after: Case.screen, ~fill=false) => {
  let zoomOf = ({width, height}: Case.screen) =>
    frame->Option.mapOr(1., frame => Frame.zoomOf(frame, ~width, ~height, ~fill))
  let middle = ({width, height}: Case.screen): Gesture.spot => {x: width /. 2., y: height /. 2.}
  Gesture.View.holding(
    ~pad=Gesture.View.toPad(view, middle(before)),
    ~at=middle(after),
    ~zoom=view.zoom *. zoomOf(after) /. zoomOf(before),
    ~angle=Gesture.View.angleOf(view),
  )
}

/** The view after the fingers went from `before` to `after`, on the pane:
 * the paper stays under them. One finger moves it, two also zoom it and turn
 * it. Here no switch is needed: nobody writes on the drawing. */
let moved = (view: Gesture.view, before: array<Gesture.spot>, after: array<Gesture.spot>): Gesture.view => {
  let middle = (spots: array<Gesture.spot>): Gesture.spot => {
    let count = Int.toFloat(spots->Array.length)
    let sum = pick => spots->Array.reduce(0., (sum, spot) => sum +. pick(spot)) /. count
    {x: sum((spot: Gesture.spot) => spot.x), y: sum((spot: Gesture.spot) => spot.y)}
  }
  let apart = (spots: array<Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.hypot(a.x -. b.x, a.y -. b.y)
    | _ => 0.
    }
  let ratio = apart(before) > 0. && apart(after) > 0. ? apart(after) /. apart(before) : 1.
  let around = (spots: array<Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.atan2(~y=b.y -. a.y, ~x=b.x -. a.x)
    | _ => 0.
    }
  let zoom = Math.max(0.02, Math.min(40., view.zoom *. ratio))
  let pad = Gesture.View.toPad(view, middle(before))
  Gesture.View.holding(~pad, ~at=middle(after), ~zoom, ~angle=Gesture.View.angleOf(view) +. around(after) -. around(before))
}

/** The finger that moves a drawing: the time of its touch, and its places of
 * the last `window` ms, with their times. */
type slide = {at: float, places: array<(float, Gesture.spot)>}

/** The speed at the lift comes from this many ms. Refused: the speed of the last
 * two events, which are not regular: the drawing jumped at the lift, or went on
 * at half the speed of the finger (Anna, 2026-12-28). */
let window = 100.

let touches = (~t): slide => {at: t, places: []}

/** One finger gives a speed. Two fingers zoom, and leave none. */
let slides = ({at, places}: slide, before: array<Gesture.spot>, after: array<Gesture.spot>, ~t): slide =>
  switch (before, after) {
  | ([last], [now]) => {
      let places = places == [] ? [(at, last)] : places
      {at, places: [...places->Array.filter(((then, _)) => t -. then <= window), (t, now)]}
    }
  | _ => touches(~t)
  }

/** The time of the last place, and the speed of the glide from there, in CSS
 * pixels per ms, in all directions: none for a slow finger, or one that
 * rested before it lifted. */
let lifts = ({places}: slide, ~t): option<(float, Gesture.spot)> =>
  switch (places[0], places->Array.at(-1)) {
  | (Some((first, a)), Some((last, b))) if last > first && t -. last <= Gesture.rest => {
      let speed: Gesture.spot = {x: (b.x -. a.x) /. (last -. first), y: (b.y -. a.y) /. (last -. first)}
      Math.hypot(speed.x, speed.y) > Pad.fastest ? Some((last, speed)) : None
    }
  | _ => None
  }

/** The view after a glide of that many ms, and the speed that is left. The way
 * does not depend on the frames. */
let glides = (view: Gesture.view, speed: Gesture.spot, ~ms): (Gesture.view, option<Gesture.spot>) => {
  let left = Math.exp(-.ms /. Pad.friction)
  let far = Pad.friction *. (1. -. left)
  let slower: Gesture.spot = {x: speed.x *. left, y: speed.y *. left}
  (
    Gesture.View.moved(view, {x: speed.x *. far, y: speed.y *. far}),
    Math.hypot(slower.x, slower.y) < Pad.slowest ? None : Some(slower),
  )
}
