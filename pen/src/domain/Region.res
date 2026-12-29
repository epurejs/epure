// The region of the preview on a pad. The tray becomes its bar: × in place of
// the color, ✓ in place of the line, the text in the lane of the ink and the
// options in the lane of the paint. It stays docked, or where it floats, and a
// hidden tray shows for that time (Anna, 2026-12-26).

/** The space around a proposed frame, in px. */
let margin = 12.

/** The rows of the tray: the text and the options, each on a whole line. */
let shapeOf = (pad: Pad.t): Tray.shape => {
  docked: pad.mobile,
  unit: pad.mobile ? pad.unit : 1.,
  rows: 0,
  icons: [Tray.perRow, Tray.perRow],
  help: false,
  board: 0,
}

let widthOf = (pad: Pad.t) => Tray.widthOf(shapeOf(pad), ~window=pad.window, ~insets=pad.insets)

let placed = (pad: Pad.t, at: Ink.place): Ink.place => {
  let {x, y} = Tray.placed({x: at.x, y: at.y}, ~window=pad.window, ~shape=shapeOf(pad), ~insets=pad.insets)
  {x, y}
}

let placeOf = (pad: Pad.t) => placed(pad, pad.trayAt->Option.getOr(pad.home))

/** A drag of the bar. Docked, the tray stays. */
let drags = (pad: Pad.t, at: Ink.place) =>
  if !pad.mobile {
    pad.trayAt = Some(placed(pad, at))
  }

/** The part of the pane where a proposed frame shows: over the docked tray, or
 * all of it, since a floating tray moves away. */
let areaOf = (pad: Pad.t): Ink.bounds => {
  let bottom = pad.mobile
    ? Math.min(pad.pane.height, placeOf(pad).y -. pad.paneAt.y)
    : pad.pane.height
  {
    left: margin,
    top: margin +. pad.insets.top,
    right: Math.max(margin +. 1., pad.pane.width -. margin),
    bottom: Math.max(margin +. pad.insets.top +. 1., bottom -. margin),
  }
}

/** The zone and the view of the pad change together. */
let shows = (pad: Pad.t, open_: Pad.region, zone: Zone.t) =>
  Tilia.batch(() => {
    pad.region = Some({...open_, zone})
    pad.view = zone.now.view
  })

let changes = (pad: Pad.t, change: (Pad.region, Zone.t) => Zone.t) =>
  pad.region->Option.forEach(open_ => shows(pad, open_, change(open_, open_.zone)))

/** The person is done: the view goes back, then the host hears the frame, or
 * none. */
let closes = (pad: Pad.t, ~keeps) =>
  pad.region->Option.forEach(({zone, origin, ends}) => {
    Tilia.batch(() => {
      pad.region = None
      pad.view = origin
    })
    ends(keeps ? Some(Zone.frameOf(zone.now)) : None)
  })

/** Opens the region on the close frame. A turned pad stays turned, and the
 * frame is straight on the screen. Refused (Anna, 2026-12-29): a pad that goes
 * straight for the region, since the angle is part of the drawing. `frame` gives the frame of each kind,
 * in pad units. */
let opens = (pad: Pad.t, ~frame: Zone.kind => Ink.bounds, ~ends: option<Ink.bounds> => unit) => {
  closes(pad, ~keeps=false)
  let now = Zone.proposes(Close, frame(Close), ~view=pad.view, ~square=false, ~area=areaOf(pad))
  let origin = {...pad.view, zoom: pad.view.zoom}
  shows(pad, {zone: Zone.start(now), origin, frame, ends}, Zone.start(now))
}

let takes = (pad: Pad.t, event) => changes(pad, (_, zone) => {
  let {width, height} = pad.pane
  zone->Zone.takes(event, ~pane={width, height})
})
let undoes = (pad: Pad.t) => changes(pad, (_, zone) => Zone.undoes(zone))

let chosen = (pad: Pad.t, open_: Pad.region, zone: Zone.t, kind, ~square) =>
  zone->Zone.goes(Zone.proposes(kind, open_.frame(kind), ~view=zone.now.view, ~square, ~area=areaOf(pad)))

let chooses = (pad: Pad.t, kind) =>
  changes(pad, (open_, zone) => chosen(pad, open_, zone, kind, ~square=zone.now.square))

/** The square takes the smaller side of the box. Off, a proposed frame gets
 * its shape back, and a drawn one stays. */
let squares = (pad: Pad.t) =>
  changes(pad, (open_, zone) => {
    let {box, square, choice} = zone.now
    switch (square, choice) {
    | (false, _) => zone->Zone.goes({...zone.now, box: Zone.squared(box), square: true})
    | (true, Some(kind)) => chosen(pad, open_, zone, kind, ~square=false)
    | (true, None) => zone->Zone.goes({...zone.now, square: false})
    }
  })
