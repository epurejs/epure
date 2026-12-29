// The pen file of a mounted pad: its strokes, its paint, and a preview drawn
// by the pad itself. The paint of the brush in hand is in the file too.

/** With `alpha`, the ground is clear, except where the pages or a PDF are.
 * Without, it takes the color around the drawing. A JPEG has no alpha. */
type format = Jpeg({quality: float}) | Png({alpha: bool}) | Webp({quality: float, alpha: bool})

/** What a preview is. The frame `Box` is the one that a person chose. Its
 * height follows the shape of the frame. A quality goes from 0 to 1. */
type look = {width: int, format: format, frame: Frame.t}

let usual = {width: 780, format: Jpeg({quality: 0.8}), frame: Close}

/** The same with a clear ground, so the preview lies on the color of a chat or a list. */
let clear = {...usual, format: Webp({quality: 0.8, alpha: true})}

/** The longest side of the picture that the frame is chosen on, in pixels. */
let studied = 1024.

let background: unit => string = %raw(`() => getComputedStyle(document.documentElement).getPropertyValue("--bg").trim() || "#ffffff"`)

/** The color around the drawing: the page's, the desk's, or the theme's. */
let paperOf = (pad: Pad.t) =>
  if pad.page.on {
    Ink.opaque(pad.page.color)
  } else {
    switch Pad.deskOf(pad) {
    | "" => background()
    | desk => Ink.opaque(desk)
    }
  }

/** A PNG in base64 on a canvas of this size, over a color, or on a clear
 * ground with none. */
type canvas
let lays: (string, int, int, option<string>) => promise<canvas> = %raw(`async (png, width, height, color) => {
  const image = new Image()
  image.src = "data:image/png;base64," + png
  await image.decode()
  const canvas = document.createElement("canvas")
  canvas.width = width
  canvas.height = height
  const context = canvas.getContext("2d", {willReadFrequently: true})
  if (color !== undefined) {
    context.fillStyle = color
    context.fillRect(0, 0, width, height)
  }
  context.imageSmoothingQuality = "high"
  context.drawImage(image, 0, 0, width, height)
  return canvas
}`)

/** The bytes of a canvas, and one pixel of its color. */
let pixelsOf: (canvas, string) => (File.bytes, (int, int, int)) = %raw(`(canvas, color) => {
  const context = canvas.getContext("2d")
  const {data} = context.getImageData(0, 0, canvas.width, canvas.height)
  context.fillStyle = color
  context.fillRect(0, 0, 1, 1)
  const [red, green, blue] = context.getImageData(0, 0, 1, 1).data
  return [new Uint8Array(data.buffer), [red, green, blue]]
}`)

/** The pixels of a canvas, with their alpha. */
let clearOf: canvas => File.bytes = %raw(`canvas =>
  new Uint8Array(canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height).data.buffer)`)

/** The file of a canvas, and its type: a browser that cannot write a type
 * gives a PNG. */
let writes: (canvas, string, option<float>) => promise<(string, File.bytes)> = %raw(`async (canvas, type, quality) => {
  const blob = await new Promise(resolve => canvas.toBlob(resolve, type, quality))
  if (!blob) throw new Error("the browser wrote no preview")
  return [blob.type, new Uint8Array(await blob.arrayBuffer())]
}`)

/** The box of the ink and of the paint, or none for a blank page. */
let boxOf = (pad: Pad.t) =>
  switch (Export.bounds(pad.strokes, ~settings=pad.settings, ~margin=0.), Wet.bounds(pad.paper)) {
  | (Some(ink), Some(paint)) => Some(Export.union(ink, paint))
  | (ink, paint) => ink->Option.orElse(paint)
  }

/** The picture of a frame, turned as the drawing is. */
let shot = async (pad: Pad.t, box: Ink.bounds, ~scale, ~width, ~height, ~color: option<string>=?) => {
  let angle = Pad.savedAngle(pad)
  let {x, y} = Frame.cornerOf(box, ~angle)
  switch pad->Pad.shoot(
    ~x,
    ~y,
    ~width=box.right -. box.left,
    ~height=box.bottom -. box.top,
    ~scale,
    ~clear=color == None,
    ~angle,
  ) {
  | Some(png) => Some(await lays(png, width, height, color))
  | None => None
  }
}

let pixels = value => Math.Int.max(1, Math.round(value)->Float.toInt)

/** The map that a frame is chosen on. Keep it to try several frames. */
let mapOf = async (pad: Pad.t): option<Frame.map> =>
  switch boxOf(pad) {
  | None => None
  | Some(box) => {
      let angle = Pad.savedAngle(pad)
      let box = Frame.turnedBox(box, ~angle)
      let (wide, high) = (box.right -. box.left, box.bottom -. box.top)
      let scale = Math.min(0.5, studied /. Math.max(wide, high))
      let (width, height) = (pixels(wide *. scale), pixels(high *. scale))
      let color = paperOf(pad)
      (await shot(pad, Frame.ofTurned(box, ~angle), ~scale, ~width, ~height, ~color))->Option.map(canvas => {
        let (bytes, paper) = pixelsOf(canvas, color)
        Frame.mapOf(bytes, ~width, ~height, ~paper, ~left=box.left, ~top=box.top, ~scale, ~angle)
      })
    }
  }

