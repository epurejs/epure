// The phone page: the pen with the host option `finger`, so one finger
// draws, and on a phone `mobile`, so the tray is docked at the bottom with the
// board under it. On an iPad, the tray floats. The page has wet paper, the gravity and the back guard. The check gives the image of
// what the screen shows: the page shows it at the top left, as a chat would, and a tap on
// it drops it. It keeps its settings in the browser.
//
// A long press on the drop opens the brushes: gouache, the wet paper of the
// pad, or a brush in a layer over the paper, oil, ink or pencil (`PaintLive`). Oil is
// `PaintBrush.Oil2`. A first try (Anna, 2026-12-23).

open TiliaReact

let settingsKey = "pen.phone.settings"

/** The seven colors of the croquis, in the first row of wells. */
let firstRow = [
  "#ffffffff",
  "#111111ff",
  "#d6453dff",
  "#e0a21bff",
  "#3c9d4eff",
  "#2f6fd0ff",
  "#b2459eff",
]

let wellsJson: array<
  option<Tray.well>,
> => JSON.t = %raw(`wells => wells.map(well => (well ? {...well} : null))`)

let wells = Tray.first()->Array.mapWithIndex((well, index) =>
  switch firstRow[index] {
  | Some(color) => Some({Tray.color: color})
  | None => well
  }
)

/** The page runs on a phone: its tray is docked. On an iPad or a desktop the
 * tray floats (Anna, 2026-12-24: docked, it was huge on the iPad). It reads
 * the screen and not the window, so a narrow split view on the iPad floats
 * too. */
let onPhone: bool = %raw(`Math.min(screen.width, screen.height) < 600`)

/** The floating tray shows at the start, under the buttons of the page when
 * it has no place yet. */
let floats: JSON.t => JSON.t = %raw(`settings => ({...settings, trayHidden: false, tray: settings.tray ?? {x: 16, y: 130}})`)

/** The settings the page kept. A new page starts as the croquis did: the
 * gravity on, its colors, and its pen, blue and 6 px wide. */
let settings = switch Browser.stored(settingsKey)->Option.flatMap(text =>
  try Some(JSON.parseOrThrow(text)) catch {
  | _ => None
  }
) {
| Some(settings) => settings
| None =>
  JSON.Object(
    Dict.fromArray([
      ("gravity", JSON.Boolean(true)),
      ("color", JSON.String("#2f6fd0ff")),
      ("width", JSON.Number(6.)),
      ("wells", wellsJson(wells)),
    ]),
  )
}

/** The paper of the croquis, before the person sets one. */
let paper = "#fffdf7ff"

/** A try of the curves of the brush goes to the dev server, which writes it
 * in `pen/tune.log`. */
let logsTune: string => unit = %raw(`line => {
  fetch("/__tune", {method: "POST", body: line}).catch(() => {})
}`)

/** The trace of a device, temporary: the pointer events of the whole page,
 * with the part under them, and each step of the tray and of the gestures,
 * go to the dev server, which writes them in `pen/trace.log`. A run of
 * moves of one pointer is one line with a count. The lines leave in
 * batches, every 300 ms. */
let traces: string => unit = %raw(`(() => {
  let lines = []
  let start = performance.now()
  let stamp = () => (performance.now() - start).toFixed(0).padStart(6)
  let moves = null
  let ends = () => { if (moves) { lines.push(moves.line + " x" + moves.count); moves = null } }
  let push = line => { ends(); lines.push(stamp() + " " + line) }
  setInterval(() => {
    ends()
    if (lines.length === 0) return
    let body = lines.join("\n")
    lines = []
    fetch("/__trace", {method: "POST", body}).catch(() => {})
  }, 300)
  let partOf = target => {
    let element = target instanceof Element ? target : null
    let cell = element?.closest?.("[data-testid]")
    let name = element ? element.tagName.toLowerCase() + (element.className && typeof element.className === "string" ? "." + element.className.split(" ")[0] : "") : String(target)
    return (cell ? cell.dataset.testid + " " : "") + name
  }
  let hears = event => {
    let line = event.type + " " + event.pointerType + " id=" + event.pointerId
      + " (" + event.clientX.toFixed(0) + "," + event.clientY.toFixed(0) + ")"
      + " p=" + event.pressure.toFixed(2) + " " + partOf(event.target)
    if (event.type === "pointermove") {
      if (moves && moves.id === event.pointerId) { moves.count++; return }
      ends()
      moves = {id: event.pointerId, line: stamp() + " " + line, count: 1}
      return
    }
    push(line)
  }
  for (let name of ["pointerdown", "pointermove", "pointerup", "pointercancel", "gotpointercapture", "lostpointercapture"])
    window.addEventListener(name, hears, {capture: true, passive: true})
  for (let name of ["contextmenu", "selectstart", "touchcancel", "visibilitychange"])
    window.addEventListener(name, event => push(event.type + " " + partOf(event.target)), {capture: true, passive: true})
  push("start " + navigator.userAgent + " touch=" + navigator.maxTouchPoints + " " + innerWidth + "x" + innerHeight + " dpr=" + devicePixelRatio)
  return push
})()`)

