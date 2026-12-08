// The diagram page: the croquis of the ink tiles under the real pen. A class
// diagram is the host. Its classes are the items of the backdrop, and the ink
// follows them. A change of the diagram gives the pad only the classes that
// changed. The panel shows what that change cost.

open TiliaReact

module Surface = EpureSurface.Surface
module Tiles = EpureSurface.Tiles
module Boxes = EpureSurface.Boxes
module Game = EpureSurface.Game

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
  /** How soft a class is when a game throws it, from 0 to 1. */
  mutable soft: float,
  /** The mean and the longest time of a frame in the last second. */
  mutable meter: string,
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
  soft: 0.5,
  meter: "",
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
  {paper: "#fbfaf7", ground: arrows, tiles: classes, kept: []}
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

/** The height of the panel, with the room under it: it is the floor. */
let panelHeight: unit => float = %raw(`() => {
  const panel = document.querySelector(".diagram")
  return panel ? window.innerHeight - panel.getBoundingClientRect().top : 0
}`)

/** A happy copy of a class: what it is, when it came out, since when it lies,
 * and its color. */
type happy = {place: Game.place, born: float, mutable lies: option<float>, color: string}

let colors = ["#e5484d", "#f76b15", "#e2a100", "#30a46c", "#0090ff", "#8e4ec6", "#e93d82"]

/** A small game. A tap on a class makes it happy: it takes a color, and a soft
 * copy of it jumps out, glows and hops around, then rises and fades. A drag
 * takes a class out: it follows the finger, then it bounces in the window. A
 * tap on the place of a class that is gone brings it back. The pen writes, and
 * the bodies bounce on the ink. A mouse writes beside the classes, and is a
 * finger on them. */
let game = (play: Game.play<Pad.stroke>): Game.turn => {
  let gone = Set.make()
  let happy: ref<array<happy>> = ref([])
  let count = ref(0)
  // The class under each finger, until the finger drags it or lifts.
  let touched: Map.t<int, (string, Gesture.pointer)> = Map.make()
  let floor = panelHeight()
  let (last, second, times) = (ref(0.), ref(0.), [])
  let at = ({x, y}: Gesture.pointer): Surface.point => {
    let view = play.view()
    {x: view.x +. x /. view.zoom, y: view.y +. y /. view.zoom}
  }
  let under = (pointer): option<string> => {
    let {x, y} = at(pointer)
    play.items()
    ->Array.find(({id}) =>
      play.rectOf({item: id})->Option.mapOr(false, r =>
        x >= r.x && x <= r.x +. r.width && y >= r.y && y <= r.y +. r.height
      )
    )
    ->Option.map(({id}) => id)
  }
  let side = () => (Math.random() -. 0.5) *. 2.
  let taps = id =>
    if gone->Set.has(id) {
      play.mends({item: id})
      ignore(gone->Set.delete(id))
    } else {
      count := count.contents + 1
      let color = colors->Array.getUnsafe(Math.Int.random(0, colors->Array.length))
      let place: Game.place = {item: id, copy: count.contents}
      play.looks({item: id}, {color: color})
      play.throws(place, ~push={x: side() *. 160., y: -480.}, ~spin=side() *. 2., ~soft=diagram.soft)
      play.looks(place, {color, glow: 1.})
      happy := [...happy.contents, {place, born: last.contents, lies: None, color}]
    }
  // It lands, gets flat for a moment, and hops again. After 7 s, it rises.
  let hops = now =>
    happy :=
      happy.contents->Array.filter(one => {
        let age = now -. one.born
        if age > 7. {
          let gone = Math.min(1., (age -. 7.) /. 2.5)
          play.weighs(one.place, -0.12)
          play.looks(one.place, {color: one.color, glow: 1. -. gone, fade: gone})
        } else if play.lands(one.place) {
          switch one.lies {
          | None => one.lies = Some(now)
          | Some(since) if now -. since > 0.09 => {
              play.pushes(one.place, {x: side() *. 110., y: -320. -. Math.random() *. 120.})
              one.lies = None
            }
          | _ => ()
          }
        } else {
          one.lies = None
        }
        if age > 9.5 {
          play.mends(one.place)
        }
        age <= 9.5
      })
  {
    frame: now => {
      let took = (now -. last.contents) *. 1000.
      last := now
      times->Array.push(took)
      if now -. second.contents > 1. {
        let mean = times->Array.reduce(0., (sum, one) => sum +. one) /. Int.toFloat(times->Array.length)
        let digits = value => value->Float.toFixed(~digits=1)
        if second.contents > 0. {
          diagram.meter = `frame ${digits(mean)} ms, longest ${digits(Math.maxMany(times))} ms`
        }
        second := now
        times->Array.splice(~start=0, ~remove=times->Array.length, ~insert=[])
      }
      let (view, pane) = (play.view(), play.pane())
      // A happy class does not stand: its copy starts inside it.
      play.items()->Array.forEach(({id}) =>
        play.stands({item: id}, !(happy.contents->Array.some(({place}) => place.item == id)))
      )
      play.inks(true)
      play.walls(
        Some({
          x: view.x,
          y: view.y,
          width: pane.width /. view.zoom,
          height: (pane.height -. floor) /. view.zoom,
        }),
      )
      hops(now)
    },
    writes: pointer =>
      pointer.mouse != Some(true) ||
        (under(pointer) == None && play.grabs(pointer.id, at(pointer), ~reach=0.) == None),
    touch: event =>
      switch event {
      // A body under the finger comes first, then a class of the diagram.
      | Down(pointer) =>
        if play.grabs(pointer.id, at(pointer), ~reach=16. /. play.view().zoom) == None {
          under(pointer)->Option.forEach(id => touched->Map.set(pointer.id, (id, pointer)))
        }
      // A class that the finger drags comes out, and stays under the finger.
      | Move(pointer) => {
          switch touched->Map.get(pointer.id) {
          | Some((id, first)) if Math.hypot(pointer.x -. first.x, pointer.y -. first.y) >= 12. => {
              ignore(touched->Map.delete(pointer.id))
              if !(gone->Set.has(id)) {
                play.throws({item: id}, ~push={x: 0., y: 0.}, ~spin=0., ~soft=diagram.soft)
                gone->Set.add(id)
                ignore(play.grabs(pointer.id, at(first)))
              }
            }
          | _ => ()
          }
          play.drags(pointer.id, at(pointer))
        }
      | Up(pointer) => {
          play.lets(pointer.id)
          touched->Map.get(pointer.id)->Option.forEach(((id, _)) => taps(id))
          ignore(touched->Map.delete(pointer.id))
        }
      | Cancel(pointer) => {
          play.lets(pointer.id)
          ignore(touched->Map.delete(pointer.id))
        }
      },
  }
}

let stop = ref(() => ())

let plays = () =>
  if pad.playing {
    stop.contents()
  } else {
    stop := pad.plays(game)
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
    diagram.guides && !pad.playing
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
      {word(pad.playing ? "stop the game" : "play", plays)}
      <Slider label="soft" value=diagram.soft min=0. max=1. step=0.1 sets={value => diagram.soft = value} />
      <span> {React.string(diagram.meter)} </span>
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
