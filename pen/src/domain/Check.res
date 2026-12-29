// What a phone page asks of the pad around the drawing: its first view, for
// the home button, and the image of what the screen shows, for the check.

/** The first view: the whole canvas, or the place (0,0) at the first zoom of the host. */
let home = Pad.homeOf

/** The home button shows while the view is not the first one. */
let homeShows = (pad: Pad.t) => {
  let {x, y, zoom} = pad.view
  let turned = Gesture.View.angleOf(pad.view) != 0.
  let first = home(pad)
  turned || Math.hypot(x -. first.x, y -. first.y) > 1. || Math.abs(zoom -. first.zoom) > 0.01
}

let goesHome = (pad: Pad.t) => pad.view = home(pad)

/** The drawing holds nothing: no line and no paint. */
let isEmpty = (pad: Pad.t) => pad.strokes == [] && !Pad.freshly(pad) && pad.paper.tiles->Dict.keysToArray == []

/** The pixels of the image for one pad unit: with a canvas, those of the screen at zoom 1.
 * Else those of the screen at its
 * zoom, with at most 3000 on its longer side. The image is what the screen
 * shows, at its pan, its zoom and its angle. */
let imageScale = (pad: Pad.t, ~ratio) => {
  let (zoom, width, height) = switch pad.canvas {
  | Some({width, height}) => (1., width, height)
  | None =>
    let {width, height} = Pad.screenOf(pad)
    (pad.view.zoom, width, height)
  }
  Math.min(ratio *. zoom, 3000. /. Math.max(1., Math.max(width, height)))
}

/** The check: the host gets the image of the page as a PNG in base64, or
 * none for an empty drawing. It decides to send it or to drop it. */
let ends = (pad: Pad.t, ~ratio, ~onDone: option<string> => unit) =>
  isEmpty(pad)
    ? Promise.resolve(onDone(None))
    : pad.image(~scale=imageScale(pad, ~ratio))->Promise.thenResolve(onDone)
