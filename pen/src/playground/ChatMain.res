// chat.html: a small chat, to try the pen as a host uses it. [+] opens the
// pen, its check asks for a name, and a send keeps the
// drawing on the dev server: as a pen file, and as a raw sample to test the
// format with. A picture in the chat is the preview in the pen file, and a tap
// on it opens the drawing from the same file, to move it and zoom it.

open TiliaReact

let text = React.string

external answers: JSON.t => array<Chat.message> = "%identity"
external answer: JSON.t => Chat.message = "%identity"

let lists: unit => promise<JSON.t> = %raw(`async () => {
  const response = await fetch("__samples")
  if (!response.ok) throw new Error("the server answered " + response.status)
  return await response.json()
}`)

let posts: (string, string, Sample.blob, File.bytes) => promise<JSON.t> = %raw(`async (name, image, drawing, pen) => {
  const form = new FormData()
  form.set("name", name)
  form.set("image", new Blob([Uint8Array.from(atob(image), one => one.charCodeAt(0))], {type: "image/png"}))
  form.set("drawing", drawing)
  form.set("pen", new Blob([pen]))
  const response = await fetch("__samples", {method: "POST", body: form})
  if (!response.ok) throw new Error("the server answered " + response.status)
  return await response.json()
}`)

/** A pen file, or only its first bytes. */
let gets: (string, option<int>) => promise<File.bytes> = %raw(`async (id, first) => {
  const headers = first ? {range: "bytes=0-" + (first - 1)} : {}
  const response = await fetch("__samples/" + id + "/drawing.pen", {headers})
  if (!response.ok) throw new Error("the server answered " + response.status)
  return new Uint8Array(await response.arrayBuffer())
}`)

/** The start of a drawing on the server, long enough for its preview. */
let startOf = async id => {
  let start = await gets(id, Some(262144))
  // The preview is longer than that.
  File.previewOf(start) == None ? await gets(id, None) : start
}

let pad = ChatPen.pad

/** The lines of a brush of the page become paint, as at a switch: the file and
 * the preview read the paper. */
let flattens = () =>
  Promise.make((resolve, reject) =>
    ChatPen.flattens(() =>
      if Pad.freshly(pad) {
        reject(JsError.make("The drawing is too large for the wet paper."))
      } else {
        resolve()
      }
    )
  )

/** The preview takes the ground of the chat. */
let clear = {...Saving.usual, format: Webp({quality: 0.8, alpha: true})}

let chat = Chat.make({
  lists: async () => answers(await lists()),
  keeps: async (~name, ~image, sample, pen) =>
    answer(await posts(name, image, await Sample.write(sample), pen)),
  opens: async id => await Chat.drawingOf(await gets(id, None)),
  samples: async () => {
    await flattens()
    Sample.of_(pad)
  },
  region: async () => {
    await flattens()
    await Saving.region(pad, ~look=clear)
  },
  pens: async frame => {
    await flattens()
    await Saving.encode(pad, ~look=Some({...clear, frame}))
  },
  clears: () => {
    pad.clears()
    Check.goesHome(pad)
  },
})

chat.reads()->ignore

// A drawing sent from another device shows when the page comes back.
let comesBack: (unit => unit) => unit = %raw(`callback =>
  document.addEventListener("visibilitychange", () => { if (!document.hidden) callback() })`)
comesBack(() => chat.reads()->ignore)

/** The fingers, the mouse and the wheel on an element: `moves` gets the
 * places before and after, in the window, and the time. The wheel has no time:
 * the system gives it its own glide. `downs` hears each touch, and `lifts` the
 * lift of the last finger. */
let follows: (
  Dom.element,
  ~downs: float => unit,
  ~moves: (array<Gesture.spot>, array<Gesture.spot>, option<float>) => unit,
  ~lifts: float => unit,
) => unit => unit = %raw(`(element, downs, moves, lifts) => {
  const held = new Map()
  const down = event => {
    event.preventDefault()
    if (held.size === 2) return
    element.setPointerCapture(event.pointerId)
    held.set(event.pointerId, {x: event.clientX, y: event.clientY})
    downs(event.timeStamp)
  }
  const move = event => {
    if (!held.has(event.pointerId)) return
    const before = [...held.values()]
    held.set(event.pointerId, {x: event.clientX, y: event.clientY})
    moves(before, [...held.values()], event.timeStamp)
  }
  const up = event => {
    if (held.delete(event.pointerId) && held.size === 0) lifts(event.timeStamp)
  }
  const cancel = event => held.delete(event.pointerId)
  const wheel = event => {
    event.preventDefault()
    const {clientX: x, clientY: y} = event
    if (event.ctrlKey || event.metaKey) {
      const by = Math.exp(-event.deltaY / 200)
      moves([{x: x - 100, y}, {x: x + 100, y}], [{x: x - 100 * by, y}, {x: x + 100 * by, y}])
    } else moves([{x, y}], [{x: x - event.deltaX, y: y - event.deltaY}])
  }
  const all = {pointerdown: down, pointermove: move, pointerup: up, pointercancel: cancel, wheel}
  for (const name in all) element.addEventListener(name, all[name], {passive: false})
  return () => { for (const name in all) element.removeEventListener(name, all[name]) }
}`)

