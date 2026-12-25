// Ink that is written together stays together: the rules of the ink tiles
// (docs/surface.md). Each stroke is in one tile. A follow tile comes from an
// item: it cuts its ink, and stretches it with its shape. A made tile comes
// from the strokes that a person adds: it moves, and never stretches.
//
// An act reads only the items and the tiles near its stroke, and answers a
// patch: what it changed, as it was before. The patch tells the painter which
// rows to write, and undo puts it back.

open Model

/** What a person writes from the touch to the lift, in plane coordinates,
 with the times of the touch and of the lift in seconds. A stroke with no
 time has `nan`: it is never just after another one. */
type pen = {id: string, points: array<point>, down: float, up: float}

/** The values to tune. `out`: a stroke with more than this share of its
 length outside the follow zones is not cut. `seconds`: how long after a
 lift a stroke still joins. `near`: how close it must be. `margin`: the
 room on each side of a made tile, in letters. `around`: the margin of a
 follow tile around its follow zone, on the plane. */
type tune = {out: float, seconds: float, near: float, margin: float, around: float}

let tuned = {out: 0.3, seconds: 2., near: 48., margin: 1.5, around: 12.}

/** The zoom where the sizes of the rules were tuned. They are sizes of the
 hand: at two times this zoom, they are half as large on the plane. */
let tunedZoom = 1.5

/** What a made tile follows. `At`: a place in the item, `dx` from the place
 of the tile, so the tile moves both ways. `Beside`: the tile is in the
 margin and does not touch the item, so it moves only up and down. `dy` is
 from the item's top. */
type link =
  | Nothing
  | At({item: string, edge: edge, dx: float, dy: float})
  | Beside({item: string, dy: float})

/** How a tile got its item, the weakest first. `Closest`: nothing connected
 it. `Sign`: a mark in the item, near the tile. `Touch`: the ink of the tile
 goes into the follow zone, so the tile is locked to the item. */
type how = Closest | Sign | Touch

/** Why a tile follows an item: the stroke that connected it, and its time. */
type cause = {pen: string, item: string, at: float, how: how}

type kind = Follow(string) | Made

/** A tile. Its place is how far its ink moved since it was written, or for
 a follow tile the corner of its item. The box of a made tile is in its own
 coordinates, and `tall` is its tallest stroke. The strongest cause gives
 the link, and the latest one of these wins. `turn` grows each time a stroke joins. */
type tile = {
  id: string,
  kind: kind,
  x: float,
  y: float,
  orphan: bool,
  box: rect,
  tall: float,
  link: link,
  causes: array<cause>,
  up: float,
  turn: int,
}

/** Ink held by the stops of its item: its left edge as it was written, and
 the location that `Locate` gave it then. */
type anchor = {stroke: stroke, left: float, x: float, stretch: float}

/** A stroke in its tile. A point `p` of the stroke as it was written is at
 (p.x * stretch + dx, p.y + dy) in the tile. `pen` is what the hand wrote,
 from the touch to the lift: the parts of a cut share it. `box` is what the
 stroke adds to the box of a made tile. `end` is the outer end of a line, as
 it was written: text that starts there goes with the line. */
type hold = {
  tile: string,
  pen: string,
  dx: float,
  dy: float,
  stretch: float,
  anchor: option<anchor>,
  box: rect,
  tall: float,
  down: float,
  up: float,
  end: option<point>,
}

/** Ink in the follow zones: where it was written, and the items it is in.
 `tip` is the tip of a line drawn toward an item: the head of the arrow can
 still come. */
type mark = {pen: string, box: rect, items: array<string>, up: float, tip: option<point>}

/** What an act changed, as it was before: none for what was not there. */
type patch = {tiles: Map.t<string, option<tile>>, holds: Map.t<string, option<hold>>}

/** The tiles and the strokes that a patch changed. */
type news = {tiles: array<string>, strokes: array<string>}

type t = {
  mutable tune: tune,
  items: Map.t<string, item>,
  /** The items by their place, and the height of the tallest one. */
  ground: Rtree.t<string>,
  mutable tallest: float,
  tiles: Map.t<string, tile>,
  /** The made tiles by their place. */
  rooms: Rtree.t<string>,
  holds: Map.t<string, hold>,
  /** The strokes of a tile, the strokes of a pen, the made tiles that follow
   an item, and the tiles that a pen may have connected. */
  members: Map.t<string, Set.t<string>>,
  pens: Map.t<string, Set.t<string>>,
  followers: Map.t<string, Set.t<string>>,
  caused: Map.t<string, Set.t<string>>,
  mutable mark: option<mark>,
  mutable turn: int,
  /** The layers of paint of the host, the lowest first. */
  mutable paints: array<Paint.layer>,
  mutable patch: patch,
  log: Log.t<news>,
}

let emptyPatch = (): patch => {tiles: Map.make(), holds: Map.make()}

let make = (~tune=tuned): t => {
  tune,
  items: Map.make(),
  ground: Rtree.make(),
  tallest: 0.,
  tiles: Map.make(),
  rooms: Rtree.make(),
  holds: Map.make(),
  members: Map.make(),
  pens: Map.make(),
  followers: Map.make(),
  caused: Map.make(),
  mark: None,
  turn: 0,
  paints: [],
  patch: emptyPatch(),
  log: Log.make(),
}

// Geometry.

let zone = (item: item): rect =>
  switch item.zone {
  | Some(zone) => {...zone, x: item.rect.x +. zone.x, y: item.rect.y +. zone.y}
  | None => item.rect
  }

let gap = (a: rect, b: rect) => {
  let dx = Math.max(0., Math.max(a.x -. (b.x +. b.width), b.x -. (a.x +. a.width)))
  let dy = Math.max(0., Math.max(a.y -. (b.y +. b.height), b.y -. (a.y +. a.height)))
  Math.hypot(dx, dy)
}

let middle = (r: rect): point => {x: r.x +. r.width /. 2., y: r.y +. r.height /. 2.}

let union = (a: rect, b: rect): rect => {
  let x = Math.min(a.x, b.x)
  let y = Math.min(a.y, b.y)
  {
    x,
    y,
    width: Math.max(a.x +. a.width, b.x +. b.width) -. x,
    height: Math.max(a.y +. a.height, b.y +. b.height) -. y,
  }
}

let widen = (r: rect, dx, dy): rect => {
  x: r.x -. dx,
  y: r.y -. dy,
  width: r.width +. 2. *. dx,
  height: r.height +. 2. *. dy,
}

let moved = (r: rect, dx, dy): rect => {...r, x: r.x +. dx, y: r.y +. dy}

/** All that an item shows: its follow zone, and what stands around it. */
let body = (item: item): rect =>
  switch item.body {
  | Some(body) => union(zone(item), moved(body, item.rect.x, item.rect.y))
  | None => zone(item)
  }

/** The follow zone and its margin: the hand does not always start inside the
 box of a class. It is the follow tile of an item alone in its row. */
let followBox = (item: item, ~around) => widen(zone(item), around, around)

/** The shape that the ink of an item follows: its stops, or with no map the
 edges of its follow zone and of its follow tile. The margin never
 stretches: ink on the edge of a box stays on that edge. */
