// The diagram page: the croquis of the ink tiles under the real pen. A class
// diagram is the host. Its classes are the items of the backdrop, and the ink
// follows them. A change of the diagram gives the pad only the classes that
// changed. The panel shows what that change cost.

open TiliaReact

module Surface = EpureSurface.Surface
module Tiles = EpureSurface.Tiles
module Boxes = EpureSurface.Boxes

/** A class of the diagram: its name is its id. `uses` are the classes that
 * it points to, and `width` is the width of its box, the follow zone. */
type class = {
  id: string,
  fields: array<string>,
  methods: array<string>,
  uses: array<string>,
  width: float,
}

/** `width` is the last width given to all the classes. */
type diagram = {
  mutable classes: array<class>,
  mutable width: float,
  mutable spacing: float,
  mutable selected: option<string>,
  mutable guides: bool,
  mutable cost: string,
  mutable out: float,
  mutable seconds: float,
  mutable near: float,
  mutable margin: float,
  mutable around: float,
}

/** The page keeps its width: wider classes go to the next line. */
let page = 690.

let usual = 165.

let start = [
  ("Layout", ["items: Item[]"], ["lay()"], ["Item"]),
  ("Item", ["id: string", "rect: Rect"], ["zone()"], []),
  ("Tile", ["box: Rect"], ["grow()", "move()"], ["Item", "Anchor"]),
  ("Pen", ["color: Color"], ["write()"], ["Stroke"]),
  ("Stroke", ["points: Point[]"], ["cut()"], ["Anchor"]),
  ("Anchor", ["item: Item", "edge: Edge"], ["locate()"], []),
  ("View", ["zoom: float"], ["draw()"], ["Surface"]),
  ("Surface", ["strokes: Stroke[]"], ["lift()"], []),
]->Array.map(((id, fields, methods, uses)) => {id, fields, methods, uses, width: usual})

let diagram = Tilia.tilia({
  classes: start,
  width: usual,
  spacing: 24.,
  selected: None,
  guides: true,
  cost: "",
  out: Tiles.tuned.out *. 100.,
  seconds: Tiles.tuned.seconds,
  near: Tiles.tuned.near,
  margin: Tiles.tuned.margin,
  around: Tiles.tuned.around,
})

/** The room around a box in its item, and the height of a box. */
let inset = (30., 30.)
let boxHeight = 102.

/** The diagram starts beside the tray, with room to write around it. */
let corner = (340., 40.)

let layout = (): Surface.layout => {
  let (dx, dy) = inset
  let (x, y) = corner
  Boxes.lay(
    diagram.classes->Array.map(({id, width}): Boxes.box => {
      id,
      width: width +. 2. *. dx,
      height: boxHeight +. 2. *. dy,
    }),
    ~width=page,
    ~spacing=diagram.spacing,
    ~inset,
  )->Array.map(item => {...item, rect: {...item.rect, x: item.rect.x +. x, y: item.rect.y +. y}})
}

let items = ref(layout())

/** A tap on a class, or in the margin of its follow tile, selects it. */
let taps = (at: Gesture.spot) =>
  switch items.contents->Array.find(item => {
    let zone = Tiles.followBox(item, ~around=diagram.around)
    at.x >= zone.x && at.x <= zone.x +. zone.width && at.y >= zone.y && at.y <= zone.y +. zone.height
  }) {
  | Some({id}) => {
      diagram.selected = diagram.selected == Some(id) ? None : Some(id)
      true
    }
  | None => false
  }

let pad = Pad.make(
  ~settings=JSON.Object(Dict.fromArray([("trayHidden", JSON.Boolean(false))])),
  ~onTap=taps,
)
let ink = pad.box.kept.ink

// The pictures.

/** The pixels for one unit of the pad, in a picture. */
let scale = 3.

