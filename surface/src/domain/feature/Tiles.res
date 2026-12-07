// Ink that is written together stays together: the rules of the ink tiles
// (docs/surface.md). An experiment beside `Lift` and `Locate`: the croquis
// is its only host. All is pure: the host keeps one value, its `ink`.

open Model

/** What a person writes from the touch to the lift, in plane coordinates,
 with the times of the touch and of the lift in seconds. */
type pen = {id: string, points: array<point>, down: float, up: float}

/** The values to tune. `out`: a pen stroke with more than this share of its
 length outside the follow zones is not cut. `seconds`: how long after a
 lift a pen stroke still joins. `near`: how close it must be. `margin`: the
 room on each side of a tile, in letters. */
type tune = {out: float, seconds: float, near: float, margin: float}

let tuned = {out: 0.3, seconds: 2., near: 48., margin: 1.5}

/** What a tile follows. `At`: a place in the item, `dx` from the tile's
 corner, so the tile moves both ways. `Beside`: the tile is in the margin,
 and moves only up and down. `dy` is from the item's top. */
type link =
  | Nothing
  | At({item: string, edge: edge, dx: float, dy: float})
  | Beside({item: string, dy: float})

/** A pen stroke in a tile, or the outer part of a line. The points and the
 box are from the corner of the tile. `box` is what it adds to the box of the
 tile. `back` marks a line that was drawn toward the zone. */
type shape = {id: string, pen: string, points: array<point>, box: rect, back: bool}

/** Why a tile follows an item: the pen stroke that connected it, and its
 time. With `closest`, nothing connected it: the item was only the closest. */
type cause = {pen: string, item: string, at: float, closest: bool}

/** A rectangle of ink with one anchor. `x` and `y` are its corner on the
 plane, at its first pen stroke. Its box and its shapes are from there.
 The last cause gives the link: the latest wins. */
type tile = {
  id: string,
  x: float,
  y: float,
  box: rect,
  shapes: array<shape>,
  link: link,
  causes: array<cause>,
  up: float,
  orphan: bool,
}

/** Ink in the follow zones: where it was written, and the items it is in.
 `tip` is the tip of a line drawn toward an item: the head of the arrow can
 still come. */
type mark = {pen: string, box: rect, items: array<string>, up: float, tip: option<point>}

/** All the ink. `strokes` are the parts cut in the follow zones. The tiles
 are in the order of their last pen stroke. */
type ink = {strokes: array<stroke>, tiles: array<tile>, mark: option<mark>}

let empty = {strokes: [], tiles: [], mark: None}

// Geometry.

let zone = (item: item): rect =>
  switch item.zone {
  | Some(zone) => {...zone, x: item.rect.x +. zone.x, y: item.rect.y +. zone.y}
  | None => item.rect
  }

/** The layout with the follow zone of each item as its rect. */
let zones = (layout: layout): layout => layout->Array.map(item => {...item, rect: zone(item)})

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

let last = points => points->Array.getUnsafe(Array.length(points) - 1)

let steps = (points: array<point>, each) =>
  points->Array.forEachWithIndex((b, index) =>
    if index > 0 {
      each(points->Array.getUnsafe(index - 1), b)
    }
  )

let length = (points: array<point>) => {
  let sum = ref(0.)
  points->steps((a, b) => sum := sum.contents +. Math.hypot(b.x -. a.x, b.y -. a.y))
  sum.contents
}

/** The same line with a point at least every 2 units, so that a share of
 its points is a share of its length. */
let dense = (points: array<point>) => {
  let out = points->Array.slice(~start=0, ~end=1)
  points->steps((a, b) => {
    let count = Math.Int.max(1, Math.ceil(Math.hypot(b.x -. a.x, b.y -. a.y) /. 2.)->Float.toInt)
    for index in 1 to count {
      out->Array.push(Lift.between(a, b, Int.toFloat(index) /. Int.toFloat(count)))
    }
  })
  out
}

let share = (points, test) =>
  Int.toFloat(points->Array.filter(test)->Array.length) /. Int.toFloat(Array.length(points))

// What a pen stroke is.

/** Where a line or an arrow ends: the index of the point farthest from its
 start. After it there can only be the head of an arrow, which stays near
 the tip. A letter gives none: a line goes somewhere, nearly straight. */
