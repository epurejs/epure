// The board of paint: a grid of cells, each empty or holding a color. The
// pen lays paint with a round brush that has a color and a load, from full to
// empty. A brush that moves takes the paint ahead of it, before it covers it, so
// a color mixes with its neighbor from the first pixels (Anna, 2026-12-26). Under
// a half load, it also takes the paint under its center, and lays less. At its end,
// the paint gets narrow on an empty place, and an empty brush only moves and
// mixes the paint under it. The eraser empties the cells in its band. The
// board keeps the sRGB bytes of each cell beside its color: the view draws
// them, and the host saves them.

type spot = Gesture.spot

/** The pixels of one cell. */
let cell = 3.

let cols = 96
let rows = 48

/** The size of the board in pixels: as wide as a row of wells. */
let width = cell *. Int.toFloat(cols)
let height = cell *. Int.toFloat(rows)

/** The pixels from the pen to the edge of its brush. Refused (Anna, 2026-12-28):
 * 10, too wide to make shades side by side. */
let brush = 6.

/** The pixels between two touches of the brush along a stroke. */
let step = 2.

/** The pixels of the board that a full brush paints before it is empty: less
 * than the width of the board, so the brush mixes after half of that. Refused
 * (Anna, 2026-12-24): 600, as on wet paper: the board is small, so the brush
 * kept its paint too long to mix. */
let reach = 240.

/** The most load that an empty brush takes from the paint ahead of it: it
 * is wet with that paint, and moves it. */
let wet = 0.12

/** The share of the paint ahead that a full brush takes at each touch: half of
 * its color changes in 22 px. Refused (Anna, 2026-12-26): a full brush that took
 * none, and covered the neighbor before it mixed. */
let picks = 0.06

/** A brush: its color, none on a clean brush, and its load from 1 to 0. One
 * brush paints the board and the wet paper. On wet paper, a brush that mixes
 * takes transparent as a color: `amount` is how much of what it holds is paint,
 * from 0, all transparent, to 1. With none, its color is whole. */
/** A lane of a brush that mixes: its color, and how much of what it holds is
 * paint, under 0 before it meets anything. */
type lane = {color: option<Color.t>, amount: float}

type brush = {color: option<Color.t>, load: float, amount?: float, lanes?: array<lane>, axis?: Gesture.spot}

/** `rgba` holds four bytes for each cell, in rows: an empty cell is all 0. */
type t = {cells: array<option<Color.t>>, rgba: Uint8ClampedArray.t}

let make = (): t => {
  cells: Array.make(~length=cols * rows, None),
  rgba: Uint8ClampedArray.fromLength(cols * rows * 4),
}

@get_index external byte: (Uint8ClampedArray.t, int) => int = ""
@set_index external setByte: (Uint8ClampedArray.t, int, int) => unit = ""

let isEmpty = (board: t) => board.cells->Array.every(cell => cell == None)

/** The index of the cell under a point of the board, if the point is on it. */
let indexAt = (p: spot) => {
  let cx = Math.floor(p.x /. cell)->Float.toInt
  let cy = Math.floor(p.y /. cell)->Float.toInt
  cx < 0 || cy < 0 || cx >= cols || cy >= rows ? None : Some(cy * cols + cx)
}

let at = (board: t, p: spot) => indexAt(p)->Option.flatMap(index => board.cells->Array.getUnsafe(index))

let sets = (board: t, index, color: Color.t) => {
  board.cells->Array.setUnsafe(index, Some(color))
  let shown = Color.shown(color)
  Color.linear(shown.l, shown.c, shown.h)->Array.forEachWithIndex((value, k) =>
    board.rgba->setByte(
      4 * index + k,
      Math.round(Color.toScreen(Math.max(0., Math.min(1., value))) *. 255.)->Float.toInt,
    )
  )
  board.rgba->setByte(4 * index + 3, 255)
}

