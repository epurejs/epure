// Finds the strokes in a zone, in two levels. The top tree holds the strokes
// with no tile, and one box for each tile. A tile has a tree of its own, in
// its own coordinates. So a tile that moves changes one box of the top tree,
// however many strokes it holds.

type box = Shape.bounds

type entry<'a> = One('a) | Tile(string)

type tile<'a> = {
  tree: Rtree.t<'a>,
  mutable count: int,
  entry: entry<'a>,
  /** The tile's box in the top tree. */
  mutable box: box,
}

type home<'a> = {box: box, tile: option<string>, entry: entry<'a>}

type t<'a> = {top: Rtree.t<entry<'a>>, tiles: Map.t<string, tile<'a>>, homes: Map.t<'a, home<'a>>}

let make = (): t<'a> => {top: Rtree.make(), tiles: Map.make(), homes: Map.make()}

let moved = (box: box, at: Shape.spot): box => {
  left: box.left +. at.x,
  top: box.top +. at.y,
  right: box.right +. at.x,
  bottom: box.bottom +. at.y,
}

/** The tile is at this place now: one box changes. */
let moves = (index: t<'a>, id, ~at: Shape.spot) =>
  index.tiles
  ->Map.get(id)
  ->Option.forEach(tile => {
    let box = moved(tile.tree.root.bounds, at)
    if box != tile.box {
      Rtree.remove(index.top, tile.box, tile.entry)
      Rtree.insert(index.top, box, tile.entry)
      tile.box = box
    }
  })

let removes = (index: t<'a>, value: 'a, ~placeOf: string => Shape.spot) =>
  index.homes
  ->Map.get(value)
  ->Option.forEach(({box, tile, entry}) => {
    ignore(index.homes->Map.delete(value))
    switch tile {
    | None => Rtree.remove(index.top, box, entry)
    | Some(id) =>
      index.tiles
      ->Map.get(id)
      ->Option.forEach(tile => {
        Rtree.remove(tile.tree, box, value)
        tile.count = tile.count - 1
        if tile.count == 0 {
          Rtree.remove(index.top, tile.box, tile.entry)
          ignore(index.tiles->Map.delete(id))
        } else {
          moves(index, id, ~at=placeOf(id))
        }
      })
    }
  })

/** A value with its box: on the pad, or in the coordinates of its tile. */
let adds = (index: t<'a>, value: 'a, box: box, ~tile: option<string>=?, ~placeOf: string => Shape.spot) => {
  removes(index, value, ~placeOf)
  let entry = One(value)
  index.homes->Map.set(value, {box, tile, entry})
  switch tile {
  | None => Rtree.insert(index.top, box, entry)
  | Some(id) =>
    switch index.tiles->Map.get(id) {
    | Some(tile) => {
        Rtree.insert(tile.tree, box, value)
        tile.count = tile.count + 1
        moves(index, id, ~at=placeOf(id))
      }
    | None => {
        let tree = Rtree.make()
        Rtree.insert(tree, box, value)
        let entry = Tile(id)
        let box = moved(box, placeOf(id))
        index.tiles->Map.set(id, {tree, count: 1, entry, box})
        Rtree.insert(index.top, box, entry)
      }
    }
  }
}

/** The values whose boxes touch a zone of the pad. */
let search = (index: t<'a>, zone: box, ~placeOf: string => Shape.spot) =>
  Rtree.search(index.top, zone)->Array.flatMap(entry =>
    switch entry {
    | One(value) => [value]
    | Tile(id) =>
      let at = placeOf(id)
      index.tiles
      ->Map.get(id)
      ->Option.mapOr([], tile => Rtree.search(tile.tree, moved(zone, {x: -.at.x, y: -.at.y})))
    }
  )