let tip = (points: array<point>) => {
  let from = points->Array.getUnsafe(0)
  let away = (a: point, b: point) => Math.hypot(a.x -. b.x, a.y -. b.y)
  let (index, chord) = points->Array.reduceWithIndex((0, 0.), ((index, chord), p, at) =>
    away(from, p) > chord ? (at, away(from, p)) : (index, chord)
  )
  let end = points->Array.getUnsafe(index)
  let shaft = points->Array.slice(~start=0, ~end=index + 1)
  let head = points->Array.slice(~start=index, ~end=Array.length(points))
  chord >= 32. &&
  length(shaft) <= 2.2 *. chord &&
  head->Array.every(p => away(end, p) <= chord /. 2.)
    ? Some(index)
    : None
}

/** How far before a zone the tip of a line can stop, and how much of a pen
 stroke of a tile must be in a zone, to connect. */
let touch = 8.
let enters = 0.25

/** The item among these whose follow zone is closest to the box. */
let closest = (layout: layout, box: rect) => {
  let rank = item => {
    let zone = zone(item)
    let (a, b) = (middle(zone), middle(box))
    (gap(zone, box), Math.hypot(a.x -. b.x, a.y -. b.y))
  }
  layout->Array.reduce(None, (best: option<item>, item) =>
    switch best {
    | None => Some(item)
    | Some(found) =>
      let ((gap, far), (least, nearest)) = (rank(item), rank(found))
      gap < least || (gap == least && far < nearest) ? Some(item) : best
    }
  )
}

let named = (layout: layout, ids) => layout->Array.filter(item => ids->Array.includes(item.id))

// Tiles.

let boxOf = (tile: tile): rect => {...tile.box, x: tile.x +. tile.box.x, y: tile.y +. tile.box.y}

let widen = (r: rect, dx, dy): rect => {
  x: r.x -. dx,
  y: r.y -. dy,
  width: r.width +. 2. *. dx,
  height: r.height +. 2. *. dy,
}

/** The margin of a tile on each side, and above and below: the room for the
 next word and for the next line. It comes from the height of its tallest
 pen stroke, so large writing has a large margin. */
let margin = (tile: tile, tune) => {
  let tallest =
    tile.shapes->Array.reduce(0., (most, shape) =>
      Math.max(most, Geometry.bounds(shape.points).height)
    )
  let letter = Math.max(12., Math.min(tallest, 24.))
  (letter *. tune.margin, letter *. tune.margin /. 2.)
}

/** The tile and its margin. */
let room = (tile: tile, tune) => {
  let (dx, dy) = margin(tile, tune)
  widen(boxOf(tile), dx, dy)
}

let followed = (tile: tile) =>
  switch tile.link {
  | Nothing => None
  | At({item}) | Beside({item}) => Some(item)
  }

/** The tile linked to the item. `x` is the place in the item that it
 follows: where a line leaves the zone, or else the middle of the tile. */
let follow = (layout: layout, tile: tile, item: item, ~x=?) => {
  let center = middle(boxOf(tile)).x
  let region = layout->Array.reduce(item.rect, (all, item) => union(all, item.rect))
  let dy = tile.y -. item.rect.y
  let link = if center < region.x || center > region.x +. region.width {
    Beside({item: item.id, dy})
  } else {
    let right = item.rect.x +. item.rect.width
    let x = Math.max(item.rect.x, Math.min(x->Option.getOr(center), right))
    At({item: item.id, edge: Coordinate.edge(item, x), dx: tile.x -. x, dy})
  }
  {...tile, link, orphan: false}
}

/** The tile connected to the item by this pen stroke. */
let because = (layout, tile: tile, item: item, ~pen, ~at, ~closest=false, ~x=?) => {
  ...follow(layout, tile, item, ~x?),
  causes: [...tile.causes, {pen, item: item.id, at, closest}],
}

/** The tile with one more shape. `box` is what the shape adds to the box of
 the tile. */
let grow = (tile: tile, ~id, ~pen, ~up, ~box: rect, ~back=false, points: array<point>) => {
  let box = {...box, x: box.x -. tile.x, y: box.y -. tile.y}
  let points = points->Array.map((p): point => {x: p.x -. tile.x, y: p.y -. tile.y})
  {
    ...tile,
    box: union(tile.box, box),
    shapes: [...tile.shapes, {id, pen, points, box, back}],
    up,
  }
}

