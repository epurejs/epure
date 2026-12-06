// The map of an item: an edge of a stroke holds to a stop by its key, and
// to a share of the room from that stop to the next.

open Model

let stops = (item: item): array<stop> =>
  switch item.map {
  | Some(stops) if Array.length(stops) >= 2 => stops
  | _ => [{key: "start", x: 0.}, {key: "end", x: item.rect.width}]
  }

/** The two stops that hold an edge on the stop at `index`: that stop and the
 next one, or, after the last stop, the two last stops, so that a part in a
 margin keeps a share. */
let pair = (stops: array<stop>, index) => {
  let n = Array.length(stops)
  let (a, b) = index < n - 1 ? (index, index + 1) : (n - 2, n - 1)
  (stops->Array.getUnsafe(a), stops->Array.getUnsafe(b))
}

/** The room after the stop at `index`: its share is of this room. */
let room = (stops: array<stop>, index) => {
  let (a, b) = pair(stops, index)
  b.x -. a.x
}

/** The edge at a plane `x` in this item. Before the first stop, the share is
 negative. */
let edge = (item: item, x): edge => {
  let stops = stops(item)
  let at = x -. item.rect.x
  let index = ref(0)
  stops->Array.forEachWithIndex((stop, i) =>
    if stop.x <= at {
      index := i
    }
  )
  let stop = stops->Array.getUnsafe(index.contents)
  let room = room(stops, index.contents)
  {
    stop: stop.key,
    share: room > 0. ? (at -. stop.x) /. room : 0.,
    last: at,
  }
}

/** An edge whose stops changed, from the item before: in that item, its
 last place gets the kept stop at or before it, and its share of the room
 to the next kept stop. A kept stop is one that this item still has. The
 share then gives its place in this item, from the item's left edge. */
let rekey = (before: item, item: item, given: edge) => {
  let now = stops(item)
  let x = key => now->Array.find(stop => stop.key == key)->Option.map(stop => stop.x)
  let kept = stops(before)->Array.filter(stop => x(stop.key) != None)
  if Array.length(kept) < 2 {
    given.last
  } else {
    let index = ref(0)
    kept->Array.forEachWithIndex((stop, i) =>
      if stop.x <= given.last {
        index := i
      }
    )
    let (a, b) = pair(kept, index.contents)
    let share = b.x > a.x ? (given.last -. a.x) /. (b.x -. a.x) : 0.
    let (a, b) = (x(a.key)->Option.getOr(0.), x(b.key)->Option.getOr(0.))
    a +. share *. (b -. a)
  }
}

/** The keys of the two stops that hold an edge on `key`, in these stops. */
let keys = (stops: array<stop>, key) =>
  switch stops->Array.findIndex(stop => stop.key == key) {
  | -1 => None
  | index =>
    let (a, b) = pair(stops, index)
    Some((a.key, b.key))
  }

/** The edge in this item as laid now, and its plane `x`. An edge holds on
 two stops: its stop and the next one. When one of them is gone, or
 another stop came between them, the edge takes a new stop. With the item
 `before`, the item as the stroke was last located in, the new stop and
 share come from its last place in that item: the stroke does not move at
 the change, then this item moves it. With no item before, only a gone
 stop is seen, and the edge stays at its last place. The new edge is inside
 the item. `moved` tells that the edge has a new stop. */
let settle = (item: item, given: edge, ~before: option<item>=?) => {
  let old = before->Option.map(before => keys(stops(before), given.stop))
  let stops = stops(item)
  let now = keys(stops, given.stop)
  let changed = switch old {
  | Some(old) => now != old
  | None => now == None
  }
  if changed {
    let at = switch before {
    | Some(before) => rekey(before, item, given)
    | None => given.last
    }
    let edge = edge(item, item.rect.x +. Math.max(0., Math.min(at, item.rect.width)))
    (edge, item.rect.x +. edge.last, true)
  } else {
    let index = stops->Array.findIndex(stop => stop.key == given.stop)
    let at = (stops->Array.getUnsafe(index)).x +. given.share *. room(stops, index)
    ({...given, last: at}, item.rect.x +. at, false)
  }
}
