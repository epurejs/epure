// A picture of the drawing that a pan or a zoom carries along (Anna, 2026-12-30). Lines
// that mix and cross cost a copy each, too slow for a frame on the iPad: the view then moves
// a picture, a little soft in a zoom, and the drawing comes back sharp when the view rests.

module Placed = EpureSurface.Placed
module View = EpureSurface.View

/** A frame is worth a picture from this weight: a lighter drawing is drawn at each frame,
 * and stays sharp. */
let heavy = 12.

/** The weight of a drawing: its lines that mix with the copies for them, by the share of
 * the screen that it covers. A tiny drawing far out is light, whatever its lines; a copy
 * has a small cost of its own. */
let weightOf = (cost, ~share) => Int.toFloat(cost) *. (share +. 0.02)

/** The view rests after this time with no move, in ms. */
let rest = 150

/** The part of the screen that a picture can leave bare. Past it, the drawing is drawn again. */
let mostBare = 0.25

/** A picture grows or shrinks by this much at most. */
let mostZoom = 2.

/** What a drawing costs to mix: its lines that mix and the copies of what is under them. */
let costOf = (runs: array<Ribbons.run>) =>
  runs->Array.reduce(0, (sum, run) =>
    switch run {
    | Plain(_) => sum
    | Mixed({lines}) => sum + lines->Array.length + 1
    }
  )

/** Where a screen lies in a picture, in shares of its width and height from its bottom
 * left corner: the corner of the screen, then its sides to the right and up. */
type place = {start: (float, float), right: (float, float), up: (float, float)}

/** The place of a screen of `w` by `h` pixels in a picture of `size`. It never
 * rounds to a pixel: a small drawing then jumped at each step of a slow pan (Anna, 2026-12-30). */
let placeOf = (~from: Placed.frame, ~to: Placed.frame, ~size=?, ~w: float, ~h: float): place => {
  let (wide, high) = size->Option.getOr((w, h))
  let (from, to) = (Placed.viewOf(from), Placed.viewOf(to))
  let shares = (x, y) => {
    let {x, y} = View.toScreen(from, View.toPad(to, {x, y}))
    (x /. wide, 1. -. y /. high)
  }
  let (x, y) = shares(0., h)
  let (rx, ry) = shares(w, h)
  let (ux, uy) = shares(0., 0.)
  {start: (x, y), right: (rx -. x, ry -. y), up: (ux -. x, uy -. y)}
}

/** The part of the screen that the picture does not reach, from 0 to 1: a count of the
 * middles of 16 by 16 cells. */
let bareOf = ({start: (x, y), right: (rx, ry), up: (ux, uy)}: place) => {
  let cells = 16
  let bare = ref(0)
  for row in 0 to cells - 1 {
    for column in 0 to cells - 1 {
      let across = (Int.toFloat(column) +. 0.5) /. Int.toFloat(cells)
      let above = (Int.toFloat(row) +. 0.5) /. Int.toFloat(cells)
      let u = x +. rx *. across +. ux *. above
      let v = y +. ry *. across +. uy *. above
      if u < 0. || u > 1. || v < 0. || v > 1. {
        bare := bare.contents + 1
      }
    }
  }
  Int.toFloat(bare.contents) /. Int.toFloat(cells * cells)
}

let zoomsTo = (~from: Placed.frame, ~to: Placed.frame, ~most) => {
  let zoom = to.k /. from.k
  zoom <= most && zoom >= 1. /. most
}

/** A picture of one view can stand for another. A `whole` one holds all the drawing: past
 * its edges there is nothing to show. */
let serves = (~from: Placed.frame, ~to: Placed.frame, ~size=?, ~whole=false, ~w, ~h) =>
  zoomsTo(~from, ~to, ~most=mostZoom) && (whole || bareOf(placeOf(~from, ~to, ~size?, ~w, ~h)) <= mostBare)

// The ring (Anna, 2026-12-30: "add a ring around to keep some margin so it does not blink
// so much"). A second picture holds the screen and a quarter of it more on each side. It is
// drawn in parts, one in each frame, so no frame waits for all of it, and a part is
// smaller than the canvas: a large target with smooth edges would take 8 times the memory.
// In a pan, the next ring copies what the last one holds and draws only the rest.

/** The tiles of a side of the ring's picture. */
let tilesOf = 6

/** The size of a tile, a quarter of the screen, in pixels. */
let tileOf = (~w, ~h) => ((w + 3) / 4, (h + 3) / 4)

/** The pixels of the ring's picture. */
let ringSize = (~w, ~h) => {
  let (wide, high) = tileOf(~w, ~h)
  (tilesOf * wide, tilesOf * high)
}

/** Some tiles of the ring: the first column and row, and how many. */
type part = {column: int, row: int, columns: int, rows: int}