let start = (~id, ~pen, ~up, ~box: rect, ~back=false, points) =>
  grow(
    {
      id,
      x: box.x,
      y: box.y,
      box: {x: 0., y: 0., width: box.width, height: box.height},
      shapes: [],
      link: Nothing,
      causes: [],
      up,
      orphan: false,
    },
    ~id,
    ~pen,
    ~up,
    ~box,
    ~back,
    points,
  )

/** Two tiles as one. It keeps the place and the link of the tile with the
 latest connection. A connection wins over an item that was only the
 closest, and any item wins over none. */
let merge = (a: tile, b: tile) => {
  let rank = (tile: tile) =>
    switch tile.causes->Array.at(-1) {
    | None => (0, 0.)
    | Some({closest: true, at}) => (1, at)
    | Some({at}) => (2, at)
    }
  let (kept, other) = rank(b) > rank(a) ? (b, a) : (a, b)
  let (dx, dy) = (other.x -. kept.x, other.y -. kept.y)
  let moved = other.shapes->Array.map(shape => {
    ...shape,
    box: {...shape.box, x: shape.box.x +. dx, y: shape.box.y +. dy},
    points: shape.points->Array.map((p): point => {x: p.x +. dx, y: p.y +. dy}),
  })
  {
    ...kept,
    box: union(kept.box, {...other.box, x: other.box.x +. dx, y: other.box.y +. dy}),
    shapes: [...kept.shapes, ...moved],
    causes: [...other.causes, ...kept.causes],
    up: Math.max(a.up, b.up),
  }
}

/** The ink with this tile as the latest one. */
let put = (ink: ink, tile: tile) => {
  ...ink,
  tiles: [...ink.tiles->Array.filter(other => other.id != tile.id), tile],
}

let recent = (tune, pen: pen, up) => pen.down -. up <= tune.seconds

/** The latest tile that the test takes. */
let latest = (ink: ink, test: tile => bool) => ink.tiles->Array.toReversed->Array.find(test)

// Writing.

/** The parts of a line in the follow zones, each held by its item. */
let cut = (layout: layout, pen: pen, points, ~pinned) => {
  let found = Lift.passages(zones(layout), points)
  let cut = pinned || Array.length(found) > 1
  let strokes = found->Array.mapWithIndex(((index, points), n) => {
    let id = Array.length(found) > 1 ? `${pen.id}/${Int.toString(n + 1)}` : pen.id
    let item = layout->Array.getUnsafe(index)
    Locate.place(layout, Lift.held(item, ~id, ~gesture=pen.id, ~cut, points))
  })
  let items = found->Array.map(((index, _)) => (layout->Array.getUnsafe(index)).id)
  (strokes, {pen: pen.id, box: Geometry.bounds(points), items, up: pen.up, tip: None})
}

/** A line from a follow zone to a tile. The part in the zone goes with the
 item, and the rest goes with the tile. Only the outer end counts in the box
 of the tile: the box around a long line would take the ink of its
 neighbors. `inner` ends where the line leaves the zone, `outer` starts
 there, and `end` is its outer end. `tip` is the tip of a line drawn toward
 the zone. */
let connect = (layout: layout, ink: ink, pen: pen, ~inner, ~outer, ~end: point, ~back, ~tip, ~tile) => {
  let contact: point = outer->Array.getUnsafe(0)
  let item = layout->Array.getUnsafe(Lift.owner(zones(layout), contact))

  // Both ends of the inner part are pinned, so it meets the outer part. A
  // line that stops before the zone has no inner part.
  let (strokes, mark) =
    Array.length(inner) == 0
      ? (
          [],
          {
            pen: pen.id,
            box: {x: contact.x, y: contact.y, width: 0., height: 0.},
            items: [item.id],
            up: pen.up,
            tip: None,
          },
        )
      : cut(layout, pen, inner, ~pinned=true)
  let mark = {...mark, tip}
  let box: rect = {x: end.x, y: end.y, width: 0., height: 0.}
  let id = `${pen.id}/out`
  let tile = switch tile {
  | Some(tile) => grow(tile, ~id, ~pen=pen.id, ~up=pen.up, ~box, ~back, outer)
  | None => start(~id, ~pen=pen.id, ~up=pen.up, ~box, ~back, outer)
  }
  {...ink, strokes: [...ink.strokes, ...strokes], mark: Some(mark)}->put(
    because(layout, tile, item, ~pen=pen.id, ~at=pen.up, ~x=contact.x),
  )
}