/** The frame of what the screen shows. */
let screenOf = (pad: Pad.t): Ink.bounds => {
  let {width, height} = pad.pane
  Gesture.View.toPad(pad.view, {x: width /. 2., y: height /. 2.})->Zone.sized(width /. pad.view.zoom, height /. pad.view.zoom)
}

/** The person chooses the region of the preview, on the drawing: the pad shows
 * it, and its tray becomes the bar of the region. Answers the frame for the
 * `look`, or none when the person goes back to the drawing. Call
 * `pad.flattens` before. With a canvas, the canvas is the frame, and nothing is asked. */
let region = async (pad: Pad.t, ~look=usual): option<Frame.t> => switch Pad.canvasFrame(pad) {
| Some(box) => Some(Frame.Box(box))
| None => {
  let map = await mapOf(pad)
  let choose = (frame: Frame.t) =>
    map->Option.flatMap(map => Frame.choose(map, frame, ~narrow=Int.toFloat(look.width) /. 2.))
  // A drawing where the map sees nothing, as white on white, shows its box.
  let angle = Pad.savedAngle(pad)
  let all = boxOf(pad)->Option.mapOr(screenOf(pad), box => Frame.turnedBox(box, ~angle)->Frame.ofTurned(~angle))
  let or = frame => choose(frame)->Option.getOr(all)
  let (close, fill, whole) = (or(Close), or(Fill), or(Whole))
  let frame = (kind: Zone.kind) =>
    switch kind {
    | Close => close
    | Fill => fill
    | Whole => whole
    }
  (await Promise.make((resolve, _) => Region.opens(pad, ~frame, ~ends=box => resolve(box))))->Option.map(box => Frame.Box(
    box,
  ))
}
}

/** The preview of the drawing, or none for a blank page and for a pad with no
 * mounted view. */
let preview = async (
  pad: Pad.t,
  ~look=usual,
  ~map: option<Frame.map>=?,
): option<File.preview> => {
  let frame = switch (Pad.canvasFrame(pad), look.frame, map) {
  | (Some(box), _, _) | (None, Box(box), _) => Some(box)
  | (None, frame, map) => {
      let map = switch map {
      | Some(map) => Some(map)
      | None => await mapOf(pad)
      }
      // Two pixels for a pad unit at most.
      map->Option.flatMap(map => Frame.choose(map, frame, ~narrow=Int.toFloat(look.width) /. 2.))
    }
  }
  switch frame {
  | None => None
  | Some(box) => {
      let wide = box.right -. box.left
      let scale = Int.toFloat(look.width) /. wide
      let height = pixels((box.bottom -. box.top) *. scale)
      let color = switch look.format {
      | Png({alpha: true}) | Webp({alpha: true}) => None
      | Jpeg(_) | Png(_) | Webp(_) => Some(paperOf(pad))
      }
      // Drawn twice as large, so the thin lines stay smooth.
      switch await shot(pad, box, ~scale=2. *. scale, ~width=look.width, ~height, ~color?) {
      | None => None
      | Some(canvas) => {
          let (kind, data) = switch look.format {
          | Jpeg({quality}) => await writes(canvas, "image/jpeg", Some(quality))
          | Png(_) => await writes(canvas, "image/png", None)
          // The codec, since Safari writes no WebP by itself.
          | Webp({quality}) => (
              "image/webp",
              await Webp.lossy(clearOf(canvas), look.width, height, quality),
            )
          }
          let image: File.image = switch kind {
          | "image/jpeg" => Jpeg
          | "image/webp" => Webp
          | _ => Png
          }
          Some({File.image, width: look.width, height, frame: box, data})
        }
      }
    }
  }
}

/** The pen file of the pad, with its paint, its preview and its angle. `look` says the
 * size, the type and the frame of the preview: `None` writes none. `loss` and
 * `webp` are those of `File.encode`. */
let encode = async (
  pad: Pad.t,
  ~look=Some(usual),
  ~loss=1,
  ~webp=Some(Webp.encode),
  ~withPressure=true,
  ~withTime=false,
): File.bytes => {
  let preview = switch look {
  | Some(look) => await preview(pad, ~look)
  | None => None
  }
  await File.encode(
    pad.strokes,
    pad.settings,
    ~withPressure,
    ~withTime,
    ~page=pad.page,
    ~paper=Pad.wholePaper(pad),
    ~loss,
    ~webp,
    ~preview?,
    ~angle=Pad.savedAngle(pad),
    ~canvas=?pad.canvas,
  )
}

/** The save of a mounted pad, in one call: the person chooses the region of the
 * preview on the drawing, then the host gets the whole file. With a canvas, nothing is
 * asked: the canvas is the preview. None for an empty
 * drawing, and when the person goes back to it. `Viewer` shows the file. */
let save = async (pad: Pad.t, ~look=clear): option<File.bytes> =>
  if Check.isEmpty(pad) {
    None
  } else {
    await Promise.make((done, _) => pad.flattens(() => done()))
    switch await region(pad, ~look) {
    | Some(frame) => Some(await encode(pad, ~look=Some({...look, frame})))
    | None => None
    }
  }