let empties = (board: t, index) => {
  board.cells->Array.setUnsafe(index, None)
  for k in 0 to 3 {
    board.rgba->setByte(4 * index + k, 0)
  }
}

/** Cells of the board by their index, as they were. */
type patch = array<(int, option<Color.t>)>

/** The cells that changed since `before`, a copy of the cells, as they were. */
let changedSince = (board: t, before: array<option<Color.t>>): patch => {
  let patch = []
  before->Array.forEachWithIndex((old, index) =>
    if board.cells->Array.getUnsafe(index) !== old {
      patch->Array.push((index, old))
    }
  )
  patch
}

/** Gives the board these cells, and answers what they replaced. */
let swaps = (board: t, patch: patch): patch =>
  patch->Array.map(((index, color)) => {
    let old = board.cells->Array.getUnsafe(index)
    switch color {
    | Some(color) => sets(board, index, color)
    | None => empties(board, index)
    }
    (index, old)
  })

let mix = (a, b, t) => a +. (b -. a) *. t

/** A painter's mix of a share w of color b into color a. The lightness moves
 * in a straight line. The hue turns the short way, and each color pulls it
 * by its chroma, so a grey does not move the hue. The chroma is the mean of
 * two mixes: one along the turn of the hue, which keeps it, and one straight
 * through Oklab, which loses it between far hues. So yellow and blue give a
 * green, weaker than both, and two opposite colors give a dull color. */
let blend = (a: Color.t, b: Color.t, w) =>
  if w <= 0. {
    a
  } else if w >= 1. {
    b
  } else {
    let pull = w *. b.c
    let total = (1. -. w) *. a.c +. pull
    let turn = Float.mod(b.h -. a.h +. 540., 360.) -. 180.
    let h = total > 1e-6 ? Float.mod(a.h +. turn *. pull /. total +. 360., 360.) : a.h
    let radians = (color: Color.t) => color.h *. Math.Constants.pi /. 180.
    let straight = Math.hypot(
      mix(a.c *. Math.cos(radians(a)), b.c *. Math.cos(radians(b)), w),
      mix(a.c *. Math.sin(radians(a)), b.c *. Math.sin(radians(b)), w),
    )
    let l = mix(a.l, b.l, w)
    ({l, c: Color.fit(l, (mix(a.c, b.c, w) +. straight) /. 2., h), h}: Color.t)
  }

/** With `finger`, a rest on the board or on wet paper loads the brush, or
 * empties it, after this many ms: the hold of a ring. */
let chargesAfter = 330.

/** The ms of a rest that loads an empty brush to the full, or empties a full
 * one, on the board and on wet paper. Refused (Anna, 2026-12-22): 400 and
 * 600 ms, too fast. Refused before: 1200 ms on the board, too slow. */
let full = 1000.

/** The brush after a rest of `ms` on a paint: the new paint mixes with the
 * paint that the brush still has, each by its amount. */
let soak = (held: brush, color: Color.t, ms) => {
  let load = Math.min(1., held.load +. ms /. full)
  let added = load -. held.load
  switch held.color {
  | _ if added <= 0. => held
  | Some(had) if held.load > 0. => {color: Some(blend(had, color, added /. load)), load}
  | _ => {color: Some(color), load}
  }
}

/** The brush after a rest of `ms` that gives it this paint alone. */
let loaded = (held: brush, color: Color.t, ms) => {color: Some(color), load: Math.min(1., held.load +. ms /. full)}

/** What a long press on the board does to a brush, by its load at the start of the
 * rest (Anna, 2026-12-22): under 30%, or with no color, it fills; over
 * 70%, it empties; between, it does nothing. */
let restOf = (brush: brush): Gesture.rest =>
  if brush.color == None || brush.load < 0.3 {
    Filling
  } else if brush.load > 0.7 {
    Emptying
  } else {
    Keeping
  }

