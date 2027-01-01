// The lines as the GPU reads them, in three float tables. A curve takes 16
// floats: its four points; its half width and the time the pen wrote it, at
// each end; how far along its stroke it starts, its length and the row of
// its stroke. A stroke takes 12 floats: its color in bytes; its depth, its
// number, its length and 0; the row of its tile, and its own offset and
// stretch in `x` in that tile. A tile takes 4 floats: its place, how much of
// its color shows, and 0. The last float of a curve is 1 when it is a cut: a band that hides
// the ink of its stroke. The row 0 of the tiles stays at 0,0: it is for the
// strokes with no tile.
// The tables grow by doubling. Each keeps the spans that changed since the
// painter last sent it, so a change sends only its own rows.

let curveFloats = 16
let strokeFloats = 12
let tileFloats = 4

/** A row of a table on the GPU holds 1024 texels. A table grows by whole
 * rows. */
let rowFloats = 4096

/** The items of a table from the first one to before the second one. */
type span = (int, int)

type table = {
  floats: int,
  mutable data: Float32Array.t,
  mutable count: int,
  mutable spans: array<span>,
}

type t = {curves: table, strokes: table, tiles: table}

/** Whole rows for `floats` floats. */
let rowsFor = floats => Math.Int.max(1, (floats + rowFloats - 1) / rowFloats) * rowFloats

/** More spans than this are sent as one. */
let mostSpans = 32

let table = (~floats, ~room) => {
  floats,
  data: Float32Array.fromLength(rowsFor(room * floats)),
  count: 0,
  spans: [],
}

let marks = (table: table, first, last) =>
  if last > first {
    switch table.spans->Array.at(-1) {
    | Some((from, to)) if first <= to && last >= from =>
      table.spans->Array.setUnsafe(
        table.spans->Array.length - 1,
        (Math.Int.min(from, first), Math.Int.max(to, last)),
      )
    | _ => table.spans->Array.push((first, last))
    }
    if table.spans->Array.length > mostSpans {
      table.spans = [
        table.spans->Array.reduce((first, last), ((a, b), (from, to)) => (
          Math.Int.min(a, from),
          Math.Int.max(b, to),
        )),
      ]
    }
  }

/** All is to send: the GPU has nothing. */
let marksAll = (lines: t) =>
  [lines.curves, lines.strokes, lines.tiles]->Array.forEach(table => table.spans = [(0, table.count)])

let copies: ('a, 'a) => unit = %raw(`(to, from) => to.set(from)`)

/** Room for `count` items, in whole rows, by doubling. */
let grows = (table: table, count) => {
  let need = count * table.floats
  if need > TypedArray.length(table.data) {
    let size = ref(Math.Int.max(rowFloats, TypedArray.length(table.data)))
    while size.contents < need {
      size := size.contents * 2
    }
    let next = Float32Array.fromLength(size.contents)
    copies(next, table.data)
    table.data = next
  }
  table.count = Math.Int.max(table.count, count)
}

let writes = (table: table, item, values: array<float>, ~from=0) => {
  grows(table, item + 1)
  let at = item * table.floats + from
  values->Array.forEachWithIndex((value, k) => TypedArray.set(table.data, at + k, value))
  marks(table, item, item + 1)
}

let float = (table: table, item, k) => TypedArray.get(table.data, item * table.floats + k)->Option.getOr(0.)

/** Sets a tile's place, and how much of its color shows. */
let setsTile = (lines: t, row, ~x, ~y, ~shows=1.) => writes(lines.tiles, row, [x, y, shows, 0.])

let make = (~curves=1024, ~strokes=256) => {
  let lines = {
    curves: table(~floats=curveFloats, ~room=curves),
    strokes: table(~floats=strokeFloats, ~room=strokes),
    tiles: table(~floats=tileFloats, ~room=1),
  }
  setsTile(lines, 0, ~x=0., ~y=0.)
  lines
}

