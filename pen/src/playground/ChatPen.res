// The pen of the chat page: on a phone, `mobile`, so one finger
// draws and the tray is docked at the bottom with the
// board under it. On an iPad, the tray floats. It has wet paper and the back guard, and the gravity on a phone. The check gives the image of
// what the screen shows to the chat. It keeps its settings in the browser, under
// the name of the phone page that it was.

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

/** The settings the page kept. A new page starts as the croquis did, with its
 * colors, and its pen, blue and 6 px wide. The gravity is on only on a phone:
 * an iPad has the pressure (Anna, 2026-12-31). */
let settings = switch Browser.stored(settingsKey)->Option.flatMap(text =>
  try Some(JSON.parseOrThrow(text)) catch {
  | _ => None
  }
) {
| Some(settings) => settings
| None =>
  JSON.Object(
    Dict.fromArray([
      ("gravity", JSON.Boolean(onPhone)),
      ("color", JSON.String("#2f6fd0ff")),
      ("width", JSON.Number(6.)),
      ("wells", wellsJson(wells)),
    ]),
  )
}

/** Before 2026-12-31, the page started with the gravity on an iPad too, and kept
 * it. It goes off once there, and then the choice of the person stays. */
let settings = {
  let key = "pen.phone.gravityOnPhone"
  switch (settings, Browser.stored(key)) {
  | (Object(fields), None) if !onPhone => {
      Browser.stores(key, "1")
      JSON.Object(Dict.fromArray([...fields->Dict.toArray, ("gravity", JSON.Boolean(false))]))
    }
  | _ => settings
  }
}

/** The paper of the croquis, before the person sets one. */
let paper = "#fffdf7ff"

/** A try of the curves of the brush goes to the dev server, which writes it
 * in `pen/tune.log`. */
let logsTune: string => unit = %raw(`line => {
  fetch("__tune", {method: "POST", body: line}).catch(() => {})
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
    fetch("__trace", {method: "POST", body}).catch(() => {})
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

let pad = Pad.make(
  ~settings=onPhone ? settings : floats(settings),
  ~onSettings=settings => Browser.stores(settingsKey, JSON.stringify(settings)),
  ~onTune=logsTune,
  ~onTrace=traces,
  ~mobile=onPhone,
  // The limits of morse, so its phone page tries them.
  ~start=onPhone ? 2. : 1.,
  ~zoom=onPhone ? (1., 32.) : Gesture.anyZoom,
  ~tiles=?onPhone ? Some(32) : None,
  ~page={...Pages.defaults, desk: paper},
)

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
    <div className="recorder chat-recorder">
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
          className="chat-home"
          ariaLabel="Back to the first view"
          onClick={_ => Check.goesHome(pad)}
        >
          {sign("M4 9V4H9M15 4H20V9M20 15V20H15M9 20H4V15")}
        </button>
      : React.null
  )
}

/** The buttons of the page go while the person chooses the region of the
 * preview. */
module Buttons = {
  @react.component
  let make = leaf((~children) => pad.region == None ? children : React.null)
}

module Page = {
  @react.component
  let make = (~onDone: option<string> => unit) =>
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
        tools={<Buttons>
          <Record />
          <Cases />
        </Buttons>}
      />
      <Buttons>
      <button
        className="chat-done"
        ariaLabel="Done"
        onClick={_ => {
          Browser.freesBack()
          ignore(Check.ends(pad, ~ratio=ratio(), ~onDone))
        }}
      >
        {sign("M5 12.5L10 17.5L19 7")}
      </button>
      <Home />
      </Buttons>
    </div>
}
