open TiliaReact

// The region of the preview over the drawing, and its bar, which lies where the
// tray does. See `Region`.

let px = TrayView.px

let dropsIcon = TrayView.path("M6 6L18 18M18 6L6 18")
let keepsIcon = TrayView.path("M5 12.5L10 17.5L19 7")

/** The icon of a frame: its box, in the corners of the drawing. */
let corners = <path d="M3 7V4H6.5M17.5 4H21V7M21 17V20H17.5M6.5 20H3V17" opacity="0.4" />
let iconOf = (kind: Zone.kind) =>
  TrayView.icon(
    switch kind {
    | Close => <> corners <rect x="8.5" y="8.5" width="7" height="7" rx="1" /> </>
    | Fill => <> corners <rect x="6" y="7" width="12" height="10" rx="1" /> </>
    | Whole => <rect x="3" y="4" width="18" height="16" rx="1.5" />
    },
  )
let squareIcon = TrayView.path("M5 5H19V19H5ZM9 15L15 9")

/** Hears the pointers of an element. */
let hears = (
  element: Dom.element,
  ~down: Browser.pointerEvent => bool,
  ~move: Browser.pointerEvent => unit,
  ~up: Browser.pointerEvent => unit,
  ~cancel: Browser.pointerEvent => unit,
) => {
  let down = (event: Browser.pointerEvent) =>
    if down(event) {
      event->Browser.preventDefault
      try element->Browser.capture(event.pointerId) catch {
      | _ => ()
      }
    }
  let unblocks = Browser.blocksGestures(element)
  let all = [("pointerdown", down), ("pointermove", move), ("pointerup", up), ("pointercancel", cancel)]
  all->Array.forEach(((name, hears)) => element->Browser.listen(name, hears, {"passive": false}))
  () => {
    unblocks()
    all->Array.forEach(((name, hears)) => element->Browser.unlisten(name, hears))
  }
}

/** The box, and the dark around it. It takes every pointer over the pane. */
module Sheet = {
  @react.component
  let make = leaf((~pad: Pad.t, ~below: float) => {
    let root = React.useRef(Nullable.null)
    React.useEffect0(() =>
      root.current
      ->Nullable.toOption
      ->Option.map(element => {
        let at = (event: Browser.pointerEvent): Gesture.pointer => {
          let origin = element->Browser.rect
          {
            id: event.pointerId,
            kind: event.pointerType == "touch" ? Touch : Pen,
            x: event.clientX -. origin.left,
            y: event.clientY -. origin.top,
            pressure: event.pressure,
            t: event.timeStamp,
            mouse: event.pointerType == "mouse",
          }
        }
        element->hears(
          ~down=event => {
            Region.takes(pad, Down(at(event)))
            true
          },
          ~move=event => Region.takes(pad, Move(at(event))),
          ~up=event => Region.takes(pad, Up(at(event))),
          ~cancel=event => Region.takes(pad, Cancel(at(event))),
        )
      })
    )
    <div className="zone" ref={ReactDOM.Ref.domRef(root)} style=?{below > 0. ? Some({bottom: px(below)}) : None}>
      {switch pad.region {
      | Some({zone: {now: {box}}}) =>
        <div
          className="zone__box"
          dataTestId="zone"
          style={TrayView.placeOf({x: box.left, y: box.top, w: Zone.wide(box), h: Zone.high(box)})}
        />
      | None => React.null
      }}
    </div>
  })
}

/** Whether the pointer is on a button. */
let onButton: Browser.pointerEvent => bool = %raw(`event => event.target.closest("button") !== null`)

