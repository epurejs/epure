// The one face of the surface for the pen: the items of the host, and the
// tiles of the ink. Each act reads only what is near its stroke, and answers
// a patch of what it changed. Undo puts the patch back with `swap`.

include Model

type t = Tiles.t
type patch = Tiles.patch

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
let lay: (t, change) => patch = Tiles.lay

/** The lift: the follow tiles cut the stroke, and the rest goes to a made
 tile. A stroke of one part keeps its id. `zoom` is the zoom at the lift. With
 `whole`, the stroke is never cut: paint. */
let write: (t, pen, ~zoom: float=?, ~whole: bool=?) => (array<part>, patch) = Tiles.write

/** Strokes that moved are written again, in place of the strokes `gone`. */
let again: (
  t,
  array<pen>,
  ~gone: array<string>,
  ~zoom: float=?,
  ~whole: string => bool=?,
) => (array<array<part>>, patch) = Tiles.again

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
let split: (t, array<(string, array<(string, array<point>)>)>) => patch = Tiles.split

let remove: (t, array<string>) => patch = Tiles.remove

/** Puts a patch back, and answers the patch that undoes it. */
let swap: (t, patch) => patch = Tiles.swap

/** Two patches, one after the other, as one. */
let joined: (patch, patch) => patch = Tiles.joined

/** All the ink goes. The items stay. */
let clears: t => unit = Tiles.clears

/** Where a stroke is now: none for a stroke with no tile. */
let shown: (t, string) => option<place> = Tiles.shown
