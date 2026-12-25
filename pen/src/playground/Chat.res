// The chat of the playground: what the page shows, and what each tap does.
// The view and the server are given, so the scenarios run with no browser.

type message = {
  /** The sample on the server. */
  id: string,
  name: string,
  /** The address of its picture. */
  image: string,
  /** The size of the sample, in bytes. */
  bytes: float,
}

type stage =
  | Talking
  | Drawing
  /** The check gave this picture, a PNG in base64: the drawing waits for its
   * name. */
  | Naming(string)
  | Opening(message)
  | Looking(message, Sample.t)

type ports = {
  lists: unit => promise<array<message>>,
  keeps: (~name: string, ~image: string, Sample.t) => promise<message>,
  opens: string => promise<Sample.t>,
  /** The state of the drawing. */
  samples: unit => promise<Sample.t>,
  /** The pen gets a blank page. */
  clears: unit => unit,
}

type t = {
  messages: Tilia.signal<array<message>>,
  stage: Tilia.signal<stage>,
  /** A drawing is on its way to the server. */
  sending: Tilia.signal<bool>,
  /** Why the last action failed, or "". */
  failed: Tilia.signal<string>,
  /** Reads the messages again. */
  reads: unit => promise<unit>,
  draws: unit => unit,
  /** The check: none for an empty drawing. */
  ends: option<string> => unit,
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
      goes(Drawing)
    },
    ends: given =>
      switch given {
      | Some(image) => goes(Naming(image))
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
          let message = await ports.keeps(~name, ~image, sample)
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
        let sample = await ports.opens(message.id)
        // The person may have closed it before it came.
        switch stage.value {
        | Opening(one) if one.id == message.id => goes(Looking(message, sample))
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

/** The view after the fingers went from `before` to `after`, in the window:
 * the paper stays under them. One finger moves it, two also zoom it. */
let moved = (view: Gesture.view, before: array<Gesture.spot>, after: array<Gesture.spot>): Gesture.view => {
  let middle = (spots: array<Gesture.spot>) => {
    let count = Int.toFloat(spots->Array.length)
    let sum = pick => spots->Array.reduce(0., (sum, spot) => sum +. pick(spot)) /. count
    (sum((spot: Gesture.spot) => spot.x), sum((spot: Gesture.spot) => spot.y))
  }
  let apart = (spots: array<Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.hypot(a.x -. b.x, a.y -. b.y)
    | _ => 0.
    }
  let ratio = apart(before) > 0. && apart(after) > 0. ? apart(after) /. apart(before) : 1.
  let zoom = Math.max(0.02, Math.min(40., view.zoom *. ratio))
  let (bx, by) = middle(before)
  let (ax, ay) = middle(after)
  {x: view.x +. bx /. view.zoom -. ax /. zoom, y: view.y +. by /. view.zoom -. ay /. zoom, zoom}
}
