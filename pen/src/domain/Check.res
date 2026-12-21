// What a phone page asks of the pad around the drawing: its first view, for
// the home button, and the image of the page, for the check.

/** The first view: the place (0,0) at zoom 1, inside the wet page. */
let home = (pad: Pad.t) => Pad.keptIn(pad, Pad.origin)

/** The home button shows while the view is not the first one. */
let homeShows = (pad: Pad.t) => {
  let {x, y, zoom} = pad.view
  let first = home(pad)
  Math.hypot(x -. first.x, y -. first.y) > 1. || Math.abs(zoom -. first.zoom) > 0.01
}

let goesHome = (pad: Pad.t) => pad.view = home(pad)

/** The drawing holds nothing: no line and no paint. */
let isEmpty = (pad: Pad.t) => pad.strokes == [] && pad.paper.tiles->Dict.keysToArray == []

/** The pixels of the image for one pad unit: those of the screen, with at
 * most 3000 on its longer side. */
let imageScale = (pad: Pad.t, ~ratio) => {
  let {width, height} = Pad.framed(pad, ~page=?pad.wetPage)
  Math.min(ratio, 3000. /. Math.max(1., Math.max(width, height)))
}

/** The check: the host gets the image of the page as a PNG in base64, or
 * none for an empty drawing. It decides to send it or to drop it. */
let ends = (pad: Pad.t, ~ratio, ~onDone: option<string> => unit) =>
  isEmpty(pad)
    ? Promise.resolve(onDone(None))
    : pad.image(~scale=imageScale(pad, ~ratio))->Promise.thenResolve(onDone)
