// A recorded case: the raw pointer events of a few strokes, with their
// time, as the pad received them. The lab replays a case into a pad, at
// its real speed or at once, to compare the ways to draw the ink.

type event = {
  /** "down", "move", "up" or "cancel"; or "tilt", the phone's tilt, whose
   * degrees are `p`; or "set", what the pen holds from then on. */
  kind: string,
  id: int,
  /** "pen", "touch" or "mouse". */
  pointer: string,
  /** CSS pixels from the pad's top left. */
  x: float,
  y: float,
  p: float,
  /** Milliseconds from the start of the recording. */
  t: float,
  /** For "set", before a touch: what the pen holds, when the person changed
   * it in the tray, and the paint in the brush. */
  settings?: JSON.t,
  brush?: Wet.brush,
}

type screen = {width: float, height: float}

type t = {
  name: string,
  /** The name that the person gave it. */
  title?: string,
  screen: screen,
  view: Gesture.view,
  /** The pad's settings at the start of the recording, as it saves them, with
   * no well and no board. */
  settings?: JSON.t,
  /** The host options of the pad: a finger draws, and the mobile tray. */
  finger?: bool,
  mobile?: bool,
  events: array<event>,
}

let pointerOf = (event: event): Gesture.pointer => {
  id: event.id,
  kind: event.pointer == "touch" ? Touch : Pen,
  x: event.x,
  y: event.y,
  pressure: event.p,
  t: event.t,
  mouse: event.pointer == "mouse",
}

let gestureOf = (event: event): option<Gesture.event> => {
  let pointer = pointerOf(event)
  switch event.kind {
  | "down" => Some(Down(pointer))
  | "move" => Some(Move(pointer))
  | "up" => Some(Up(pointer))
  | "cancel" => Some(Cancel(pointer))
  | _ => None
  }
}

/** Safari's coalesced events overlap: each batch repeats the last points
 * of the batch before it. A move is kept only if it is newer than the last
 * event kept for its pointer. */
let fresh = (events: array<event>) => {
  let last = Dict.make()
  events->Array.filter(event => {
    let key = event.id->Int.toString
    switch event.kind {
    | "move" =>
      switch last->Dict.get(key) {
      | Some(before) if event.t <= before => false
      | _ => {
          last->Dict.set(key, event.t)
          true
        }
      }
    | _ => {
        last->Dict.set(key, event.t)
        true
      }
    }
  })
}

/** The wait before the first touch, ms. */
let lead = 200.

/** The events from the first touch, `lead` ms after the start: the wait
 * before it goes, and the hover moves of the pen go. The last tilt before the
 * touch stays, since the line starts with it. */
let trimmed = (events: array<event>) =>
  switch events->Array.find(event => event.kind == "down") {
  | None => []
  | Some({t: first}) => {
      let down = Set.make()
      let shift = first -. lead
      let before = events->Array.filter(event => event.kind == "tilt" && event.t < first)->Array.at(-1)
      let kept = events->Array.filter(event =>
        switch event.kind {
        | "tilt" | "set" => event.t >= first
        | "down" => {
            down->Set.add(event.id)
            true
          }
        | "move" => down->Set.has(event.id)
        | _ => down->Set.delete(event.id)
        }
      )
      [
        ...before->Option.mapOr([], tilt => [{...tilt, t: 0.}]),
        ...kept->Array.map(event => {...event, t: event.t -. shift}),
      ]
    }
  }

/** The case drawn with other settings, such as another opacity: they take the
 * place of what it recorded, and of what the tray changed on the way. */
let holding = (case: t, over: Dict.t<JSON.t>) => {
  let held = (settings: option<JSON.t>): JSON.t =>
    switch settings {
    | Some(Object(own)) => Object(own->Dict.copy->Dict.assign(over))
    | _ => Object(over)
    }
  {
    ...case,
    settings: held(case.settings),
    events: case.events->Array.map(event =>
      event.kind == "set" ? {...event, settings: held(event.settings)} : event
    ),
  }
}

/** The case's duration, in milliseconds. */
let duration = (case: t) => case.events->Array.at(-1)->Option.mapOr(0., event => event.t)

/** The name to show. */
let titleOf = (case: t) => case.title->Option.getOr(case.name)

/** The ms between two frames of a replay. */
let frame = 1000. /. 60.

/** A replay that goes on: the next event, the time of the last frame, and
 * the fingers that may rest, with the time of their touch. */
type player = {
  pad: Pad.t,
  events: array<event>,
  ends: float,
  mutable next: int,
  mutable at: float,
  mutable resting: array<(int, float)>,
}

/** A replay from a blank page, at the case's view. */
let player = (pad: Pad.t, case: t) => {
  pad.clears()
  pad.view = case.view
  {pad, events: fresh(case.events), ends: duration(case), next: 0, at: 0., resting: []}
}

/** The frames of the view up to `until`: a still finger rests, and the view
 * glides. They fall at fixed times, so each replay gives the same drawing. */
let frames = (player: player, ~until) =>
  while player.at +. frame <= until {
    player.at = player.at +. frame
    let {pad, at} = player
    player.resting = player.resting->Array.filter(((id, start)) => {
      let rests = Gesture.resting(pad.gesture, id, ~ms=at -. start)
      if rests && at > start {
        pad.rests(id, at -. start)
      }
      rests
    })
    if pad.glide != None {
      pad.glides(frame)
    }
  }

/** The pad sees what happened up to `until` milliseconds. */
let plays = (player: player, ~until: float) => {
  let {pad, events} = player
  let going = ref(true)
  while going.contents {
    switch events[player.next] {
    | Some(event) if event.t <= until => {
        frames(player, ~until=event.t)
        player.next = player.next + 1
        if event.kind == "tilt" {
          pad.tilts(event.p)
        }
        if event.kind == "set" {
          event.settings->Option.forEach(settings => pad.sets(Pad.read(settings)))
          pad.brush = event.brush
        }
        gestureOf(event)->Option.forEach(pad.takes)
        if event.kind == "down" && event.pointer == "touch" && pad.finger {
          player.resting = [...player.resting, (event.id, event.t)]
        }
      }
    | _ => going := false
    }
  }
  frames(player, ~until=Math.min(until, player.ends))
}

/** The pad sees the events up to `until` milliseconds, from a blank page
 * at the case's view. */
let replays = (pad: Pad.t, case: t, ~until: float) => player(pad, case)->plays(~until)