let classPicture: (class, float, float, bool, float) => Backdrop.image = %raw(`(one, width, height, chosen, scale) => {
  const canvas = document.createElement("canvas")
  canvas.width = Math.ceil(width * scale)
  canvas.height = Math.ceil(height * scale)
  const c = canvas.getContext("2d")
  c.scale(scale, scale)
  c.fillStyle = chosen ? "#e8eef8" : "#ffffff"
  c.strokeStyle = chosen ? "#3f6fbf" : "#6d6a62"
  c.fillRect(0, 0, width, height)
  c.strokeRect(0.5, 0.5, width - 1, height - 1)
  c.fillStyle = "#3a3833"
  c.font = "16px system-ui, sans-serif"
  c.fillText(one.id, 9, 20)
  let y = 28
  c.font = "13px system-ui, sans-serif"
  c.fillStyle = "#6d6a62"
  for (const rows of [one.fields, one.methods]) {
    c.beginPath()
    c.moveTo(0, y)
    c.lineTo(width, y)
    c.stroke()
    rows.forEach((row, index) => c.fillText(row, 9, y + 16 + index * 16))
    y += 6 + rows.length * 16
  }
  return canvas
}`)

let arrowsPicture: (array<(Surface.rect, Surface.rect)>, Surface.rect, float) => Backdrop.image = %raw(`(lines, frame, scale) => {
  const canvas = document.createElement("canvas")
  canvas.width = Math.ceil(frame.width * scale)
  canvas.height = Math.ceil(frame.height * scale)
  const c = canvas.getContext("2d")
  c.scale(scale, scale)
  c.translate(-frame.x, -frame.y)
  c.strokeStyle = "#9a968c"
  c.lineWidth = 1.5
  const middle = r => ({x: r.x + r.width / 2, y: r.y + r.height / 2})
  const leave = (r, to) => {
    const from = middle(r), dx = to.x - from.x, dy = to.y - from.y
    const t = Math.min(dx ? r.width / 2 / Math.abs(dx) : 1, dy ? r.height / 2 / Math.abs(dy) : 1)
    return {x: from.x + dx * t, y: from.y + dy * t}
  }
  for (const [a, b] of lines) {
    const from = leave(a, middle(b)), to = leave(b, middle(a))
    const angle = Math.atan2(to.y - from.y, to.x - from.x)
    c.beginPath()
    c.moveTo(from.x, from.y)
    c.lineTo(to.x, to.y)
    for (const turn of [0.45, -0.45]) {
      c.moveTo(to.x, to.y)
      c.lineTo(to.x - 10 * Math.cos(angle + turn), to.y - 10 * Math.sin(angle + turn))
    }
    c.stroke()
  }
  return canvas
}`)

let pictures: Map.t<string, Backdrop.image> = Map.make()
let serial = ref(0)

let backdrop = (): Backdrop.t => {
  let zones = items.contents->Array.map(item => (item.id, Tiles.zone(item)))
  let zoneOf = id => zones->Array.find(((one, _)) => one == id)->Option.map(((_, zone)) => zone)
  let lines =
    diagram.classes->Array.flatMap(one =>
      one.uses->Array.filterMap(id =>
        switch (zoneOf(one.id), zoneOf(id)) {
        | (Some(a), Some(b)) => Some((a, b))
        | _ => None
        }
      )
    )
  serial := serial.contents + 1
  let classes = diagram.classes->Array.filterMap(one =>
    zoneOf(one.id)->Option.map(({x, y, width, height}): Backdrop.tile => {
      let chosen = diagram.selected == Some(one.id)
      let key = `${one.id} ${Float.toString(width)} ${chosen ? "chosen" : ""}`
      let image = switch pictures->Map.get(key) {
      | Some(image) => image
      | None => {
          let image = classPicture(one, width, height, chosen, scale)
          pictures->Map.set(key, image)
          image
        }
      }
      {key, image, x, y, width, height}
    })
  )

  // Each width has its own pictures: the old ones go.
  let used = Set.fromArray(classes->Array.map(tile => tile.key))
  pictures
  ->Map.keys
  ->Array.fromIterator
  ->Array.forEach(key =>
    if !(used->Set.has(key)) {
      ignore(pictures->Map.delete(key))
    }
  )
  let arrows = switch zones[0] {
  | Some((_, first)) =>
    let frame = zones->Array.reduce(first, (all, (_, zone)) => Tiles.union(all, zone))
    let image = arrowsPicture(lines, frame, scale)
    let {x, y, width, height} = frame
    [{Backdrop.key: `arrows ${Int.toString(serial.contents)}`, image, x, y, width, height}]
  | None => []
  }
  {paper: "#fbfaf7", tiles: [...arrows, ...classes], kept: []}
}

