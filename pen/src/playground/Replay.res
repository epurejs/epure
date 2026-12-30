// replay.html?case=case-7: one recorded case, drawn by the pen at its real
// speed, with the settings it was recorded with. `&end` draws it at once.
// The chat page shows it in a frame of the size of the recording's screen.

let query: string => option<string> = %raw(`name => new URLSearchParams(location.search).get(name) ?? undefined`)

let load: string => promise<Case.t> = %raw(`async name => {
  const response = await fetch("/__cases?name=" + encodeURIComponent(name))
  if (!response.ok) throw new Error("no case " + name)
  return await response.json()
}`)

/** The case holds the tilt of its phone: this device's is not heard. */
let deafens: unit => unit = %raw(`() =>
  window.addEventListener("deviceorientation", event => event.stopImmediatePropagation(), true)`)

/** Tells the page, and a test, that the case is drawn. */
let marksEnd: unit => unit = %raw(`() => { document.documentElement.dataset.replayed = "yes" }`)

module Page = {
  @react.component
  let make = (~case: Case.t) => {
    let pad = React.useMemo0(() => {
      let pad = Pad.make(
        ~settings=?(case.finger == Some(true) ? case->Case.holding(Dict.fromArray([("finger", JSON.Boolean(true))])) : case).settings,
        ~mobile=case.mobile->Option.getOr(false),
        ~page={...Pages.defaults, desk: "#fffdf7ff"},
      )
      pad.fits({width: case.screen.width, height: case.screen.height})
      pad
    })
    React.useEffect0(() => {
      let player = Case.player(pad, case)
      let start = ref(None)
      let stopped = ref(false)
      let rec tick = now =>
        if !stopped.contents {
          let from = start.contents->Option.getOr(now)
          start := Some(from)
          let until = query("end") == None ? now -. from : Case.duration(case)
          Tilia.batch(() => Case.plays(player, ~until))
          until < Case.duration(case) ? Browser.frame(tick) : marksEnd()
        }
      Browser.frame(tick)
      Some(() => stopped := true)
    })
    <ScribbleView pad tray=React.null />
  }
}

let root = ReactDOM.querySelector("#root")->Option.map(root => ReactDOM.Client.createRoot(root))
let shows = element => root->Option.forEach(root => root->ReactDOM.Client.Root.render(element))

deafens()
load(query("case")->Option.getOr(""))
->Promise.thenResolve(case => shows(<Page case={...case, events: Case.trimmed(case.events)} />))
->Promise.catch(_ => Promise.resolve(shows(<p> {React.string("No such case.")} </p>)))
->ignore
