// The play page: the pen on the whole page, and a bar to choose the
// background, open and save the drawing as a pen file, and export it as a
// picture. The page allows wet paper. It keeps its last drawing in the browser
// as a pen file, with its page settings and its paint.

open TiliaReact

let settingsKey = "pen.play.settings"

/** The settings the page kept: the pen, the wells, the board of paint and
 * the place of the tray. A page from before kept only its picker. A new
 * page opens on the ring. */
let settings = switch Browser.stored(settingsKey)->Option.flatMap(text =>
  try Some(JSON.parseOrThrow(text)) catch {
  | _ => None
  }
) {
| Some(settings) => settings
| None =>
  JSON.Object(
    Dict.fromArray([("picker", JSON.String(Browser.stored("pen.play.picker")->Option.getOr("R")))]),
  )
}

/** `?mobile` is a phone: the tray is docked at the bottom of the window, and
 * the finger draws. */
let mobile: bool = %raw(`new URLSearchParams(location.search).has("mobile")`)

let pad = Pad.make(
  ~settings,
  ~onSettings=settings => Browser.stores(settingsKey, JSON.stringify(settings)),
  ~pages=true,
  ~mobile,
)

/** White, cream, a light grey and a dark slate, as the desk keeps a color:
 * "#rrggbbaa". */
let swatches = ["#ffffffff", "#f6f1e3ff", "#e4e4e1ff", "#2f353dff"]

let drawingKey = "pen.play.drawing"

/** Where the page kept the paint before the pen file held it. */
let paintKey = "pen.play.paint"

/** Sets the color under the pages: the pen's desk. */
let setBackground = (color: string) => pad.setsDesk(color)

/** The background as a CSS color: the desk, or the theme's ground when the
 * desk has no color. */
let ground: unit => string = %raw(`() => getComputedStyle(document.documentElement).getPropertyValue("--bg").trim() || "#ffffff"`)

let background = () => pad.page.desk == "" ? ground() : Ink.opaque(pad.page.desk)

/** The ring of the custom color while the pen holds it, and the color it
 * reached. */
let (ring, setsRing) = Tilia.signal((None: option<(Rings.ring, option<Color.t>)>))

/** A grey has no hue to turn: its ring opens on the tray's green. */
let ringBase = () => {
  let color = Color.ofHex(pad.page.desk)
  pad.page.desk == "" || color.c < Rings.grey ? Tray.green : color
}

let opensRing = (at: Rings.spot) =>
  setsRing(Some((Tray.ringAt(at, ringBase(), ~window=pad.window), None)))

/** The angle of the pen around the center gives the hue. */
let movesRing = (at: Rings.spot) =>
  ring.value->Option.forEach(((ring, _)) =>
    setsRing(Some((ring, Some(Rings.hueAt(ring, at, ~gaps=false)))))
  )

/** The lift keeps the color the pen reached, as on a well of the tray. */
let closesRing = (~keeps) => {
  switch ring.value {
  | Some((_, Some(color))) if keeps => setBackground(Color.hex(color))
  | _ => ()
  }
  setsRing(None)
}

let downloads: (string, string) => unit = %raw(`(name, url) => {
  const link = document.createElement("a")
  link.href = url
  link.download = name
  document.body.appendChild(link)
  link.click()
  link.remove()
}`)

let urlOf: (
  'a,
  string,
) => string = %raw(`(data, type) => URL.createObjectURL(new Blob([data], {type}))`)
let revokes: string => unit = %raw(`url => setTimeout(() => URL.revokeObjectURL(url), 1000)`)

let downloadsBlob = (name, data, kind) => {
  let url = urlOf(data, kind)
  downloads(name, url)
  revokes(url)
}

/** "drawing-2026-12-04-1530", in local time. */
let stem: unit => string = %raw(`() => {
  const now = new Date()
  const two = value => String(value).padStart(2, "0")
  return "drawing-" + now.getFullYear() + "-" + two(now.getMonth() + 1) + "-" + two(now.getDate()) + "-" + two(now.getHours()) + two(now.getMinutes())
}`)

/** The pen file, with the paint. The one that the browser keeps has no
 * preview. */
let fileOf = (~look=?) => Saving.encode(pad, ~look)

/** A pen file's drawing, its paint and its page settings, or nothing when it
 * does not read. */
let reads = async (bytes: File.bytes) =>
  try {
    let strokes = File.decode(bytes)
    let page = File.pageOf(bytes)
    let paper = await File.paperOf(bytes)
    pad.loads(strokes, ~paper, ~angle=File.angleOf(bytes))
    page->Option.forEach(pad.setsPage)
    true
  } catch {
  | _ => false
  }

