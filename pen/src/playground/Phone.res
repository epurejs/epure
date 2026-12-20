// The phone page: the pen with the host option `finger`, so one finger
// draws, on the whole page, with wet paper and the gravity. The tray is the
// pen's own, until the phone view comes. It keeps its settings in the
// browser.

let settingsKey = "pen.phone.settings"

/** The settings the page kept. A new page starts with the gravity on. */
let settings = switch Browser.stored(settingsKey)->Option.flatMap(text =>
  try Some(JSON.parseOrThrow(text)) catch {
  | _ => None
  }
) {
| Some(settings) => settings
| None => JSON.Object(Dict.fromArray([("gravity", JSON.Boolean(true))]))
}

let pad = Pad.make(
  ~settings,
  ~onSettings=settings => Browser.stores(settingsKey, JSON.stringify(settings)),
  ~wet=true,
  ~finger=true,
)

// A finger tap draws, so it never shows the tray: the tray always shows.
pad.trayHidden = false

switch ReactDOM.querySelector("#root") {
| Some(root) => ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<ScribbleView pad />)
| None => ()
}
