// Where a pane looks on the plane. This is the only code that turns a point:
// a gesture, a hit test, an overlay and a shader (`Placed`) all go through it,
// so the paper cannot go to one place and the ink to another (Anna,
// 2026-12-28). No other code reads the corner of a view to place a point.

open Shape

/** `x` and `y` are the plane point at the top left corner of the pane, `zoom`
 * the CSS pixels for one unit, and `angle` how far the plane is turned around
 * that corner, in radians, clockwise on the screen. With no angle, it is 0. */
type t = {x: float, y: float, zoom: float, angle?: float}

let angleOf = (view: t) => view.angle->Option.getOr(0.)

/** The point of the plane at the top left corner of the pane. */
let cornerOf = ({x, y}: t): spot => {x, y}

/** The same place with no turn: for what an element turns itself. */
let unturned = ({x, y, zoom}: t): t => {x, y, zoom}

let degrees = (view: t) => angleOf(view) *. 180. /. Math.Constants.pi

/** The same angle, from minus a half turn to a half turn. */
let normal = angle => {
  let whole = 2. *. Math.Constants.pi
  let angle = angle -. whole *. Math.round(angle /. whole)
  Math.abs(angle) < 1e-9 ? 0. : angle
}

let turned = (way: spot, angle): spot =>
  if angle == 0. {
    way
  } else {
    let (c, s) = (Math.cos(angle), Math.sin(angle))
    {x: c *. way.x -. s *. way.y, y: s *. way.x +. c *. way.y}
  }

/** A way on the screen, in CSS pixels, as a way on the plane. */
let wayToPad = (view: t, way: spot): spot => {
  let {x, y} = turned(way, -.angleOf(view))
  {x: x /. view.zoom, y: y /. view.zoom}
}

let wayToScreen = (view: t, way: spot): spot =>
  turned({x: way.x *. view.zoom, y: way.y *. view.zoom}, angleOf(view))

/** A point of the pane, in CSS pixels, as a point of the plane. */
let toPad = (view: t, at: spot): spot => {
  let way = wayToPad(view, at)
  {x: view.x +. way.x, y: view.y +. way.y}
}

let toScreen = (view: t, at: spot): spot => wayToScreen(view, {x: at.x -. view.x, y: at.y -. view.y})

/** The view that shows this point of the plane at this point of the pane. Each
 * change of the zoom or of the angle is made with it. */
let holding = (~pad: spot, ~at: spot, ~zoom, ~angle): t => {
  let angle = normal(angle)
  let view: t = angle == 0. ? {x: 0., y: 0., zoom} : {x: 0., y: 0., zoom, angle}
  let way = wayToPad(view, at)
  {...view, x: pad.x -. way.x, y: pad.y -. way.y}
}

/** Another zoom or another angle: what shows at this point of the pane stays. */
let about = (view: t, ~at: spot, ~zoom=view.zoom, ~angle=angleOf(view)) =>
  holding(~pad=toPad(view, at), ~at, ~zoom, ~angle)

/** The plane goes this way on the screen, in CSS pixels. */
let moved = (view: t, way: spot): t => {
  let way = wayToPad(view, way)
  {...view, x: view.x -. way.x, y: view.y -. way.y}
}

let corners = ({left, top, right, bottom}: bounds): array<spot> => [
  {x: left, y: top},
  {x: right, y: top},
  {x: right, y: bottom},
  {x: left, y: bottom},
]

let around = (spots: array<spot>) =>
  bounds(spots->Array.map(({x, y}): point => {x, y, p: 1.}))

/** The box of the plane around all that the pane shows. */
let seen = (view: t, ~width, ~height) =>
  corners({left: 0., top: 0., right: width, bottom: height})->Array.map(toPad(view, _))->around

/** The box on the pane around a box of the plane. */
let boxOn = (view: t, box: bounds) => corners(box)->Array.map(toScreen(view, _))->around