/** The closest item. Far from all content, none. */
let around = (layout: layout, box) =>
  closest(layout, box)->Option.filter(item => gap(item.rect, box) <= item.rect.height)

/** A new tile follows the item of the last mark, when it is recent and near,
 or else the closest one. */
let settle = (layout: layout, ink: ink, pen: pen, tile, tune) => {
  let box = boxOf(tile)
  let (found, by, only) = switch ink.mark {
  | Some(mark) if recent(tune, pen, mark.up) && gap(mark.box, box) <= tune.near => (
      closest(named(layout, mark.items), box),
      mark.pen,
      false,
    )
  | _ => (around(layout, box), pen.id, true)
  }
  found->Option.mapOr(tile, item => 
    because(layout, tile, item, ~pen=by, ~at=pen.up, ~closest=only)
  )
}

/** One more pen stroke. */
let write = (layout: layout, ink: ink, pen: pen, ~tune=tuned): ink => {
  let points = dense(pen.points)
  if Array.length(points) == 0 {
    ink
  } else {
    let box = Geometry.bounds(points)
    let places = zones(layout)
    let toZone = (p: point) =>
      places->Array.reduce(Float.Constants.positiveInfinity, (least, item) =>
        Math.min(least, Geometry.distance(p, item.rect))
      )
    let inZone = p => toZone(p) == 0.
    let out = share(points, p => !inZone(p))

    // A line with one end in a zone: its part in the zone, the rest, and its
    // outer end. The head of an arrow goes with the tip.
    let line = tip(points)->Option.flatMap(tip => {
      let first = points->Array.getUnsafe(0)
      let end = points->Array.getUnsafe(tip)
      let size = Array.length(points)
      let shaft = points->Array.slice(~start=0, ~end=tip + 1)
      switch (inZone(first), inZone(end)) {
      | (true, false) =>
        let leaves = shaft->Array.findLastIndex(inZone)
        Some((
          points->Array.slice(~start=0, ~end=leaves + 1),
          points->Array.slice(~start=leaves, ~end=size),
          end,
          false,
          None,
        ))
      | (false, true) =>
        let enters = shaft->Array.findIndex(inZone)
        Some((
          points->Array.slice(~start=enters, ~end=size)->Array.toReversed,
          points->Array.slice(~start=0, ~end=enters + 1)->Array.toReversed,
          first,
          true,
          Some(end),
        ))
      // Drawn toward a box, it stops just before it. A line along a box does
      // not point at it.
      | (false, false) =>
        let place = places[Lift.owner(places, end)]->Option.filter(({rect}) =>
          Geometry.distance(end, rect) <= touch && Geometry.distance(first, rect) >= 2. *. touch
        )
        place->Option.map(_ => (
          [],
          [...points->Array.slice(~start=tip, ~end=size), ...shaft->Array.toReversed],
          first,
          true,
          Some(end),
        ))
      | _ => None
      }
    })

    // The line points at a tile when it ends at the tile, and closer to it
    // than to the zone it comes from: a tick that goes a little out of a
    // zone points at nothing.
    let pointed = line->Option.flatMap(((_, _, end, _, _)) =>
      ink->latest(tile => {
        let box = boxOf(tile)
        let (_, dy) = margin(tile, tune)
        let reach = tune.near /. 4.

        // Less on the sides: a line beside a word does not take the word.
        Geometry.distance(end, widen(box, reach, Math.max(reach, dy))) == 0. &&
          Geometry.distance(end, box) < toZone(end)
      })
    )

    // The head of an arrow, drawn just after its line: small, and on the tip.
    // It goes with the item.
    let headed =
      ink.mark->Option.filter(mark =>
        recent(tune, pen, mark.up) &&
        Math.max(box.width, box.height) <= 24. &&
        mark.tip->Option.mapOr(false, tip => Geometry.distance(tip, box) <= 4.)
      )

    // A line from one item to another: each end goes with its item.
    let between =
      tip(points)->Option.mapOr(false, tip =>
        inZone(points->Array.getUnsafe(0)) && inZone(points->Array.getUnsafe(tip))
      )
    let close = (tile: tile) => recent(tune, pen, tile.up) && gap(boxOf(tile), box) <= tune.near

    // A pen stroke that joins a tile connects it to the item it goes into.
    let joins = (tile: tile) => {
      let tile = grow(tile, ~id=pen.id, ~pen=pen.id, ~up=pen.up, ~box, pen.points)
      let inside = points->Array.filter(inZone)
      let entered =
        out <= 1. -. enters ? layout[Lift.owner(places, middle(Geometry.bounds(inside)))] : None


      // The other tiles that it goes through become a part of this one.
      let (crossed, others) =
        ink.tiles
        ->Array.filter(other => other.id != tile.id)
        ->Belt.Array.partition(other => {
          let box = widen(boxOf(other), 2., 2.)
          points->Array.some(p => Geometry.distance(p, box) == 0.)
        })
      let whole = crossed->Array.reduce(tile, merge)
      put(
        {...ink, tiles: others},
        entered->Option.mapOr(whole, item =>
          because(layout, whole, item, ~pen=pen.id, ~at=pen.up)
        ),
      )
    }

    switch (line, pointed) {
    | (Some((inner, outer, end, back, tip)), Some(_)) =>
      connect(layout, ink, pen, ~inner, ~outer, ~end, ~back, ~tip, ~tile=pointed)
    | (Some((inner, outer, end, back, tip)), None) if out > tune.out =>
      // A second line from the same item, just after the first.
      let item = (layout->Array.getUnsafe(Lift.owner(places, outer->Array.getUnsafe(0)))).id
      let tile =
        ink->latest(tile =>
          recent(tune, pen, tile.up) &&
          Geometry.distance(end, boxOf(tile)) <= tune.near &&
          followed(tile) == Some(item)
        )
      connect(layout, ink, pen, ~inner, ~outer, ~end, ~back, ~tip, ~tile)
    | _ =>
      switch headed {
      | Some(mark) =>
        let (strokes, _) = cut(layout, pen, points, ~pinned=false)
        {...ink, strokes: [...ink.strokes, ...strokes], mark: Some({...mark, up: pen.up})}
      | None if out <= tune.out || between =>
        let (strokes, mark) = cut(layout, pen, points, ~pinned=false)
        let next = {...ink, strokes: [...ink.strokes, ...strokes], mark: Some(mark)}

        // A sign in a zone just after the writing connects the writing.
        switch ink->latest(close) {
        | None => next
        | Some(tile) =>
          closest(named(layout, mark.items), boxOf(tile))->Option.mapOr(next, item =>
            next->put(because(layout, tile, item, ~pen=pen.id, ~at=pen.up))
          )
        }
      | None =>
        switch ink->latest(tile => Geometry.meets(room(tile, tune), box) || close(tile)) {
        | Some(tile) => joins(tile)
        | None =>
          let tile = start(~id=pen.id, ~pen=pen.id, ~up=pen.up, ~box, pen.points)
          ink->put(settle(layout, ink, pen, tile, tune))
        }
      }
    }
  }
}