let shape = (item: item, ~around): item =>
  switch item.map {
  | Some(_) => item
  | None =>
    // Ink outside keeps its distance to the edge. It needs some margin.
    let around = Math.max(around, 1.)
    let rect = followBox(item, ~around)
    {
      ...item,
      rect,
      map: [
        {key: "start", x: 0.},
        {key: "left", x: around},
        {key: "right", x: rect.width -. around},
        {key: "end", x: rect.width},
      ],
    }
  }

let dot = (p: point): rect => {x: p.x, y: p.y, width: 0., height: 0.}

let bounds = (r: rect): Shape.bounds => {
  left: r.x,
  top: r.y,
  right: r.x +. r.width,
  bottom: r.y +. r.height,
}

let steps = (points: array<point>, each) =>
  points->Array.forEachWithIndex((b, index) =>
    if index > 0 {
      each(points->Array.getUnsafe(index - 1), b, index)
    }
  )

let length = (points: array<point>) => {
  let sum = ref(0.)
  points->steps((a, b, _) => sum := sum.contents +. Math.hypot(b.x -. a.x, b.y -. a.y))
  sum.contents
}

/** The same line with a point at least every `step` units, so that a share
 of its points is a share of its length. The second list tells where each
 point is in the first line: 12.4 is after the point 12, at 0.4 of the way to
 the point 13. */
let dense = (points: array<point>, ~step) => {
  let out = points->Array.slice(~start=0, ~end=1)
  let ats = out->Array.map(_ => 0.)
  points->steps((a, b, index) => {
    let count = Math.Int.max(1, Math.ceil(Math.hypot(b.x -. a.x, b.y -. a.y) /. step)->Float.toInt)
    for k in 1 to count {
      let t = Int.toFloat(k) /. Int.toFloat(count)
      out->Array.push(Lift.between(a, b, t))
      ats->Array.push(Int.toFloat(index - 1) +. t)
    }
  })
  (out, ats)
}

let share = (points, test) =>
  Int.toFloat(points->Array.filter(test)->Array.length) /. Int.toFloat(Array.length(points))

/** A part of a line where `owner` gives one answer, with its ends in the
 first line. */
type run<'a> = {key: 'a, points: array<point>, from: float, to: float}

/** The runs of the dense points from `first` to `last`. Where the owner
 changes between two points, the same point ends one run and starts the
 next. */
let runs = (points: array<point>, ats: array<float>, ~first, ~last, owner: point => 'a) => {
  let done = []
  let start = points->Array.getUnsafe(first)
  let current = ref(owner(start))
  let run = ref([start])
  let from = ref(ats->Array.getUnsafe(first))
  for index in first + 1 to last {
    let q = points->Array.getUnsafe(index)
    let end = ats->Array.getUnsafe(index)
    let target = owner(q)
    let a = ref(points->Array.getUnsafe(index - 1))
    let at = ref(ats->Array.getUnsafe(index - 1))
    let left = ref(16)
    while current.contents != target && left.contents > 0 {
      left := left.contents - 1
      let low = ref(0.)
      let high = ref(1.)
      for _ in 1 to 40 {
        let half = (low.contents +. high.contents) /. 2.
        if owner(Lift.between(a.contents, q, half)) == current.contents {
          low := half
        } else {
          high := half
        }
      }
      let p = Lift.between(a.contents, q, high.contents)
      let cut = at.contents +. (end -. at.contents) *. high.contents
      if p != run.contents->Array.getUnsafe(Array.length(run.contents) - 1) {
        run.contents->Array.push(p)
      }
      done->Array.push({key: current.contents, points: run.contents, from: from.contents, to: cut})
      current := (left.contents == 0 ? target : owner(p))
      run := [p]
      from := cut
      a := p
      at := cut
    }
    run.contents->Array.push(q)
  }
  done->Array.push({
    key: current.contents,
    points: run.contents,
    from: from.contents,
    to: ats->Array.getUnsafe(last),
  })
  done
}

/** The dense points with a point more at each place where the line goes
 through the edge of a zone, so that a cut is on the edge. */
let edged = (points, ats, inZone: point => bool) => {
  let found = runs(points, ats, ~first=0, ~last=Array.length(points) - 1, inZone)
  let (all, places) = ([], [])
  let next = ref(0)
  found->Array.forEachWithIndex((run, index) => {
    if index > 0 {
      all->Array.push(run.points->Array.getUnsafe(0))
      places->Array.push(run.from)
    }
    while next.contents < Array.length(ats) && ats->Array.getUnsafe(next.contents) <= run.to {
      let at = ats->Array.getUnsafe(next.contents)
      if places->Array.at(-1) != Some(at) {
        all->Array.push(points->Array.getUnsafe(next.contents))
        places->Array.push(at)
      }
      next := next.contents + 1
    }
  })
  (all, places)
}

// What a stroke is.

/** Where a line or an arrow ends: the index of the point farthest from its
 start. After it there can only be the head of an arrow, which stays near
 the tip. A letter gives none: a line goes somewhere, nearly straight. */
let tip = (points: array<point>, ~z) => {
  let from = points->Array.getUnsafe(0)
  let away = (a: point, b: point) => Math.hypot(a.x -. b.x, a.y -. b.y)
  let (index, chord) = points->Array.reduceWithIndex((0, 0.), ((index, chord), p, at) =>
    away(from, p) > chord ? (at, away(from, p)) : (index, chord)
  )
  let end = points->Array.getUnsafe(index)
  let shaft = points->Array.slice(~start=0, ~end=index + 1)
  let head = points->Array.slice(~start=index, ~end=Array.length(points))
  chord >= 32. *. z &&
  length(shaft) <= 2.2 *. chord &&
  head->Array.every(p => away(end, p) <= chord /. 2.)
    ? Some(index)
    : None
}

/** How far before a zone the tip of a line can stop, to connect. */
let touch = 8.

/** A stroke this large is not a letter. The first is for a stroke that is
 mostly in the follow tiles, the second for one beside them. */
let large = 32.
let wide = 48.

/** A stroke that goes somewhere, or around something. A word written in one
 stroke has much more ink for its size. */
let thin = (points, box: rect) => length(points) <= 3. *. Math.hypot(box.width, box.height)

/** Ink that moved sticks to the item that it followed: this item counts as
 half as far. So the ink changes at two thirds of the way, not in the middle. */
let sticks = 0.5

/** The item among these whose body is closest to the box. `kept` are the items
 that the ink followed before it moved. */
let closest = (items: array<item>, box: rect, ~kept=[]) => {
  let rank = (item: item) => {
    let body = body(item)
    let (a, b) = (middle(body), middle(box))
    let k = kept->Array.includes(item.id) ? sticks : 1.
    (k *. gap(body, box), k *. Math.hypot(a.x -. b.x, a.y -. b.y))
  }
  items->Array.reduce(None, (best: option<item>, item) =>
    switch best {
    | None => Some(item)
    | Some(found) => rank(item) < rank(found) ? Some(item) : best
    }
  )
}

// The state. Each write keeps the trees and the sets, and the patch.

let addsTo = (sets: Map.t<string, Set.t<string>>, key, value) =>
  switch sets->Map.get(key) {
  | Some(set) => set->Set.add(value)
  | None => sets->Map.set(key, Set.fromArray([value]))
  }