pad.lays(Some({...backdrop(), items: items.contents}))

/** The diagram is laid again. The pad gets only the classes that changed. */
let relays = () => {
  let before = Map.fromArray(items.contents->Array.map(item => (item.id, item)))
  let next = layout()
  let set = next->Array.filter(item =>
    switch before->Map.get(item.id) {
    | Some(old) => old.rect != item.rect || old.zone != item.zone
    | None => true
    }
  )
  next->Array.forEach(item => ignore(before->Map.delete(item.id)))
  let removed = before->Map.keys->Array.fromIterator
  items := next
  let read = EpureSurface.Log.count(ink.log)
  let start = Painter.clock()
  pad.changes({set, removed})
  let took = Painter.clock() -. start
  let news = ink.log->EpureSurface.Log.news(~since=read)->Option.getOr([])
  let sum = count => news->Array.reduce(0, (sum, one: Tiles.news) => sum + count(one))->Int.toString
  diagram.cost = `${Int.toString(set->Array.length)} classes changed: ${sum(one =>
      one.tiles->Array.length
    )} tiles and ${sum(one => one.strokes->Array.length)} of ${Int.toString(
      pad.strokes->Array.length,
    )} strokes, ${took->Float.toFixed(~digits=2)} ms`
  pad.lays(Some(backdrop()))
}

let _ = Tilia.watch(
  () => (diagram.classes, diagram.spacing),
  _ => relays(),
)
let _ = Tilia.watch(() => diagram.selected, _ => pad.lays(Some(backdrop())))
let _ = Tilia.watch(
  () => (diagram.out, diagram.seconds, diagram.near, diagram.margin, diagram.around),
  ((out, seconds, near, margin, around)) =>
    ink.tune = {out: out /. 100., seconds, near, margin, around},
)

/** All the classes get this width. */
let widens = width => {
  diagram.width = width
  diagram.classes = diagram.classes->Array.map(one => {...one, width})
}

let resets = () => {
  diagram.width = usual
  diagram.classes = start
}

// The edits of the selected class.

let resizes = by =>
  diagram.classes =
    diagram.classes->Array.map(one =>
      Some(one.id) == diagram.selected ? {...one, width: Math.max(135., one.width +. by)} : one
    )

let moves = by => {
  let all = diagram.classes
  let index = all->Array.findIndex(one => Some(one.id) == diagram.selected)
  switch (all->Array.get(index), all->Array.get(index + by)) {
  | (Some(one), Some(other)) =>
    diagram.classes =
      all->Array.mapWithIndex((old, at) => at == index ? other : at == index + by ? one : old)
  | _ => ()
  }
}

let deletes = () => {
  diagram.classes = diagram.classes->Array.filter(one => Some(one.id) != diagram.selected)
  diagram.selected = None
}

/** The box around all the ink of a made tile, where it is now. */
let inkBox = (tile: Tiles.tile): Surface.rect => {
  let box =
    ink.members
    ->Tiles.listed(tile.id)
    ->Array.filterMap(id => pad.box.kept.pile->Pile.find(id))
    ->Array.flatMap(stroke => {
      let place = Pad.placeOf(pad, stroke)
      stroke.raw->Array.map(point => Pad.movedPoint(point, place))
    })
    ->Ink.bounds
  {x: box.left, y: box.top, width: box.right -. box.left, height: box.bottom -. box.top}
}

/** The follow tiles are dashed. A made tile is solid, around all its ink,
 * with the name of its item. The dots show where ink joins it at any time. */