// A drag takes a pen stroke out of the ink. The host writes it again.

/** A tile without this pen stroke: none when it was its only one. A tile
 that it connected goes back to the item that it followed before, or to the
 closest one. */
let without = (layout: layout, tile: tile, pen) => {
  let shapes = tile.shapes->Array.filter(shape => shape.pen != pen)
  let causes = tile.causes->Array.filter(cause => cause.pen != pen)
  shapes[0]->Option.map(first => {
    let box = shapes->Array.reduce(first.box, (all, shape) => union(all, shape.box))
    let left = {...tile, shapes, box, causes}
    let connected = causes->Array.at(-1)
    if connected == tile.causes->Array.at(-1) {
      left
    } else {
      let before =
        connected->Option.flatMap(({item}) => layout->Array.find(found => found.id == item))
      switch before->Option.orElse(around(layout, boxOf(left))) {
      | Some(item) => follow(layout, left, item)
      | None => {...left, link: Nothing}
      }
    }
  })
}

/** The ink without this pen stroke, and the points of the pen stroke where
 it is now. Its parts can stand apart after a new layout: they are put end
 to end again. The part `held` stays in its place, or else the first one. */
let take = (layout: layout, ink: ink, pen, ~held=?) => {
  let parts =
    ink.strokes
    ->Array.filter(stroke => stroke.gesture == pen)
    ->Array.map(({id, points, location: {x, y, stretch}}) => (
      id,
      points->Array.map((p): point => {x: x +. p.x *. stretch, y: y +. p.y}),
    ))
  let back = ref(false)
  ink.tiles->Array.forEach(tile =>
    tile.shapes->Array.forEach(shape =>
      if shape.pen == pen {
        back := shape.back
        parts->Array.push((
          shape.id,
          shape.points->Array.map((p): point => {x: tile.x +. p.x, y: tile.y +. p.y}),
        ))
      }
    )
  )
  let shift = (points, dx, dy) =>
    points->Array.map((p: point): point => {x: p.x +. dx, y: p.y +. dy})
  let still = ref((0., 0.))
  let points = parts->Array.reduce([], (joined, (id, points)) => {
    let (dx, dy) = switch (joined->Array.at(-1), points[0]) {
    | (Some(a: point), Some(b: point)) => (a.x -. b.x, a.y -. b.y)
    | _ => (0., 0.)
    }
    if held == Some(id) {
      still := (-.dx, -.dy)
    }
    [...joined, ...shift(points, dx, dy)]
  })
  let (dx, dy) = still.contents
  let points = shift(points, dx, dy)
  let left = {
    strokes: ink.strokes->Array.filter(stroke => stroke.gesture != pen),
    tiles: ink.tiles->Array.filterMap(tile => without(layout, tile, pen)),
    mark: ink.mark->Option.filter(mark => mark.pen != pen),
  }
  (left, back.contents ? points->Array.toReversed : points)
}

