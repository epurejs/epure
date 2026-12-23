// The recorder, a temporary tool: + starts a recording on a blank page, ■
// stops it and sends it to the dev server, which keeps it in
// pen/cases. It records the pointer events as the pad takes them, with their
// time, the tilt of the phone, and the pad's settings at the start.

type recording = {
  start: float,
  screen: Case.screen,
  view: Gesture.view,
  settings: JSON.t,
  events: array<Case.event>,
  /** Stops to hear the tilt. */
  deafens: unit => unit,
}

let (current, sets) = Tilia.signal((None: option<recording>))

/** The name of the last case kept, or why it was not. */
let (said, says) = Tilia.signal("")

let post: string => promise<string> = %raw(`async body => {
  const response = await fetch("/__cases", { method: "POST", body })
  if (!response.ok) throw new Error("the server answered " + response.status)
  return (await response.json()).name
}`)

external json: 'a => JSON.t = "%identity"

/** The pad's settings alone. A pad made from saved settings also carries the
 * wells, the board and the tray in them: they are the person's, and go. */
let settingsOf: Ink.settings => JSON.t = %raw(`settings => {
  const { wells, board, tray, trayHidden, ...rest } = settings
  return rest
}`)

let starts = (pad: Pad.t, ~screen: Case.screen) => {
  pad.clears()
  pad.brush = None
  says("")
  let start = Browser.now()
  let events = []
  let tilt = ref(None)
  // A change under a fifth of a degree does not show.
  let deafens = pad.settings.gravity
    ? Browser.tilts(beta =>
        if tilt.contents->Option.mapOr(true, before => Math.abs(before -. beta) > 0.2) {
          tilt := Some(beta)
          events->Array.push({
            Case.kind: "tilt",
            id: -1,
            pointer: "",
            x: 0.,
            y: 0.,
            p: beta,
            t: Browser.now() -. start,
          })
        }
      )
    : () => ()
  sets(Some({start, screen, view: pad.view, settings: settingsOf(pad.settings), events, deafens}))
}

/** Keeps one event, if a recording runs. */
let keeps = (pad: Pad.t, kind: string, event: Browser.pointerEvent, pointer: Gesture.pointer) =>
  current.value->Option.forEach(recording => {
    let t = Math.max(0., event.timeStamp -. recording.start)
    // The tray may have changed the pen since the last touch.
    if kind == "down" {
      recording.events->Array.push({
        kind: "set",
        id: -1,
        pointer: "",
        x: 0.,
        y: 0.,
        p: 0.,
        t,
        settings: settingsOf(pad.settings),
        brush: ?(pad.brush->Option.map(({color, load}): Wet.brush => {color, load})),
      })
    }
    recording.events->Array.push({
      kind,
      id: event.pointerId,
      pointer: event.pointerType,
      x: pointer.x,
      y: pointer.y,
      p: pointer.pressure,
      t,
    })
  })

/** Stops the recording and sends it. Answers the name of the case, or none
 * when nothing was drawn or the server did not keep it. */
let stops = async (pad: Pad.t) =>
  switch current.value {
  | None => None
  | Some(recording) => {
      sets(None)
      recording.deafens()
      if !(recording.events->Array.some(event => event.kind == "down")) {
        says("nothing drawn")
        None
      } else {
        try {
          let name = await post(
            JSON.stringify(
              json({
                "screen": recording.screen,
                "view": recording.view,
                "settings": recording.settings,
                "finger": pad.finger,
                "mobile": pad.mobile,
                "events": Case.trimmed(recording.events),
              }),
            ),
          )
          says(name)
          Some(name)
        } catch {
        | JsExn(error) => {
            says(error->JsExn.message->Option.getOr("not kept"))
            None
          }
        }
      }
    }
  }
