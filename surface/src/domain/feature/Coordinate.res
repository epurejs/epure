// The map of an item: an edge of a stroke holds to a stop by its key, and
// to a share of the room from that stop to the next.

open Model

let stops = (item: item): array<stop> =>
  switch item.map {
  | Some(stops) if Array.length(stops) >= 2 => stops
  | _ => [{key: "start", x: 0.}, {key: "end", x: item.rect.width}]
  }

/** The room after the stop at `index`: to the next stop, or, after the last
 stop, the room before it, so that a part in a margin keeps a share. */
let room = (stops: array<stop>, index) => {
  let n = Array.length(stops)
  let (a, b) = index < n - 1 ? (index, index + 1) : (n - 2, n - 1)
  (stops->Array.getUnsafe(b)).x -. (stops->Array.getUnsafe(a)).x
}

/** The key of the stop after the one at `index`; the last stop is its own. */
let following = (stops: array<stop>, index) =>
  (stops->Array.getUnsafe(Math.Int.min(index + 1, Array.length(stops) - 1))).key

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
    next: following(stops, index.contents),
    last: at,
  }
}

/** The edge in this item as laid now, and its plane `x`. An edge whose stop
 is gone goes to the stop that followed it, at share 0: that stop stands
 where the gone one stood. If that one is gone too, the edge goes to its
 last place, inside the item. `moved` tells that the edge has a new stop. */
let settle = (item: item, given: edge) => {
  let stops = stops(item)
  let find = key => stops->Array.findIndex(stop => stop.key == key)
  let (edge, moved) = switch (find(given.stop), find(given.next)) {
  | (-1, -1) => (
      edge(item, item.rect.x +. Math.max(0., Math.min(given.last, item.rect.width))),
      true,
    )
  | (-1, _) => ({...given, stop: given.next, share: 0.}, true)
  | _ => (given, false)
  }
  let index = find(edge.stop)
  let at = (stops->Array.getUnsafe(index)).x +. edge.share *. room(stops, index)
  ({...edge, next: following(stops, index), last: at}, item.rect.x +. at, moved)
}
