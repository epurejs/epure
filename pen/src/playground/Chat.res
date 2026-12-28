// The chat of the playground: what the page shows, and what each tap does.
// The view and the server are given, so the scenarios run with no browser.

type message = {
  /** The sample on the server. */
  id: string,
  name: string,
  /** The size of its pen file, in bytes. */
  bytes: float,
}

type stage =
  | Talking
  | Drawing
  /** The check gave this picture, a PNG in base64: the drawing waits for its
   * name. */
  | Naming(string)
  | Opening(message)
  | Looking(message, Viewing.drawing)

type ports = {
  lists: unit => promise<array<message>>,
  keeps: (~name: string, ~image: string, Sample.t, File.bytes) => promise<message>,
  opens: string => promise<Viewing.drawing>,
  /** The state of the drawing. */
  samples: unit => promise<Sample.t>,
  /** The person chooses the region of the preview on the drawing: none to go
   * back to it. */
  region: unit => promise<option<Frame.t>>,
  /** The pen file of the drawing, with a preview in this frame. */
  pens: Frame.t => promise<File.bytes>,
  /** The pen gets a blank page. */
  clears: unit => unit,
}

type t = {
  messages: Tilia.signal<array<message>>,
  stage: Tilia.signal<stage>,
  /** The frame of the preview. */
  frame: Tilia.signal<Frame.t>,
  /** A drawing is on its way to the server. */
  sending: Tilia.signal<bool>,
  /** Why the last action failed, or "". */
  failed: Tilia.signal<string>,
  /** Reads the messages again. */
  reads: unit => promise<unit>,
  draws: unit => unit,
  /** The check: none for an empty drawing. The region of the preview comes
   * first, then the name. */
  ends: option<string> => promise<unit>,
  /** Back to the drawing, to go on with it. */
  goesOn: unit => unit,
  sends: string => promise<unit>,
  drops: unit => unit,
  looks: message => promise<unit>,
  closes: unit => unit,
}

let why = error => error->JsExn.message->Option.getOr("no answer")

let make = (ports: ports): t => {
  let (messages, setsMessages) = Tilia.signal(([]: array<message>))
  let (stage, goes) = Tilia.signal(Talking)
  let (frame, setsFrame) = Tilia.signal((Close: Frame.t))
  let (sending, setsSending) = Tilia.signal(false)
  let (failed, fails) = Tilia.signal("")
  let drops = () => {
    ports.clears()
    fails("")
    goes(Talking)
  }
  {
    messages,
    stage,
    frame,
    sending,
    failed,
    reads: async () =>
      try {
        setsMessages(await ports.lists())
        fails("")
      } catch {
      | JsExn(error) => fails(why(error))
      },
    draws: () => {
      ports.clears()
      fails("")
      setsFrame(Close)
      goes(Drawing)
    },
    ends: async given =>
      switch given {
      | Some(image) =>
        switch await ports.region() {
        | Some(frame) =>
          setsFrame(frame)
          goes(Naming(image))
        | None => ()
        | exception JsExn(error) =>
          // The drawing can go with the usual frame.
          fails(why(error))
          goes(Naming(image))
        }
      | None => goes(Talking)
      },
    goesOn: () => goes(Drawing),
    sends: async name =>
      switch (stage.value, name->String.trim) {
      | (Naming(image), name) if name != "" && !sending.value =>
        setsSending(true)
        // The drawing stays when the server does not keep it.
        try {
          let sample = await ports.samples()
          let message = await ports.keeps(~name, ~image, sample, await ports.pens(frame.value))
          setsMessages([...messages.value, message])
          drops()
        } catch {
        | JsExn(error) => fails(why(error))
        }
        setsSending(false)
      | _ => ()
      },
    drops,
    looks: async message => {
      fails("")
      goes(Opening(message))
      try {
        let drawing = await ports.opens(message.id)
        // The person may have closed it before it came.
        switch stage.value {
        | Opening(one) if one.id == message.id => goes(Looking(message, drawing))
        | _ => ()
        }
      } catch {
      | JsExn(error) =>
        fails(why(error))
        goes(Talking)
      }
    },
    closes: () => goes(Talking),
  }
}
