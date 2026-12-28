// The chat of the playground: what the page shows, and what each tap does.
// The view and the server are given, so the scenarios run with no browser.

type message = {
  /** The sample on the server. */
  id: string,
  name: string,
  /** The size of its pen file, in bytes. */
  bytes: float,
}

/** What a pen file gives back. */
type drawing = {strokes: array<Pad.stroke>, page: option<Pages.t>, paper: Wet.t, preview: option<File.preview>}

let drawingOf = async (bytes: File.bytes): drawing => {
  strokes: File.decode(bytes),
  page: File.pageOf(bytes),
  paper: await File.paperOf(bytes),
  preview: File.previewOf(bytes),
}

type stage =
  | Talking
  | Drawing
  /** The check gave this picture, a PNG in base64: the drawing waits for its
   * name. */
  | Naming(string)
  | Opening(message)
  | Looking(message, drawing)

type ports = {
  lists: unit => promise<array<message>>,
  keeps: (~name: string, ~image: string, Sample.t, File.bytes) => promise<message>,
  opens: string => promise<drawing>,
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

/** A pad that shows the drawing, in the frame of its preview. The tiles do not
 * go through `loads`: it copies them for undo, and nobody draws here. */
let shows = (drawing: drawing, ~window: Case.screen): Pad.t => {
  let {width, height} = window
  let pad = Pad.make(~wet=true, ~page=?drawing.page)
  pad.fits({width, height})
  pad.loads(drawing.strokes)
  drawing.paper.tiles->Dict.forEachWithKey((tile, key) => pad.paper.tiles->Dict.set(key, tile))
  drawing.preview->Option.forEach(({frame}) => pad.view = Frame.viewOf(frame, ~width, ~height))
  pad
}

/** The view after the fingers went from `before` to `after`, in the window:
 * the paper stays under them. One finger moves it, two also zoom it and turn
 * it. Here no switch is needed: nobody writes on the drawing. */
let moved = (view: Gesture.view, before: array<Gesture.spot>, after: array<Gesture.spot>): Gesture.view => {
  let middle = (spots: array<Gesture.spot>): Gesture.spot => {
    let count = Int.toFloat(spots->Array.length)
    let sum = pick => spots->Array.reduce(0., (sum, spot) => sum +. pick(spot)) /. count
    {x: sum((spot: Gesture.spot) => spot.x), y: sum((spot: Gesture.spot) => spot.y)}
  }
  let apart = (spots: array<Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.hypot(a.x -. b.x, a.y -. b.y)
    | _ => 0.
    }
  let ratio = apart(before) > 0. && apart(after) > 0. ? apart(after) /. apart(before) : 1.
  let around = (spots: array<Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.atan2(~y=b.y -. a.y, ~x=b.x -. a.x)
    | _ => 0.
    }
  let zoom = Math.max(0.02, Math.min(40., view.zoom *. ratio))
  let pad = Gesture.View.toPad(view, middle(before))
  Gesture.View.holding(~pad, ~at=middle(after), ~zoom, ~angle=Gesture.View.angleOf(view) +. around(after) -. around(before))
}

/** The finger that moves a drawing: the time of its touch, and its places of
 * the last `window` ms, with their times. */
type slide = {at: float, places: array<(float, Gesture.spot)>}

/** The speed at the lift comes from this many ms. Refused: the speed of the last
 * two events, which are not regular: the drawing jumped at the lift, or went on
 * at half the speed of the finger (Anna, 2026-12-28). */
let window = 100.

let touches = (~t): slide => {at: t, places: []}

/** One finger gives a speed. Two fingers zoom, and leave none. */
let slides = ({at, places}: slide, before: array<Gesture.spot>, after: array<Gesture.spot>, ~t): slide =>
  switch (before, after) {
  | ([last], [now]) => {
      let places = places == [] ? [(at, last)] : places
      {at, places: [...places->Array.filter(((then, _)) => t -. then <= window), (t, now)]}
    }
  | _ => touches(~t)
  }

/** The time of the last place, and the speed of the glide from there, in CSS
 * pixels per ms, in all directions: none for a slow finger, or one that
 * rested before it lifted. */
let lifts = ({places}: slide, ~t): option<(float, Gesture.spot)> =>
  switch (places[0], places->Array.at(-1)) {
  | (Some((first, a)), Some((last, b))) if last > first && t -. last <= Gesture.rest => {
      let speed: Gesture.spot = {x: (b.x -. a.x) /. (last -. first), y: (b.y -. a.y) /. (last -. first)}
      Math.hypot(speed.x, speed.y) > Pad.fastest ? Some((last, speed)) : None
    }
  | _ => None
  }

/** The view after a glide of that many ms, and the speed that is left. The way
 * does not depend on the frames. */
let glides = (view: Gesture.view, speed: Gesture.spot, ~ms): (Gesture.view, option<Gesture.spot>) => {
  let left = Math.exp(-.ms /. Pad.friction)
  let far = Pad.friction *. (1. -. left)
  let slower: Gesture.spot = {x: speed.x *. left, y: speed.y *. left}
  (
    Gesture.View.moved(view, {x: speed.x *. far, y: speed.y *. far}),
    Math.hypot(slower.x, slower.y) < Pad.slowest ? None : Some(slower),
  )
}
