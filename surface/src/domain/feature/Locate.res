// Stage 2: a stroke and a layout give a location.

open Model

let still: location = {x: 0., y: 0., stretch: 1., orphan: false}

/** Below this, the two edges of a stretching stroke meet: it is held. */
let meeting = 0.5

/** The center of a held stroke of this width at `x`, moved inside the item. */
let inside = (item: item, x, width) => {
  let low = item.rect.x +. width /. 2.
  let high = item.rect.x +. item.rect.width -. width /. 2.
  low > high ? item.rect.x +. item.rect.width /. 2. : Math.max(low, Math.min(x, high))
}

/** A held stroke on the end of its item: its edge went there when its own
 stop and the ones after it were deleted. It stays inside, against the end. */
let atEnd = (edge: edge) => edge.stop == "end" && edge.share == 0.

/** A held stroke in this layout: centered at its edge, at its stretch. When
 its stop is gone, its edge takes a new stop from the item `before`; at the
 end of the item, or at its new stop, the stroke is kept inside the item,
 so that the ink never leaves its item because a stop was deleted. */
let hold = (stroke: stroke, found: item, at: edge, stretch, ~before=?) => {
  let width = Geometry.bounds(stroke.points).width *. stretch
  let (at, x, moved) = Coordinate.settle(found, at, ~before?)
  let (at, x) = if moved && !atEnd(at) && inside(found, x, width) != x {
    let (at, x, _) = Coordinate.settle(found, Coordinate.edge(found, inside(found, x, width)))
    (at, x)
  } else {
    (at, x)
  }
  let x = atEnd(at) ? inside(found, x, width) : x
  {
    ...stroke,
    anchor: Held({item: found.id, at, stretch}),
    location: {x: x -. width /. 2., y: found.rect.y, stretch, orphan: false},
  }
}

/** A stroke narrower than this share of its item does not stretch. */
let narrow = 0.15

/** The stroke in this layout: its location, and its edges as they are now.
 A stroke always moves with its item. `before` is the layout that the
 stroke was last located in: an edge whose stops changed takes its new stop
 there. A stroke stretches from its left edge to its right one only when it
 is wider than the `narrow` share of its item, or from a cut. A narrower
 stroke keeps its width, at its center edge, and its anchor does not
 change. An item at its size of the lift puts the edges at their width
 of the lift, so there a narrow stroke and a wide one are the same. When
 the two edges of a stretching stroke meet, it is held there, at its last
 width, never mirrored. */
let place = (layout: layout, stroke: stroke, ~before: option<layout>=?): stroke => {
  let find = item => layout->Array.find(found => found.id == item)
  let old = item => before->Option.flatMap(Array.find(_, found => found.id == item))
  let orphan = {...stroke, location: {...stroke.location, orphan: true}}
  switch stroke.anchor {
  | Free => {...stroke, location: still}
  | Held({item, at, stretch}) =>
    switch find(item) {
    | None => orphan
    | Some(found) => hold(stroke, found, at, stretch, ~before=?old(item))
    }
  | Item({item, left, right, center}) =>
    switch find(item) {
    | None => orphan
    | Some(found) =>
      let (left, a, _) = Coordinate.settle(found, left, ~before=?old(item))
      let (right, b, _) = Coordinate.settle(found, right, ~before=?old(item))
      let (center, c, _) = Coordinate.settle(found, center, ~before=?old(item))
      let width = Geometry.bounds(stroke.points).width
      if width == 0. {
        let location = {x: a, y: found.rect.y, stretch: 1., orphan: false}
        {...stroke, anchor: Item({item, left, right, center}), location}
      } else if !stroke.cut && width < found.rect.width *. narrow {
        let x = inside(found, c, width) -. width /. 2.
        let location = {x, y: found.rect.y, stretch: 1., orphan: false}
        {...stroke, anchor: Item({item, left, right, center}), location}
      } else if b -. a < meeting {
        let stretch = stroke.location.stretch > 0. ? stroke.location.stretch : 1.
        let at = atEnd(right)
          ? right
          : Coordinate.edge(found, inside(found, (a +. b) /. 2., width *. stretch))
        hold(stroke, found, at, stretch)
      } else {
        let location = {x: a, y: found.rect.y, stretch: (b -. a) /. width, orphan: false}
        {...stroke, anchor: Item({item, left, right, center}), location}
      }
    }
  }
}

let locate = (layout: layout, strokes: array<stroke>, ~before=?) =>
  strokes->Array.map(stroke => place(layout, stroke, ~before?))

let box = (stroke: stroke): rect => {
  let {x, y, stretch} = stroke.location
  let shape = Geometry.bounds(stroke.points)
  {
    x: x +. shape.x *. stretch,
    y: y +. shape.y,
    width: shape.width *. stretch,
    height: shape.height,
  }
}
