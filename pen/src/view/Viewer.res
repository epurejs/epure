// The viewer of a drawing, for a host that shows one, as a chat does: the
// drawing itself, not its picture. It fills the box of the host.

/** The fingers, the mouse and the wheel on an element: `moves` gets the
 * places before and after, on the element, and the time. The wheel has no time:
 * the system gives it its own glide. `downs` hears each touch, and `lifts` the
 * lift of the last finger. */
let follows: (
  Dom.element,
  ~downs: float => unit,
  ~moves: (array<Gesture.spot>, array<Gesture.spot>, option<float>) => unit,
  ~lifts: float => unit,
) => unit => unit = %raw(`(element, downs, moves, lifts) => {
  const held = new Map()
  const placeOf = event => {
    const {left, top} = element.getBoundingClientRect()
    return {x: event.clientX - left, y: event.clientY - top}
  }
  const down = event => {
    event.preventDefault()
    if (held.size === 2) return
    element.setPointerCapture(event.pointerId)
    held.set(event.pointerId, placeOf(event))
    downs(event.timeStamp)
  }
  const move = event => {
    if (!held.has(event.pointerId)) return
    const before = [...held.values()]
    held.set(event.pointerId, placeOf(event))
    moves(before, [...held.values()], event.timeStamp)
  }
  const up = event => {
    if (held.delete(event.pointerId) && held.size === 0) lifts(event.timeStamp)
  }
  const cancel = event => held.delete(event.pointerId)
  const wheel = event => {
    event.preventDefault()
    const {x, y} = placeOf(event)
    if (event.ctrlKey || event.metaKey) {
      const by = Math.exp(-event.deltaY / 200)
      moves([{x: x - 100, y}, {x: x + 100, y}], [{x: x - 100 * by, y}, {x: x + 100 * by, y}])
    } else moves([{x, y}], [{x: x - event.deltaX, y: y - event.deltaY}])
  }
  const all = {pointerdown: down, pointermove: move, pointerup: up, pointercancel: cancel, wheel}
  for (const name in all) element.addEventListener(name, all[name], {passive: false})
  return () => { for (const name in all) element.removeEventListener(name, all[name]) }
}`)

/** The size of an element now, and each time that it changes. */
let measures: (Dom.element, Case.screen => unit) => unit => unit = %raw(`(element, hears) => {
  const says = () => {
    const {width, height} = element.getBoundingClientRect()
    if (width > 0 && height > 0) hears({width, height})
  }
  says()
  const observer = new ResizeObserver(says)
  observer.observe(element)
  return () => observer.disconnect()
}`)

/** The drawing starts in the frame of its preview. A sheet over the pad takes the
 * fingers, so nothing draws on it. */
module Shown = {
  @react.component
  let make = (~drawing: Viewing.drawing, ~window: Case.screen, ~fill, ~theme: option<string>=?, ~onShown) => {
    let (pad, _) = React.useState(() => Viewing.shows(drawing, ~window, ~fill))
    // A new touch or a new size gives the glide another number: the old one ends.
    let glide = React.useRef(0)
    let last = React.useRef(window)
    React.useLayoutEffect(() => {
      let before = last.current
      if before != window {
        last.current = window
        glide.current = glide.current + 1
        pad.fits({width: window.width, height: window.height})
        let frame = drawing.preview->Option.map(({frame}) => frame)
        pad.view = Viewing.resized(pad.view, frame, ~before, ~after=window, ~fill)
      }
      None
    }, [window])
    let sheet = React.useRef(Nullable.null)
    // The view reads the paint back from the GPU at its end: with no tile, it
    // has nothing to read. The drawing keeps its tiles, to open again.
    React.useLayoutEffect0(() => {
      Viewing.lays(pad, drawing)
      Some(() => Wet.clears(pad.paper))
    })
    React.useEffect(() =>
      sheet.current
      ->Nullable.toOption
      ->Option.map(element => {
        let slide = ref(Viewing.touches(~t=0.))
        let stops = () => glide.current = glide.current + 1
        // The place depends on the time since the last place of the finger, so
        // the drawing never waits at the lift. The pen draws a view at the
        // next frame: the glide looks one frame ahead.
        let goes = (speed, ~since) => {
          let mine = glide.current
          let from = pad.view
          let gone = ref(0.)
          let rec step = now => {
            gone := Math.max(gone.contents, now +. 1000. /. 60. -. since)
            let (view, left) = Viewing.glides(from, speed, ~ms=gone.contents)
            pad.view = view
            if left != None {
              Browser.frame(now => glide.current == mine ? step(now) : ())
            }
          }
          step(Browser.now())
        }
        let lets = follows(
          element,
          ~downs=t => {
            stops()
            slide := Viewing.touches(~t)
          },
          ~moves=(before, after, t) => {
            switch t {
            | Some(t) => slide := Viewing.slides(slide.contents, before, after, ~t)
            | None => stops()
            }
            pad.view = Viewing.moved(pad.view, before, after)
          },
          ~lifts=t => slide.contents->Viewing.lifts(~t)->Option.forEach(((since, speed)) => goes(speed, ~since)),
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
      <ScribbleView pad ?theme tray=React.null limit=false />
      <div className="pen-viewer__sheet" ref={ReactDOM.Ref.domRef(sheet)} />
    </>
  }
}

/** The drawing of a pen file, in the box of the host. `bytes` is the file, or its
 * first bytes while the rest loads: its preview shows at once, in the place that the
 * drawing takes, until the pen painted the drawing. A finger moves it, and it glides
 * after a quick one; two fingers zoom it and turn it. With `fill`, the frame of the
 * preview covers the box, and its edges can be cut. `otherwise` shows while there is
 * no preview, and for a file that does not read. Another drawing needs another `key`. */
@react.component
let make = (
  ~bytes: option<File.bytes>,
  ~alt="",
  ~fill=false,
  ~otherwise=React.null,
  ~theme: option<string>=?,
) => {
  let box = React.useRef(Nullable.null)
  let (window, measured) = React.useState((): option<Case.screen> => None)
  let (drawing, reads) = React.useState((): option<Viewing.drawing> => None)
  let (shown, shows) = React.useState(() => false)
  // The first bytes with a preview: the picture does not load again with the rest.
  let start = React.useRef(None)
  if start.current == None {
    start.current = bytes->Option.filter(bytes => File.previewOf(bytes) != None)
  }
  React.useLayoutEffect0(() =>
    box.current
    ->Nullable.toOption
    ->Option.map(measures(_, size => measured(was => was == Some(size) ? was : Some(size))))
  )
  React.useEffect(() => {
    let open_ = ref(true)
    switch bytes {
    | Some(bytes) if drawing == None && File.isWhole(bytes) =>
      Viewing.drawingOf(bytes)
      ->Promise.thenResolve(drawing => open_.contents ? reads(_ => Some(drawing)) : ())
      ->Promise.catch(async error => Console.error2("The drawing does not read", error))
      ->ignore
    | _ => ()
    }
    Some(() => open_ := false)
  }, [bytes])
  <div className={fill ? "pen-viewer pen-viewer--fill" : "pen-viewer"} ref={ReactDOM.Ref.domRef(box)}>
    {switch (drawing, window) {
    | (Some(drawing), Some(window)) => <Shown drawing window fill ?theme onShown={() => shows(_ => true)} />
    | _ => React.null
    }}
    {shown
      ? React.null
      : <div className="pen-viewer__cover">
          {start.current->Option.mapOr(otherwise, bytes => <Preview bytes alt otherwise />)}
        </div>}
  </div>
}
