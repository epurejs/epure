// The list of the recorded cases on the phone page: a tap on a case opens
// it, to replay it, name it or delete it. The dev server keeps the cases.

open TiliaReact

type summary = {
  name: string,
  title?: string,
  screen: Case.screen,
  /** The duration. */
  ms: float,
  /** What drew it: "pen", "touch" or "mouse". */
  pointers: array<string>,
}

let (all, setsAll) = Tilia.signal(([]: array<summary>))
let (shown, shows) = Tilia.signal(false)
let (chosen, chooses) = Tilia.signal((None: option<string>))
let (replayed, setsReplayed) = Tilia.signal((None: option<summary>))
/** The case whose delete waits for a second tap. */
let (doomed, dooms) = Tilia.signal((None: option<string>))
let (failed, fails) = Tilia.signal("")

/** The strokes that a brush must draw well, as names in one tap. */
let names = [
  "slow line",
  "fast line",
  "tight curve",
  "zigzag",
  "self-crossing",
  "dots",
  "light to hard",
  "scribble fill",
]

let ask: (
  string,
  string,
  option<string>,
) => promise<JSON.t> = %raw(`async (method, query, body) => {
  const response = await fetch("/__cases?" + query, { method, body })
  if (!response.ok) throw new Error("the server answered " + response.status)
  return await response.json()
}`)

external summaries: JSON.t => array<summary> = "%identity"

/** Sends a change, if any, then reads the list again. */
let asks = async (~change=?) =>
  try {
    switch change {
    | Some((method, name, body)) =>
      ignore(await ask(method, `name=${encodeURIComponent(name)}`, body))
    | None => ()
    }
    setsAll(summaries(await ask("GET", "list", None)))
    fails("")
  } catch {
  | JsExn(error) => fails(error->JsExn.message->Option.getOr("no answer"))
  }

let opens = (~chosen=?) => {
  chooses(chosen)
  dooms(None)
  shows(true)
  asks()->ignore
}

let closes = () => shows(false)

let renames = (one: summary, title) =>
  asks(
    ~change=(
      "PUT",
      one.name,
      Some(JSON.stringify(JSON.Object(Dict.fromArray([("title", JSON.String(title))])))),
    ),
  )->ignore

let titleOf = (one: summary) => one.title->Option.getOr(one.name)

let drawnBy = (one: summary) =>
  one.pointers->Array.map(kind => kind == "touch" ? "finger" : kind)->Array.join(", ")

/** The name of a case: a tap on a ready name, or a text. */
module Naming = {
  @react.component
  let make = (~one: summary) => {
    let (text, setText) = React.useState(() => one.title->Option.getOr(""))
    let keeps = title => {
      setText(_ => title)
      if title != one.title->Option.getOr("") {
        renames(one, title)
      }
    }
    <>
      <div className="cases__field">
        <input
          className="cases__name"
          value=text
          placeholder="Name"
          ariaLabel="Name of the case"
          onChange={event => {
            let value: string = (event->ReactEvent.Form.target)["value"]
            setText(_ => value)
          }}
          onBlur={_ => keeps(text->String.trim)}
          onKeyDown={event =>
            if event->ReactEvent.Keyboard.key == "Enter" {
              keeps(text->String.trim)
            }}
        />
        <button
          className="cases__save"
          onClick={_ => {
            keeps(text->String.trim)
            closes()
          }}
        >
          {React.string("save")}
        </button>
      </div>
      <div className="cases__names">
        {names
        ->Array.map(name =>
          <button key=name className={name == text ? "on" : ""} onClick={_ => keeps(name)}>
            {React.string(name)}
          </button>
        )
        ->React.array}
      </div>
    </>
  }
}

let innerWidth: unit => float = %raw(`() => window.innerWidth`)
let innerHeight: unit => float = %raw(`() => window.innerHeight`)

/** The replay, over the page: the case in a page of its own, at the size of
 * the screen that recorded it, made smaller to fit this one. */
module Replay = {
  @react.component
  let make = (~one: summary) => {
    let (times, setTimes) = React.useState(() => 0)
    let {width, height} = one.screen
    let scale = Math.min(1., Math.min(innerWidth() /. width, innerHeight() /. height))
    <div className="replay">
      <iframe
        key={times->Int.toString}
        title={titleOf(one)}
        src={`/replay.html?case=${encodeURIComponent(one.name)}`}
        style={{
          width: `${width->Float.toString}px`,
          height: `${height->Float.toString}px`,
          transform: `scale(${scale->Float.toString})`,
        }}
      />
      <div className="replay__bar">
        <span> {React.string(titleOf(one))} </span>
        <button onClick={_ => setTimes(times => times + 1)}> {React.string("again")} </button>
        <button onClick={_ => setsReplayed(None)}> {React.string("close")} </button>
      </div>
    </div>
  }
}

@react.component
let make = leaf(() =>
  <>
    {shown.value
      ? <div className="cases">
          {failed.value == ""
            ? React.null
            : <p className="cases__failed"> {React.string(failed.value)} </p>}
          {all.value
          ->Array.toReversed
          ->Array.map(one => {
            let open_ = chosen.value == Some(one.name)
            <div key=one.name className={open_ ? "cases__one on" : "cases__one"}>
              <button
                className="cases__title"
                onClick={_ => {
                  dooms(None)
                  chooses(open_ ? None : Some(one.name))
                }}
              >
                <b> {React.string(titleOf(one))} </b>
                <span>
                  {React.string(
                    `${(one.ms /. 1000.)->Float.toFixed(~digits=1)} s · ${drawnBy(one)}`,
                  )}
                </span>
              </button>
              {open_
                ? <>
                    <Naming one />
                    <div className="cases__tools">
                      <button onClick={_ => setsReplayed(Some(one))}>
                        {React.string("replay")}
                      </button>
                      <button
                        className="cases__delete"
                        onClick={_ =>
                          if doomed.value == Some(one.name) {
                            dooms(None)
                            chooses(None)
                            asks(~change=("DELETE", one.name, None))->ignore
                          } else {
                            dooms(Some(one.name))
                          }}
                      >
                        {React.string(
                          doomed.value == Some(one.name) ? "tap again to delete" : "delete",
                        )}
                      </button>
                    </div>
                  </>
                : React.null}
            </div>
          })
          ->React.array}
        </div>
      : React.null}
    {switch replayed.value {
    | Some(one) => <Replay one />
    | None => React.null
    }}
  </>
)
