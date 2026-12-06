// The surface croquis: write on a class diagram and around it, change the
// diagram, and see what the ink follows. The rules are in `Tiles.res`; this page is their
// host. It keeps one value, its ink, and the time of each pen stroke.

@val @scope("document") external byId: string => Dom.element = "getElementById"
@set external setText: (Dom.element, string) => unit = "textContent"
@get external value: Dom.element => string = "value"
@get external checked: Dom.element => bool = "checked"
@set external setDisabled: (Dom.element, bool) => unit = "disabled"
@get external clientWidth: Dom.element => float = "clientWidth"
@get external clientHeight: Dom.element => float = "clientHeight"
@set external setWidth: (Dom.element, float) => unit = "width"
@set external setHeight: (Dom.element, float) => unit = "height"
type corner = {left: float, top: float}
@send external corner: Dom.element => corner = "getBoundingClientRect"
type pointer = {
  clientX: float,
  clientY: float,
  pointerId: int,
  pointerType: string,
  button: int,
  shiftKey: bool,
  timeStamp: float,
}
@send external coalesced: pointer => array<pointer> = "getCoalescedEvents"
@send external capture: (Dom.element, int) => unit = "setPointerCapture"
@send external on: (Dom.element, string, 'event => unit) => unit = "addEventListener"
@val @scope("window") external onWindow: (string, unit => unit) => unit = "addEventListener"
@val @scope("window") external pixelRatio: float = "devicePixelRatio"
@val @scope("document") external body: Dom.element = "body"
@send external setAttribute: (Dom.element, string, string) => unit = "setAttribute"

/** The plane's 0,0 from the canvas's left and top edges: room to write in
 the margin. The layout knows nothing of it. */
let left = 120.
let top = 24.

/** Screen pixels for one plane unit. */
let zoom = 1.5

/** A class of the diagram: its name is its id. `uses` are the classes that
 it points to. `width` is the width of its box, the follow zone. */
type class = {
  id: string,
  fields: array<string>,
  methods: array<string>,
  uses: array<string>,
  width: float,
  version: int,
}

/** The room around a box in its item. */
let inset = (20., 20.)
let boxHeight = 68.

let startClasses = [
  ("Layout", ["items: Item[]"], ["lay()"], ["Item"]),
  ("Item", ["id: string", "rect: Rect"], ["zone()"], []),
  ("Tile", ["box: Rect"], ["grow()", "move()"], ["Item", "Anchor"]),
  ("Pen", ["color: Color"], ["write()"], ["Stroke"]),
  ("Stroke", ["points: Point[]"], ["cut()"], ["Anchor"]),
  ("Anchor", ["item: Item", "edge: Edge"], ["locate()"], []),
  ("View", ["zoom: float"], ["draw()"], ["Surface"]),
  ("Surface", ["strokes: Stroke[]"], ["lift()"], []),
]->Array.map(((id, fields, methods, uses)) => {
  id,
  fields,
  methods,
  uses,
  width: 110.,
  version: 1,
})

let classes = ref(startClasses)
let width = ref(460.)
let spacing = ref(16.)
let selected: ref<option<string>> = ref(None)
let count = ref(0)

let layout = () => {
  let (dx, dy) = inset
  Boxes.lay(
    classes.contents->Array.map(({id, width, version}): Boxes.box => {
      id,
      width: width +. 2. *. dx,
      height: boxHeight +. 2. *. dy,
      version,
    }),
    ~width=width.contents,
    ~spacing=spacing.contents,
    ~inset,
  )
}

/** The ink, and the layout that it was last located in. */
type state = {ink: Tiles.ink, shown: Surface.layout}

let state = ref({ink: Tiles.empty, shown: layout()})
let past: ref<array<state>> = ref([])

let number = id => Float.parseFloat(value(byId(id)))

let tune = (): Tiles.tune => {
  out: number("out") /. 100.,
  seconds: number("seconds"),
  near: number("near"),
  margin: number("margin"),
}

let write = (points: array<Surface.point>, ~down, ~up, ~tune=tune()) => {
  count := count.contents + 1
  past := [...past.contents, state.contents]
  let {ink, shown} = state.contents
  let id = `p${Int.toString(count.contents)}`
  state := {shown, ink: Tiles.write(shown, ink, {id, points, down, up}, ~tune)}
}

// The canvas.

let canvas = byId("canvas")
let stage = byId("stage")
let ctx = Canvas2d.context(canvas)

/** The pen stroke being written: its points and the time of its touch. */
let drawn: ref<option<(array<Surface.point>, float)>> = ref(None)

/** A pen stroke under a finger. `left` is the ink without it, `points` is
 where it was, and `original` is the state before the drag. It is written
 again at each move, so the tiles show what a lift there gives. */
type drag = {
  id: string,
  from: Surface.point,
  down: float,
  points: array<Surface.point>,
  left: Tiles.ink,
  original: state,
  moved: bool,
}

let drag: ref<option<drag>> = ref(None)

let view = (): Surface.rect => {
  x: -.left,
  y: -.top,
  width: clientWidth(stage) /. zoom,
  height: clientHeight(stage) /. zoom,
}

let ink = "#c8553d"
let accent = "#3f6fbf"

let label = (ctx, text, x, y, ~size=9., ~color="#9a968c") => {
  Canvas2d.setFillStyle(ctx, color)
  Canvas2d.setFont(ctx, `${Float.toString(size)}px system-ui, sans-serif`)
  Canvas2d.fillText(ctx, text, x, y)
}

let outline = (ctx, r: Surface.rect, ~color, ~width) => {
  Canvas2d.setStrokeStyle(ctx, color)
  Canvas2d.setLineWidth(ctx, width)
  Canvas2d.strokeRect(ctx, r.x, r.y, r.width, r.height)
}

let classPicture = (ctx, item: Surface.item, class: class) => {
  let box = Tiles.zone(item)
  let chosen = selected.contents == Some(item.id)
  let line = "#6d6a62"
  Canvas2d.setFillStyle(ctx, chosen ? "#e8eef8" : "#ffffff")
  Canvas2d.fillRect(ctx, box.x, box.y, box.width, box.height)
  outline(ctx, box, ~color=chosen ? accent : line, ~width=1.)
  label(ctx, class.id, box.x +. 6., box.y +. 13., ~size=11., ~color="#3a3833")
  let y = ref(box.y +. 18.)
  [class.fields, class.methods]->Array.forEach(rows => {
    let right = box.x +. box.width
    Canvas2d.line(ctx, [{x: box.x, y: y.contents}, {x: right, y: y.contents}], ~color=line, ~width=0.7)
    rows->Array.forEachWithIndex((row, index) =>
      label(ctx, row, box.x +. 6., y.contents +. 11. +. Int.toFloat(index) *. 11., ~color="#6d6a62")
    )
    y := y.contents +. 4. +. Int.toFloat(Array.length(rows)) *. 11.
  })
}

/** The arrows of the diagram, from box to box. They go under the boxes. */
let arrows = (ctx, items: Surface.layout) => {
  let find = id => items->Array.find(item => item.id == id)->Option.map(Tiles.zone)

  // Where the line from the middle of a box to a point leaves the box.
  let leave = (box: Surface.rect, to: Surface.point): Surface.point => {
    let from = Tiles.middle(box)
    let (dx, dy) = (to.x -. from.x, to.y -. from.y)
    let t = Math.min(
      dx == 0. ? 1. : box.width /. 2. /. Math.abs(dx),
      dy == 0. ? 1. : box.height /. 2. /. Math.abs(dy),
    )
    {x: from.x +. dx *. t, y: from.y +. dy *. t}
  }
  classes.contents->Array.forEach(class =>
    class.uses->Array.forEach(id =>
      switch (find(class.id), find(id)) {
      | (Some(a), Some(b)) =>
        let (from, to) = (leave(a, Tiles.middle(b)), leave(b, Tiles.middle(a)))
        let angle = Math.atan2(~y=to.y -. from.y, ~x=to.x -. from.x)
        let wing = (turn): Surface.point => {
          x: to.x -. 7. *. Math.cos(angle +. turn),
          y: to.y -. 7. *. Math.sin(angle +. turn),
        }
        Canvas2d.line(ctx, [from, to], ~color="#9a968c", ~width=1.)
        Canvas2d.line(ctx, [wing(0.45), to, wing(-0.45)], ~color="#9a968c", ~width=1.)
      | _ => ()
      }
    )
  )
}

/** The tiles and the follow zones in blue, and a thin line from each tile to
 the item that it follows. */
let guides = (items: Surface.layout) => {
  Canvas2d.setLineDash(ctx, [3., 3.])
  items->Array.forEach(item => outline(ctx, Tiles.zone(item), ~color="#b9cbe6", ~width=0.8))
  Canvas2d.setLineDash(ctx, [])
  state.contents.ink.tiles->Array.forEach(tile => {
    let box = Tiles.boxOf(tile)
    let around: Surface.rect = {
      x: box.x -. 3.,
      y: box.y -. 3.,
      width: box.width +. 6.,
      height: box.height +. 6.,
    }
    outline(ctx, around, ~color=accent, ~width=1.)
    Canvas2d.setLineDash(ctx, [1., 3.])
    outline(ctx, Tiles.room(tile, tune()), ~color=accent, ~width=0.8)
    Canvas2d.setLineDash(ctx, [])
    let item = Tiles.followed(tile)->Option.flatMap(id => items->Array.find(item => item.id == id))
    switch item {
    | Some(item) =>
      let zone = Tiles.zone(item)
      let from = Tiles.middle(around)
      let x = switch tile.link {
      | At({dx}) => tile.x -. dx
      | _ => Math.max(zone.x, Math.min(from.x, zone.x +. zone.width))
      }
      let to: Surface.point = {x, y: Math.max(zone.y, Math.min(from.y, zone.y +. zone.height))}
      Canvas2d.setLineDash(ctx, [2., 3.])
      Canvas2d.line(ctx, [from, to], ~color=accent, ~width=0.8)
      Canvas2d.setLineDash(ctx, [])
      label(ctx, item.id, around.x +. around.width +. 2., around.y +. 8., ~color=accent)
    | None =>
      let text = tile.orphan ? "orphan" : "free"
      label(ctx, text, around.x +. around.width +. 2., around.y +. 8., ~color=accent)
    }
  })
}

let render = () => {
  let {shown: items, ink: current} = state.contents
  let v = view()
  let scale = pixelRatio *. zoom
  setWidth(canvas, Math.floor(v.width *. scale))
  setHeight(canvas, Math.floor(v.height *. scale))
  let strokes = Tiles.strokes(current)
  let held = drag.contents->Option.map(drag => drag.id)
  let shapes = Dict.fromArray(
    strokes->Array.map(stroke => (
      stroke.id,
      (stroke.points, held == Some(stroke.gesture) ? accent : ink),
    )),
  )
  let first = ref(true)
  let tile = (ctx, id, _, _) => {
    if first.contents {
      first := false
      arrows(ctx, items)
    }
    switch (
      items->Array.find(item => item.id == id),
      classes.contents->Array.find(class => class.id == id),
    ) {
    | (Some(item), Some(class)) => classPicture(ctx, item, class)
    | _ => ()
    }
  }
  Canvas2d.paint(ctx, Surface.draw(items, strokes, ~view=v), ~view=v, ~scale, ~tile, ~ink=id =>
    shapes->Dict.get(id)
  )
  if checked(byId("guides")) {
    guides(items)
  }
  switch drawn.contents {
  | Some((points, _)) => Canvas2d.line(ctx, points, ~color=ink, ~width=1.6)
  | None => ()
  }
  ["width", "spacing", "out", "seconds", "near", "margin"]->Array.forEach(id =>
    setText(byId(`${id}-value`), value(byId(id)))
  )
  setText(byId("tiles"), current.tiles->Array.map(Tiles.text)->Array.join("\n"))
  setText(byId("strokes"), current.strokes->Array.map(Notation.stroke)->Array.join("\n"))
  setText(byId("selected"), selected.contents->Option.getOr("none: tap a class"))
  ["wider", "narrower", "left", "right", "delete"]->Array.forEach(id =>
    setDisabled(byId(id), selected.contents == None)
  )
  setDisabled(byId("undo"), Array.length(past.contents) == 0)
}

/** The ink in the layout as it is now. */
let located = ({ink, shown}) => {
  let items = layout()
  {ink: Tiles.locate(items, ink, ~before=shown), shown: items}
}

let relayout = () => {
  state := located(state.contents)
  render()
}

// The ink at the start: a word in the margin, a word after a
// line, and a word at the end of a line. Clear removes it.

let seed = () => {
  let time = ref(-1000.)
  let tune = Tiles.tuned
  let draws = points => {
    let down = time.contents +. 0.1
    time := down +. 0.2
    write(points, ~down, ~up=time.contents, ~tune)
  }
  let pause = () => time := time.contents +. 60.
  let word = (x, y, letters) =>
    for index in 0 to letters - 1 {
      let x = x +. Int.toFloat(index) *. 9.
      let tall = mod(index, 3) == 0 ? 6. : 0.
      draws([
        {x, y: y -. tall},
        {x: x +. 1., y: y +. 8.},
        {x: x +. 4., y: y +. 1.},
        {x: x +. 7., y: y +. 8.},
      ])
    }
  let box = id =>
    state.contents.shown
    ->Array.find(item => item.id == id)
    ->Option.mapOr(({x: 0., y: 0., width: 0., height: 0.}: Surface.rect), Tiles.zone)
  // A word in the margin.
  let layout = box("Layout")
  word(-80., layout.y +. 24., 5)
  pause()
  // A line from one class to the next, then a word over it.
  let item = box("Item")
  draws([{x: item.x -. 60., y: item.y +. 50.}, {x: item.x +. 20., y: item.y +. 54.}])
  word(item.x -. 10., item.y -. 12., 6)
  pause()
  // A line that goes up out of a class, then a word at its end.
  let stroke = box("Stroke")
  draws([
    {x: stroke.x +. 60., y: stroke.y +. 40.},
    {x: stroke.x +. 80., y: stroke.y +. 20.},
    {x: stroke.x +. 92., y: stroke.y -. 18.},
  ])
  word(stroke.x +. 84., stroke.y -. 32., 6)
  past := []
}

// Input.

let select = (p: Surface.point) =>
  selected :=
    state.contents.shown
    ->Array.find(item => Geometry.distance(p, Tiles.zone(item)) == 0.)
    ->Option.map(item => item.id)

let toPlane = (event: pointer): Surface.point => {
  let corner = corner(canvas)
  {
    x: (event.clientX -. corner.left) /. zoom -. left,
    y: (event.clientY -. corner.top) /. zoom -. top,
  }
}

/** After a first pencil, a touch is a palm or a tap: it writes nothing. */
let pencil = ref(false)

/** The pointer that writes, and the time of the last lift. */
let writing = ref(-1)
let lifted = ref(Float.Constants.negativeInfinity)

/** How close a finger must be to a pen stroke, and how far it must go before
 the pen stroke moves, in plane units. */
let reach = 14.
let slack = 3.

let grab = (p: Surface.point, down) => {
  let original = state.contents
  Tiles.hit(original.ink, p, ~reach)->Option.map(stroke => {
    let (left, points) = Tiles.take(
      original.shown,
      original.ink,
      stroke.gesture,
      ~held=stroke.id,
    )
    {id: stroke.gesture, from: p, down, points, left, original, moved: false}
  })
}

let drags = (drag: drag, p: Surface.point) => {
  let (dx, dy) = (p.x -. drag.from.x, p.y -. drag.from.y)
  if drag.moved || Math.hypot(dx, dy) >= slack {
    // A new id: a tile keeps the id of its first pen stroke.
    let id = if drag.moved {
      drag.id
    } else {
      count := count.contents + 1
      `p${Int.toString(count.contents)}`
    }
    let points = drag.points->Array.map((q): Surface.point => {x: q.x +. dx, y: q.y +. dy})
    let pen: Tiles.pen = {id, points, down: drag.down, up: drag.down}
    let {shown} = drag.original
    state := {shown, ink: Tiles.write(shown, drag.left, pen, ~tune=tune())}
    Some({...drag, id, moved: true})
  } else {
    Some(drag)
  }
}

/** The ink goes back to its place: a palm came before the pencil. */
let letGo = () => {
  drag.contents->Option.forEach(({original}) => state := original)
  drag := None
}

canvas->on("pointerdown", (event: pointer) => {
  let isPen = event.pointerType == "pen"
  if isPen {
    pencil := true
    letGo()
  }
  let takes = (drawn.contents == None && drag.contents == None) || isPen
  if event.button == 0 && takes {
    capture(canvas, event.pointerId)
    writing := event.pointerId
    let p = toPlane(event)
    let down = event.timeStamp /. 1000.

    // A finger takes the ink under it. With a mouse, Shift does.
    drag := (event.pointerType == "touch" || event.shiftKey ? grab(p, down) : None)
    drawn := (drag.contents == None ? Some(([p], down)) : None)
    render()
  }
})
canvas->on("pointermove", (event: pointer) =>
  if event.pointerId == writing.contents && drag.contents != None {
    drag := drag.contents->Option.flatMap(drag => drags(drag, toPlane(event)))
    render()
  }
)
canvas->on("pointerup", (event: pointer) =>
  switch drag.contents {
  | Some({moved, original, from}) if event.pointerId == writing.contents =>
    drag := None
    if moved {
      past := [...past.contents, original]
    } else {
      select(from)
    }
    render()
  | _ => ()
  }
)
canvas->on("pointermove", (event: pointer) =>
  switch drawn.contents {
  | Some((points, _)) if event.pointerId == writing.contents =>
    if !(pencil.contents && event.pointerType == "touch") {
      let events = coalesced(event)
      (Array.length(events) == 0 ? [event] : events)->Array.forEach(event => {
        let p = toPlane(event)
        let last = Tiles.last(points)
        if Math.hypot(p.x -. last.x, p.y -. last.y) >= 0.7 {
          points->Array.push(p)
        }
      })
      render()
    }
  | _ => ()
  }
)
canvas->on("pointerup", (event: pointer) =>
  switch drawn.contents {
  | Some((points, down)) if event.pointerId == writing.contents =>
    drawn := None
    let up = event.timeStamp /. 1000.
    let first = points->Array.getUnsafe(0)
    let touch = pencil.contents && event.pointerType == "touch"
    if Tiles.length(points) >= 2. {
      write(points, ~down, ~up)
      lifted := up
    } else if !touch && down -. lifted.contents <= tune().seconds {
      // A tap just after some writing is a dot: the dot of an i.
      write([first, {x: first.x +. 0.5, y: first.y}], ~down, ~up)
      lifted := up
    } else {
      select(first)
    }
    render()
  | _ => ()
  }
)
canvas->on("pointercancel", (event: pointer) =>
  if event.pointerId == writing.contents {
    drawn := None
    letGo()
    render()
  }
)

// Edits of the selected class, then a new layout.

let resize = by => {
  classes :=
    classes.contents->Array.map(class =>
      Some(class.id) == selected.contents
        ? {...class, width: Math.max(90., class.width +. by), version: class.version + 1}
        : class
    )
  relayout()
}

let move = by => {
  let all = classes.contents
  let index = all->Array.findIndex(class => Some(class.id) == selected.contents)
  switch (all->Array.get(index), all->Array.get(index + by)) {
  | (Some(class), Some(other)) =>
    classes :=
      all->Array.mapWithIndex((one, at) => at == index ? other : at == index + by ? class : one)
    relayout()
  | _ => ()
  }
}

byId("wider")->on("click", _ => resize(30.))
byId("narrower")->on("click", _ => resize(-30.))
byId("left")->on("click", _ => move(-1))
byId("right")->on("click", _ => move(1))
byId("delete")->on("click", _ => {
  classes := classes.contents->Array.filter(class => Some(class.id) != selected.contents)
  selected := None
  relayout()
})
byId("undo")->on("click", _ =>
  switch past.contents->Array.pop {
  | Some(before) =>
    state := located(before)
    render()
  | None => ()
  }
)
byId("clear")->on("click", _ => {
  past := [...past.contents, state.contents]
  state := {...state.contents, ink: Tiles.empty}
  render()
})
byId("reset")->on("click", _ => {
  classes := startClasses
  relayout()
})
byId("width")->on("input", _ => {
  width := number("width")
  relayout()
})
byId("spacing")->on("input", _ => {
  spacing := number("spacing")
  relayout()
})
["out", "seconds", "near", "margin"]->Array.forEach(id => byId(id)->on("input", _ => render()))
byId("guides")->on("change", _ => render())
onWindow("resize", render)

seed()
render()
// The page's guard reads this: the croquis ran to its end.
body->setAttribute("data-started", "true")
