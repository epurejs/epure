// Stage 1: at the lift, a gesture and a layout give strokes.

open Model

/** The index of the item nearest to a point, and its distance. The first
 item wins a tie, so a point on a shared edge goes to the earlier item. */
let nearest = (layout: layout, p: point) => {
  let best = ref(0)
  let gap = ref(Float.Constants.positiveInfinity)
  layout->Array.forEachWithIndex((item, index) => {
    let d = Geometry.distance(p, item.rect)
    if d < gap.contents {
      best := index
      gap := d
    }
  })
  (best.contents, gap.contents)
}

let owner = (layout, p) => {
  let (index, _) = nearest(layout, p)
  index
}

let between = (a: point, b: point, t): point => {
  x: a.x +. (b.x -. a.x) *. t,
  y: a.y +. (b.y -. a.y) *. t,
}

/** From `a` toward `b`, where the nearest item stops being `from`: the
 point just past the change, and its item. The same point ends one stroke
 and starts the next, so the two strokes meet. On an item edge it is the
 edge; in a margin it is where the nearest item changes. */
let change = (layout, a, b, from) => {
  let low = ref(0.)
  let high = ref(1.)
  for _ in 1 to 40 {
    let middle = (low.contents +. high.contents) /. 2.
    if owner(layout, between(a, b, middle)) == from {
      low := middle
    } else {
      high := middle
    }
  }
  let p = between(a, b, high.contents)
  (p, owner(layout, p))
}

/** The passages of a gesture: each is an item and the plane points in it. A
 gesture that leaves an item and comes back makes two passages. */
let passages = (layout, points: array<point>) => {
  let done = []
  let first = points->Array.getUnsafe(0)
  let current = ref(owner(layout, first))
  let run = ref([first])
  points->Array.forEachWithIndex((q, index) =>
    if index > 0 {
      let target = owner(layout, q)
      let from = ref(points->Array.getUnsafe(index - 1))
      while current.contents != target {
        let (p, next) = change(layout, from.contents, q, current.contents)

        // A point on a shared edge is already the end of this passage.
        if p != run.contents->Array.getUnsafe(Array.length(run.contents) - 1) {
          run.contents->Array.push(p)
        }
        done->Array.push((current.contents, run.contents))
        current := next
        run := [p]
        from := p
      }
      run.contents->Array.push(q)
    }
  )
  done->Array.push((current.contents, run.contents))
  done
}

/** A gesture farther from all content than the height of the nearest item is free. */
let far = (layout: layout, points: array<point>) => {
  let (index, gap) = points->Array.reduce((0, Float.Constants.positiveInfinity), (
    (closestIndex, closestGap),
    p,
  ) => {
    let (index, gap) = nearest(layout, p)
    gap < closestGap ? (index, gap) : (closestIndex, closestGap)
  })
  gap > (layout->Array.getUnsafe(index)).rect.height
}

/** The stroke of one passage through an item. A stroke narrower than the
 `narrow` share of its item, and not from a cut, is held at its center: it
 moves with its item and does not stretch. Any other stroke stretches
 between its edges. */
let held = (item: item, ~id, ~gesture, ~cut, ~narrow, points: array<point>): stroke => {
  let shape = Geometry.bounds(points)
  let anchor = if !cut && shape.width < item.rect.width *. narrow {
    Held({item: item.id, at: Coordinate.edge(item, shape.x +. shape.width /. 2.), stretch: 1.})
  } else {
    Item({
      item: item.id,
      left: Coordinate.edge(item, shape.x),
      right: Coordinate.edge(item, shape.x +. shape.width),
    })
  }
  {
    id,
    gesture,
    cut,
    anchor,
    points: points->Array.map((p): point => {x: p.x -. shape.x, y: p.y -. item.rect.y}),
    location: Locate.still,
  }
}

let lift = (layout: layout, gesture: gesture, ~narrow=0.25): array<stroke> =>
  if gesture.points->Array.length == 0 {
    []
  } else if layout->Array.length == 0 || far(layout, gesture.points) {
    [
      {
        id: gesture.id,
        gesture: gesture.id,
        anchor: Free,
        cut: false,
        points: gesture.points,
        location: Locate.still,
      },
    ]
  } else {
    let found = passages(layout, gesture.points)
    let cut = found->Array.length > 1
    found->Array.mapWithIndex(((index, points), n) => {
      let id = cut ? `${gesture.id}/${Int.toString(n + 1)}` : gesture.id
      let stroke = held(layout->Array.getUnsafe(index), ~id, ~gesture=gesture.id, ~cut, ~narrow, points)
      Locate.place(layout, stroke)
    })
  }