/** The first bytes of the drawings, which hold their previews: a drawing that
 * opens shows its preview at once. */
let starts: Dict.t<File.bytes> = Dict.make()

let sizeOf = bytes =>
  bytes < 1048576.
    ? `${(bytes /. 1024.)->Float.toFixed} KiB`
    : `${(bytes /. 1048576.)->Float.toFixed(~digits=1)} MiB`

module Close = {
  @react.component
  let make = (~onClick) =>
    <button className="chat-viewer__close" ariaLabel="Close" onClick={_ => onClick()}> {text("×")} </button>
}

/** The drawing in full screen: the real one, not its picture. It starts in the
 * frame of the preview. A sheet over the pad takes the fingers, so nothing draws on it. */
module Viewer = {
  @react.component
  let make = (~drawing: Chat.drawing, ~onShown) => {
    let (pad, _) = React.useState(() => {
      let {width, height} = Browser.windowSize()
      Chat.shows(drawing, ~window={width, height})
    })
    let sheet = React.useRef(Nullable.null)
    React.useEffect(() =>
      sheet.current
      ->Nullable.toOption
      ->Option.map(element => {
        let slide = ref(Chat.touches(~t=0.))
        // A new touch gives the glide another number: the old one ends.
        let glide = ref(0)
        let stops = () => glide := glide.contents + 1
        // The place depends on the time since the last place of the finger, so
        // the drawing never waits at the lift. The pen draws a view at the
        // next frame: the glide looks one frame ahead.
        let goes = (speed, ~since) => {
          let mine = glide.contents
          let from = pad.view
          let gone = ref(0.)
          let rec step = now => {
            gone := Math.max(gone.contents, now +. 1000. /. 60. -. since)
            let (view, left) = Chat.glides(from, speed, ~ms=gone.contents)
            pad.view = view
            if left != None {
              Browser.frame(now => glide.contents == mine ? step(now) : ())
            }
          }
          step(Browser.now())
        }
        let lets = follows(
          element,
          ~downs=t => {
            stops()
            slide := Chat.touches(~t)
          },
          ~moves=(before, after, t) => {
            switch t {
            | Some(t) => slide := Chat.slides(slide.contents, before, after, ~t)
            | None => stops()
            }
            pad.view = Chat.moved(pad.view, before, after)
          },
          ~lifts=t => slide.contents->Chat.lifts(~t)->Option.forEach(((since, speed)) => goes(speed, ~since)),
        )
        () => {
          stops()
          lets()
        }
      })
    , [pad])
    // Once the pen painted the drawing, the tiles off the screen go to the GPU
    // too, some in each frame, then the preview over it goes. Sent while the
    // drawing slid, they stopped it for up to 200 ms.
    React.useEffect0(() => {
      let open_ = ref(true)
      let rec sends = tiles =>
        Browser.frame(start =>
          if open_.contents {
            let rest = ref(tiles)
            pad.paper.engine.contents->Option.forEach(engine =>
              while rest.contents != [] && Browser.now() -. start < 10. {
                rest.contents[0]->Option.forEach(tile => Wet.gpuOf(engine, tile)->ignore)
                rest := rest.contents->Array.slice(~start=1)
              }
            )
            rest.contents == [] || pad.paper.engine.contents == None ? onShown() : sends(rest.contents)
          }
        )
      Browser.frame(_ => sends(pad.paper.tiles->Dict.valuesToArray))
      Some(() => open_ := false)
    })
    <>
      <ScribbleView pad tray=React.null />
      <div className="chat-viewer__sheet" ref={ReactDOM.Ref.domRef(sheet)} />
      <Close
        onClick={() => {
          // The view reads the paint back from the GPU at its end: with no
          // tile, it has nothing to read.
          Wet.clears(pad.paper)
          chat.closes()
        }}
      />
    </>
  }
}

/** A drawing on the full screen, from the tap: its preview shows at once, in
 * the place that the drawing takes, until the pen painted the drawing. */
