// The simple work of a host: `Pen.res` gives these names as `Pen.save` and the rest.
// They are here since no module of the package can read `Pen`: it lists them all.

/** A pad: the state of a drawing and what a person can do on it. */
type t = Pad.t

/** The bytes of a drawing: its lines, its paint, its page, its angle and its preview. */
type file = File.bytes

/** A new pad, with a blank page. With `~canvas={width: 300., height: 400.}`, the
 * drawing has a sheet of this size, in CSS pixels at zoom 1, with room for sketches around it. `around: "#d9ccb4ff"`
 * in it colors the screen around the sheet; the sheet has the color `page.desk`,
 * or `page.color` with the pages on. */
let make = Pad.make

/** The person draws on the pad: `<Pen.Draw pad />`. */
module Draw = ScribbleView

/** The drawing of a file, to look at: `<Pen.View file />`. While the file loads, give
 * nothing with `?file`, or its first bytes: the preview then shows at once. With
 * `fill`, the drawing covers the box of the host. Another drawing needs another
 * `key`. */
module View = {
  @react.component
  let make = (~file: option<file>=?, ~alt=?, ~fill=?, ~otherwise=?, ~theme=?) =>
    <Viewer bytes=file ?alt ?fill ?otherwise ?theme />
}

/** The person chooses the preview, then the host gets the file. With a canvas, nothing is
 * asked: the preview is the canvas. None for an empty
 * drawing, and when the person goes back to it. The pad must be on the screen. */
let save = (pad: t): promise<option<file>> => Saving.save(pad)

/** The pad opens a file, to go on with its drawing: a new history starts. The preview's
 * part of the drawing is in the middle, at the angle that the person left. A file that does
 * not read throws, and leaves the pad as it is. */
let load = async (pad: t, file: file) => {
  let strokes = File.decode(file)
  let page = File.pageOf(file)
  let angle = File.angleOf(file)
  let canvas = File.canvasOf(file)
  let paper = await File.paperOf(file)
  Tilia.batch(() => {
    page->Option.forEach(pad.setsPage)
    pad.canvas = canvas
    pad.loads(strokes, ~paper)
    if pad.shoots == None {
      pad.pane = Browser.windowOr(pad.pane)
    }
    let {width, height} = pad.pane
    let first = pad.firstView
    pad.view = switch (canvas, File.previewOf(file)) {
    | (Some(canvas), _) => Pad.canvasView(pad, canvas, ~angle)
    | (None, Some({frame})) =>
      let whole = Frame.zoomOf(frame, ~width, ~height)
      Gesture.View.holding(
        ~pad=Zone.middleOf(frame),
        ~at={x: width /. 2., y: height /. 2.},
        ~zoom=Gesture.within(Math.min(whole, first.zoom), ~zooms=pad.zooms),
        ~angle,
      )
    | (None, None) => Gesture.View.about(first, ~at={x: width /. 2., y: height /. 2.}, ~angle)
    }
  })
}

/** A blank page, straight, at the first view. */
let clear = (pad: t) =>
  Tilia.batch(() => {
    pad.clears()
    Check.goesHome(pad)
  })