/** Keeps the drawing in the browser as the last pen. When the paint is too
 * large for the browser, it keeps the rest. */
let keeps = async () =>
  if Keeping.stores(drawingKey, await fileOf()) {
    Browser.stores(paintKey, "")
  } else {
    let strokes = await File.encode(pad.strokes, pad.settings, ~withPressure=true, ~page=pad.page, ~angle=Gesture.View.angleOf(pad.view))
    Keeping.stores(drawingKey, strokes)->ignore
  }

/** The last drawing. Its paint takes a moment to read, so the page shows
 * after it. */
let comesBack = async () => {
  switch Keeping.stored(drawingKey) {
  | Some(bytes) => (await reads(bytes))->ignore
  | None => ()
  }
  switch Browser.stored(paintKey) {
  | Some(text) if text != "" => pad.soaks(text)
  | _ => ()
  }
  Keeping.watches(
    pad,
    ~changes=() => [Keeping.any(pad.strokes), Keeping.any(pad.page), Keeping.any(pad.wetted), Keeping.any(pad.view.angle)],
    ~saves=() => keeps()->ignore,
  )
}

/** The paper holds paint. The paint changes in place: the count of its
 * changes tells a view to read it again. */
let painted = () => {
  pad.wetted->ignore
  pad.paper.tiles->Dict.keysToArray->Array.length > 0
}

/** The pen file, as lea names it: ".pen". */
let saves = async () => downloadsBlob(`${stem()}.pen`, await fileOf(~look=Saving.usual), "application/octet-stream")

/** The bytes of the file the input chose, or none. The input forgets it, so
 * the same file opens again. */
let chosen: ReactEvent.Form.t => promise<option<File.bytes>> = %raw(`async event => {
  const input = event.target
  const file = input.files && input.files[0]
  input.value = ""
  return file ? new Uint8Array(await file.arrayBuffer()) : undefined
}`)

/** A pen file replaces the drawing, its paint and its page settings, and becomes the
 * last pen. A file that does not read leaves the drawing as it is. */
let opens = async event =>
  switch await chosen(event) {
  | Some(bytes) =>
    if await reads(bytes) {
      await keeps()
    }
  | None => ()
  }

@send external clicks: Dom.element => unit = "click"

/** The SVG holds the ink on the desk, so it takes the theme of the desk. */
let exportsSvg = () => {
  let (theme, tokens) = switch pad.page.desk {
  | "" => (pad.theme, pad.tokens)
  | desk => Pad.themed(pad, Pad.themeOfColor(desk))
  }
  Export.svg(
    pad.strokes,
    ~settings=pad.settings,
    ~theme,
    ~tokens,
    ~background=background(),
  )->Option.forEach(svg => downloadsBlob(`${stem()}.svg`, svg, "image/svg+xml"))
}

let exportsPdf = () =>
  Export.pdf(
    pad.strokes,
    ~settings=pad.settings,
    ~themeOf=stroke => Pad.inkTheme(pad, stroke),
    ~page=pad.page,
    ~canvas=?pad.canvas,
  )->Option.forEach(pdf => downloadsBlob(`${stem()}.pdf`, pdf, "application/pdf"))

/** The longest side of the PNG, in pixels: a GPU draws at least this size. */
let largest = 4096.

/** The box of the ink and of the paint. */
let drawn = () =>
  switch (Export.bounds(pad.strokes, ~settings=pad.settings), Wet.bounds(pad.paper)) {
  | (Some(ink), Some(paint)) => Some(Export.union(ink, paint))
  | (ink, paint) => ink->Option.orElse(paint)
  }

let exportsPng = async () =>
  switch drawn() {
  | Some(box) => {
      let width = box.right -. box.left
      let height = box.bottom -. box.top
      let scale = Math.min(2., largest /. Math.max(width, height))
      switch await pad.snapshot(~x=box.left, ~y=box.top, ~width, ~height, ~scale) {
      | Some(png) => downloads(`${stem()}.png`, `data:image/png;base64,${png}`)
      | None => ()
      }
    }
  | None => ()
  }

let captures: ReactEvent.Pointer.t => unit = %raw(`event => event.currentTarget.setPointerCapture(event.pointerId)`)

let spotOf = (event: ReactEvent.Pointer.t): Rings.spot => {
  x: event->ReactEvent.Pointer.clientX->Int.toFloat,
  y: event->ReactEvent.Pointer.clientY->Int.toFloat,
}