let dropsFrom = (sets: Map.t<string, Set.t<string>>, key, value) =>
  sets
  ->Map.get(key)
  ->Option.forEach(set => {
    ignore(set->Set.delete(value))
    if set->Set.size == 0 {
      ignore(sets->Map.delete(key))
    }
  })

let listed = (sets: Map.t<string, Set.t<string>>, key) =>
  sets->Map.get(key)->Option.mapOr([], set => Set.values(set)->Array.fromIterator)

let followed = (tile: tile) =>
  switch (tile.kind, tile.link) {
  | (Follow(item), _) | (_, At({item}) | Beside({item})) => Some(item)
  | _ => None
  }

/** The box of a made tile on the plane. */
let boxOf = (tile: tile): rect => moved(tile.box, tile.x, tile.y)

let setsTile = (ink: t, id, next: option<tile>) => {
  let before = ink.tiles->Map.get(id)
  if !(ink.patch.tiles->Map.has(id)) {
    ink.patch.tiles->Map.set(id, before)
  }
  before->Option.forEach(tile =>
    if tile.kind == Made {
      Rtree.remove(ink.rooms, bounds(boxOf(tile)), id)
      followed(tile)->Option.forEach(item => ink.followers->dropsFrom(item, id))
    }
  )
  switch next {
  | None => ignore(ink.tiles->Map.delete(id))
  | Some(tile) => {
      ink.tiles->Map.set(id, tile)
      if tile.kind == Made {
        Rtree.insert(ink.rooms, bounds(boxOf(tile)), id)
        followed(tile)->Option.forEach(item => ink.followers->addsTo(item, id))
        tile.causes->Array.forEach(cause => ink.caused->addsTo(cause.pen, id))
      }
    }
  }
}

let setsHold = (ink: t, id, next: option<hold>) => {
  let before = ink.holds->Map.get(id)
  if !(ink.patch.holds->Map.has(id)) {
    ink.patch.holds->Map.set(id, before)
  }
  before->Option.forEach(hold => {
    ink.members->dropsFrom(hold.tile, id)
    ink.pens->dropsFrom(hold.pen, id)
  })
  switch next {
  | None => ignore(ink.holds->Map.delete(id))
  | Some(hold) => {
      ink.holds->Map.set(id, hold)
      ink.members->addsTo(hold.tile, id)
      ink.pens->addsTo(hold.pen, id)
    }
  }
}

/** Runs an act, and answers what it changed with its own answer. */
let acts = (ink: t, act: unit => 'a): ('a, patch) => {
  let patch = emptyPatch()
  ink.patch = patch
  let answer = act()
  let news = {
    tiles: patch.tiles->Map.keys->Array.fromIterator,
    strokes: patch.holds->Map.keys->Array.fromIterator,
  }
  if news.tiles != [] || news.strokes != [] {
    ink.log->Log.adds(news)
  }
  (answer, patch)
}

/** The items whose rect or zone is at most this far from a box. */
let itemsNear = (ink: t, box: rect, reach) =>
  Rtree.search(ink.ground, bounds(widen(box, reach, reach)))->Array.filterMap(id =>
    ink.items->Map.get(id)
  )

/** The items of one line of the content, from left to right, each with its
 follow tile. The follow tiles of a row touch: their border is the middle of
 the gap. */
type row = array<(item, rect)>

let rowOf = (ink: t, item: item): row => {
  let around = ink.tune.around
  let first = zone(item)
  let beside = (other: rect) => {
    let top = Math.max(first.y, other.y)
    let bottom = Math.min(first.y +. first.height, other.y +. other.height)
    bottom -. top >= Math.min(first.height, other.height) /. 2.
  }
  let found =
    Rtree.search(ink.ground, {...ink.ground.root.bounds, top: first.y, bottom: first.y +. first.height})
    ->Array.filterMap(id => ink.items->Map.get(id))
    ->Array.filter(other => other.id == item.id || beside(zone(other)))
    ->Array.toSorted((a, b) => zone(a).x -. zone(b).x)
  found->Array.mapWithIndex((item, index) => {
    let here = zone(item)
    let box = followBox(item, ~around)
    let left = found[index - 1]->Option.mapOr(box.x, before => {
      let before = zone(before)
      (before.x +. before.width +. here.x) /. 2.
    })
    let right =
      found[index + 1]->Option.mapOr(box.x +. box.width, next =>
        (here.x +. here.width +. zone(next).x) /. 2.
      )
    (item, {...box, x: left, width: Math.max(0., right -. left)})
  })
}

/** The follow tile of an item. */
let tileBox = (ink: t, item: item) =>
  rowOf(ink, item)
  ->Array.find(((one, _)) => one.id == item.id)
  ->Option.mapOr(followBox(item, ~around=ink.tune.around), ((_, box)) => box)

/** The item of a row for a point: only its `x` decides, so a stroke is never
 half in one row and half in another. */
let inRow = (row: row, p: point) =>
  row
  ->Array.find(((_, box)) => p.x <= box.x +. box.width)
  ->Option.getOr(row->Array.getUnsafe(Array.length(row) - 1))

/** The made tiles at most this far from a box, the latest first. */
let tilesNear = (ink: t, box: rect, reach) =>
  Rtree.search(ink.rooms, bounds(widen(box, reach, reach)))
  ->Array.filterMap(id => ink.tiles->Map.get(id))
  ->Array.toSorted((a, b) => Int.toFloat(b.turn - a.turn))

// The links.

let strength = (how: how) =>
  switch how {
  | Closest => 1
  | Sign => 2
  | Touch => 3
  }

/** The cause that gives the link of a tile. */
let strongest = (causes: array<cause>) =>
  causes->Array.reduce(None, (best: option<cause>, cause) =>
    switch best {
    | Some(found) if strength(found.how) > strength(cause.how) => best
    | _ => Some(cause)
    }
  )

/** The tile linked to the item. `x` is the place in the item that it
 follows: where its ink leaves the zone, or else the middle of the tile. In
 the margin, only a tile that touches the item moves sideways with it. */
let follow = (ink: t, tile: tile, item: item, ~how, ~x=?) => {
  let center = middle(boxOf(tile)).x
  let region = ink.ground.root.bounds
  let dy = tile.y -. item.rect.y
  let link = if how != Touch && (center < region.left || center > region.right) {
    Beside({item: item.id, dy})
  } else {
    let {rect} as shape = shape(item, ~around=ink.tune.around)
    let x = x->Option.getOr(Math.max(rect.x, Math.min(center, rect.x +. rect.width)))
    At({item: item.id, edge: Coordinate.edge(shape, x), dx: tile.x -. x, dy})
  }
  {...tile, link, orphan: false}
}

/** The tile with one more cause. It follows the item, unless a stronger
 cause holds it: a sign does not take a tile that touches an item. */
let because = (ink, tile: tile, item: item, ~pen, ~at, ~how, ~x=?) => {
  let cause = {pen, item: item.id, at, how}
  let causes = [...tile.causes, cause]
  let next = strongest(causes) == Some(cause) ? follow(ink, tile, item, ~how, ~x?) : tile
  {...next, causes}
}

