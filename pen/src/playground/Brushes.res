// brushes.html: each brush on each recorded case. A row is a case and a
// column a brush. A cell shows four drawings: with and without the pressure,
// at full opacity and at 40%, on bare paper or over stripes of paint. A tap
// opens a drawing in full screen, to zoom, pan, play it at its real speed,
// or lay another brush over it. `?case=over` shows only the cases with this
// in their title, and `?mix=multiply` paints with a mixing mode. The brushes
// are those of the app, on its own pad and engine, with less paint in them. On the dev server only.
//
// One pad draws them all, one after the other, since a browser gives few
// WebGL contexts: it lies under the page, and shows only while a case plays.

let text = React.string

/** The four ways to draw a case with a brush. */
type variant = {pressure: bool, opacity: float}

let variants = [
  {pressure: true, opacity: 1.},
  {pressure: false, opacity: 1.},
  {pressure: true, opacity: 0.4},
  {pressure: false, opacity: 0.4},
]

let labelOf = variant =>
  `${variant.pressure ? "pressure" : "no pressure"} · ${(variant.opacity *. 100.)->Float.toFixed}%`

/** A brush of the page: its name, the settings of the pen that draw it, and the
 * brush that paints: none for gouache and the vector pen. */
type way = {name: string, settings: array<(string, JSON.t)>, paints: option<Tip.kind>}

let query: string => option<string> = %raw(`name => new URLSearchParams(location.search).get(name) ?? undefined`)

let strokes: array<(string, JSON.t)> = [("paper", String("strokes"))]

/** The brushes of the app. The vector pen shows only with `?pen`. */
let ways = [
  {name: "gouache", settings: [("paper", String("wet"))], paints: None},
  {name: "ink", settings: strokes, paints: Some(Ink)},
  {name: "pencil", settings: strokes, paints: Some(Pencil)},
  ...query("pen") == None ? [] : [{name: "vector pen", settings: strokes, paints: None}],
]

/** The paint in a full brush (Anna, 2026-12-25: a lot less than in the app). The
 * lines of the cases are short: a full brush never runs out on them, and its
 * end does not show. `?ink=1` gives the brush of the app. */
let fullLoad = query("ink")->Option.flatMap(Float.fromString)->Option.getOr(0.25)

type ground = Bare | Painted

/** One drawing of the page. */
type drawing = {case: Case.t, way: way, variant: variant, ground: ground}

let keyOf = ({case, way, variant, ground}) =>
  [case.name, way.name, labelOf(variant), ground == Painted ? "painted" : "bare"]->Array.join("|")

let load: unit => promise<array<Case.t>> = %raw(`async () => {
  const response = await fetch("/__cases")
  if (!response.ok) throw new Error("the server answered " + response.status)
  return await response.json()
}`)

/** The case with the settings of its brush. The gravity goes: with it, the
 * pressure of a finger does nothing. */
let caseOf = ({case, way, variant}) => {
  // Where the case tells the paint in the brush, it holds as much less of it. A
  // case that tells none starts each line with a full brush.
  let told = case.events->Array.some(event => event.brush != None)
  let case = {
    ...case,
    events: case.events->Array.map(event => {
      ...event,
      brush: ?(event.brush->Option.map(brush => {...brush, load: brush.load *. fullLoad})),
    }),
  }
  case->Case.holding(
    Dict.fromArray([
      ...way.settings,
      ("tool", JSON.String("ink")),
      ("finger", JSON.Boolean(case.finger->Option.getOr(false))),
      ("gravity", JSON.Boolean(false)),
      ("pressure", JSON.Boolean(variant.pressure)),
      ("opacity", JSON.Number(variant.opacity)),
      ...told ? [] : [("drop", JSON.String("half"))],
      ...query("mix")->Option.mapOr([], mix => [("mix", JSON.String(mix))]),
    ]),
  )
}

let pad = Pad.make(~page={...Pages.defaults, desk: "#fffdf7ff"})
pad.fullLoad = fullLoad