module Guides = {
  @react.component
  let make = leaf(() => {
    // The guides draw again when the ink or the diagram changes.
    let key = `${Int.toString(pad.strokes->Array.length)} ${Int.toString(pad.placed)} ${diagram.cost}`
    let {x: left, y: top, zoom} = pad.view
    let n = Ink.number
    let rect = (r: Surface.rect, ~className, ~key) =>
      <rect
        key
        className
        x={n((r.x -. left) *. zoom)}
        y={n((r.y -. top) *. zoom)}
        width={n(r.width *. zoom)}
        height={n(r.height *. zoom)}
      />
    let z = Tiles.tunedZoom /. zoom
    let tune: Tiles.tune = {
      out: diagram.out,
      seconds: diagram.seconds,
      near: diagram.near,
      margin: diagram.margin,
      around: diagram.around,
    }
    diagram.guides
      ? <svg className="diagram__guides" ariaLabel=key>
          {items.contents
          ->Array.map(item => 
            rect(
              ink->Tiles.tileBox(item),
              ~className="follow",
              ~key=item.id,
            )
          )
          ->React.array}
          {ink
          ->Tiles.madeTiles
          ->Array.map(tile => {
            let box = Tiles.widen(inkBox(tile), 3. *. z, 3. *. z)
            let item = Tiles.followed(tile)->Option.flatMap(id => ink.items->Map.get(id))
            <g key=tile.id>
              {rect(box, ~className="tile", ~key="tile")}
              {rect(Tiles.room(tile, tune, ~z), ~className="room", ~key="room")}
              <text
                x={n((box.x +. box.width -. left) *. zoom +. 4.)} y={n((box.y -. top) *. zoom +. 10.)}>
                {React.string(
                  switch (item, tile.orphan) {
                  | (Some({id}), _) => id
                  | (None, true) => "orphan"
                  | (None, false) => "free"
                  },
                )}
              </text>
            </g>
          })
          ->React.array}
        </svg>
      : React.null
  })
}

module Slider = ScribbleView.Slider

module Panel = {
  @react.component
  let make = leaf(() => {
    let none = diagram.selected == None
    let word = (label, act, ~disabled=false) =>
      <button className="word" disabled onClick={_ => act()}> {React.string(label)} </button>
    <div className="diagram">
      <Slider label="class width" value=diagram.width min=90. max=600. step=5. sets=widens />
      <Slider label="spacing" value=diagram.spacing min=0. max=240. step=6. sets={value => diagram.spacing = value} />
      <span className="diagram__group">
        <span> {React.string(diagram.selected->Option.getOr("tap a class"))} </span>
        {word("wider", () => resizes(45.), ~disabled=none)}
        {word("narrower", () => resizes(-45.), ~disabled=none)}
        {word("left", () => moves(-1), ~disabled=none)}
        {word("right", () => moves(1), ~disabled=none)}
        {word("delete", deletes, ~disabled=none)}
      </span>
      {word("reset classes", resets)}
      {word("clear ink", () => pad.clears())}
      <label>
        <input
          type_="checkbox"
          checked=diagram.guides
          onChange={_ => diagram.guides = !diagram.guides}
        />
        {React.string("tiles")}
      </label>
      <span className="diagram__group">
        <span> {React.string("links")} </span>
        {word("never", () => pad.links = Never, ~disabled=pad.links == Never)}
        {word("selected", () => pad.links = Selected, ~disabled=pad.links == Selected)}
        {word("always", () => pad.links = Always, ~disabled=pad.links == Always)}
      </span>
      <Slider label="out %" value=diagram.out min=0. max=100. step=5. sets={value => diagram.out = value} />
      <Slider label="joins s" value=diagram.seconds min=0. max=10. step=0.5 sets={value => diagram.seconds = value} />
      <Slider label="near" value=diagram.near min=8. max=120. step=4. sets={value => diagram.near = value} />
      <Slider label="margin" value=diagram.margin min=0. max=4. step=0.25 sets={value => diagram.margin = value} />
      <Slider label="follow margin" value=diagram.around min=0. max=30. step=2. sets={value => diagram.around = value} />
      <span> {React.string(diagram.cost)} </span>
    </div>
  })
}

module Page = {
  @react.component
  let make = () =>
    <ScribbleView
      pad
      tools={<>
        <Guides />
        <Panel />
      </>}
    />
}

switch ReactDOM.querySelector("#root") {
| Some(root) => ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Page />)
| None => ()
}