/** The closest item. Far from all content, none. */
let around = (ink: t, box, ~kept=[]) =>
  closest(itemsNear(ink, box, ink.tallest), box, ~kept)->Option.filter(item =>
    Math.min(gap(item.rect, box), gap(body(item), box)) <= item.rect.height
  )

/** A made tile where its item is now. */
let follows = (ink: t, tile: tile, ~before: option<item>=?) =>
  switch followed(tile)->Option.map(id => ink.items->Map.get(id)) {
  | None => tile
  | Some(None) => tile.orphan ? tile : {...tile, orphan: true}
  | Some(Some(item)) =>
    switch (tile.kind, tile.link) {
    | (Follow(_), _) => {...tile, x: item.rect.x, y: item.rect.y, orphan: false}
    | (_, Nothing) => tile
    | (_, Beside({dy})) => {...tile, y: item.rect.y +. dy, orphan: false}
    | (_, At({edge, dx, dy})) =>
      let shape = item => shape(item, ~around=ink.tune.around)
      let (edge, x, _) = Coordinate.settle(shape(item), edge, ~before=?before->Option.map(shape))
      {
        ...tile,
        link: At({item: item.id, edge, dx, dy}),
        x: x +. dx,
        y: item.rect.y +. dy,
        orphan: false,
      }
    }
  }

/** Ink in a follow tile where the stops of its item are now. */
let stretches = (ink: t, hold: hold, item: item, ~before: option<item>=?) =>
  switch hold.anchor {
  | None => hold
  | Some({stroke, left, x, stretch: first} as anchor) =>
    let shape = item => shape(item, ~around=ink.tune.around)
    let placed = Locate.place([shape(item)], stroke, ~before=?before->Option.map(item => [shape(item)]))
    let stretch = placed.location.stretch /. first
    {
      ...hold,
      stretch,
      dx: placed.location.x +. (left -. x) -. left *. stretch -. item.rect.x,
      anchor: Some({...anchor, stroke: placed}),
    }
  }

// Strokes in tiles.

let tileOfItem = id => `item:${id}`

/** The follow tile of an item. */
let followTile = (ink: t, item: item) => {
  let id = tileOfItem(item.id)
  if !(ink.tiles->Map.has(id)) {
    ink->setsTile(
      id,
      Some({
        id,
        kind: Follow(item.id),
        x: item.rect.x,
        y: item.rect.y,
        orphan: false,
        box: dot({x: 0., y: 0.}),
        tall: 0.,
        link: Nothing,
        causes: [],
        up: 0.,
        turn: 0,
      }),
    )
  }
  id
}

/** Holds a stroke on the stops of an item, where it is written. */
let anchors = (ink: t, item: item, ~id, ~pen, ~cut, ~down, ~up, ~end=?, points: array<point>) => {
  let box = Geometry.bounds(points)
  let shape = shape(item, ~around=ink.tune.around)
  let held = Lift.held(
    shape,
    ~id,
    ~gesture=pen,
    ~cut,
    [{x: box.x, y: box.y}, {x: box.x +. box.width, y: box.y +. box.height}],
  )
  let stroke = Locate.place([shape], held)
  let first = stroke.location.stretch > 0. ? stroke.location.stretch : 1.
  ink->setsHold(
    id,
    Some({
      tile: followTile(ink, item),
      pen,
      dx: -.item.rect.x,
      dy: -.item.rect.y,
      stretch: 1.,
      anchor: Some({stroke, left: box.x, x: stroke.location.x, stretch: first}),
      box,
      tall: box.height,
      down,
      up,
      end,
    }),
  )
}

/** Puts a stroke in a made tile, where it is written. `box` is what it adds
 to the box of the tile. */
let grows = (ink: t, tile: tile, ~id, ~pen, ~down, ~up, ~box: rect, ~tall) => {
  let box = moved(box, -.tile.x, -.tile.y)
  let first = !(ink.members->Map.has(tile.id))
  ink->setsHold(
    id,
    Some({
      tile: tile.id,
      pen,
      dx: -.tile.x,
      dy: -.tile.y,
      stretch: 1.,
      anchor: None,
      box,
      tall,
      down,
      up,
      end: None,
    }),
  )
  ink.turn = ink.turn + 1
  {
    ...tile,
    box: first ? box : union(tile.box, box),
    tall: Math.max(tile.tall, tall),
    up,
    turn: ink.turn,
  }
}

let starts = (ink: t) => {
  ink.turn = ink.turn + 1
  {
    id: `t${Int.toString(ink.turn)}`,
    kind: Made,
    x: 0.,
    y: 0.,
    orphan: false,
    box: dot({x: 0., y: 0.}),
    tall: 0.,
    link: Nothing,
    causes: [],
    up: 0.,
    turn: ink.turn,
  }
}

let keeps = (ink: t, tile: tile) => ink->setsTile(tile.id, Some(tile))

/** Two tiles as one. It follows what the tile with the strongest cause
 follows, then the latest. Any item wins over none. The strokes of the smaller tile go to the other one. */
let merge = (ink: t, a: tile, b: tile) => {
  let rank = (tile: tile) =>
    switch strongest(tile.causes) {
    | None => (0, 0.)
    | Some({how, at}) => (strength(how), at)
    }
  let size = (tile: tile) => ink.members->Map.get(tile.id)->Option.mapOr(0, set => set->Set.size)
  let (winner, loser) = rank(b) > rank(a) ? (b, a) : (a, b)
  let (large, small) = size(b) > size(a) ? (b, a) : (a, b)
  let (dx, dy) = (small.x -. large.x, small.y -. large.y)
  ink.members
  ->listed(small.id)
  ->Array.forEach(id =>
    ink.holds
    ->Map.get(id)
    ->Option.forEach(hold =>
      ink->setsHold(
        id,
        Some({
          ...hold,
          tile: large.id,
          dx: hold.dx +. dx,
          dy: hold.dy +. dy,
          box: moved(hold.box, dx, dy),
        }),
      )
    )
  )
  ink->setsTile(small.id, None)
  let (wx, wy) = (large.x -. winner.x, large.y -. winner.y)
  {
    ...large,
    link: switch winner.link {
    | At(link) => At({...link, dx: link.dx +. wx, dy: link.dy +. wy})
    | Beside(link) => Beside({...link, dy: link.dy +. wy})
    | Nothing => Nothing
    },
    orphan: winner.orphan,
    box: union(large.box, moved(small.box, dx, dy)),
    tall: Math.max(a.tall, b.tall),
    causes: [...loser.causes, ...winner.causes],
    up: Math.max(a.up, b.up),
    turn: Math.Int.max(a.turn, b.turn),
  }
}

/** The margin of a tile on each side, and above and below: the room for the
 next word and for the next line. It comes from the height of its tallest
 stroke, so large writing has a large margin. */
let margin = (tile: tile, tune, ~z) => {
  let letter = Math.max(12. *. z, Math.min(tile.tall, 24. *. z))
  (letter *. tune.margin, letter *. tune.margin /. 2.)
}

/** The tile and its margin. */
let room = (tile: tile, tune, ~z) => {
  let (dx, dy) = margin(tile, tune, ~z)
  widen(boxOf(tile), dx, dy)
}

// Removing.

/** The causes and the link of a tile after a pen is gone: it goes back to the
 item that it followed before, or to the closest one. */