/** The box of a case: what its widest ink covers, with a margin, in whole
 * units. */
let boxOf = (case: Case.t): EpureSurface.Model.rect => {
  let alone = Pad.make(~finger=true)
  let plain =
    case->Case.holding(
      Dict.fromArray([("paper", JSON.String("strokes")), ("pressure", JSON.Boolean(true))]),
    )
  plain.settings->Option.forEach(settings => alone.sets(Pad.read(settings)))
  Case.replays(alone, plain, ~until=Float.Constants.positiveInfinity)
  let box = alone.strokes->Array.reduce(Ink.empty, (box: Ink.bounds, stroke) => {
    let one = Pad.widthBox(alone, stroke)
    {
      left: Math.min(box.left, one.left),
      top: Math.min(box.top, one.top),
      right: Math.max(box.right, one.right),
      bottom: Math.max(box.bottom, one.bottom),
    }
  })
  if alone.strokes == [] {
    {x: 0., y: 0., width: case.screen.width, height: case.screen.height}
  } else {
    let x = Math.floor(box.left -. 12.)
    let y = Math.floor(box.top -. 12.)
    {x, y, width: Math.ceil(box.right +. 12.) -. x, height: Math.ceil(box.bottom +. 12.) -. y}
  }
}

let boxes: Dict.t<EpureSurface.Model.rect> = Dict.make()

let boxFor = (case: Case.t) =>
  switch boxes->Dict.get(case.name) {
  | Some(box) => box
  | None => {
      let box = boxOf(case)
      boxes->Dict.set(case.name, box)
      box
    }
  }

let stripes = ["#f08c2a", "#f2c94c", "#3fa34d", "#2bb3c0", "#2f6fd0", "#7b4fc9"]->Array.map(Color.ofHex)

let grounds: Dict.t<string> = Dict.make()

/** The stripes of the painted ground of a case, across its box: each a
 * twelfth of its width, with bare paper between two of them. */
let stripesOf = (case: Case.t) => {
  let box = boxFor(case)
  let wide = Math.max(1., box.width /. 12.)
  Array.fromInitializer(~length=6, k => {
    let from = Math.round(wide *. Int.toFloat(2 * k + 1))
    let to = Math.round(wide *. Int.toFloat(2 * k + 2))
    (box.x +. from, to -. from, stripes->Array.getUnsafe(k))
  })
}

/** The same ground as wet paper. */
let groundFor = (case: Case.t) =>
  switch grounds->Dict.get(case.name) {
  | Some(ground) => ground
  | None => {
      let box = boxFor(case)
      let paper = Wet.make()
      let kept = Dict.make()
      stripesOf(case)->Array.forEach(((x, width, color)) =>
        for column in 0 to width->Float.toInt - 1 {
          for row in 0 to box.height->Float.toInt - 1 {
            let (tile, index) = Wet.writable(
              paper,
              kept,
              x->Float.toInt + column,
              box.y->Float.toInt + row,
            )
            Wet.sets(tile, index, color, 1.)
          }
        }
      )
      let ground = Wet.encode(paper)
      grounds->Dict.set(case.name, ground)
      ground
    }
  }

/** The pad ready to play the drawing, from its start. */
let readies = (pad: Pad.t, drawing: drawing) => {
  let case = caseOf(drawing)
  let player = Case.player(pad, case)
  case.settings->Option.forEach(settings => pad.sets(Pad.read(settings)))
  // The way of the drawing says the brush, not the settings of its case.
  switch drawing.way.paints {
  | Some(kind) =>
    pad.sets({...pad.settings, paper: "strokes", brushOn: true, brushName: kind == Ink ? "ink" : "pencil"})
  | None => pad.sets({...pad.settings, brushOn: false})
  }
  pad.brush = None
  if drawing.ground == Painted {
    // Ink mixes with paint of its own only: its ground is that paint.
    switch (drawing.way.paints, Pad.tipsOf(pad)) {
    | (Some(Ink as kind), Some(tips)) => {
        let {y, height} = boxFor(drawing.case)
        tips.floods(
          kind,
          stripesOf(drawing.case)->Array.map(((x, width, color)) => (
            {EpureSurface.Model.x, y, width, height},
            Tip.densityOf(color),
          )),
        )
      }
    | _ => pad.soaks(groundFor(drawing.case))
    }
  }
  player
}