module Full = {
  @react.component
  let make = (~message as {id, name}: Chat.message, ~drawing: option<Chat.drawing>) => {
    let (shown, shows) = React.useState(() => false)
    let opening = <p> {text(`Opening ${name}`)} </p>
    <div className="chat-viewer" role="dialog" ariaLabel=name>
      {switch drawing {
      | Some(drawing) => <Viewer drawing onShown={() => shows(_ => true)} />
      | None => <Close onClick={() => chat.closes()} />
      }}
      {shown
        ? React.null
        : <div className="chat-viewer__preview">
            {switch starts->Dict.get(id) {
            | Some(bytes) => <Preview bytes alt=name otherwise=opening />
            | None => opening
            }}
          </div>}
    </div>
  }
}

let blank = why => <div className="chat__blank"> {text(why)} </div>

/** The preview of a drawing in the chat. */
module Bubble = {
  @react.component
  let make = (~message: Chat.message) => {
    let (bytes, setBytes) = React.useState(() => None)
    let (failed, setFailed) = React.useState(() => "")
    React.useEffect(() => {
      startOf(message.id)
      ->Promise.thenResolve(bytes => {
        starts->Dict.set(message.id, bytes)
        setBytes(_ => Some(bytes))
      })
      ->Promise.catch(async error =>
        switch error {
        | JsExn(error) => setFailed(_ => Chat.why(error))
        | _ => ()
        }
      )
      ->ignore
      None
    }, [message.id])
    <figure>
      <button ariaLabel={`Open ${message.name}`} onClick={_ => chat.looks(message)->ignore}>
        {switch bytes {
        | Some(bytes) => <Preview bytes alt=message.name otherwise={blank("no preview")} />
        | None => blank(failed)
        }}
      </button>
      <figcaption>
        <b> {text(message.name)} </b>
        <span> {text(sizeOf(message.bytes))} </span>
      </figcaption>
    </figure>
  }
}

/** The picture of the drawing, its name, and send or drop. */
module Naming = {
  @react.component
  let make = leaf((~image: string) => {
    let (name, setName) = React.useState(() => "")
    let sending = chat.sending.value
    <form
      className="chat__draft"
      onSubmit={event => {
        ReactEvent.Form.preventDefault(event)
        chat.sends(name)->ignore
      }}
    >
      <button type_="button" className="chat__back" ariaLabel="Draw again" disabled=sending onClick={_ => chat.goesOn()}>
        <img src={`data:image/png;base64,${image}`} alt="" />
      </button>
      <input
        value=name
        placeholder="Name"
        ariaLabel="Name of the drawing"
        autoFocus=true
        disabled=sending
        onChange={event => {
          let value: string = (event->ReactEvent.Form.target)["value"]
          setName(_ => value)
        }}
      />
      <button type_="button" ariaLabel="Drop the drawing" disabled=sending onClick={_ => chat.drops()}>
        {text("×")}
      </button>
      <button type_="submit" className="chat__send" disabled={sending || name->String.trim == ""}>
        {text(sending ? "sending" : "send")}
      </button>
    </form>
  })
}

module Messages = {
  @react.component
  let make = leaf(() => {
    let end = React.useRef(Nullable.null)
    let count = chat.messages.value->Array.length
    React.useEffect(() => {
      let shows: Nullable.t<Dom.element> => unit = %raw(`element => element?.scrollIntoView({block: "end"})`)
      shows(end.current)
      None
    }, [count])
    <div className="chat__messages">
      {chat.messages.value
      ->Array.map(message => <Bubble key=message.id message />)
      ->React.array}
      <div ref={ReactDOM.Ref.domRef(end)} />
    </div>
  })
}

/** The page loads again, with the new code. The dev server never does it: see
 * `still` in vite.config.mjs. */
let reloads: unit => unit = %raw(`() => location.reload()`)

module Page = {
  @react.component
  let make = leaf(() => {
    let stage = chat.stage.value
    // The pen stays under the chat: its view turns the lines into paint at the
    // send, and the drawing is still there on the way back.
    <>
      <ChatPen.Page onDone={image => chat.ends(image)->ignore} />
      {stage == Drawing
        ? React.null
        : <main className="chat">
            <Messages />
            {chat.failed.value == ""
              ? React.null
              : <p className="chat__failed"> {text(chat.failed.value)} </p>}
            {switch stage {
            | Naming(image) => <Naming image />
            | _ =>
              // Only here: the pen has no drawing to lose.
              <footer>
                <button className="chat__reload" onClick={_ => reloads()}> {text("reload")} </button>
                <button className="chat__draw" ariaLabel="Draw" onClick={_ => chat.draws()}>
                  {text("+")}
                </button>
              </footer>
            }}
          </main>}
      {switch stage {
      | Opening(message) => <Full key=message.id message drawing=None />
      | Looking(message, drawing) => <Full key=message.id message drawing=Some(drawing) />
      | _ => React.null
      }}
    </>
  })
}

switch ReactDOM.querySelector("#chat") {
| Some(root) => ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Page />)
| None => ()
}