let without = (ink: t, tile: tile, pen) => {
  let causes = tile.causes->Array.filter(cause => cause.pen != pen)
  let left = {...tile, causes}
  let cause = strongest(causes)
  if cause == strongest(tile.causes) {
    left
  } else {
    let before =
      cause->Option.flatMap(({item, how}) => ink.items->Map.get(item)->Option.map(item => (item, how)))
    switch before->Option.orElse(around(ink, boxOf(left))->Option.map(item => (item, Closest))) {
    | Some((item, how)) => follow(ink, left, item, ~how)
    | None => {...left, link: Nothing}
    }
  }
}

/** A tile after some of its strokes went: its box is the box of the rest. A
 tile with no stroke goes away. */
let shrinks = (ink: t, id) =>
  ink.tiles
  ->Map.get(id)
  ->Option.forEach(tile => {
    let holds = ink.members->listed(id)->Array.filterMap(id => ink.holds->Map.get(id))
    switch holds[0] {
    | None => ink->setsTile(id, None)
    | Some(first) =>
      if tile.kind == Made {
        ink->keeps({
          ...tile,
          box: holds->Array.reduce(first.box, (box, hold) => union(box, hold.box)),
          tall: holds->Array.reduce(0., (tall, hold) => Math.max(tall, hold.tall)),
        })
      }
    }
  })

let drops = (ink: t, ids: array<string>) => {
  let holds = ids->Array.filterMap(id => ink.holds->Map.get(id))
  ids->Array.forEach(id =>
    if ink.holds->Map.has(id) {
      ink->setsHold(id, None)
    }
  )
  Set.fromArray(holds->Array.map(hold => hold.tile))->Set.forEach(id => ink->shrinks(id))

  // A pen with no ink left connects nothing.
  Set.fromArray(holds->Array.map(hold => hold.pen))->Set.forEach(pen =>
    if !(ink.pens->Map.has(pen)) {
      ink.caused
      ->listed(pen)
      ->Array.forEach(id =>
        ink.tiles
        ->Map.get(id)
        ->Option.forEach(
          tile =>
            if tile.causes->Array.some(cause => cause.pen == pen) {
              ink->keeps(without(ink, tile, pen))
            },
        )
      )
      if ink.mark->Option.mapOr(false, mark => mark.pen == pen) {
        ink.mark = None
      }
    }
  )
}

// Writing.

/** A part of a stroke, in one tile: `from` and `to` are places in its
 points. */
type part = {id: string, from: float, to: float, tile: string}