// A new layout, and the drawing.

let move = (layout: layout, tile: tile, ~before: option<layout>=?) => {
  let find = (layout: layout, id) => layout->Array.find(item => item.id == id)
  switch followed(tile)->Option.map(id => find(layout, id)) {
  | None => tile
  | Some(None) => {...tile, orphan: true}
  | Some(Some(item)) =>
    switch tile.link {
    | Nothing => tile
    | Beside({dy}) => {...tile, y: item.rect.y +. dy, orphan: false}
    | At({edge, dx, dy}) =>
      let old = before->Option.flatMap(before => find(before, item.id))
      let (edge, x, _) = Coordinate.settle(item, edge, ~before=?old)
      let link = At({item: item.id, edge, dx, dy})
      {...tile, link, x: x +. dx, y: item.rect.y +. dy, orphan: false}
    }
  }
}

/** The ink after a new layout. `before` is the layout that it was last
 located in. The last mark does not move: it is forgotten. */
let locate = (layout: layout, ink: ink, ~before=?): ink => {
  strokes: Locate.locate(layout, ink.strokes, ~before?),
  tiles: ink.tiles->Array.map(tile => move(layout, tile, ~before?)),
  mark: None,
}

/** All the ink as located strokes, for `Draw.draw`. */
let strokes = (ink: ink): array<stroke> =>
  [
    ...ink.strokes,
    ...ink.tiles->Array.flatMap(tile =>
      tile.shapes->Array.map(({id, pen, points}): stroke => {
        id,
        gesture: pen,
        anchor: Free,
        cut: false,
        points,
        location: {x: tile.x, y: tile.y, stretch: 1., orphan: tile.orphan},
      })
    ),
  ]

/** The stroke closest to a point of the plane, within the reach. */
let hit = (ink: ink, p: point, ~reach) => {
  let (found, _) = strokes(ink)->Array.reduce((None, reach), ((found, least), stroke) => {
    let {x, y, stretch} = stroke.location
    let points = stroke.points->Array.map((q): point => {x: x +. q.x *. stretch, y: y +. q.y})
    let gap =
      dense(points)->Array.reduce(Float.Constants.positiveInfinity, (least, q) =>
        Math.min(least, Math.hypot(q.x -. p.x, q.y -. p.y))
      )
    gap < least ? (Some(stroke), gap) : (found, least)
  })
  found
}

/** `tile id follows item x y width height`, `beside item` in the margin, or
 `free`. */
let text = (tile: tile) => {
  let {x, y, width, height} = boxOf(tile)
  let link = switch tile.link {
  | Nothing => "free"
  | At({item, edge}) => `follows ${item} ${Notation.edge(edge)}`
  | Beside({item}) => `beside ${item}`
  }
  let box = [x, y, width, height]->Array.map(Notation.number)->Array.join(" ")
  `tile ${tile.id} ${link} ${box}${tile.orphan ? " orphan" : ""}`
}