/** Drops the curves from `count` on. */
let truncates = (lines: t, count) => {
  let curves = lines.curves
  curves.count = Math.Int.min(curves.count, count)
  curves.spans =
    curves.spans
    ->Array.map(((from, to)) => (from, Math.Int.min(to, curves.count)))
    ->Array.filter(((from, to)) => to > from)
}

let clears = (lines: t) => {
  truncates(lines, 0)
  lines.strokes.count = 0
  lines.strokes.spans = []
}

/** Writes a stroke's curves for its row `stroke`, at the end of the table or
 * from the curve `at`. The first starts `from` pad units along the stroke;
 * `halfAt` and `bornAt` give the half width and the time at a distance along
 * it. Returns the distance at the end. */
let adds = (
  lines: t,
  curves: array<Shape.cubic>,
  ~stroke: int,
  ~at=lines.curves.count,
  ~from=0.,
  ~cut=false,
  ~halfAt: float => float,
  ~bornAt: float => float,
) => {
  let table = lines.curves
  let count = curves->Array.length
  grows(table, at + count)
  marks(table, at, at + count)
  curves->Array.reduceWithIndex(from, (along, c, index) => {
    let length = Curve.length(c)
    let start = (at + index) * curveFloats
    [
      c.p0.x,
      c.p0.y,
      c.c1.x,
      c.c1.y,
      c.c2.x,
      c.c2.y,
      c.p3.x,
      c.p3.y,
      halfAt(along),
      halfAt(along +. length),
      bornAt(along),
      bornAt(along +. length),
      along,
      length,
      Int.toFloat(stroke),
      cut ? 1. : 0.,
    ]->Array.forEachWithIndex((value, k) => TypedArray.set(table.data, start + k, value))
    along +. length
  })
}

/** The curves of a range belong to no stroke. No draw reads them, so the GPU
 * keeps what it has. */
let frees = (lines: t, (first, count)) =>
  for curve in first to first + count - 1 {
    TypedArray.set(lines.curves.data, curve * curveFloats + 14, -1.)
  }

/** Sets a stroke's color, depth, number and length, with no tile. */
let sets = (lines: t, stroke: int, ~color: Ribbon.color, ~depth, ~seed, ~total) =>
  writes(
    lines.strokes,
    stroke,
    [
      Int.toFloat(color.r),
      Int.toFloat(color.g),
      Int.toFloat(color.b),
      Int.toFloat(color.a),
      depth,
      seed,
      total,
      0.,
      0.,
      0.,
      0.,
      1.,
    ],
  )

let setsColor = (lines: t, stroke, color: Ribbon.color) =>
  writes(
    lines.strokes,
    stroke,
    [Int.toFloat(color.r), Int.toFloat(color.g), Int.toFloat(color.b), Int.toFloat(color.a)],
  )

let setsDepth = (lines: t, stroke, depth) => writes(lines.strokes, stroke, [depth], ~from=4)

/** Puts a stroke in the tile of this row, at its own offset and stretch. */
let holds = (lines: t, stroke, ~tile, ~dx, ~dy, ~stretch) =>
  writes(lines.strokes, stroke, [Int.toFloat(tile), dx, dy, stretch], ~from=8)

/** A value of a curve: `k` from 0 to 15. */
let valueOf = (lines: t, curve, k) => float(lines.curves, curve, k)

/** A cut hides the ink of its stroke. */
let isCut = (lines: t, curve) => valueOf(lines, curve, 15) > 0.5

let strokeOf = (lines: t, curve) => valueOf(lines, curve, 14)->Float.toInt

/** Where a stroke is: its offset on the pad, and its stretch in `x`. */
let placeOf = (lines: t, stroke) => {
  let value = k => float(lines.strokes, stroke, k)
  let tile = value(8)->Float.toInt
  (value(9) +. float(lines.tiles, tile, 0), value(10) +. float(lines.tiles, tile, 1), value(11))
}