/** What a long press on wet paper does to a brush (Anna, 2026-12-23): over
 * 70% of paint it empties, and else it fills. Refused: nothing between 30%
 * and 70%, as on the board: a brush with some paint left took no more. */
let paperRestOf = (brush: brush): Gesture.rest => brush.color != None && brush.load > 0.7 ? Emptying : Filling

/** The brush after a rest of `ms` that empties it. */
let emptied = (held: brush, ms) => {...held, load: Math.max(0., held.load -. ms /. full)}

/** How much a brush covers: 1 from a half load up, where it lays its pure
 * paint, then less and less, down to 0 for an empty brush that only mixes. */
let cover = load => Math.min(1., load /. 0.5)

/** One touch of the brush. A full brush stays pure, and an empty one takes
 * the paint under it. `ahead` is the place at its front edge: the paint
 * under its center can be its own. Answers the brush after the touch. */
let dab = (board: t, held: brush, p: spot, ~ahead=p) => {
  let {color, load} = held
  let pure = cover(load)
  let color = switch (at(board, p), color) {
  | (Some(under), Some(color)) if load > 0. => Some(blend(color, under, mix(0.3, 0., pure)))
  | (Some(under), _) => Some(under)
  | (None, color) => color
  }
  // The paint under the center is the brush's own: the front has already covered
  // the neighbor.
  let color = switch (ahead == p ? None : at(board, ahead), color) {
  | (Some(near), Some(color)) if load > 0. => Some(blend(color, near, picks))
  | _ => color
  }
  switch color {
  | None => held
  | Some(paint) => {
      let x = p.x /. cell
      let y = p.y /. cell
      let r = brush /. cell
      // At its end, the paint gets narrow on an empty place.
      let dry = r *. Math.min(1., load /. 0.2)
      let lays = mix(0.2, 1., pure)
      for cy in Math.Int.max(0, Math.floor(y -. r)->Float.toInt) to Math.Int.min(rows - 1, Math.ceil(y +. r)->Float.toInt) {
        for cx in Math.Int.max(0, Math.floor(x -. r)->Float.toInt) to Math.Int.min(cols - 1, Math.ceil(x +. r)->Float.toInt) {
          let d = Math.hypot(Int.toFloat(cx) +. 0.5 -. x, Int.toFloat(cy) +. 0.5 -. y)
          if d <= r {
            let index = cy * cols + cx
            switch board.cells->Array.getUnsafe(index) {
            | Some(old) => sets(board, index, blend(old, paint, lays *. mix(1. -. d /. r, 1., pure)))
            | None if d < dry => sets(board, index, paint)
            | None => ()
            }
          }
        }
      }
      let load = Math.max(0., load -. step /. reach)
      let load = at(board, ahead) != None ? Math.max(load, Math.min(wet, load +. 0.03)) : load
      {color, load}
    }
  }
}

/** The brush from a to b, a touch every `step` pixels after a. Unless the
 * brush `dries`, its load stays. Answers the brush at b. */
let smear = (board: t, held: brush, a: spot, b: spot, ~dries=true) => {
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let count = Math.ceil(length /. step)->Float.toInt
  let front = length > 0. ? (brush +. cell) /. length : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  let after = ref(held)
  for k in 1 to count {
    let t = Int.toFloat(k) /. Int.toFloat(count)
    let touched = dab(board, after.contents, at(t), ~ahead=at(t +. front))
    after := (dries ? touched : {...touched, load: after.contents.load})
  }
  after.contents
}

let toSegment = (p: spot, a: spot, b: spot) => {
  let dx = b.x -. a.x
  let dy = b.y -. a.y
  let length = dx *. dx +. dy *. dy
  let t = length > 0. ? Math.max(0., Math.min(1., ((p.x -. a.x) *. dx +. (p.y -. a.y) *. dy) /. length)) : 0.
  Math.hypot(p.x -. a.x -. t *. dx, p.y -. a.y -. t *. dy)
}