/** A drawing as a picture, and the ms that its paint took. */
type picture = {src: string, ms: float}

/** The pixels of a picture for one unit: 3, as a phone, unless the picture
 * gets longer than 4096. */
let scaleOf = (box: EpureSurface.Model.rect) => Math.min(3., 4096. /. Math.max(box.width, box.height))

/** The pixels for one unit of the small pictures of the grid, about 640 wide:
 * full pictures of every case would fill the memory of an iPad. */
let smallScaleOf = (box: EpureSurface.Model.rect) => Math.min(scaleOf(box), 640. /. box.width)

let pictures: Dict.t<promise<option<picture>>> = Dict.make()

let nextFrame = () => Promise.make((resolve, _) => Browser.frame(_ => resolve()))

/** What waits for its turn: the pad and each brush draw one thing at a time.
 * What the person opened goes before the small pictures of the grid. */
let first: array<unit => promise<unit>> = []
let later: array<unit => promise<unit>> = []
let busy = ref(false)

let rec goesOn = () =>
  if !busy.contents {
    let work = switch first->Array.shift {
    | Some(work) => Some(work)
    | None => later->Array.shift
    }
    work->Option.forEach(work => {
      busy := true
      let ends = () => {
        busy := false
        goesOn()
      }
      work()
      ->Promise.catch(error => {
        Console.error(error)
        Promise.resolve()
      })
      ->Promise.thenResolve(ends)
      ->ignore
    })
  }