let writes = (ink: t, pen: pen, ~zoom, ~whole as uncut=false, ~kept=[]): array<part> => {
  let tune = ink.tune
  let z = tunedZoom /. zoom
  let near = tune.near *. z
  if pen.points == [] {
    []
  } else {
    let box = Geometry.bounds(pen.points)
    let end = Int.toFloat(Array.length(pen.points) - 1)
    let recent = up => Math.abs(pen.down -. up) <= tune.seconds
    let items = itemsNear(ink, box, 64. *. z +. tune.around)

    // From here, a zone is the follow zone of an item and its margin.
    let places = items->Array.map(item => (item, followBox(item, ~around=tune.around), zone(item)))
    let toZone = (p: point) =>
      places->Array.reduce(Float.Constants.positiveInfinity, (least, (_, box, _)) =>
        Math.min(least, Geometry.distance(p, box))
      )
    let (points, ats) = dense(pen.points, ~step=2. *. z)
    let (points, ats) = items == [] ? (points, ats) : edged(points, ats, p => toZone(p) == 0.)
    let size = Array.length(points)

    // A point on the edge of a zone is in it.
    let inZone = p => toZone(p) <= 1e-6

    // Where two margins overlap, the closest follow zone wins, then the first.
    let nearest = p =>
      places->Array.reduce(None, (best, (item, box, zone)) => {
        let (far, deep) = (Geometry.distance(p, box), Geometry.distance(p, zone))
        switch best {
        | Some((_, _, least, inner)) if least < far || (least == far && inner <= deep) => best
        | _ => Some((item, box, far, deep))
        }
      })
    let ownerOf = p => {
      let (item, _, _, _) = nearest(p)->Option.getOrThrow
      item
    }
    let out = share(points, p => !inZone(p))

    // The rows near the stroke. A mark goes with one row, with all its length.
    let rows: array<row> = []
    items->Array.forEach(item =>
      if !(rows->Array.some(row => row->Array.some(((one, _)) => one.id == item.id))) {
        rows->Array.push(rowOf(ink, item))
      }
    )
    let away = (row, p) => {
      let (_, box) = inRow(row, p)
      Geometry.distance(p, box)
    }

    // How far the row is for the eye: what it shows over or under its tiles
    // counts too.
    let seen = (row, p) => {
      let (item, box) = inRow(row, p)
      let body = widen(body(item), 0., tune.around)
      Geometry.distance(p, {...box, y: body.y, height: body.height})
    }

    // The row that holds the most of the stroke, or else the closest one. Ink
    // between two rows is about the row above it, unless the row below is
    // less than half as far. Ink that moved sticks to its row in this way.
    let best = {
      let center = middle(box).y
      rows
      ->Array.map(row => {
        let far = points->Array.map(p => seen(row, p))
        let (_, first) = row->Array.getUnsafe(0)
        let favored = switch kept {
        | [] => middle(first).y < center
        | kept => row->Array.some(((item, _)) => kept->Array.includes(item.id))
        }
        let mean = far->Array.reduce(0., (sum, one) => sum +. one) /. Int.toFloat(size)
        (
          row,
          share(points, p => away(row, p) > 1e-6),
          favored ? mean *. sticks : mean,
          far->Array.reduce(Float.Constants.positiveInfinity, (a, b) => Math.min(a, b)),
        )
      })
      ->Array.reduce(None, (best, (_, out, mean, _) as one) =>
        switch best {
        | Some((_, least, close, _)) if (least, close) <= (out, mean) => best
        | _ => Some(one)
        }
      )
    }
    let rowWith = (item: item) =>
      rows->Array.find(row => row->Array.some(((one, _)) => one.id == item.id))->Option.getOr([])

    // The parts of the stroke are made first, then numbered in their order.
    let made = []
    let held = (~id, ~from, ~to, tile) => made->Array.push({id, from, to, tile})

    // A mark: one part for each item of its row, from end to end. All of it
    // follows the stops. `outer` is the place of the outer end of a line.
    let cut = (row: row, ~outer: option<int>=?) => {
      let found = runs(points, ats, ~first=0, ~last=size - 1, p => {
        let (item, _) = inRow(row, p)
        item.id
      })

      // An end that goes a little under or over the next item, and not into
      // it, stays with its stroke.
      let total = length(points)
      let slight = run =>
        length(run.points) <= tune.out *. total && !(run.points->Array.some(p => inZone(p)))
      let joined = (a, b, key) => {
        key,
        points: [...a.points, ...b.points->Array.slice(~start=1, ~end=Array.length(b.points))],
        from: a.from,
        to: b.to,
      }
      let rec trims = found =>
        switch (found[0], found[1], found->Array.at(-2), found->Array.at(-1)) {
        | (Some(a), Some(b), _, _) if slight(a) =>
          trims([joined(a, b, b.key), ...found->Array.slice(~start=2, ~end=Array.length(found))])
        | (_, _, Some(a), Some(b)) if slight(b) =>
          trims([...found->Array.slice(~start=0, ~end=Array.length(found) - 2), joined(a, b, a.key)])
        | _ => found
        }
      let found = trims(found)
      let several = Array.length(found) > 1
      let marked = found->Array.mapWithIndex(({key, points: inked, from, to}, index) => {
        let id = several ? `${pen.id}/${Int.toString(index + 1)}` : pen.id
        let end = outer->Option.flatMap(at => {
          let place = ats->Array.getUnsafe(at)
          place >= from && place <= to ? Some(points->Array.getUnsafe(at)) : None
        })
        ink.items
        ->Map.get(key)
        ->Option.forEach(item =>
          ink->anchors(item, ~id, ~pen=pen.id, ~cut=several, ~down=pen.down, ~up=pen.up, ~end?, inked)
        )
        held(~id, ~from, ~to, tileOfItem(key))
        key
      })
      {pen: pen.id, box, items: marked, up: pen.up, tip: None}
    }
    let grown = (tile, ~id, ~box, ~tall) =>
      ink->grows(tile, ~id, ~pen=pen.id, ~down=pen.down, ~up=pen.up, ~box, ~tall)

    // A line with one end in a zone, or just before it: where it meets the
    // zone, its outer end, and its tip when it was drawn toward the zone.
    let wordy = uncut ? None : tip(points, ~z)
    let line = wordy->Option.flatMap(tip => {
      let first = points->Array.getUnsafe(0)
      let tipAt = points->Array.getUnsafe(tip)
      let shaft = points->Array.slice(~start=0, ~end=tip + 1)
      switch (inZone(first), inZone(tipAt)) {
      | (true, false) => Some((shaft->Array.findLastIndex(inZone), tip, None))
      | (false, true) => Some((shaft->Array.findIndex(inZone), 0, Some(tipAt)))
      // Drawn toward a box, it stops just before it. A line along a box does
      // not point at it.
      | (false, false) =>
        nearest(tipAt)
        ->Option.filter(((_, box, far, _)) =>
          far <= touch *. z && Geometry.distance(first, box) >= 2. *. touch *. z
        )
        ->Option.map(_ => (tip, 0, Some(tipAt)))
      | _ => None
      }
    })

    // A line from one item to another.
    let between =
      wordy->Option.mapOr(false, tip =>
        inZone(points->Array.getUnsafe(0)) && inZone(points->Array.getUnsafe(tip))
      )

    // The tiles that the stroke can join, the latest first.
    let reach = Math.max(near, 24. *. z *. tune.margin)
    let tiles = tilesNear(ink, box, reach)

    // The line points at a tile when it ends at the tile, and closer to it
    // than to the zone it comes from: a tick that goes a little out of a
    // zone points at nothing.
    let pointed = line->Option.flatMap(((_, outer, _)) => {
      let end = points->Array.getUnsafe(outer)
      tiles->Array.find(tile => {
        let box = boxOf(tile)
        let (_, dy) = margin(tile, tune, ~z)
        let side = near /. 4.

        // Less on the sides: a line beside a word does not take the word.
        Geometry.distance(end, widen(box, side, Math.max(side, dy))) == 0. &&
          Geometry.distance(end, box) < toZone(end)
      })
    })

    // The head of an arrow, drawn just after its line: small, and on the tip.
    // It goes with the item.
    let headed =
      ink.mark->Option.filter(mark =>
        !uncut &&
        recent(mark.up) &&
        Math.max(box.width, box.height) <= 24. *. z &&
        items != [] &&
        mark.tip->Option.mapOr(false, tip => Geometry.distance(tip, box) <= 4. *. z)
      )
    let close = (tile: tile) => recent(tile.up) && gap(boxOf(tile), box) <= near
    let through = (tile: tile) => {
      let box = widen(boxOf(tile), 2. *. z, 2. *. z)
      points->Array.some(p => Geometry.distance(p, box) == 0.)
    }

    // A large thin stroke over, under or around the items of a row is a mark,
    // also when it touches no follow tile. A stroke in some text is not.
    // Ink that moved gets the mode of new ink at that place.
    let along = best->Option.filter(((row, _, _, far)) => {
      let (_, first) = row->Array.getUnsafe(0)
      let (_, last) = row->Array.getUnsafe(Array.length(row) - 1)
      let over = share(points, p => p.x >= first.x && p.x <= last.x +. last.width)
      let encloses = row->Array.some(((item, _)) => union(box, zone(item)) == box)
      !uncut &&
      far <= near /. 2. &&
      Math.max(box.width, box.height) >= wide *. z &&
      (box.width >= box.height || encloses) &&
      over >= 1. -. tune.out &&
      thin(pen.points, box) &&
      !(
        tiles->Array.some(tile =>
          through(tile) ||
          share(points, p => Geometry.distance(p, room(tile, tune, ~z)) == 0.) >= 0.5
        )
      )
    })

    // A line from an item to some text. It is one part, on the item that it
    // meets, and the text moves with its outer end.
    let connect = ((contact, outer, tip), ~tile: tile) => {
      let item = ownerOf(points->Array.getUnsafe(contact))
      let {x} = points->Array.getUnsafe(outer)
      ink->anchors(item, ~id=pen.id, ~pen=pen.id, ~cut=true, ~down=pen.down, ~up=pen.up, points)
      held(~id=pen.id, ~from=0., ~to=end, tileOfItem(item.id))
      let tile = {...tile, up: pen.up}
      ink->keeps(because(ink, tile, item, ~pen=pen.id, ~at=pen.up, ~how=Touch, ~x))
      ink.mark = Some({
        pen: pen.id,
        box: dot(points->Array.getUnsafe(contact)),
        items: [item.id],
        up: pen.up,
        tip,
      })
    }

    // A sign in a zone just after the writing connects the writing.
    let signs = (mark: mark) => {
      ink.mark = Some(mark)
      tiles
      ->Array.find(close)
      ->Option.forEach(tile =>
        closest(mark.items->Array.filterMap(id => ink.items->Map.get(id)), boxOf(tile))->Option.forEach(
          item => ink->keeps(because(ink, tile, item, ~pen=pen.id, ~at=pen.up, ~how=Sign)),
        )
      )
    }

    // A stroke of a tile that goes into a follow zone locks the tile to that
    // item, at the place where it crosses the edge. In two zones, the last one
    // that it touched wins.
    let touches = (tile: tile) =>
      switch points->Array.findLastIndex(inZone) {
      | -1 => tile
      | last =>
        let crosses = last < size - 1 ? last : points->Array.findLastIndex(p => !inZone(p)) + 1
        let {x} = points->Array.getUnsafe(crosses)
        let item = ownerOf(points->Array.getUnsafe(last))
        because(ink, tile, item, ~pen=pen.id, ~at=pen.up, ~how=Touch, ~x)
      }

    // A stroke joins a tile. The other tiles that it goes through become a
    // part of this one.
    let joins = (tile: tile) => {
      held(~id=pen.id, ~from=0., ~to=end, tile.id)
      let tile = grown(tile, ~id=pen.id, ~box, ~tall=box.height)
      let whole =
        tiles->Array.reduce(tile, (tile, other) =>
          other.id != tile.id && through(other) ? merge(ink, tile, other) : tile
        )
      ink->keeps(touches(whole))
    }

    // The line whose outer end is closest to the stroke, where it is now: near
    // for a line just drawn, in the room for a letter at any time.
    let ended = () =>
      itemsNear(ink, box, ink.tallest +. near)->Array.reduce(None, (best, item) =>
        ink.members
        ->listed(tileOfItem(item.id))
        ->Array.reduce(best, (best, id) =>
          switch ink.holds->Map.get(id) {
          | Some({end: Some(end), dx, dy, stretch, up, pen}) =>
            let now: point = {x: end.x *. stretch +. dx +. item.rect.x, y: end.y +. dy +. item.rect.y}
            let far = Geometry.distance(now, box)
            let least = best->Option.mapOr(Float.Constants.positiveInfinity, ((_, _, _, far, _)) => far)
            far < least && far <= (recent(up) ? near : 12. *. z *. tune.margin)
              ? Some((item, pen, now.x, far, up))
              : best
          | _ => best
          }
        )
      )

    // A new tile follows the item that it touches, or the line that ends at
    // it, or the item of the last mark, when it is recent and near, or else
    // the closest one.
    let begins = () => {
      let tile = grown(starts(ink), ~id=pen.id, ~box, ~tall=box.height)
      held(~id=pen.id, ~from=0., ~to=end, tile.id)
      let next = switch (ended(), ink.mark) {
      | (Some((item, by, x, _, _)), _) =>
        because(ink, tile, item, ~pen=by, ~at=pen.up, ~how=Touch, ~x)
      | (None, Some(mark)) if recent(mark.up) && gap(mark.box, box) <= near =>
        closest(
          mark.items->Array.filterMap(id => ink.items->Map.get(id)),
          box,
        )->Option.mapOr(tile, item => because(ink, tile, item, ~pen=mark.pen, ~at=pen.up, ~how=Sign))
      | _ =>
        around(ink, box, ~kept)->Option.mapOr(tile, item =>
          because(ink, tile, item, ~pen=pen.id, ~at=pen.up, ~how=Closest)
        )
      }
      ink->keeps(touches(next))
    }

    // A small stroke is in the follow tiles when it is in a zone: the rest of
    // the gap between two items is for text. A large one can go through it.
    let outside =
      Math.max(box.width, box.height) >= large *. z
        ? best->Option.mapOr(1., ((_, out, _, _)) => out)
        : out

    // One stroke has one mode: a mark, which follows the stops of one row with
    // all its length, or ink of a made tile, which only moves.
    switch (line, pointed, headed, best) {
    | (Some(line), Some(tile), _, _) => connect(line, ~tile)
    | (_, _, Some(mark), Some((row, _, _, _))) =>
      ignore(cut(row))
      ink.mark = Some({...mark, up: pen.up})
    // Paint is never cut, and never stretches.
    | _ if uncut && out <= 0.5 =>
      let item = ownerOf(middle(box))
      let tile = followTile(ink, item)
      ink->setsHold(
        pen.id,
        Some({
          tile,
          pen: pen.id,
          dx: -.item.rect.x,
          dy: -.item.rect.y,
          stretch: 1.,
          anchor: None,
          box,
          tall: box.height,
          down: pen.down,
          up: pen.up,
          end: None,
        }),
      )
      held(~id=pen.id, ~from=0., ~to=end, tile)
    | (_, _, _, Some((row, _, _, _))) if !uncut && outside <= tune.out => signs(cut(row))
    | (Some((contact, outer, tip)), _, _, Some((row, _, _, _))) =>
      // With no ink in a zone, it goes with the row that it points at.
      let row = out < 1. ? row : rowWith(ownerOf(points->Array.getUnsafe(contact)))
      ink.mark = Some({...cut(row, ~outer), tip})
    | (_, _, _, Some((row, _, _, _))) if between || along != None =>
      let tip = between ? wordy->Option.map(tip => points->Array.getUnsafe(tip)) : None
      ink.mark = Some({...cut(row), tip})
    | _ =>
      // Around a tile, the latest wins: a line drawn after its last stroke
      // takes the text at its end. Outside the margin, a closer line does too.
      let loses = (tile: tile) =>
        gap(boxOf(tile), box) > 0. &&
          ended()->Option.mapOr(false, ((_, _, _, far, up)) =>
            up > tile.up ||
              (!Geometry.meets(room(tile, tune, ~z), box) && far < gap(boxOf(tile), box))
          )
      switch tiles->Array.find(tile => Geometry.meets(room(tile, tune, ~z), box) || close(tile)) {
      | Some(tile) if !loses(tile) => joins(tile)
      | _ => begins()
      }
    }

    // The tile of a part can have gone into another one.
    made
    ->Array.map(part => {
      ...part,
      tile: ink.holds->Map.get(part.id)->Option.mapOr(part.tile, hold => hold.tile),
    })
    ->Array.toSorted((a, b) => a.from -. b.from)
  }
}

