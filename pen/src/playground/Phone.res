// The phone page: the pen with the host options `mobile` and `finger`, so the
// tray is docked at the bottom with the board under it, and one finger draws:
// wet paper, the gravity and the back guard. The check gives the image of
// what the screen shows: the page shows it at the top left, as a chat would, and a tap on
// it drops it. It keeps its settings in the browser.

open TiliaReact

let settingsKey = "pen.phone.settings"

/** The seven colors of the croquis, in the first row of wells. */
let firstRow = ["#ffffffff", "#111111ff", "#d6453dff", "#e0a21bff", "#3c9d4eff", "#2f6fd0ff", "#b2459eff"]

let wellsJson: array<option<Tray.well>> => JSON.t = %raw(`wells => wells.map(well => (well ? {...well} : null))`)

let wells = Tray.first()->Array.mapWithIndex((well, index) =>
  switch firstRow[index] {
  | Some(color) => Some({Tray.color: color})
  | None => well
  }
)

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

let pad = Pad.make(
  ~settings,
  ~onSettings=settings => Browser.stores(settingsKey, JSON.stringify(settings)),
  ~onTune=logsTune,
  ~wet=true,
  ~finger=true,
  ~mobile=true,
  ~page={...Pages.defaults, desk: paper},
)

let sign = (d: string) =>
  <svg viewBox="0 0 24 24" ariaHidden=true>
    <path d />
  </svg>

let ratio: unit => float = %raw(`() => window.devicePixelRatio || 1`)

/** The recorder, under the switch to the croquis: + clears the page and
 * starts a recording, ■ stops it and sends it to the dev server, with the
 * settings of the page, as `pen/cases/case-<n>.json`. Temporary. */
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
            let settings = Browser.stored(settingsKey)->Option.flatMap(text =>
              try Some(JSON.parseOrThrow(text)) catch {
              | _ => None
              }
            )
            Recorder.stops(~settings?, ())->ignore
          } else {
            Recorder.starts(pad, ~screen={width: pad.pane.width, height: pad.pane.height})
          }}
      >
        <Icon svg={recording ? Icon.stop : Icon.record} />
      </button>
      <span className="recorder__said"> {React.string(recording ? "recording" : Recorder.said.value)} </span>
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
  let make = () => {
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
      <ScribbleView pad onPoint=Recorder.keeps tools={<Record />} />
      <button
        className="phone-done"
        ariaLabel="Done"
        onClick={_ => {
          Browser.freesBack()
          ignore(Check.ends(pad, ~ratio=ratio(), ~onDone=given => setImage(_ => given)))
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