/** The brushes of the page. The first one is the pad alone. */
let brushKey = "pen.phone.brush"
let paintsKey = "pen.phone.paints"
let brushes = ["gouache", "oil", "ink", "pencil"]
let kindOf = name =>
  switch name {
  | "oil" => Some(PaintBrush.Oil2)
  | "ink" => Some(PaintBrush.Ink)
  | "pencil" => Some(PaintBrush.Pencil)
  | _ => None
  }

/** The brush that the page kept, also under its name of before. */
let keptBrush = switch Browser.stored(brushKey) {
| Some("oil 2") => "oil"
| Some(name) if brushes->Array.includes(name) => name
| _ => "gouache"
}
let onBrush = ref((_, ~paints as _) => ())

let pad = Pad.make(
  ~brushes,
  ~onBrush=(name, ~paints) => onBrush.contents(name, ~paints),
  ~settings=onPhone ? settings : floats(settings),
  ~onSettings=settings => Browser.stores(settingsKey, JSON.stringify(settings)),
  ~onTune=logsTune,
  ~onTrace=traces,
  ~wet=true,
  ~finger=true,
  ~mobile=onPhone,
  ~page={...Pages.defaults, desk: paper},
)

/** The layer of the brushes that paint, made at its first use. */
let layer: ref<option<PaintLive.t>> = ref(None)

/** The lines of the brush before soak into the paper. */
let switching = ref(false)

/** The pad takes this brush, and paints nothing again (Anna, 2026-12-23):
 * the lines of the brush before soak into the pad's paper as their picture,
 * so the drawing stays flat under the next lines. The vector lines stay as
 * they are, above the paint (Anna, 2026-12-24). With `paints` false, the pen
 * draws vector lines, and the brush waits. Ink has the level and the drop of
 * the pad's brush. */
let takesBrush = (name, ~paints, ~start=false, ~then=() => ()) => {
  let kind = paints ? kindOf(name) : None
  let ends = () => {
    switching := false
    layer.contents->Option.forEach(PaintLive.stops)
    pad.hostBrush = Some(name)
    pad.hostLevels = kind == Some(PaintBrush.Ink)
    pad.hostDry = kind == Some(PaintBrush.Pencil)
    pad.hostLayer = kind == None
      ? None
      : Some(() => layer.contents->Option.flatMap(PaintLive.pictures))
    pad.hostLines = kind == None ? None : Some(name)
    pad.glimpse = None
    Browser.stores(brushKey, name)
    Browser.stores(paintsKey, paints ? "yes" : "no")
    // At the start, gouache leaves the paper as it was: wet or dry.
    let paper = paints && kind == None ? "wet" : "strokes"
    if pad.settings.paper != paper && !(start && kind == None) {
      pad.sets({...pad.settings, paper})
    }
    then()
  }
  if pad.strokes->Array.some(stroke => Pad.hostPaints(pad, stroke)) {
    switching := true
    pad.flattens(ends)
  } else {
    ends()
  }
}

/** The lines of the brush soak into the paper, and the brush stays. Then the
 * function runs. */
let flattens = then =>
  switch pad.hostBrush {
  | Some(name) if pad.strokes->Array.some(stroke => Pad.hostPaints(pad, stroke)) =>
    takesBrush(name, ~paints=true, ~then)
  | _ => then()
  }

onBrush :=
  (
    (name, ~paints) =>
      if !switching.contents {
        takesBrush(name, ~paints)
      }
  )