module Bar = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let root = React.useRef(Nullable.null)
    // Any place of the bar with no button drags it.
    React.useEffect0(() =>
      root.current
      ->Nullable.toOption
      ->Option.map(element => {
        let held: ref<option<(int, float, float, Ink.place)>> = ref(None)
        let ends = (event: Browser.pointerEvent) =>
          switch held.contents {
          | Some((id, _, _, _)) if id == event.pointerId => {
              held := None
              // The host keeps the place of the tray.
              pad.sets(pad.settings)
            }
          | _ => ()
          }
        element->hears(
          ~down=event =>
            if held.contents == None && !onButton(event) {
              held := Some((event.pointerId, event.clientX, event.clientY, Region.placeOf(pad)))
              true
            } else {
              false
            },
          ~move=event =>
            switch held.contents {
            | Some((id, x, y, from)) if id == event.pointerId =>
              Region.drags(pad, {x: from.x +. event.clientX -. x, y: from.y +. event.clientY -. y})
            | _ => ()
            },
          ~up=ends,
          ~cancel=ends,
        )
      })
    )
    let shape = Region.shapeOf(pad)
    let width = Region.widthOf(pad)
    let place = Region.placeOf(pad)
    let layout: Tray.layout = {shape, place: {x: 0., y: 0.}, width, hand: pad.settings.hand}
    let m = Tray.metricsOf(shape)
    let link = (button, row) =>
      Tray.linkOf(layout, button, ~first=row * Tray.perRow, ~last=(row + 1) * Tray.perRow - 1)
    let (ink, paint) = (link(LineButton, 0), link(PenCell, 1))
    let part = (link: option<Tray.link>, name) =>
      switch link {
      | None => React.null
      | Some({ring, radius, line, lane}) => {
          let part = (kind, style) => <i className={`tray__link tray__link--${name} tray__${kind}`} style />
          <>
            {part("lane", TrayView.placeOf(lane))}
            {part("stem", TrayView.placeOf(line))}
            {part("halo", TrayView.around(ring, 2. *. radius))}
          </>
        }
      }
    let round = (className, label, cell, size, ~disabled=false, onClick, icon) =>
      <button
        type_="button"
        className={`tray__round ${className}`}
        ariaLabel=label
        title=label
        disabled
        style={TrayView.around(Tray.barMiddle(layout, cell), size)}
        onClick={_ => onClick()}
      >
        icon
      </button>
    let now = pad.region->Option.map(({zone}) => zone.now)
    let on = kind => now->Option.mapOr(false, now => now.choice == Some(kind))
    let square = now->Option.mapOr(false, now => now.square)
    let past = pad.region->Option.mapOr(false, ({zone}) => zone.past->Array.length > 0)
    let options = [
      ...Zone.kinds->Array.map(kind => (Zone.nameOf(kind), iconOf(kind), on(kind), () => Region.chooses(pad, kind))),
      ("square", squareIcon, square, () => Region.squares(pad)),
    ]
    let inset = m.space /. 3.
    <div
      className={`tray zone__bar${shape.docked ? " tray--docked" : ""}`}
      role="toolbar"
      ariaLabel="Region of the preview"
      ref={ReactDOM.Ref.domRef(root)}
      style={{
        transform: `translate3d(${Ink.number(place.x)}px, ${Ink.number(place.y)}px, 0)`,
        width: px(width),
        height: px(Tray.heightOf(shape, ~width)),
      }}
    >
      <div
        className={shape.docked ? "tray__panel over" : "tray__panel"}
        style={TrayView.placeOf({
          x: 0.,
          y: Tray.barHeight(shape),
          w: width,
          h: Tray.panelHeight(shape) +. (shape.docked ? Tray.handleStrip(shape) : 0.),
        })}
      />
      {part(paint, "paint")}
      {part(ink, "ink")}
      {round("tray__tool", "Undo", Tool(Undo), m.well, ~disabled=!past, () => Region.undoes(pad), TrayView.undoIcon)}
      {round("tray__color zone__drops", "Back to the drawing", PenCell, m.button, () => Region.closes(pad, ~keeps=false), dropsIcon)}
      {round("tray__line zone__keeps", "Take this region", LineButton, m.line, () => Region.closes(pad, ~keeps=true), keepsIcon)}
      {ink->Option.mapOr(React.null, ({lane}) =>
        <span className="zone__text" style={TrayView.placeOf(lane)}> {React.string(Zone.title)} </span>
      )}
      {paint->Option.mapOr(React.null, ({lane}) => {
        let wide = (lane.w -. 2. *. inset) /. Int.toFloat(options->Array.length)
        options
        ->Array.mapWithIndex(((name, icon, on, onClick), index) =>
          <button
            key=name
            type_="button"
            className={on ? "zone__option on" : "zone__option"}
            ariaPressed={on ? #"true" : #"false"}
            style={TrayView.placeOf({
              x: lane.x +. inset +. Int.toFloat(index) *. wide,
              y: lane.y +. inset,
              w: wide,
              h: lane.h -. 2. *. inset,
            })}
            onClick={_ => onClick()}
          >
            icon
            {React.string(name)}
          </button>
        )
        ->React.array
      })}
    </div>
  })
}

@react.component
let make = leaf((~pad: Pad.t, ~below: float) =>
  pad.region == None
    ? React.null
    : <>
        <Sheet pad below />
        <div
          className={switch Pad.trayTheme(pad) {
          | Some(theme) => `tray-theme tray-theme--${theme}`
          | None => "tray-theme"
          }}
        >
          <Bar pad />
        </div>
      </>
)