/** A whole ring, in 9 parts of 2 by 2 tiles. */
let wholeRing = Array.fromInitializer(~length=9, index => {
  column: 2 * mod(index, 3),
  row: 2 * (index / 3),
  columns: 2,
  rows: 2,
})

/** The view of the frame that starts at this pixel of another one. */
let shifted = (frame: Placed.frame, x, y): Placed.frame => {
  let at = View.toPad(Placed.viewOf(frame), {x: Int.toFloat(x), y: Int.toFloat(y)})
  {...frame, x: at.x, y: at.y}
}

/** The view of the picture that holds a screen in its middle. */
let ringOf = (frame: Placed.frame, ~w, ~h) => {
  let (wide, high) = ringSize(~w, ~h)
  shifted(frame, -(wide - w) / 2, -(high - h) / 2)
}

/** The view of a part of the ring, its size, and the pixel where it lies from the bottom left. */
let partOf = (ring: Placed.frame, {column, row, columns, rows}: part, ~w, ~h) => {
  let (wide, high) = tileOf(~w, ~h)
  (
    shifted(ring, column * wide, row * high),
    (columns * wide, rows * high),
    (column * wide, (tilesOf - row - rows) * high),
  )
}

/** In a pan, the next ring lies some whole tiles away from the last one: the columns and
 * the rows, and the parts that the last one does not hold. None after a zoom or a turn, or
 * when a whole ring is as fast. */
let panned = (~from: Placed.frame, ~to: Placed.frame, ~w, ~h): option<(int, int, array<part>)> =>
  if from.k != to.k || from.angle != to.angle {
    None
  } else {
    let (wide, high) = tileOf(~w, ~h)
    let middle = ringOf(to, ~w, ~h)
    let at = View.toScreen(Placed.viewOf(from), {x: middle.x, y: middle.y})
    let columns = Math.round(at.x /. Int.toFloat(wide))->Float.toInt
    let rows = Math.round(at.y /. Int.toFloat(high))->Float.toInt
    let held = index => index >= 0 && index < tilesOf
    let parts = Array.fromInitializer(~length=tilesOf * tilesOf, index => {
      column: mod(index, tilesOf),
      row: index / tilesOf,
      columns: 1,
      rows: 1,
    })->Array.filter(({column, row}) => !(held(column + columns) && held(row + rows)))
    parts->Array.length <= 2 * tilesOf ? Some((columns, rows, parts)) : None
  }

/** The part of the screen that must stay around it in the ring: with less, the next ring
 * is drawn while this one still shows. */
let leastRoom = 0.1

/** The ring has room around the screen, at a zoom near its own. */
let roomy = (~from: Placed.frame, ~to: Placed.frame, ~w, ~h) => {
  let (wide, high) = ringSize(~w, ~h)
  let {start: (x, y), right: (rx, ry), up: (ux, uy)} = placeOf(
    ~from,
    ~to,
    ~size=(Int.toFloat(wide), Int.toFloat(high)),
    ~w=Int.toFloat(w),
    ~h=Int.toFloat(h),
  )
  let within = share => share >= 0. && share <= 1.
  let ends = [-.leastRoom, 1. +. leastRoom]
  zoomsTo(~from, ~to, ~most=1.5) &&
  ends->Array.every(across =>
    ends->Array.every(above =>
      within(x +. rx *. across +. ux *. above) && within(y +. ry *. across +. uy *. above)
    )
  )
}

// The box of the drawing (Anna, 2026-12-30: "do nothing on surfaces without ink or paint").
// Only the pixels that hold ink or paint are drawn apart and laid.

/** Some pixels of a screen, from its top left corner. */
type box = {x: int, y: int, w: int, h: int}

/** A box starts and ends at these pixels, so its picture keeps its size in a small move. */
let step = 64

/** The pixels of a screen that hold these bounds of the pad, and whether they hold all of
 * them. None when no pixel does. */
let boxOf = (bounds: Ink.bounds, frame: Placed.frame, ~w, ~h) => {
  let view = Placed.viewOf(frame)
  let corners =
    [
      (bounds.left, bounds.top),
      (bounds.right, bounds.top),
      (bounds.left, bounds.bottom),
      (bounds.right, bounds.bottom),
    ]->Array.map(((x, y)) => View.toScreen(view, {x, y}))
  let side = (values, most) => {
    let least = Math.minMany(values) -. 1.
    let last = Math.maxMany(values) +. 1.
    let size = Int.toFloat(step)
    let within = value => Math.max(0., Math.min(Int.toFloat(most), value))->Float.toInt
    (
      within(Math.floor(least /. size) *. size),
      within(Math.ceil(last /. size) *. size),
      least >= 0. && last <= Int.toFloat(most),
    )
  }
  let (left, right, wide) = side(corners->Array.map(({x}) => x), w)
  let (top, bottom, high) = side(corners->Array.map(({y}) => y), h)
  right > left && bottom > top ? Some(({x: left, y: top, w: right - left, h: bottom - top}, wide && high)) : None
}
