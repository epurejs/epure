// The strokes in their order, and what changed. Each stroke has a rank: the
// newest is the highest. The pieces that the eraser leaves keep the rank of
// their stroke, and so do the parts of a stroke that an item cuts. A change
// replaces the strokes of one rank, so an act and its undo touch only their
// own strokes. The host can still give a whole new list.

module Log = EpureSurface.Log

/** The strokes of one rank, before and after. */
type change<'a> = {rank: float, before: array<'a>, after: array<'a>}

type t<'a> = {
  /** The list changes in place. The pad gets frozen copies: a copy of a
   * frozen array is 30 times slower, so this one is never frozen. */
  mutable list: array<'a>,
  ranks: Map.t<'a, float>,
  ids: Map.t<string, 'a>,
  idOf: 'a => string,
  mutable next: float,
  log: Log.t<change<'a>>,
}

let make = (~idOf): t<'a> => {
  list: [],
  ranks: Map.make(),
  ids: Map.make(),
  idOf,
  next: 0.,
  log: Log.make(),
}

@val external freeze: 'a => 'a = "Object.freeze"

let rankOf = (pile: t<'a>, stroke) => pile.ranks->Map.get(stroke)

let find = (pile: t<'a>, id) => pile.ids->Map.get(id)

/** The place in the list of the first stroke at this rank or above. */
let placeOf = (pile: t<'a>, list: array<'a>, rank) => {
  let low = ref(0)
  let high = ref(list->Array.length)
  while low.contents < high.contents {
    let middle = (low.contents + high.contents) / 2
    if pile.ranks->Map.get(list->Array.getUnsafe(middle))->Option.getOr(0.) < rank {
      low := middle + 1
    } else {
      high := middle
    }
  }
  low.contents
}

/** The strokes of a rank. */
let at = (pile: t<'a>, rank) => {
  let first = placeOf(pile, pile.list, rank)
  let last = ref(first)
  while (
    pile.list->Array.get(last.contents)->Option.flatMap(stroke => pile.ranks->Map.get(stroke)) == Some(rank)
  ) {
    last := last.contents + 1
  }
  pile.list->Array.slice(~start=first, ~end=last.contents)
}

let forgets = (pile: t<'a>, stroke) => {
  ignore(pile.ranks->Map.delete(stroke))
  let id = pile.idOf(stroke)
  if pile.ids->Map.get(id) === Some(stroke) {
    ignore(pile.ids->Map.delete(id))
  }
}

let learns = (pile: t<'a>, stroke, rank) => {
  pile.ranks->Map.set(stroke, rank)
  pile.ids->Map.set(pile.idOf(stroke), stroke)
}

/** Puts the changes into a list that the pile made. The other strokes of the
 * list are not read. */
let puts = (pile: t<'a>, list: array<'a>, changes: array<change<'a>>) =>
  changes->Array.forEach(({rank, before, after}) => {
    let place = placeOf(pile, list, rank)
    before->Array.forEach(stroke => forgets(pile, stroke))
    after->Array.forEach(stroke => learns(pile, stroke, rank))
    if before->Array.length == after->Array.length {
      after->Array.forEachWithIndex((stroke, index) => list->Array.setUnsafe(place + index, stroke))
    } else if place == list->Array.length {
      after->Array.forEach(stroke => list->Array.push(stroke))
    } else {
      list->Array.splice(~start=place, ~remove=before->Array.length, ~insert=after)
    }
  })

/** Does the changes. */
let changes = (pile: t<'a>, changes: array<change<'a>>) => {
  puts(pile, pile.list, changes)
  changes->Array.forEach(change => pile.log->Log.adds(change))
}

/** The list for the pad. */
let frozen = (pile: t<'a>) => freeze(pile.list->Array.copy)

/** The change that lays strokes on top. */
let onTop = (pile: t<'a>, after) => {
  let rank = pile.next
  pile.next = rank +. 1.
  {rank, before: [], after}
}

/** The changes that give each of these strokes what `by` makes of it. A
 * stroke that stays the same makes no change. */
let replacing = (pile: t<'a>, strokes: array<'a>, by: 'a => array<'a>) => {
  let ranks = Map.make()
  strokes->Array.forEach(stroke =>
    rankOf(pile, stroke)->Option.forEach(rank =>
      switch by(stroke) {
      | [one] if one === stroke => ()
      | after =>
        switch ranks->Map.get(rank) {
        | Some(made) => made->Map.set(stroke, after)
        | None => ranks->Map.set(rank, Map.fromArray([(stroke, after)]))
        }
      }
    )
  )
  ranks
  ->Map.entries
  ->Array.fromIterator
  ->Array.map(((rank, made)) => {
    let before = at(pile, rank)
    {rank, before, after: before->Array.flatMap(stroke => made->Map.get(stroke)->Option.getOr([stroke]))}
  })
}

let reversed = (changes: array<change<'a>>) =>
  changes->Array.toReversed->Array.map(({rank, before, after}) => {rank, before: after, after: before})

/** Two lists of changes, one after the other, as one change for each rank. */
let joined = (first: array<change<'a>>, second: array<change<'a>>) => {
  let ranks = Map.make()
  [...first, ...second]->Array.forEach(change =>
    ranks->Map.set(
      change.rank,
      ranks->Map.get(change.rank)->Option.mapOr(change, (one: change<'a>) => {...change, before: one.before}),
    )
  )
  ranks->Map.values->Array.fromIterator
}

/** Two ranks nearer than this leave no room for a stroke between them. */
let tight = 1. /. 32.

/** Takes a list that the host made. A stroke that was in the pile keeps its
 * rank, and a new one gets a rank between its neighbors. */
let adopts = (pile: t<'a>, list: array<'a>) => {
  let known = list->Array.map(stroke => rankOf(pile, stroke))
  let ranks = []
  let last = ref(-1.)
  let waiting = ref(0)
  let fits = ref(true)
  let fills = next => {
    let step = (next -. last.contents) /. Int.toFloat(waiting.contents + 1)
    if waiting.contents > 0 && step < tight {
      fits := false
    }
    for index in 1 to waiting.contents {
      ranks->Array.push(last.contents +. step *. Int.toFloat(index))
    }
    waiting := 0
  }
  known->Array.forEach(rank =>
    switch rank {
    | Some(rank) if rank >= last.contents => {
        fills(rank)
        ranks->Array.push(rank)
        last := rank
      }
    | Some(_) => {
        fits := false
        waiting := waiting.contents + 1
      }
    | None => waiting := waiting.contents + 1
    }
  )
  let top = Math.max(pile.next, last.contents +. 1.)
  for index in 0 to waiting.contents - 1 {
    ranks->Array.push(top +. Int.toFloat(index))
  }
  pile.next = fits.contents ? top +. Int.toFloat(waiting.contents) : Int.toFloat(list->Array.length)
  pile.ranks->Map.clear
  pile.ids->Map.clear
  list->Array.forEachWithIndex((stroke, index) =>
    learns(pile, stroke, fits.contents ? ranks->Array.getUnsafe(index) : Int.toFloat(index))
  )
  pile.list = list
  pile.log->Log.resets
}

/** What a reader must look at since its last read: each stroke that came or
 * went, or none when it must read the whole list. */
let touched = (pile: t<'a>, ~since) =>
  pile.log
  ->Log.news(~since)
  ->Option.map(changes => {
    let strokes = Set.make()
    changes->Array.forEach(({before, after}) => {
      before->Array.forEach(stroke => strokes->Set.add(stroke))
      after->Array.forEach(stroke => strokes->Set.add(stroke))
    })
    strokes
  })

let count = (pile: t<'a>) => Log.count(pile.log)