/** The fifth swatch: a hold opens the ring of colors under it. */
module Custom = {
  @react.component
  let make = leaf(() => {
    let desk = pad.page.desk
    let custom = desk != "" && !(swatches->Array.includes(desk))
    <button
      className={custom ? "play__swatch play__custom on" : "play__swatch play__custom"}
      title="custom color"
      style={{"--custom": custom ? desk : "transparent"}->Obj.magic}
      onPointerDown={event => {
        captures(event)
        opensRing(spotOf(event))
      }}
      onPointerMove={event => movesRing(spotOf(event))}
      onPointerUp={_ => closesRing(~keeps=true)}
      onPointerCancel={_ => closesRing(~keeps=false)}
    />
  })
}

let number = Ink.number

/** The ring of the custom color, over the page, in screen pixels. */
module Ring = {
  @react.component
  let make = leaf(() =>
    switch ring.value {
    | Some((ring, value)) =>
      <svg className="tray__ring">
        <RingsView.RingSlices ring gaps=false memoKey={RingsView.ringKey(ring)} />
        {RingsView.center(ring.center, ~before=ring.base, ~selected=value->Option.getOr(ring.base))}
      </svg>
    | None => React.null
    }
  )
}

/** A blank pad that keeps the desk, the page settings, the wells and the board,
 * kept as the last pen. */
let clears = () => {
  pad.clears()
  keeps()->ignore
}

let (confirming, setsConfirming) = Tilia.signal(false)

/** A pointer down anywhere but on the confirm calls it off. */
let downsElsewhere: (unit => unit) => unit => unit = %raw(`callback => {
  const down = event => {
    if (!(event.target && event.target.closest && event.target.closest(".play__clear"))) callback()
  }
  document.addEventListener("pointerdown", down, true)
  return () => document.removeEventListener("pointerdown", down, true)
}`)

/** The word clear, and in its place the confirm: "clear?" with yes and no. */
module Clear = {
  @react.component
  let make = leaf(() => {
    let open_ = confirming.value
    React.useEffect1(
      () => open_ ? Some(downsElsewhere(() => setsConfirming(false))) : None,
      [open_],
    )
    open_
      ? <span className="play__clear">
          <span> {React.string("clear?")} </span>
          <button
            className="word"
            onClick={_ => {
              setsConfirming(false)
              clears()
            }}
          >
            {React.string("yes")}
          </button>
          <button className="word" onClick={_ => setsConfirming(false)}>
            {React.string("no")}
          </button>
        </span>
      : <button
          className="word play__clear"
          disabled={pad.strokes == [] && !painted()}
          onClick={_ => setsConfirming(true)}
        >
          {React.string("clear")}
        </button>
  })
}

/** Raised at each change that the page serves, so a reload shows that it
 * took. */
let version = "v16"

/** The bar: the background swatches, Open, Save, Export, Clear and the
 * version. */
module Bar = {
  @react.component
  let make = leaf(() => {
    let blank = pad.strokes == []
    let input = React.useRef(Nullable.null)
    <div className="play">
      <span className="play__swatches">
        {swatches
        ->Array.map(color =>
          <button
            key=color
            className={pad.page.desk == color ? "play__swatch on" : "play__swatch"}
            title={Ink.opaque(color)}
            style={{background: color}}
            onClick={_ => setBackground(color)}
          />
        )
        ->React.array}
        <Custom />
      </span>
      // Safari on the iPad greys out a file whose extension it does not
      // know, so the input asks for no type.
      <input
        type_="file"
        ref={ReactDOM.Ref.domRef(input)}
        style={{display: "none"}}
        onChange={event => opens(event)->ignore}
      />
      <button className="word" onClick={_ => input.current->Nullable.forEach(clicks)}>
        {React.string("open")}
      </button>
      <button className="word" disabled={blank && !painted()} onClick={_ => saves()->ignore}>
        {React.string("save")}
      </button>
      <span className="play__export">
        <span> {React.string("export")} </span>
        {pad.page.on
          ? <button className="word" disabled=blank onClick={_ => exportsPdf()}>
              {React.string("pdf")}
            </button>
          : <>
              <button className="word" disabled=blank onClick={_ => exportsSvg()}>
                {React.string("svg")}
              </button>
              <button
                className="word" disabled={blank && !painted()} onClick={_ => exportsPng()->ignore}
              >
                {React.string("png")}
              </button>
            </>}
      </span>
      <Clear />
      <span className="play__version"> {React.string(version)} </span>
    </div>
  })
}

module Page = {
  @react.component
  let make = leaf(() =>
    <ScribbleView
      pad
      tools={<>
        <Bar />
        <Ring />
      </>}
    />
  )
}

comesBack()
->Promise.thenResolve(() =>
  switch ReactDOM.querySelector("#root") {
  | Some(root) => ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Page />)
  | None => ()
  }
)
->ignore