/** A curve as it was written. */
let writtenOf = (lines: t, curve): Shape.cubic => {
  let point = k => Curve.point(valueOf(lines, curve, k), valueOf(lines, curve, k + 1))
  {p0: point(0), c1: point(2), c2: point(4), p3: point(6), from: 0, to: 0}
}

/** A curve where the GPU draws it. */
let cubicOf = (lines: t, curve): Shape.cubic => {
  let (dx, dy, stretch) = placeOf(lines, strokeOf(lines, curve))
  let point = k => Curve.point(valueOf(lines, curve, k) *. stretch +. dx, valueOf(lines, curve, k + 1) +. dy)
  {p0: point(0), c1: point(2), c2: point(4), p3: point(6), from: 0, to: 0}
}

let cubicsIn = (lines: t, (first, count)) =>
  Array.fromInitializer(~length=count, k => cubicOf(lines, first + k))

/** The half width, the time, and the distance along the stroke, at `t` on
 * a curve. */
let halfAt = (lines: t, curve, t) => {
  let a = valueOf(lines, curve, 8)
  a +. (valueOf(lines, curve, 9) -. a) *. t
}

let bornAt = (lines: t, curve, t) => {
  let a = valueOf(lines, curve, 10)
  a +. (valueOf(lines, curve, 11) -. a) *. t
}

let alongAt = (lines: t, curve, t) =>
  valueOf(lines, curve, 12) +. Curve.alongAt(writtenOf(lines, curve), t)

let colorOf = (lines: t, stroke): Ribbon.color => {
  let byte = k => float(lines.strokes, stroke, k)->Float.toInt
  {r: byte(0), g: byte(1), b: byte(2), a: byte(3)}
}

let seedOf = (lines: t, stroke) => float(lines.strokes, stroke, 5)

let totalOf = (lines: t, stroke) => float(lines.strokes, stroke, 6)

/** The ribbon of a range as the GPU draws it, at `scale` pixels for each pad
 * unit, covers the point: see `Curve.drawnCovers`. */
let drawnCovers = (lines: t, (first, count), point: Shape.spot, ~scale) => {
  let covers = (~cut) => {
    let found = ref(false)
    for curve in first to first + count - 1 {
      if (
        !found.contents &&
        isCut(lines, curve) == cut &&
        Curve.drawnCovers(
          cubicOf(lines, curve),
          ~h0=valueOf(lines, curve, 8),
          ~h1=valueOf(lines, curve, 9),
          ~scale,
          point,
        )
      ) {
        found := true
      }
    }
    found.contents
  }
  covers(~cut=false) && !covers(~cut=true)
}

/** The curve of a range whose center line passes nearest the point, and its
 * `t` there, if its ribbon covers the point. */
let covering = (lines: t, (first, count), point: Shape.spot) => {
  let found = ref(None)
  let hidden = ref(false)
  for curve in first to first + count - 1 {
    let widest = Math.max(valueOf(lines, curve, 8), valueOf(lines, curve, 9))
    let cubic = cubicOf(lines, curve)
    let box = Shape.lineBox(Bezier([cubic]))
    let outside =
      point.x < box.left -. widest ||
      point.x > box.right +. widest ||
      point.y < box.top -. widest ||
      point.y > box.bottom +. widest
    if !outside {
      let (t, distance) = Curve.nearest(cubic, point)
      switch found.contents {
      | _ if isCut(lines, curve) => hidden := hidden.contents || distance < halfAt(lines, curve, t)
      | Some((_, _, best)) if best <= distance => ()
      | _ =>
        let (h0, h1) = (valueOf(lines, curve, 8), valueOf(lines, curve, 9))
        if distance <= halfAt(lines, curve, t) || (h0 != h1 && Curve.sweeps(cubic, ~h0, ~h1, point)) {
          found := Some((curve, t, distance))
        }
      }
    }
  }
  hidden.contents ? None : found.contents->Option.map(((curve, t, _)) => (curve, t))
}
