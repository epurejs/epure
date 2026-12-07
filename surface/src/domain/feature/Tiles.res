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
 room on each side of a tile, in letters. */
type tune = {out: float, seconds: float, near: float, margin: float}

let tuned = {out: 0.3, seconds: 2., near: 48., margin: 1.5}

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
 stroke adds to the box of a made tile. */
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
  patch: emptyPatch(),
  log: Log.make(),
}

// Geometry.

let zone = (item: item): rect =>
  switch item.zone {
  | Some(zone) => {...zone, x: item.rect.x +. zone.x, y: item.rect.y +. zone.y}
  | None => item.rect
  }

/** The shape that the ink of an item follows: its stops, or with no map the
 edges of its follow zone. */
let shape = (item: item): item => item.map == None ? {...item, rect: zone(item)} : item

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

/** The item among these whose follow zone is closest to the box. */
let closest = (items: array<item>, box: rect) => {
  let rank = item => {
    let zone = zone(item)
    let (a, b) = (middle(zone), middle(box))
    (gap(zone, box), Math.hypot(a.x -. b.x, a.y -. b.y))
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
    let {rect} as shape = shape(item)
    let x = Math.max(rect.x, Math.min(x->Option.getOr(center), rect.x +. rect.width))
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
let around = (ink: t, box) =>
  closest(itemsNear(ink, box, ink.tallest), box)->Option.filter(item =>
    gap(item.rect, box) <= item.rect.height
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
let stretches = (hold: hold, item: item, ~before: option<item>=?) =>
  switch hold.anchor {
  | None => hold
  | Some({stroke, left, x, stretch: first} as anchor) =>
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
let anchors = (ink: t, item: item, ~id, ~pen, ~cut, ~down, ~up, points: array<point>) => {
  let box = Geometry.bounds(points)
  let held = Lift.held(
    shape(item),
    ~id,
    ~gesture=pen,
    ~cut,
    [{x: box.x, y: box.y}, {x: box.x +. box.width, y: box.y +. box.height}],
  )
  let stroke = Locate.place([shape(item)], held)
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

let writes = (ink: t, pen: pen, ~zoom, ~whole as uncut=false): array<part> => {
  let tune = ink.tune
  let z = tunedZoom /. zoom
  let near = tune.near *. z
  if pen.points == [] {
    []
  } else {
    let box = Geometry.bounds(pen.points)
    let end = Int.toFloat(Array.length(pen.points) - 1)
    let recent = up => Math.abs(pen.down -. up) <= tune.seconds
    let items = itemsNear(ink, box, 64. *. z)
    let places = items->Array.map(item => {...item, rect: zone(item)})
    let toZone = (p: point) =>
      places->Array.reduce(Float.Constants.positiveInfinity, (least, item) =>
        Math.min(least, Geometry.distance(p, item.rect))
      )
    let (points, ats) = dense(pen.points, ~step=2. *. z)
    let (points, ats) = items == [] ? (points, ats) : edged(points, ats, p => toZone(p) == 0.)
    let size = Array.length(points)

    // A point on the edge of a zone is in it.
    let inZone = p => toZone(p) <= 1e-6
    let ownerOf = p => items->Array.getUnsafe(Lift.owner(places, p))
    let out = share(points, p => !inZone(p))
    let wordy = uncut ? None : tip(points, ~z)

    // The parts of the stroke are made first, then numbered in their order.
    let made = []
    let total = ref(0)
    let name = () => {
      total := total.contents + 1
      `${pen.id}/${Int.toString(total.contents)}`
    }
    let held = (~id, ~from, ~to, tile) => made->Array.push({id, from, to, tile})

    // Ink in the follow zones: one part for each item.
    let cut = (~first=0, ~last=size - 1, ~pinned, ~whole) => {
      let found = runs(points, ats, ~first, ~last, p => ownerOf(p).id)
      let several = Array.length(found) > 1
      let written = found->Array.map(({key, points, from, to}) => {
        let id = whole && !several ? pen.id : name()
        ink.items
        ->Map.get(key)
        ->Option.forEach(item =>
          ink->anchors(
            item,
            ~id,
            ~pen=pen.id,
            ~cut=pinned || several,
            ~down=pen.down,
            ~up=pen.up,
            points,
          )
        )
        held(~id, ~from, ~to, tileOfItem(key))
        key
      })
      {
        pen: pen.id,
        box: Geometry.bounds(points->Array.slice(~start=first, ~end=last + 1)),
        items: written,
        up: pen.up,
        tip: None,
      }
    }
    let grown = (tile, ~id, ~box, ~tall) =>
      ink->grows(tile, ~id, ~pen=pen.id, ~down=pen.down, ~up=pen.up, ~box, ~tall)

    // A line with one end in a zone: the dense points of its part in the
    // zone and of the rest, its outer end, and its tip when it was drawn
    // toward the zone. The head of an arrow goes with the tip.
    let line = wordy->Option.flatMap(tip => {
      let first = points->Array.getUnsafe(0)
      let tipAt = points->Array.getUnsafe(tip)
      let shaft = points->Array.slice(~start=0, ~end=tip + 1)
      switch (inZone(first), inZone(tipAt)) {
      | (true, false) =>
        let leaves = shaft->Array.findLastIndex(inZone)
        Some((Some((0, leaves)), (leaves, size - 1), leaves, tipAt, None))
      | (false, true) =>
        let enters = shaft->Array.findIndex(inZone)
        Some((Some((enters, size - 1)), (0, enters), enters, first, Some(tipAt)))
      // Drawn toward a box, it stops just before it. A line along a box does
      // not point at it.
      | (false, false) =>
        places[Lift.owner(places, tipAt)]
        ->Option.filter(({rect}) =>
          Geometry.distance(tipAt, rect) <= touch *. z &&
            Geometry.distance(first, rect) >= 2. *. touch *. z
        )
        ->Option.map(_ => (None, (0, size - 1), tip, first, Some(tipAt)))
      | _ => None
      }
    })

    // The tiles that the stroke can join, the latest first.
    let reach = Math.max(near, 24. *. z *. tune.margin)
    let tiles = tilesNear(ink, box, reach)

    // The line points at a tile when it ends at the tile, and closer to it
    // than to the zone it comes from: a tick that goes a little out of a
    // zone points at nothing.
    let pointed = line->Option.flatMap(((_, _, _, end, _)) =>
      tiles->Array.find(tile => {
        let box = boxOf(tile)
        let (_, dy) = margin(tile, tune, ~z)
        let side = near /. 4.

        // Less on the sides: a line beside a word does not take the word.
        Geometry.distance(end, widen(box, side, Math.max(side, dy))) == 0. &&
          Geometry.distance(end, box) < toZone(end)
      })
    )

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

    // A line from one item to another.
    let between =
      wordy->Option.mapOr(false, tip =>
        inZone(points->Array.getUnsafe(0)) && inZone(points->Array.getUnsafe(tip))
      )
    let close = (tile: tile) => recent(tile.up) && gap(boxOf(tile), box) <= near

    // A line from a follow zone to a tile. The part in the zone goes with the
    // item, and the rest goes with the tile. Only the outer end counts in the
    // box of the tile: the box around a long line would take the ink of its
    // neighbors.
    let connect = ((inner, (from, to), contact, end, tip), ~tile) => {
      let contact: point = points->Array.getUnsafe(contact)
      let item = ownerOf(contact)
      let mark = switch inner {
      | Some((first, last)) if last > first =>
        // Both ends of the inner part are pinned, so it meets the outer part.
        cut(~first, ~last, ~pinned=true, ~whole=false)
      | _ => {pen: pen.id, box: dot(contact), items: [item.id], up: pen.up, tip: None}
      }
      let whole = made == []
      let id = whole ? pen.id : `${pen.id}/out`
      let tile = grown(tile->Option.getOr(starts(ink)), ~id, ~box=dot(end), ~tall=0.)
      held(
        ~id,
        ~from=whole ? 0. : ats->Array.getUnsafe(from),
        ~to=whole ? ats->Array.getUnsafe(size - 1) : ats->Array.getUnsafe(to),
        tile.id,
      )
      ink->keeps(because(ink, tile, item, ~pen=pen.id, ~at=pen.up, ~how=Touch, ~x=contact.x))
      ink.mark = Some({...mark, tip})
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

    // A line from one item to another: each end goes with its item, and the
    // middle is a made tile, which follows the item that the line goes to. Its
    // box is its middle point, the room for a label.
    let bridges = () => {
      let short = touch *. z
      let found = runs(points, ats, ~first=0, ~last=size - 1, inZone)
      let outside = found->Array.filter(run => !run.key && length(run.points) > short)
      if outside == [] {
        signs(cut(~pinned=false, ~whole=true))
      } else {
        // The cut is on the point of the edge, just before the run.
        let leavesAt = at => ats->Array.findLastIndex(one => one <= at +. 1e-6)
        let entersAt = at => ats->Array.findIndex(one => one >= at -. 1e-6)
        let marked = []
        let start = ref(0)
        let inside = last =>
          if last > start.contents {
            marked->Array.push(cut(~first=start.contents, ~last, ~pinned=true, ~whole=false))
          }
        outside->Array.forEach(({points: line, from, to}) => {
          let leaves = Math.Int.max(start.contents, leavesAt(from))
          let enters = entersAt(to)
          inside(leaves)
          let id = name()
          let contact: point = points->Array.getUnsafe(enters)
          let center = line->Array.getUnsafe(Array.length(line) / 2)
          let tile = grown(starts(ink), ~id, ~box=dot(center), ~tall=0.)
          held(~id, ~from=ats->Array.getUnsafe(leaves), ~to=ats->Array.getUnsafe(enters), tile.id)
          ink->keeps(
            because(ink, tile, ownerOf(contact), ~pen=pen.id, ~at=pen.up, ~how=Touch, ~x=contact.x),
          )
          start := enters
        })
        inside(size - 1)
        marked->Array.at(-1)->Option.forEach(mark => ink.mark = Some({...mark, tip: wordy->Option.map(tip => points->Array.getUnsafe(tip))}))
      }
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
      let whole = tiles->Array.reduce(tile, (tile, other) => {
        let box = widen(boxOf(other), 2. *. z, 2. *. z)
        other.id != tile.id && points->Array.some(p => Geometry.distance(p, box) == 0.)
          ? merge(ink, tile, other)
          : tile
      })
      ink->keeps(touches(whole))
    }

    // A new tile follows the item that it touches, or the item of the last
    // mark, when it is recent and near, or else the closest one.
    let begins = () => {
      let tile = grown(starts(ink), ~id=pen.id, ~box, ~tall=box.height)
      held(~id=pen.id, ~from=0., ~to=end, tile.id)
      let (found, by, how) = switch ink.mark {
      | Some(mark) if recent(mark.up) && gap(mark.box, box) <= near => (
          closest(mark.items->Array.filterMap(id => ink.items->Map.get(id)), box),
          mark.pen,
          Sign,
        )
      | _ => (around(ink, box), pen.id, Closest)
      }
      ink->keeps(
        found
        ->Option.mapOr(tile, item => because(ink, tile, item, ~pen=by, ~at=pen.up, ~how))
        ->touches,
      )
    }

    switch (line, pointed) {
    | (Some(line), Some(_)) => connect(line, ~tile=pointed)
    | (Some((_, _, contact, end, _) as line), None) if out > tune.out =>
      // A second line from the same item, just after the first.
      let item = ownerOf(points->Array.getUnsafe(contact)).id
      let tile =
        tiles->Array.find(tile =>
          recent(tile.up) &&
          Geometry.distance(end, boxOf(tile)) <= near &&
          followed(tile) == Some(item)
        )
      connect(line, ~tile)
    | _ =>
      switch headed {
      | Some(mark) =>
        ignore(cut(~pinned=false, ~whole=true))
        ink.mark = Some({...mark, up: pen.up})
      // Paint is never cut, and never stretches.
      | None if uncut && out <= 0.5 =>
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
          }),
        )
        held(~id=pen.id, ~from=0., ~to=end, tile)
      | None if between => bridges()
      | None if out <= tune.out && !uncut => signs(cut(~pinned=false, ~whole=true))
      | None =>
        switch tiles->Array.find(tile => Geometry.meets(room(tile, tune, ~z), box) || close(tile)) {
        | Some(tile) => joins(tile)
        | None => begins()
        }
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

/** Strokes that moved are written again. `gone` are the strokes that they
 were. */
let again = (
  ink: t,
  pens: array<pen>,
  ~gone: array<string>,
  ~zoom=tunedZoom,
  ~whole: string => bool=_ => false,
) =>
  ink->acts(() => {
    ink->drops(gone)
    pens->Array.map(pen => ink->writes(pen, ~zoom, ~whole=whole(pen.id)))
  })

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

let ground = (item: item) => bounds(union(item.rect, zone(item)))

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
          ->Option.forEach(hold => ink->setsHold(id, Some(hold->stretches(item, ~before?))))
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
          ink.items->Map.get(item)->Option.forEach(item => ink->setsHold(id, Some(hold->stretches(item))))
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

let madeTiles = (ink: t) =>
  ink.tiles
  ->Map.values
  ->Array.fromIterator
  ->Array.filter(tile => tile.kind == Made)
  ->Array.toSorted((a, b) => Int.toFloat(a.turn - b.turn))