/** The eraser from a to b: the cells whose center is in its band, of this
 * width, go empty. The band is at least one cell wide on each side. */
let rub = (board: t, a: spot, b: spot, width) => {
  let reach = Math.max(width /. 2., cell)
  let first = value => Math.floor((value -. reach) /. cell)->Float.toInt
  let last = value => Math.ceil((value +. reach) /. cell)->Float.toInt
  for cy in Math.Int.max(0, first(Math.min(a.y, b.y))) to Math.Int.min(rows - 1, last(Math.max(a.y, b.y))) {
    for cx in Math.Int.max(0, first(Math.min(a.x, b.x))) to Math.Int.min(cols - 1, last(Math.max(a.x, b.x))) {
      let index = cy * cols + cx
      let middle: spot = {x: (Int.toFloat(cx) +. 0.5) *. cell, y: (Int.toFloat(cy) +. 0.5) *. cell}
      if board.cells->Array.getUnsafe(index) != None && toSegment(middle, a, b) <= reach {
        empties(board, index)
      }
    }
  }
}

// The saved board: base64 of runs of cells, row after row. A run starts with
// one byte. Below 128, it is that many empty cells plus one. From 128, it is
// that many painted cells minus 127, each in three sRGB bytes.

let toBase64: array<int> => string = %raw(`bytes => {
  let text = ""
  for (let i = 0; i < bytes.length; i += 8192) text += String.fromCharCode.apply(null, bytes.slice(i, i + 8192))
  return btoa(text)
}`)

let ofBase64: string => array<int> = %raw(`text => Array.from(atob(text), one => one.charCodeAt(0))`)

/** The board as text: an empty board is "". */
let encode = (board: t) =>
  if isEmpty(board) {
    ""
  } else {
    let bytes = []
    let count = cols * rows
    let index = ref(0)
    while index.contents < count {
      let start = index.contents
      let painted = board.cells->Array.getUnsafe(start) != None
      while (
        index.contents < count &&
        index.contents - start < 128 &&
        (board.cells->Array.getUnsafe(index.contents) != None) == painted
      ) {
        index := index.contents + 1
      }
      let length = index.contents - start
      if painted {
        bytes->Array.push(127 + length)
        for one in start to index.contents - 1 {
          for k in 0 to 2 {
            bytes->Array.push(board.rgba->byte(4 * one + k))
          }
        }
      } else {
        bytes->Array.push(length - 1)
      }
    }
    toBase64(bytes)
  }

/** A board from its text. Text of another shape, or of another number of
 * cells, reads as an empty board. */
let decode = (text: string) => {
  let board = make()
  let bytes = try ofBase64(text) catch {
  | _ => []
  }
  let count = cols * rows
  let index = ref(0)
  let read = ref(0)
  let wrong = ref(false)
  while !wrong.contents && read.contents < bytes->Array.length {
    let head = bytes->Array.getUnsafe(read.contents)
    read := read.contents + 1
    if head < 128 {
      index := index.contents + head + 1
    } else {
      let length = head - 127
      if index.contents + length > count || read.contents + 3 * length > bytes->Array.length {
        wrong := true
      } else {
        for one in 0 to length - 1 {
          let at = read.contents + 3 * one
          let (r, g, b) = (bytes->Array.getUnsafe(at), bytes->Array.getUnsafe(at + 1), bytes->Array.getUnsafe(at + 2))
          let cell = index.contents + one
          board.cells->Array.setUnsafe(cell, Some(Color.ofBytes(r, g, b)))
          board.rgba->setByte(4 * cell, r)
          board.rgba->setByte(4 * cell + 1, g)
          board.rgba->setByte(4 * cell + 2, b)
          board.rgba->setByte(4 * cell + 3, 255)
        }
        index := index.contents + length
        read := read.contents + 3 * length
      }
    }
    if index.contents > count {
      wrong := true
    }
  }
  wrong.contents || index.contents != count ? make() : board
}