// The acts.

/** One more stroke: its parts, in their order. A stroke of one part keeps
 its id. With `whole`, it is never cut: paint. */
let write = (ink: t, pen: pen, ~zoom=tunedZoom, ~whole=false) =>
  ink->acts(() => ink->writes(pen, ~zoom, ~whole))

let rewrites = (ink: t, pens: array<pen>, ~gone, ~zoom, ~whole: string => bool) => {
  // What each stroke followed: it sticks to it.
  let before = gone->Array.filterMap(id =>
    ink.holds
    ->Map.get(id)
    ->Option.flatMap(hold =>
      ink.tiles
      ->Map.get(hold.tile)
      ->Option.flatMap(tile => followed(tile)->Option.map(item => (id, hold.pen, item)))
    )
  )
  ink->drops(gone)
  pens->Array.map(pen => {
    let kept =
      before->Array.filterMap(((id, by, item)) => id == pen.id || by == pen.id ? Some(item) : None)
    ink->writes(pen, ~zoom, ~whole=whole(pen.id), ~kept)
  })
}

/** Strokes that moved are written again. `gone` are the strokes that they
 were. */
let again = (
  ink: t,
  pens: array<pen>,
  ~gone: array<string>,
  ~zoom=tunedZoom,
  ~whole: string => bool=_ => false,
) => ink->acts(() => ink->rewrites(pens, ~gone, ~zoom, ~whole))

/** What `read` finds in the ink after the same act as `again`. The ink is then
 as it was, and the log hears nothing. */
let preview = (
  ink: t,
  pens: array<pen>,
  ~gone: array<string>,
  ~zoom=tunedZoom,
  ~whole: string => bool=_ => false,
  read: array<array<part>> => 'a,
) => {
  let {mark, turn, patch} = ink
  let changed = emptyPatch()
  ink.patch = changed
  let answer = read(ink->rewrites(pens, ~gone, ~zoom, ~whole))
  changed.holds->Map.forEachWithKey((hold, id) => ink->setsHold(id, hold))
  changed.tiles->Map.forEachWithKey((tile, id) => ink->setsTile(id, tile))
  ink.patch = patch
  ink.mark = mark
  ink.turn = turn
  answer
}

