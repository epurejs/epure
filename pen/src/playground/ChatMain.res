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
  opens: async id => await Viewing.drawingOf(await gets(id, None)),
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

/** A drawing on the full screen, from the tap, with its preview until the pen
 * painted it. */
module Full = {
  @react.component
  let make = (~message as {id, name}: Chat.message, ~drawing: option<Viewing.drawing>) => {
    let opening = <p> {text(`Opening ${name}`)} </p>
    let cover = switch starts->Dict.get(id) {
    | Some(bytes) => <Preview bytes alt=name otherwise=opening />
    | None => opening
    }
    <div className="chat-viewer" role="dialog" ariaLabel=name>
      <Viewer drawing cover />
      <Close onClick={() => chat.closes()} />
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
