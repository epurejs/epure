// The one face of the surface for the pen: the items of the host, the tiles of
// the ink, and the layers of paint. Each act reads only what is near its
// stroke, and answers a patch of what it changed. Undo puts the patch back with
// `swap`, whatever brush made it.
//
// A brush begins a line, and goes along it. At the lift, the vector pen writes
// its stroke (`write`), and a brush that paints ends its line (`ends`).

include Model

type t = Tiles.t

/** What an act changed, as it was: the ink tiles, and the paint of the layers
 * by their names, in the order of the acts. */
type patch = {tiles: option<Tiles.patch>, paints: array<(string, Paint.change)>}

type layer = Paint.layer
type brush<'start, 'point> = Paint.brush<'start, 'point>

let ofTiles = (patch): patch => {tiles: Some(patch), paints: []}

/** A stroke as the hand wrote it, with its times in seconds. */
type pen = Tiles.pen = {id: string, points: array<point>, down: float, up: float}

/** A part of a stroke, in one tile. `from` and `to` are places in its
 points: 12.4 is after the point 12, at 0.4 of the way to the point 13. */
type part = Tiles.part = {id: string, from: float, to: float, tile: string}

/** Items that came or changed, and the ids of the items that went. */
type change = Tiles.change = {set: array<item>, removed: array<string>}

/** Where a stroke is now: a point `p` as it was written is at
 (p.x * stretch + x, p.y + y). */
type place = Tiles.place = {x: float, y: float, stretch: float}

let make: (~tune: Tiles.tune=?) => t = Tiles.make

/** The host's items changed. Their tiles follow. */
let lay = (surface: t, change: change): patch => ofTiles(Tiles.lay(surface, change))

/** The lift: the follow tiles cut the stroke, and the rest goes to a made
 tile. A stroke of one part keeps its id. `zoom` is the zoom at the lift. With
 `whole`, the stroke is never cut: paint. */
let write = (surface: t, pen: pen, ~zoom=?, ~whole=?): (array<part>, patch) => {
  let (parts, patch) = Tiles.write(surface, pen, ~zoom?, ~whole?)
  (parts, ofTiles(patch))
}

/** Strokes that moved are written again, in place of the strokes `gone`. */
let again = (surface: t, pens: array<pen>, ~gone, ~zoom=?, ~whole=?): (array<array<part>>, patch) => {
  let (parts, patch) = Tiles.again(surface, pens, ~gone, ~zoom?, ~whole?)
  (parts, ofTiles(patch))
}

/** What `read` finds after the same act as `again`. The ink does not change. */
let preview: (
  t,
  array<pen>,
  ~gone: array<string>,
  ~zoom: float=?,
  ~whole: string => bool=?,
  array<array<part>> => 'a,
) => 'a = Tiles.preview

/** The eraser cut strokes into pieces: each piece stays in its tile. */
let split = (surface: t, strokes): patch => ofTiles(Tiles.split(surface, strokes))

let remove = (surface: t, ids): patch => ofTiles(Tiles.remove(surface, ids))

/** Puts a patch back, and answers the patch that undoes it. */
let swap = (surface: t, {tiles, paints}: patch): patch => {
  tiles: tiles->Option.map(patch => Tiles.swap(surface, patch)),
  paints: paints->Array.toReversed->Array.map(((name, change)) => (name, change.swaps())),
}

/** Two patches, one after the other, as one. */
let joined = (first: patch, second: patch): patch => {
  tiles: switch (first.tiles, second.tiles) {
  | (Some(a), Some(b)) => Some(Tiles.joined(a, b))
  | (None, tiles) | (tiles, None) => tiles
  },
  paints: [...first.paints, ...second.paints],
}

let join = (first: option<patch>, second: option<patch>) =>
  switch (first, second) {
  | (Some(a), Some(b)) => Some(joined(a, b))
  | (None, patch) | (patch, None) => patch
  }

let ofPaints = paints => paints == [] ? None : Some({tiles: None, paints})

/** What the layers changed since the line, or the eraser, began: none when
 * nothing changed. */
let ends = (surface: t): option<patch> =>
  surface.paints->Array.filterMap(layer => layer.ends()->Option.map(change => (layer.name, change)))->ofPaints

/** The line in hand goes, and its paint with it. */
let takesBack = (surface: t) => surface->ends->Option.forEach(patch => ignore(surface->swap(patch)))

/** The eraser wipes every layer from a point to another one, in a band of this
 * width. `ends` then answers what it changed. */
let wipes = (surface: t, a: point, b: point, ~width) =>
  surface.paints->Array.forEach(layer => layer.wipes(a, b, ~width))

/** All the paint of a layer goes. */
let clearsPaint = (surface: t, name): option<patch> =>
  surface.paints
  ->Array.filter(layer => layer.name == name)
  ->Array.filterMap(layer => layer.clears()->Option.map(change => (name, change)))
  ->ofPaints

/** The bytes that a patch keeps of a layer. */
let bytes = (patch: option<patch>, name) =>
  patch->Option.mapOr(0., patch =>
    patch.paints->Array.reduce(0., (sum, (own, change)) => own == name ? sum +. change.bytes() : sum)
  )

/** The patch changed this layer. */
let changed = (patch: option<patch>, name) =>
  patch->Option.mapOr(false, patch => patch.paints->Array.some(((own, _)) => own == name))

/** The patch without what it keeps of a layer. */
let sheds = (patch: option<patch>, name) =>
  patch->Option.flatMap(({tiles, paints}) => {
    let paints = paints->Array.filter(((own, _)) => own != name)
    tiles == None && paints == [] ? None : Some({tiles, paints})
  })

/** All the ink and all the paint go. The items stay. */
let clears = (surface: t) => {
  Tiles.clears(surface)
  surface.paints->Array.forEach(layer => {
    ignore(layer.ends())
    ignore(layer.clears())
  })
}

/** Where a stroke is now: none for a stroke with no tile. */
let shown: (t, string) => option<place> = Tiles.shown