let remove = (ink: t, ids: array<string>) => {
  let ((), patch) = ink->acts(() => ink->drops(ids))
  patch
}

/** The eraser cut strokes into pieces, given where they are now. The pieces
 stay in the tile of their stroke. */
let split = (ink: t, strokes: array<(string, array<(string, array<point>)>)>) => {
  let ((), patch) = ink->acts(() => {
    strokes->Array.forEach(((id, pieces)) =>
      switch (ink.holds->Map.get(id), ink.holds->Map.get(id)->Option.flatMap(hold => ink.tiles->Map.get(hold.tile))) {
      | (Some(hold), Some(tile)) =>
        pieces->Array.forEach(((id, points)) => {
          let item = switch tile.kind {
          | Follow(item) => ink.items->Map.get(item)
          | Made => None
          }
          switch item {
          | Some(item) =>
            let cut = hold.anchor->Option.mapOr(false, anchor => anchor.stroke.cut)
            ink->anchors(item, ~id, ~pen=hold.pen, ~cut, ~down=hold.down, ~up=hold.up, points)
          | None =>
            let shape = Geometry.bounds(points)
            ink->setsHold(
              id,
              Some({
                ...hold,
                dx: -.tile.x,
                dy: -.tile.y,
                stretch: 1.,
                anchor: None,
                // The outer end of a line stays a point.
                box: hold.box.width == 0. && hold.box.height == 0.
                  ? hold.box
                  : moved(shape, -.tile.x, -.tile.y),
                tall: hold.tall == 0. ? 0. : shape.height,
              }),
            )
          }
        })
      | _ => ()
      }
    )
    ink->drops(strokes->Array.map(((id, _)) => id))
  })
  patch
}

/** Items that came or changed, and items that went. */
type change = {set: array<item>, removed: array<string>}

let ground = (item: item) => bounds(union(item.rect, body(item)))

/** The items changed: their tiles follow, and no other tile is read. */
let lay = (ink: t, {set, removed}: change) => {
  let ((), patch) = ink->acts(() => {
    let changed = []
    removed->Array.forEach(id =>
      ink.items
      ->Map.get(id)
      ->Option.forEach(item => {
        Rtree.remove(ink.ground, ground(item), id)
        ignore(ink.items->Map.delete(id))
        changed->Array.push((id, None))
      })
    )
    set->Array.forEach(item => {
      let before = ink.items->Map.get(item.id)
      before->Option.forEach(before => Rtree.remove(ink.ground, ground(before), item.id))
      Rtree.insert(ink.ground, ground(item), item.id)
      ink.items->Map.set(item.id, item)
      ink.tallest = Math.max(ink.tallest, item.rect.height)
      changed->Array.push((item.id, before))
    })
    changed->Array.forEach(((id, before)) => {
      let item = ink.items->Map.get(id)
      [tileOfItem(id), ...ink.followers->listed(id)]->Array.forEach(id =>
        ink.tiles
        ->Map.get(id)
        ->Option.forEach(
          tile => {
            let next = ink->follows(tile, ~before?)
            if next != tile {
              ink->keeps(next)
            }
          },
        )
      )
      switch item {
      | Some(item)
        if before->Option.mapOr(true, before =>
          before.rect.width != item.rect.width || before.map != item.map || before.zone != item.zone
        ) =>
        ink.members
        ->listed(tileOfItem(id))
        ->Array.forEach(id =>
          ink.holds
          ->Map.get(id)
          ->Option.forEach(hold => ink->setsHold(id, Some(ink->stretches(hold, item, ~before?))))
        )
      | _ => ()
      }
      if ink.mark->Option.mapOr(false, mark => mark.items->Array.includes(id)) {
        ink.mark = None
      }
    })
  })
  patch
}

/** Puts a patch back, and answers the patch that undoes it. The ink goes to
 the place of its items now. */
let swap = (ink: t, patch: patch) => {
  let ((), back) = ink->acts(() => {
    patch.holds->Map.forEachWithKey((hold, id) => ink->setsHold(id, hold))
    patch.tiles->Map.forEachWithKey((tile, id) =>
      ink->setsTile(id, tile->Option.map(tile => ink->follows(tile)))
    )
    patch.holds->Map.forEachWithKey((hold, id) =>
      hold->Option.forEach(hold =>
        switch ink.tiles->Map.get(hold.tile)->Option.flatMap(followed) {
        | Some(item) if hold.anchor != None =>
          ink.items->Map.get(item)->Option.forEach(item => ink->setsHold(id, Some(ink->stretches(hold, item))))
        | _ => ()
        }
      )
    )
    ink.mark = None
  })
  back
}

/** Two patches, one after the other, as one. */
let joined = (first: patch, second: patch): patch => {
  let adds = (into, from) =>
    from->Map.forEachWithKey((value, key) =>
      if !(into->Map.has(key)) {
        into->Map.set(key, value)
      }
    )
  first.tiles->adds(second.tiles)
  first.holds->adds(second.holds)
  first
}

/** All the ink goes. The items stay. */
let clears = (ink: t) => {
  ink.tiles->Map.clear
  ink.holds->Map.clear
  ink.members->Map.clear
  ink.pens->Map.clear
  ink.followers->Map.clear
  ink.caused->Map.clear
  ink.rooms.root = Rtree.make().root
  ink.mark = None
  ink.log->Log.resets
}

// Reading.

let holdOf = (ink: t, id) => ink.holds->Map.get(id)

/** The place of a tile: 0,0 for no tile. */
let placeOf = (ink: t, id): Shape.spot =>
  ink.tiles->Map.get(id)->Option.mapOr(({x: 0., y: 0.}: Shape.spot), tile => {x: tile.x, y: tile.y})

/** Where a stroke is now: a point `p` as it was written is at
 (p.x * stretch + x, p.y + y). */
type place = {x: float, y: float, stretch: float}

let shown = (ink: t, id): option<place> =>
  ink
  ->holdOf(id)
  ->Option.map(hold => {
    let at = ink->placeOf(hold.tile)
    {x: at.x +. hold.dx, y: at.y +. hold.dy, stretch: hold.stretch}
  })

/** The line from a made tile to the item that it follows: from the edge of the
 ink to the place in the follow zone. Free ink has none, and neither has the
 ink of an item that went. */
let linkOf = (ink: t, tile: tile): option<(point, point)> =>
  switch (tile.kind, followed(tile)->Option.flatMap(id => ink.items->Map.get(id))) {
  | (Made, Some(item)) =>
    let within = (p: point, r: rect): point => {
      x: Math.max(r.x, Math.min(p.x, r.x +. r.width)),
      y: Math.max(r.y, Math.min(p.y, r.y +. r.height)),
    }
    let box = boxOf(tile)
    let center = middle(box)
    let x = switch tile.link {
    | At({dx}) => tile.x -. dx
    | _ => center.x
    }
    let to = within({x, y: center.y}, zone(item))
    Some((within(to, box), to))
  | _ => None
  }

let madeTiles = (ink: t) =>
  ink.tiles
  ->Map.values
  ->Array.fromIterator
  ->Array.filter(tile => tile.kind == Made)
  ->Array.toSorted((a, b) => Int.toFloat(a.turn - b.turn))