takesBrush(keptBrush, ~paints=Browser.stored(paintsKey) != Some("no"), ~start=true)

let rec paints = _ => {
  // While the lines soak, the layer keeps its picture for the pad.
  if !switching.contents {
    switch pad.hostLayer != None ? pad.hostBrush->Option.flatMap(kindOf) : None {
    // Undo past a switch can give the wet paper back.
    | Some(_) if pad.settings.paper == "wet" => takesBrush("gouache", ~paints=true)
    | Some(kind) => {
        if layer.contents == None {
          layer := PaintLive.make()
        }
        layer.contents->Option.forEach(layer =>
          PaintLive.frames(layer, pad, kind, ~levels=pad.hostLevels)
        )
      }
    | None => layer.contents->Option.forEach(PaintLive.stops)
    }
  }
  Browser.frame(paints)
}
Browser.frame(paints)

let sign = (d: string) =>
  <svg viewBox="0 0 24 24" ariaHidden=true>
    <path d />
  </svg>

let ratio: unit => float = %raw(`() => window.devicePixelRatio || 1`)

/** The recorder, under the switch to the croquis: + clears the page and
 * starts a recording, ■ stops it and sends it to the dev server, which keeps
 * it as `pen/cases/case-<n>.json`. The list then opens to name it. */
module Record = {
  @react.component
  let make = leaf(() => {
    let recording = Recorder.current.value->Option.isSome
    <div className="recorder phone-recorder">
      <button
        className={recording ? "sign sign--record on" : "sign sign--record"}
        ariaLabel={recording ? "Stop and keep the recording" : "Record a drawing"}
        onClick={_ =>
          if recording {
            Recorder.stops(pad)
            ->Promise.thenResolve(name => name->Option.forEach(name => Cases.opens(~chosen=name)))
            ->ignore
          } else {
            Cases.closes()
            Recorder.starts(pad, ~screen={width: pad.pane.width, height: pad.pane.height})
          }}
      >
        <Icon svg={recording ? Icon.stop : Icon.record} />
      </button>
      {recording
        ? <span className="recorder__said"> {React.string("recording")} </span>
        : <button
            className="recorder__cases"
            onClick={_ => Cases.shown.value ? Cases.closes() : Cases.opens()}
          >
            {React.string("cases")}
          </button>}
      <span className="recorder__said"> {React.string(recording ? "" : Recorder.said.value)} </span>
    </div>
  })
}

/** The home button, once the view moved: a tap gives the first view back. */
module Home = {
  @react.component
  let make = leaf(() =>
    Check.homeShows(pad)
      ? <button
          className="phone-home"
          ariaLabel="Back to the first view"
          onClick={_ => Check.goesHome(pad)}
        >
          {sign("M4 9V4H9M15 4H20V9M20 15V20H15M9 20H4V15")}
        </button>
      : React.null
  )
}

module Page = {
  @react.component
  let make = (~onDone: option<option<string> => unit>=?) => {
    let (image, setImage) = React.useState(() => None)
    <div
      style={{display: "contents"}}
      onPointerUp={_ => {
        // With a drawing, a swipe to go back keeps the page.
        Browser.holdsBack(~keeps=() => !Check.isEmpty(pad))

        // Safari gives the tilt only from a tap.
        if pad.settings.gravity {
          Browser.asksTilt()
        }
      }}
    >
      <ScribbleView
        pad
        onPoint={(kind, event, at) => Recorder.keeps(pad, kind, event, at)}
        tools={<>
          <Record />
          <Cases />
        </>}
      />
      <button
        className="phone-done"
        ariaLabel="Done"
        onClick={_ => {
          Browser.freesBack()
          ignore(Check.ends(pad, ~ratio=ratio(), ~onDone=onDone->Option.getOr(given => setImage(_ => given))))
        }}
      >
        {sign("M5 12.5L10 17.5L19 7")}
      </button>
      <Home />
      {switch image {
      | Some(png) =>
        <img
          className="phone-image"
          src={`data:image/png;base64,${png}`}
          onClick={_ => setImage(_ => None)}
        />
      | None => React.null
      }}
    </div>
  }
}

switch ReactDOM.querySelector("#root") {
| Some(root) => ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Page />)
| None => ()
}