let inTurn = (work: unit => promise<'a>, ~small=false): promise<'a> =>
  Promise.make((resolve, reject) => {
    let mine = () =>
      work()->Promise.thenResolve(resolve)->Promise.catch(error => {
        reject(error)
        Promise.resolve()
      })
    (small ? later : first)->Array.push(mine)
    goesOn()
  })

let draws = async (drawing: drawing, ~small) => {
  let box = boxFor(drawing.case)
  let scale = small ? smallScaleOf(box) : scaleOf(box)
  // A frame lets the page answer, and the painter take the paper.
  await nextFrame()
  let player = readies(pad, drawing)
  await nextFrame()
  let shoots = (~width, ~height, ~scale) =>
    pad.snapshot(~x=box.x, ~y=box.y, ~width, ~height, ~scale)
  let start = Browser.now()
  Case.plays(player, ~until=Float.Constants.positiveInfinity)
  // One pixel makes the GPU finish.
  ignore(await shoots(~width=1., ~height=1., ~scale=1.))
  let ms = Browser.now() -. start
  let png = await shoots(~width=box.width, ~height=box.height, ~scale)
  png->Option.map(png => {src: `data:image/png;base64,${png}`, ms})
}

let pictureOf = (drawing: drawing, ~small) => {
  let key = keyOf(drawing) ++ (small ? "|small" : "")
  switch pictures->Dict.get(key) {
  | Some(picture) => picture
  | None => {
      let picture = inTurn(() => draws(drawing, ~small), ~small)
      if !small {
        let old = pictures->Dict.keysToArray->Array.filter(key => !(key->String.endsWith("|small")))
        if old->Array.length >= 6 {
          old[0]->Option.forEach(key => pictures->Dict.delete(key))
        }
      }
      pictures->Dict.set(key, picture)
      picture
    }
  }
}

let usePicture = (drawing: drawing, ~small) => {
  let (picture, setPicture) = React.useState(() => None)
  let key = keyOf(drawing)
  React.useEffect1(() => {
    let here = ref(true)
    setPicture(_ => None)
    pictureOf(drawing, ~small)
    ->Promise.thenResolve(given =>
      if here.contents {
        setPicture(_ => given)
      }
    )
    ->ignore
    Some(() => here := false)
  }, [key])
  picture
}

let costOf = ({ms}: picture) => `${ms->Float.toFixed} ms`

module Thumb = {
  @react.component
  let make = (~drawing: drawing, ~onOpen: drawing => unit) => {
    let picture = usePicture(drawing, ~small=true)
    let box = boxFor(drawing.case)
    <button className="thumb" onClick={_ => onOpen(drawing)}>
      <span
        className="thumb__paper"
        style={{aspectRatio: `${box.width->Float.toString} / ${box.height->Float.toString}`}}
      >
        {switch picture {
        | Some({src}) => <img src alt={keyOf(drawing)} />
        | None => React.null
        }}
      </span>
      <span className="thumb__label">
        {text(labelOf(drawing.variant))}
        <small> {text(picture->Option.mapOr("…", costOf))} </small>
      </span>
    </button>
  }
}

/** The place of a picture in full screen: its corner, in px of the window,
 * and the px for one unit. */
type place = {x: float, y: float, k: float}

let innerWidth: unit => float = %raw(`() => window.innerWidth`)
let innerHeight: unit => float = %raw(`() => window.innerHeight`)

let fitted = (box: EpureSurface.Model.rect) => {
  let k = Math.min(innerWidth() *. 0.94 /. box.width, (innerHeight() -. 140.) /. box.height)
  {
    x: (innerWidth() -. box.width *. k) /. 2.,
    y: 70. +. (innerHeight() -. 140. -. box.height *. k) /. 2.,
    k,
  }
}

/** Hears the fingers, the mouse and the wheel on the paper: a drag pans, two
 * fingers or a pinch of the trackpad zoom, and the wheel alone pans. Calls
 * `moves` with the shift, the factor of the zoom and its center. */
let hearsMoves: (
  Dom.element,
  (~dx: float, ~dy: float, ~by: float, ~cx: float, ~cy: float) => unit,
) => unit => unit = %raw(`(element, moves) => {
  const down = new Map()
  const middle = () => {
    const all = [...down.values()]
    const x = all.reduce((sum, one) => sum + one.x, 0) / all.length
    const y = all.reduce((sum, one) => sum + one.y, 0) / all.length
    const wide = all.length > 1 ? Math.hypot(all[0].x - all[1].x, all[0].y - all[1].y) : 0
    return { x, y, wide }
  }
  const starts = (event) => {
    down.set(event.pointerId, { x: event.clientX, y: event.clientY })
    try { element.setPointerCapture(event.pointerId) } catch {}
  }
  const goes = (event) => {
    if (!down.has(event.pointerId)) return
    const from = middle()
    down.set(event.pointerId, { x: event.clientX, y: event.clientY })
    const to = middle()
    moves(to.x - from.x, to.y - from.y, from.wide > 0 && to.wide > 0 ? to.wide / from.wide : 1, to.x, to.y)
  }
  const ends = (event) => down.delete(event.pointerId)
  const wheels = (event) => {
    event.preventDefault()
    if (event.ctrlKey || event.metaKey) moves(0, 0, Math.exp(-event.deltaY / 100), event.clientX, event.clientY)
    else moves(-event.deltaX, -event.deltaY, 1, event.clientX, event.clientY)
  }
  element.addEventListener("pointerdown", starts)
  element.addEventListener("pointermove", goes)
  element.addEventListener("pointerup", ends)
  element.addEventListener("pointercancel", ends)
  element.addEventListener("wheel", wheels, { passive: false })
  return () => {
    element.removeEventListener("pointerdown", starts)
    element.removeEventListener("pointermove", goes)
    element.removeEventListener("pointerup", ends)
    element.removeEventListener("pointercancel", ends)
    element.removeEventListener("wheel", wheels)
  }
}`)

let onEscape: (unit => unit) => unit => unit = %raw(`callback => {
  const heard = event => { if (event.key === "Escape") callback() }
  window.addEventListener("keydown", heard)
  return () => window.removeEventListener("keydown", heard)
}`)

/** The pad shows over the page while a case plays. */
let raises: bool => unit = %raw(`up => { document.documentElement.dataset.playing = up ? "yes" : "no" }`)

/** Plays the drawing on the pad at its real speed, at this place of the
 * window. The pad takes the events at the view of the case, then shows them
 * at the place. Answers when it ends or when `goes` says no. */
let playsOnPad = (drawing: drawing, ~place: unit => place, ~goes: unit => bool) =>
  inTurn(() =>
    Promise.make((resolve, _) => {
      let box = boxFor(drawing.case)
      let player = readies(pad, drawing)
      let own = ref(pad.view)
      let shows = () => {
        let {x, y, k} = place()
        pad.view = {x: box.x -. x /. k, y: box.y -. y /. k, zoom: k}
      }
      shows()
      let start = ref(None)
      let rec tick = now => {
        let from = start.contents->Option.getOr(now)
        start := Some(from)
        if goes() {
          Tilia.batch(() => {
            pad.view = own.contents
            Case.plays(player, ~until=now -. from)
            own := pad.view
            shows()
          })
          // The drawing stays until the person stops it.
          Browser.frame(tick)
        } else {
          pad.clears()
          resolve()
        }
      }
      Browser.frame(tick)
    })
  )

module Picture = {
  @react.component
  let make = (~drawing: drawing, ~place: place, ~className="") => {
    let picture = usePicture(drawing, ~small=false)
    let box = boxFor(drawing.case)
    switch picture {
    | Some({src}) =>
      <img
        className={`full__picture ${className}`}
        src
        alt={keyOf(drawing)}
        draggable=false
        style={{
          width: `${(box.width *. place.k)->Float.toString}px`,
          height: `${(box.height *. place.k)->Float.toString}px`,
          transform: `translate(${place.x->Float.toString}px, ${place.y->Float.toString}px)`,
        }}
      />
    | None => <p className="full__wait"> {text("drawing…")} </p>
    }
  }
}

let choice = (on, label, chooses) =>
  <button key=label className={on ? "on" : ""} onClick={_ => chooses()}> {text(label)} </button>

/** A drawing in full screen. */
module Full = {
  @react.component
  let make = (~drawing: drawing, ~sets: option<drawing> => unit) => {
    let paper = React.useRef(Nullable.null)
    let (place, setPlace) = React.useState(() => fitted(boxFor(drawing.case)))
    let (over, setOver) = React.useState(() => None)
    let (playing, setPlaying) = React.useState(() => false)
    let now = React.useRef(place)
    now.current = place
    let goes = React.useRef(false)
    let stops = () => {
      goes.current = false
      raises(false)
      setPlaying(_ => false)
    }
    let closes = () => {
      stops()
      sets(None)
    }
    React.useEffect0(() => Some(onEscape(closes)))
    React.useEffect0(() =>
      paper.current
      ->Nullable.toOption
      ->Option.map(element =>
        hearsMoves(element, (~dx, ~dy, ~by, ~cx, ~cy) =>
          setPlace(({x, y, k}) => {
            let next = Math.max(0.05, Math.min(60., k *. by))
            let by = next /. k
            {x: cx -. (cx -. x) *. by +. dx, y: cy -. (cy -. y) *. by +. dy, k: next}
          })
        )
      )
    )
    let plays = () => {
      goes.current = true
      setPlaying(_ => true)
      raises(true)
      playsOnPad(drawing, ~place=() => now.current, ~goes=() => goes.current)->ignore
    }
    let changes = next => {
      stops()
      sets(Some(next))
    }
    <div className="full">
      <div className="full__paper" ref={ReactDOM.Ref.domRef(paper)}>
        {playing
          ? React.null
          : <>
              <Picture drawing place />
              {switch over {
              | Some(way) =>
                <Picture drawing={...drawing, way} place className="full__picture--over" />
              | None => React.null
              }}
            </>}
      </div>
      <div className="full__bar full__bar--top">
        <b> {text(Case.titleOf(drawing.case))} </b>
        {ways
        ->Array.map(way => choice(way == drawing.way, way.name, () => changes({...drawing, way})))
        ->React.array}
        <button className="full__close" onClick={_ => closes()}> {text("close")} </button>
      </div>
      <div className="full__bar full__bar--bottom">
        {choice(playing, playing ? "stop" : "play", () => playing ? stops() : plays())}
        {variants
        ->Array.map(variant =>
          choice(variant == drawing.variant, labelOf(variant), () => changes({...drawing, variant}))
        )
        ->React.array}
        {choice(drawing.ground == Bare, "bare paper", () => changes({...drawing, ground: Bare}))}
        {choice(drawing.ground == Painted, "painted paper", () => changes({...drawing, ground: Painted}))}
        <span> {text("over it")} </span>
        {ways
        ->Array.filter(way => way != drawing.way)
        ->Array.map(way =>
          choice(over == Some(way), way.name, () => setOver(now => now == Some(way) ? None : Some(way)))
        )
        ->React.array}
        {choice(false, "fit", () => setPlace(_ => fitted(boxFor(drawing.case))))}
        <span> {text(`${(place.k *. 100.)->Float.toFixed}%`)} </span>
      </div>
    </div>
  }
}

@react.component
let make = () => {
  let (cases, setCases) = React.useState(() => None)
  let (ground, setGround) = React.useState(() => Painted)
  let (opened, setOpened) = React.useState(() => None)
  React.useEffect0(() => {
    load()
    ->Promise.thenResolve(all => setCases(_ => Some(all)))
    ->Promise.catch(_ => Promise.resolve(setCases(_ => Some([]))))
    ->ignore
    None
  })
  <>
    <div className="stage"> <ScribbleView pad tray=React.null theme="light" /> </div>
    <main className="brushes">
      <header>
        <h1> {text("Brushes")} </h1>
        {choice(ground == Bare, "bare paper", () => setGround(_ => Bare))}
        {choice(ground == Painted, "painted paper", () => setGround(_ => Painted))}
      </header>
      {switch cases {
      | None => <p> {text("Loading the cases…")} </p>
      | Some([]) => <p> {text("No case yet: record one on the chat page: tap +, then the red dot.")} </p>
      | Some(cases) =>
        let cases = switch query("case") {
        | Some(part) =>
          cases->Array.filter(case =>
            Case.titleOf(case)->String.toLowerCase->String.includes(part->String.toLowerCase)
          )
        | None => cases
        }
        <div
          className="grid"
          style={{
            gridTemplateColumns: `repeat(${ways->Array.length->Int.toString}, minmax(300px, 1fr))`,
          }}
        >
          {ways->Array.map(way => <h2 key=way.name> {text(way.name)} </h2>)->React.array}
          {cases
          ->Array.map(case =>
            <React.Fragment key=case.name>
              <h3> {text(Case.titleOf(case))} </h3>
              {ways
              ->Array.map(way =>
                <div className="cell" key=way.name>
                  {variants
                  ->Array.map(variant =>
                    <Thumb
                      key={labelOf(variant)}
                      drawing={case, way, variant, ground}
                      onOpen={drawing => setOpened(_ => Some(drawing))}
                    />
                  )
                  ->React.array}
                </div>
              )
              ->React.array}
            </React.Fragment>
          )
          ->React.array}
        </div>
      }}
    </main>
    {switch opened {
    | Some(drawing) => <Full key=drawing.case.name drawing sets={next => setOpened(_ => next)} />
    | None => React.null
    }}
  </>
}

switch ReactDOM.querySelector("#root") {
| Some(root) =>
  ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(React.createElement(make, {}))
| None => ()
}
