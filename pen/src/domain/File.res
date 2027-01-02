// The binary file of a drawing, as the Pen page's Storage section describes
// it. Numbers are variable-length integers; a signed one is in zigzag form.
// Coordinates are in quarters of a pad unit. Each band is compressed alone,
// so an app can decompress only the bands it shows. Tagged parts, channels and
// ink kinds carry a byte length, so a reader skips what it does not know.
//
// The paint of wet paper comes after the bands, each layer of each tile
// compressed alone. A preview is the first part, so a list of files reads only
// the start of each file.

type bytes = Uint8Array.t

@get external byteCount: bytes => int = "length"
@get_index external byteAt: (bytes, int) => int = ""
@send external sliceBytes: (bytes, int, int) => bytes = "slice"
@val external ofInts: array<int> => bytes = "Uint8Array.from"

/** An older pen refuses the number 3: it would save the drawing again with no
 * paint (Anna, 2026-12-25). */
let format = 3

/** The formats that this pen reads. A file of format 2 may hold paint and a
 * preview too: the parts are the same. */
let reads = number => number == 2 || number == format

/** A band is this many pad units high, and holds the strokes that start in it. */
let bandHeight = 2000.

@set external setPressure: (Ink.point, float) => unit = "p"
@set external setTime: (Ink.point, float) => unit = "t"
@set external setAltitude: (Ink.point, float) => unit = "altitude"
@set external setAzimuth: (Ink.point, float) => unit = "azimuth"

let quarter = (value: float) => Math.round(value *. 4.)->Float.toInt
let ofQuarter = (value: int) => Int.toFloat(value) /. 4.

/** A box edge as the file keeps it: the same value before and after a save. */
let onQuarter = (value: float) => Int.toFloat(quarter(value)) /. 4.

// Writing.

type writer = array<int>

let rec varint = (out: writer, value: int) =>
  if value < 128 {
    out->Array.push(value)
  } else {
    out->Array.push(mod(value, 128) + 128)
    varint(out, value / 128)
  }

let zigzag = (out: writer, value: int) => varint(out, value >= 0 ? value * 2 : value * -2 - 1)

let utf8: string => array<int> = %raw(`text => Array.from(new TextEncoder().encode(text))`)
let ofUtf8: array<int> => string = %raw(`values => new TextDecoder().decode(new Uint8Array(values))`)

let writesString = (out: writer, text: string) => {
  let values = utf8(text)
  varint(out, values->Array.length)
  values->Array.forEach(value => out->Array.push(value))
}

let writesColor = (out: writer, color: string) =>
  [1, 3, 5, 7]->Array.forEach(start => out->Array.push(Color.channel(color, start)))

let appends = (out: writer, more: array<int>) => more->Array.forEach(value => out->Array.push(value))

/** Raw deflate, or none where the browser has no such API. */
let deflates: bytes => promise<option<bytes>> = %raw(`async data => {
  if (typeof CompressionStream === "undefined") return undefined
  const stream = new Blob([data]).stream().pipeThrough(new CompressionStream("deflate-raw"))
  return new Uint8Array(await new Response(stream).arrayBuffer())
}`)

// A small raw inflate, so a file reads even where the browser has no
// decompression API.
let inflate: bytes => bytes = %raw(`function inflate(input) {
  let pos = 0, bit = 0, n = 0
  let out = new Uint8Array(Math.max(64, input.length * 4))
  const ensure = more => {
    if (n + more <= out.length) return
    const bigger = new Uint8Array(Math.max(out.length * 2, n + more))
    bigger.set(out)
    out = bigger
  }
  const bits = count => {
    let value = 0
    for (let i = 0; i < count; i++) {
      value |= ((input[pos] >> bit) & 1) << i
      if (++bit === 8) { bit = 0; pos++ }
    }
    return value
  }
  const huffman = lengths => {
    const count = new Uint16Array(16)
    for (const l of lengths) count[l]++
    count[0] = 0
    const offs = new Uint16Array(16)
    for (let i = 1; i < 15; i++) offs[i + 1] = offs[i] + count[i]
    const symbol = new Uint16Array(lengths.length)
    lengths.forEach((l, s) => { if (l) symbol[offs[l]++] = s })
    return {count, symbol}
  }
  const decode = h => {
    let code = 0, first = 0, index = 0
    for (let len = 1; len <= 15; len++) {
      code |= bits(1)
      const count = h.count[len]
      if (code - count < first) return h.symbol[index + (code - first)]
      index += count
      first += count
      first <<= 1
      code <<= 1
    }
    throw new Error("inflate: bad code")
  }
  const lbase = [3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258]
  const lext = [0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0]
  const dbase = [1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577]
  const dext = [0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13]
  const codes = (lengths, distances) => {
    for (;;) {
      const sym = decode(lengths)
      if (sym < 256) { ensure(1); out[n++] = sym }
      else if (sym === 256) return
      else {
        const s = sym - 257
        const len = lbase[s] + bits(lext[s])
        const d = decode(distances)
        const dist = dbase[d] + bits(dext[d])
        ensure(len)
        for (let i = 0; i < len; i++) { out[n] = out[n - dist]; n++ }
      }
    }
  }
  let last
  do {
    last = bits(1)
    const type = bits(2)
    if (type === 0) {
      if (bit) { bit = 0; pos++ }
      const len = input[pos] | (input[pos + 1] << 8)
      pos += 4
      ensure(len)
      out.set(input.subarray(pos, pos + len), n)
      n += len
      pos += len
    } else if (type === 1) {
      const l = new Array(288), d = new Array(30).fill(5)
      for (let i = 0; i < 288; i++) l[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8
      codes(huffman(l), huffman(d))
    } else {
      const nlen = bits(5) + 257, ndist = bits(5) + 1, ncode = bits(4) + 4
      const order = [16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15]
      const code = new Array(19).fill(0)
      for (let i = 0; i < ncode; i++) code[order[i]] = bits(3)
      const lengthCode = huffman(code)
      const lengths = []
      while (lengths.length < nlen + ndist) {
        const sym = decode(lengthCode)
        if (sym < 16) lengths.push(sym)
        else {
          let prev = 0, count
          if (sym === 16) { prev = lengths[lengths.length - 1]; count = 3 + bits(2) }
          else if (sym === 17) count = 3 + bits(3)
          else count = 11 + bits(7)
          while (count--) lengths.push(prev)
        }
      }
      codes(huffman(lengths.slice(0, nlen)), huffman(lengths.slice(nlen)))
    }
  } while (!last)
  return out.subarray(0, n)
}`)

// A band's strokes.

/** The start point of a line, and its curve ends or straight points. */
let startOf = (line: Ink.line): option<Ink.point> =>
  switch line {
  | Single(one) => Some(one)
  | Straight(points) => points[0]
  | Bezier(curves) => curves[0]->Option.map(c => c.p0)
  }

let endsOf = (line: Ink.line): array<Ink.point> =>
  switch line {
  | Single(_) => []
  | Straight(points) => points->Array.slice(~start=1)
  | Bezier(curves) => curves->Array.map(c => c.p3)
  }

let pressure = (point: Ink.point) => Math.round(point.p *. 100.)->Float.toInt

let time = (point: Ink.point) => point.t->Option.mapOr(0, value => Math.round(value)->Float.toInt)

type prepared = {
  stroke: Pad.stroke,
  order: int,
  line: Ink.line,
  brush: Brush.t,
  /** The place of its mixing mode in `Mix.modes`. */
  mode: int,
  ink: Ink.ink,
  width: int,
  box: Ink.bounds,
  /** The factors of the width, and how many for each curve: none for a line of one width. */
  widths: option<(int, array<float>)>,
}

let inkKey = (ink: Ink.ink) =>
  switch ink {
  | Cell({palette, place, light, dark}) => `c|${palette}|${place->Int.toString}|${light}|${dark}`
  | Plain(color) => `p|${color}`
  | Lane({lane, light, dark}) => `l|${lane->Int.toString}|${light}|${dark}`
  }

/** An ink: its fallback color, then its kind and its own data. */
let writesInk = (out: writer, ink: Ink.ink) => {
  let data: writer = []
  let (fallback, kind) = switch ink {
  | Cell({palette, place, light, dark}) => {
      writesString(data, palette)
      varint(data, place)
      writesColor(data, dark)
      (light, 0)
    }
  | Plain(color) => (color, 1)
  | Lane({lane, light, dark}) => {
      varint(data, lane)
      writesColor(data, dark)
      (light, 2)
    }
  }
  writesColor(out, fallback)
  varint(out, kind)
  varint(out, data->Array.length)
  appends(out, data)
}

let flagsOf = (~straight, ~area, ~dot, ~pressure, ~gravity, ~cuts) =>
  (straight ? 1 : 0) + (area ? 2 : 0) + (dot ? 4 : 0) + (pressure ? 8 : 0) + (gravity ? 16 : 0) + (cuts ? 32 : 0)

/** The places of a stroke: its curves or straight points, then the cuts of a
 * paint area or of a line. An older pen does not know the flag of the cuts of a line: it
 * skips them, and shows the whole line. */
let writesCurves = (out: writer, prepared: prepared) => {
  let start = startOf(prepared.line)->Option.getOr({x: 0., y: 0., p: 1.})
  let startX = quarter(start.x)
  let startY = quarter(start.y)
  let last = ref((startX, startY))
  zigzag(out, startX)
  zigzag(out, startY)
  let point = (x, y) => {
    let (qx, qy) = (quarter(x), quarter(y))
    let (lx, ly) = last.contents
    zigzag(out, qx - lx)
    zigzag(out, qy - ly)
    last := (qx, qy)
  }
  switch prepared.line {
  | Single(_) => ()
  | Straight(points) => points->Array.slice(~start=1)->Array.forEach(one => point(one.x, one.y))
  | Bezier(curves) =>
    curves->Array.forEach(c => {
      point(c.c1.x, c.c1.y)
      point(c.c2.x, c.c2.y)
      point(c.p3.x, c.p3.y)
    })
  }
  (prepared.stroke.area == None ? prepared.stroke.cuts : prepared.stroke.area)->Option.forEach(cuts => {
    varint(out, cuts->Array.length)
    cuts->Array.forEach((cut: Ink.cut) => {
      point(cut.a.x, cut.a.y)
      point(cut.b.x, cut.b.y)
      varint(out, Math.round(cut.width *. 100.)->Float.toInt)
    })
  })
}

/** The places on each curve that keep the width of the pressure: a curve is long, and the
 * pressure changes inside it. */
let places = 8

/** The factors of the width of a line as it shows: at its start, then along each curve or at
 * each straight point. The eraser and the tilt know the width only at the ends of a curve. */
let widthsOf = (stroke: Pad.stroke, line: Ink.line, settings: Ink.settings) => {
  let half = Pad.widthOf(stroke, settings) /. 2.
  half > 0. && stroke.area == None
    ? Pad.pressedOf(stroke, ~half, ~normal=settings.normal)->Option.map(halfAt => {
        let along = ref(0.)
        let (count, rest) = switch line {
        | Single(_) => (1, [])
        | Straight(points) => (
            1,
            points
            ->Array.slice(~start=1)
            ->Array.mapWithIndex((point, index) => {
              along := along.contents +. Ink.distance(points->Array.getUnsafe(index), point)
              along.contents
            }),
          )
        | Bezier(curves) => {
            let count = stroke.gravity == Some(true) ? 1 : places
            let rest = curves->Array.flatMap(c => {
              let from = along.contents
              along := from +. Curve.length(c)
              Array.fromInitializer(
                ~length=count,
                k => from +. Curve.alongAt(c, Int.toFloat(k + 1) /. Int.toFloat(count)),
              )
            })
            (count, rest)
          }
        }
        (count, [0., ...rest]->Array.map(along => halfAt(along) /. half))
      })
    : None
}

let thousandths = value => Math.round(value *. 1000.)->Float.toInt

let hundredths = value => Math.round(value *. 100.)->Float.toInt

/** The channels of a stroke: one value at its start and one at each curve end,
 * the first whole and the next as differences. Pressure and time are written
 * only if asked; altitude and azimuth only if the points hold them. */
let writesChannels = (out: writer, prepared: prepared, ~pressured, ~timed) => {
  let start = startOf(prepared.line)->Option.getOr({x: 0., y: 0., p: 1.})
  let points = [start, ...endsOf(prepared.line)]
  let channel = (id, on, value) => on ? Some((id, value)) : None
  let tilted = points->Array.some(one => one.altitude != None || one.azimuth != None)
  let channels =
    [
      channel(1, pressured, pressure),
      channel(2, timed, time),
      channel(3, tilted, (one: Ink.point) => one.altitude->Option.mapOr(0, hundredths)),
      channel(4, tilted, (one: Ink.point) => one.azimuth->Option.mapOr(0, hundredths)),
    ]->Array.filterMap(one => one)
  // An older pen skips the widths, and draws with the pressure at the ends of the curves.
  let widths = pressured ? prepared.widths : None
  varint(out, channels->Array.length + (widths == None ? 0 : 1))
  widths->Option.forEach(((count, widths)) => {
    let values: writer = []
    varint(values, count)
    widths
    ->Array.reduce(0, (previous, width) => {
      let next = thousandths(width)
      zigzag(values, next - previous)
      next
    })
    ->ignore
    varint(out, 5)
    varint(out, values->Array.length)
    appends(out, values)
  })
  channels->Array.forEach(((id, value)) => {
    let values: writer = []
    let previous = ref(0)
    points->Array.forEach(one => {
      let next = value(one)
      zigzag(values, next - previous.contents)
      previous := next
    })
    varint(out, id)
    varint(out, values->Array.length)
    appends(out, values)
  })
}

/** An entry of the table of brushes: a brush in a mode. */
let brushKey = ((brush, mode): (Brush.t, int)) => `${brush.id} ${mode->Int.toString}`

let writesStroke = (
  out: writer,
  prepared: prepared,
  ~inks: Dict.t<int>,
  ~brushes: Dict.t<int>,
  ~widths: Dict.t<int>,
  ~previous: int,
  ~bandTop: int,
  ~pressured,
  ~timed,
) => {
  let straight = switch prepared.line {
  | Straight(_) => true
  | _ => false
  }
  let dot = switch prepared.line {
  | Single(_) => true
  | _ => false
  }
  let area = prepared.stroke.area != None
  varint(out, prepared.order - previous)
  varint(out, inks->Dict.getUnsafe(inkKey(prepared.ink)))
  varint(out, brushes->Dict.getUnsafe(brushKey((prepared.brush, prepared.mode))))
  varint(out, widths->Dict.getUnsafe(prepared.width->Int.toString))
  let pressure = pressured && prepared.stroke.pressure == Some(true)
  let gravity = prepared.stroke.gravity == Some(true)
  varint(out, flagsOf(~straight, ~area, ~dot, ~pressure, ~gravity, ~cuts=!area && prepared.stroke.cuts != None))
  let box = prepared.box
  let left = Math.floor(onQuarter(box.left))
  let top = Math.floor(onQuarter(box.top))
  zigzag(out, left->Float.toInt)
  zigzag(out, top->Float.toInt - bandTop)
  varint(out, Math.Int.max(0, Math.ceil(onQuarter(box.right) -. left)->Float.toInt))
  varint(out, Math.Int.max(0, Math.ceil(onQuarter(box.bottom) -. top)->Float.toInt))
  let curves: writer = []
  writesCurves(curves, prepared)
  let channels: writer = []
  // The width that the gravity gave each point goes in the channel of the
  // pressure, also in a file with no pressure.
  writesChannels(channels, prepared, ~pressured=pressured || gravity, ~timed)
  let count = switch prepared.line {
  | Single(_) => 0
  | Straight(points) => points->Array.length - 1
  | Bezier(curves) => curves->Array.length
  }
  varint(out, count)
  varint(out, curves->Array.length + channels->Array.length)
  varint(out, curves->Array.length)
  appends(out, curves)
  appends(out, channels)
}

/** The pieces of one cut share an order number in memory: in the file each
 * stroke needs its own number, so a tie moves up by one. */
let prepares = (strokes: array<Pad.stroke>, settings: Ink.settings) => {
  let prepared = strokes->Array.mapWithIndex((stroke, index): prepared => {
    let line = Pad.lineOf(stroke, settings)
    {
      stroke,
      order: stroke.order->Option.getOr((index + 1) * 16),
      line,
      brush: Pad.brushOf(stroke),
      mode: Pad.modeOf(stroke),
      ink: stroke.ink->Option.getOr(Ink.textInk),
      width: Math.round(Pad.widthOf(stroke, settings) *. 100.)->Float.toInt,
      box: Ink.lineBox(line),
      widths: widthsOf(stroke, line, settings),
    }
  })
  let highest = ref(-1)
  prepared
  ->Array.toSorted((a, b) => Int.toFloat(a.order) -. Int.toFloat(b.order))
  ->Array.map(one => {
    let order = Math.Int.max(one.order, highest.contents + 1)
    highest := order
    {...one, order}
  })
}

let bandOf = (prepared: prepared) =>
  startOf(prepared.line)->Option.mapOr(0, start => Math.floor(start.y /. bandHeight)->Float.toInt)

let tableOf = (values: array<'a>, keyOf: 'a => string) => {
  let index = Dict.make()
  let table = []
  values->Array.forEach(value => {
    let key = keyOf(value)
    if index->Dict.get(key)->Option.isNone {
      index->Dict.set(key, table->Array.length)
      table->Array.push(value)
    }
  })
  (table, index)
}

/** A line as a reader reads it, on quarters of a pad unit. */
let onQuarters = (line: Ink.line) => {
  let on = (point: Ink.point) => {...point, x: onQuarter(point.x), y: onQuarter(point.y)}
  switch line {
  | Single(one) => Ink.Single(on(one))
  | Straight(points) => Straight(points->Array.map(on))
  | Bezier(curves) => Bezier(curves->Array.map(c => {...c, p0: on(c.p0), c1: on(c.c1), c2: on(c.c2), p3: on(c.p3)}))
  }
}

/** The box of a stroke's ink as a reader draws it: a line with its widest
 * half width, as the painter's R-tree holds it, or a paint area's outline. */
let inkBoxOf = (prepared: prepared, settings: Ink.settings) => {
  let line = onQuarters(prepared.line)
  switch prepared.stroke.area {
  | Some(_) => Ink.lineBox(line)
  | None => {
      let (_, box) = Ribbons.inkBoxOf(prepared.stroke, line, ~settings)
      box
    }
  }
}

/** A band's box in quarters of a pad unit, rounded outward: left, top,
 * right, bottom. */
let writesBox = (out: writer, box: Ink.bounds) =>
  if box.left <= box.right && box.top <= box.bottom {
    zigzag(out, Math.floor(box.left *. 4.)->Float.toInt)
    zigzag(out, Math.floor(box.top *. 4.)->Float.toInt)
    zigzag(out, Math.ceil(box.right *. 4.)->Float.toInt)
    zigzag(out, Math.ceil(box.bottom *. 4.)->Float.toInt)
  } else {
    [0, 0, 0, 0]->Array.forEach(value => zigzag(out, value))
  }

let joined: array<bytes> => bytes = %raw(`parts => {
  const all = new Uint8Array(parts.reduce((sum, part) => sum + part.length, 0))
  let at = 0
  for (const part of parts) { all.set(part, at); at += part.length }
  return all
}`)

/** The type of the picture of a preview. */
type image = Jpeg | Png | Webp

/** A small picture of the drawing, ready to show: its bytes, its size in
 * pixels, and the frame of the drawing that it shows, in pad units. */
type preview = {image: image, width: int, height: int, frame: Ink.bounds, data: bytes}

let imageCode = image =>
  switch image {
  | Jpeg => 0
  | Png => 1
  | Webp => 2
  }

let writesPreview = ({image, width, height, frame, data}: preview) => {
  let start: writer = []
  varint(start, imageCode(image))
  varint(start, width)
  varint(start, height)
  writesBox(start, frame)
  joined([ofInts(start), data])
}

let kindCode = (kind: Layers.kind) =>
  switch kind {
  | Halves => 1
  | Cells => 2
  | Crisp => 3
  | Dry => 4
  }

/** A layer as the file holds it: its kind, its scale, how it is compressed
 * (0 raw, 1 deflate, 2 WebP) and its bytes. */
type coded = {kind: int, scale: int, coding: int, data: bytes}

let codes = async (layer: Layers.t, ~webp: option<Webp.encoder>): coded => {
  let (coding, data) = switch (webp, layer.kind) {
  | (Some(encode), Cells | Crisp | Dry) => (2, await encode(layer.bytes, Layers.sideOf(layer.scale)))
  | _ =>
    switch await deflates(layer.bytes) {
    | Some(data) => (1, data)
    | None => (0, layer.bytes)
    }
  }
  {kind: kindCode(layer.kind), scale: layer.scale, coding, data}
}

type memory
type saved = {version: int, loss: int, webp: option<Webp.encoder>, layers: array<coded>}
let saves: memory = %raw(`new WeakMap()`)
@send external savedOf: (memory, Wet.tile) => option<saved> = "get"
@send external remembers: (memory, Wet.tile, saved) => unit = "set"

/** The layers of a tile. A tile that did not change since the last save keeps
 * its bytes. */
let layersOf = async (tile: Wet.tile, ~loss, ~webp) =>
  switch saves->savedOf(tile) {
  | Some(last) if last.version == tile.version && last.loss == loss && last.webp === webp => last.layers
  | _ => {
      let version = tile.version
      let layers = []
      let raw = Layers.of_(tile, ~loss)
      for index in 0 to raw->Array.length - 1 {
        layers->Array.push(await codes(raw->Array.getUnsafe(index), ~webp))
      }
      saves->remembers(tile, {version, loss, webp, layers})
      layers
    }
  }

/** The table of the tiles, and their bytes. A bare tile is in neither. */
let writesTiles = async (paper: Wet.t, ~loss, ~webp) => {
  let tiles =
    paper.tiles
    ->Dict.valuesToArray
    ->Array.toSorted((a, b) => Int.toFloat(a.row == b.row ? a.column - b.column : a.row - b.row))
  let rows: writer = []
  let data = []
  let count = ref(0)
  for index in 0 to tiles->Array.length - 1 {
    let tile = tiles->Array.getUnsafe(index)
    let layers = await layersOf(tile, ~loss, ~webp)
    if layers != [] {
      count := count.contents + 1
      zigzag(rows, tile.column)
      zigzag(rows, tile.row)
      varint(rows, layers->Array.length)
      layers->Array.forEach(layer => {
        varint(rows, layer.kind)
        varint(rows, layer.scale)
        varint(rows, layer.coding)
        varint(rows, layer.data->byteCount)
        data->Array.push(layer.data)
      })
    }
  }
  let table: writer = []
  varint(table, count.contents)
  (joined([ofInts(table), ofInts(rows)]), data)
}

let index = (all: array<string>, value) => Math.Int.max(0, all->Array.indexOf(value))

/** The page settings: the switches, the page color, the desk color when it
 * is not the theme's ground, the guides as a place in their list, the
 * spacing in mm, and the margin width as a place in its list. */
let writesPage = (out: writer, page: Pages.t) => {
  varint(out, (page.on ? 1 : 0) + (page.margin ? 2 : 0) + (page.desk == "" ? 0 : 4))
  writesColor(out, page.color)
  if page.desk != "" {
    writesColor(out, page.desk)
  }
  varint(out, index(Pages.guideKinds, page.guides))
  varint(out, Math.round(page.spacing)->Float.toInt)
  varint(out, index(Pages.marginWidths, page.marginWidth))
}

/** The file of these strokes, with pressure and time only if asked, the
 * box of each band unless asked not to, as an older pen wrote it, and the
 * page settings when they are given: a band is stored raw if the browser
 * cannot deflate it.
 *
 * `paper` is the paint of wet paper. No byte of it changes by more than
 * `loss`, of 255: 1 by default, and 0 keeps the paint as it is. WebP
 * compresses it. With `~webp=None`, deflate does: the file is then about 1.6
 * times larger. Do not paint while it runs. `Saving.preview` makes the `preview`. `angle` is
 * how far the person left the drawing turned, in radians, and `canvas` is `pad.canvas`. */
let encode = async (
  strokes: array<Pad.stroke>,
  settings: Ink.settings,
  ~withPressure=false,
  ~withTime=false,
  ~withBoxes=true,
  ~page: option<Pages.t>=?,
  ~paper: option<Wet.t>=?,
  ~loss=1,
  ~webp: option<Webp.encoder>=Some(Webp.encode),
  ~preview: option<preview>=?,
  ~angle=0.,
  ~canvas: option<Pad.canvas>=?,
): bytes => {
  let prepared = prepares(strokes, settings)
  let (inkTable, inks) = tableOf(prepared->Array.map(one => one.ink), inkKey)
  let (brushTable, brushes) = tableOf(prepared->Array.map(one => (one.brush, one.mode)), brushKey)
  let (widthTable, widths) = tableOf(prepared->Array.map(one => one.width), one => Int.toString(one))
  let groups = Dict.make()
  prepared->Array.forEach(one => {
    let key = bandOf(one)->Int.toString
    switch groups->Dict.get(key) {
    | Some(group) => group->Array.push(one)
    | None => groups->Dict.set(key, [one])
    }
  })
  let numbers =
    groups->Dict.keysToArray->Array.map(key => key->Int.fromString->Option.getOr(0))->Array.toSorted((a, b) =>
      Int.toFloat(a) -. Int.toFloat(b)
    )
  let bands = []
  for index in 0 to numbers->Array.length - 1 {
    let number = numbers->Array.getUnsafe(index)
    let group = groups->Dict.getUnsafe(number->Int.toString)->Array.toSorted((a, b) =>
      Int.toFloat(a.order) -. Int.toFloat(b.order)
    )
    let bandTop = number * bandHeight->Float.toInt
    let previous = ref(0)
    let body: writer = []
    group->Array.forEach(one => {
      writesStroke(body, one, ~inks, ~brushes, ~widths, ~previous=previous.contents, ~bandTop, ~pressured=withPressure, ~timed=withTime)
      previous := one.order
    })
    let lowest = group->Array.reduce(Float.Constants.negativeInfinity, (most, one) => Math.max(most, onQuarter(one.box.bottom)))
    let raw = ofInts(body)
    let deflated = await deflates(raw)
    let (data, compressed) = switch deflated {
    | Some(data) => (data, true)
    | None => (raw, false)
    }
    let box = group->Array.reduce(Ink.empty, (box, one) => Rtree.union(box, inkBoxOf(one, settings)))
    bands->Array.push((number, lowest, group->Array.length, data, compressed, box))
  }
  let inkPart: writer = []
  varint(inkPart, inkTable->Array.length)
  inkTable->Array.forEach(one => writesInk(inkPart, one))
  let brushPart: writer = []
  varint(brushPart, brushTable->Array.length)
  brushTable->Array.forEach(((one, _): (Brush.t, int)) => {
    writesString(brushPart, one.id)
    varint(brushPart, Math.round(one.opacity *. 100.)->Float.toInt)
  })
  let widthPart: writer = []
  varint(widthPart, widthTable->Array.length)
  widthTable->Array.forEach(one => varint(widthPart, one))
  let bandPart: writer = []
  varint(bandPart, bands->Array.length)
  bands->Array.forEach(((number, lowest, count, data, compressed, _)) => {
    zigzag(bandPart, number)
    zigzag(bandPart, Math.ceil(lowest)->Float.toInt)
    varint(bandPart, count)
    varint(bandPart, data->byteCount * 2 + (compressed ? 1 : 0))
  })
  let header: writer = []
  varint(header, format)
  let boxPart: writer = []
  bands->Array.forEach(((_, _, _, _, _, box)) => writesBox(boxPart, box))
  let parts = preview->Option.mapOr([], preview => [(7, writesPreview(preview))])
  parts->Array.pushMany([(1, inkPart), (2, brushPart), (3, widthPart), (4, bandPart)]->Array.map(((tag, part)) => (tag, ofInts(part))))
  if withBoxes {
    parts->Array.push((5, ofInts(boxPart)))
  }
  page->Option.forEach(page => {
    let pagePart: writer = []
    writesPage(pagePart, page)
    parts->Array.push((6, ofInts(pagePart)))
  })
  // In hundredths of a degree. An older pen skips the part.
  let turn = Math.round(angle *. 18000. /. Math.Constants.pi)->Float.toInt
  if turn != 0 {
    let turnPart: writer = []
    zigzag(turnPart, turn)
    parts->Array.push((9, ofInts(turnPart)))
  }
  // The mode of each entry of the table of brushes, only when a line mixes. A stroke
  // takes no byte more. An older pen skips the part, and its lines cover.
  if brushTable->Array.some(((_, mode)) => mode != 0) {
    let modePart: writer = []
    brushTable->Array.forEach(((_, mode)) => varint(modePart, mode))
    parts->Array.push((11, ofInts(modePart)))
  }
  // In whole pad units, then the color around it when there is one. An older pen skips the part.
  canvas->Option.forEach(({width, height, ?around}) => {
    let canvasPart: writer = []
    varint(canvasPart, Math.round(width)->Float.toInt)
    varint(canvasPart, Math.round(height)->Float.toInt)
    around->Option.forEach(color => writesColor(canvasPart, color))
    parts->Array.push((10, ofInts(canvasPart)))
  })
  let paint = switch paper {
  | Some(paper) => {
      let (table, data) = await writesTiles(paper, ~loss, ~webp)
      if data != [] {
        parts->Array.push((8, table))
      }
      data
    }
  | None => []
  }
  varint(header, parts->Array.length)
  let tagged = parts->Array.flatMap(((tag, part)) => {
    let start: writer = []
    varint(start, tag)
    varint(start, part->byteCount)
    [ofInts(start), part]
  })
  joined([ofInts(header), ...tagged, ...bands->Array.map(((_, _, _, data, _, _)) => data), ...paint])
}

// Reading.

type reader = {data: bytes, mutable at: int}

let rec readsVarint = (r: reader, ~shift=1, ~sum=0) => {
  let byte = r.data->byteAt(r.at)
  r.at = r.at + 1
  if byte < 128 {
    sum + byte * shift
  } else {
    readsVarint(r, ~shift=shift * 128, ~sum=sum + (byte - 128) * shift)
  }
}

let readsZigzag = (r: reader) => {
  let value = readsVarint(r)
  mod(value, 2) == 0 ? value / 2 : -(value + 1) / 2
}

let readsString = (r: reader) => {
  let length = readsVarint(r)
  let values = Array.fromInitializer(~length, index => r.data->byteAt(r.at + index))
  r.at = r.at + length
  ofUtf8(values)
}

let readsColor = (r: reader) => {
  let digit = index => {
    let text = r.data->byteAt(r.at + index)->Int.toString(~radix=16)
    text->String.length == 1 ? "0" ++ text : text
  }
  let color = `#${digit(0)}${digit(1)}${digit(2)}${digit(3)}`
  r.at = r.at + 4
  color
}

/** An ink. A reader draws the fallback color of a kind it does not know. */
let readsInk = (r: reader): Ink.ink => {
  let fallback = readsColor(r)
  let kind = readsVarint(r)
  let length = readsVarint(r)
  let finish = r.at + length
  let ink: Ink.ink = switch kind {
  | 0 => {
      let palette = readsString(r)
      let place = readsVarint(r)
      let dark = readsColor(r)
      Cell({palette, place, light: fallback, dark})
    }
  | 2 => {
      let lane = readsVarint(r)
      let dark = readsColor(r)
      Lane({lane, light: fallback, dark})
    }
  | _ => Plain(fallback)
  }
  r.at = finish
  ink
}

/** The table of bands, and where the bands start. A band's box holds its
 * ink: a file from an older pen has none. */
type band = {
  number: int,
  lowest: float,
  strokes: int,
  length: int,
  deflated: bool,
  offset: int,
  box: option<Ink.bounds>,
}

/** A layer of a tile in the file, and where its bytes are. */
type layer = {kind: int, scale: int, coding: int, length: int, offset: int}

/** A tile of paint, by its place among the tiles of 256 pad units. */
type tile = {column: int, row: int, layers: array<layer>}

/** The page settings are none in a file from an older pen, and so are the
 * tiles. */
type table = {
  inks: array<Ink.ink>,
  brushes: array<Brush.t>,
  /** The mixing mode of each brush, when a line mixes. */
  modes: array<int>,
  widths: array<float>,
  bands: array<band>,
  page: option<Pages.t>,
  /** In radians. A straight drawing has no such part. */
  angle: float,
  canvas: option<Pad.canvas>,
  tiles: array<tile>,
  data: bytes,
}

/** Page settings: a place out of its list reads as the default. */
let readsPage = (r: reader): Pages.t => {
  let flags = readsVarint(r)
  let color = readsColor(r)
  let desk = Int.bitwiseAnd(flags, 4) == 0 ? "" : readsColor(r)
  let pick = (all: array<string>, default) => all[readsVarint(r)]->Option.getOr(default)
  let guides = pick(Pages.guideKinds, Pages.defaults.guides)
  let spacing = switch Int.toFloat(readsVarint(r)) {
  | mm if Pages.spacings->Array.includes(mm) => mm
  | _ => Pages.defaults.spacing
  }
  let marginWidth = pick(Pages.marginWidths, Pages.defaults.marginWidth)
  {desk, on: Int.bitwiseAnd(flags, 1) != 0, color, guides, spacing, margin: Int.bitwiseAnd(flags, 2) != 0, marginWidth}
}

let readsBox = (r: reader): Ink.bounds => {
  let left = ofQuarter(readsZigzag(r))
  let top = ofQuarter(readsZigzag(r))
  let right = ofQuarter(readsZigzag(r))
  let bottom = ofQuarter(readsZigzag(r))
  {left, top, right, bottom}
}

/** Reads the header, the table of bands and the table of tiles, without decompressing a band. */
let table = (data: bytes): table => {
  let r = {data, at: 0}
  if !reads(readsVarint(r)) {
    JsError.throwWithMessage(`not a pen file of format 2 or ${format->Int.toString}`)
  }
  let inks = ref([])
  let brushes: ref<array<Brush.t>> = ref([])
  let modes = ref([])
  let widths = ref([])
  let entries = ref([])
  let boxes = ref([])
  let page = ref(None)
  let angle = ref(0.)
  let canvas = ref(None)
  let placed: ref<array<tile>> = ref([])
  let parts = readsVarint(r)
  for _ in 1 to parts {
    let tag = readsVarint(r)
    let length = readsVarint(r)
    let finish = r.at + length
    switch tag {
    | 1 => inks := Array.fromInitializer(~length=readsVarint(r), _ => readsInk(r))
    | 2 =>
      brushes :=
        Array.fromInitializer(~length=readsVarint(r), _ => {
          let id = readsString(r)
          let opacity = Int.toFloat(readsVarint(r)) /. 100.
          ({id, opacity}: Brush.t)
        })
    | 3 => widths := Array.fromInitializer(~length=readsVarint(r), _ => Int.toFloat(readsVarint(r)) /. 100.)
    | 4 =>
      entries :=
        Array.fromInitializer(~length=readsVarint(r), _ => {
          let number = readsZigzag(r)
          let lowest = Int.toFloat(readsZigzag(r))
          let strokes = readsVarint(r)
          let coded = readsVarint(r)
          (number, lowest, strokes, coded / 2, mod(coded, 2) == 1)
        })
    | 5 =>
      while r.at < finish {
        boxes.contents->Array.push(readsBox(r))
      }
    | 6 => page := Some(readsPage(r))
    | 11 =>
      while r.at < finish {
        modes.contents->Array.push(readsVarint(r))
      }
    | 9 => angle := Int.toFloat(readsZigzag(r)) *. Math.Constants.pi /. 18000.
    | 10 => {
        let width = Int.toFloat(readsVarint(r))
        let height = Int.toFloat(readsVarint(r))
        let sheet: Pad.canvas = {width, height, around: ?(r.at < finish ? Some(readsColor(r)) : None)}
        canvas := Some(sheet)
      }
    | 8 =>
      placed :=
        Array.fromInitializer(~length=readsVarint(r), _ => {
          let column = readsZigzag(r)
          let row = readsZigzag(r)
          let layers = Array.fromInitializer(~length=readsVarint(r), _ => {
            let kind = readsVarint(r)
            let scale = readsVarint(r)
            let coding = readsVarint(r)
            {kind, scale, coding, length: readsVarint(r), offset: 0}
          })
          {column, row, layers}
        })
    | _ => ()
    }
    r.at = finish
  }
  let bands = []
  let offset = ref(r.at)
  entries.contents->Array.forEachWithIndex(((number, lowest, strokes, length, deflated), index) => {
    let box = boxes.contents[index]
    bands->Array.push({number, lowest, strokes, length, deflated, offset: offset.contents, box})
    offset := offset.contents + length
  })
  // The bytes of the tiles come after the bands, in the order of their table.
  let tiles = placed.contents->Array.map(tile => {
    ...tile,
    layers: tile.layers->Array.map(layer => {
      let start = offset.contents
      offset := start + layer.length
      {...layer, offset: start}
    }),
  })
  {inks: inks.contents, brushes: brushes.contents, modes: modes.contents, widths: widths.contents, bands, page: page.contents, angle: angle.contents, canvas: canvas.contents, tiles, data}
}

/** The bands that meet a view. A band with no box may meet any view. */
let bandsIn = (file: table, view: Ink.bounds) =>
  file.bands->Array.filter(band => band.box->Option.mapOr(true, box => Ink.near(box, view, 0.)))

/** The tiles of paint that meet a view. */
let tilesIn = (file: table, view: Ink.bounds) =>
  file.tiles->Array.filter(({column, row}) => {
    let (left, top) = (Int.toFloat(column) *. Wet.side, Int.toFloat(row) *. Wet.side)
    Ink.near({left, top, right: left +. Wet.side, bottom: top +. Wet.side}, view, 0.)
  })

/** One tile of paint, decompressed. A layer of a kind that this pen does
 * not know is not shown. */
let readsTile = async (file: table, tile: tile, ~scale=?, ~webp: Webp.decoder=Webp.decode): Wet.tile => {
  let layers = []
  for index in 0 to tile.layers->Array.length - 1 {
    let {kind, scale, coding, length, offset} = tile.layers->Array.getUnsafe(index)
    let known: option<Layers.kind> = switch kind {
    | 1 => Some(Halves)
    | 2 => Some(Cells)
    | 3 => Some(Crisp)
    | 4 => Some(Dry)
    | _ => None
    }
    switch known {
    | Some(kind) => {
        let slice = file.data->sliceBytes(offset, offset + length)
        let bytes = switch coding {
        | 0 => slice
        | 1 => inflate(slice)
        | 2 => await webp(slice)
        | _ => JsError.throwWithMessage("the paint of this pen file needs a newer pen")
        }
        let side = Layers.sideOf(scale)
        if bytes->byteCount != side * side * (kind == Halves ? 8 : 4) {
          JsError.throwWithMessage("a tile of this pen file is damaged")
        }
        layers->Array.push(({kind, scale, bytes}: Layers.t))
      }
    | None => ()
    }
  }
  Layers.tileOf(~column=tile.column, ~row=tile.row, ~scale?, layers)
}

/** All the paint of a file: bare paper from an older pen. The paper has the scale of
 * the file, on any device. A file whose paint has one cell for a unit, as before
 * 2026-12-29, takes the scale of this screen. */
let paperOf = async (data: bytes, ~webp: Webp.decoder=Webp.decode): Wet.t => {
  let file = table(data)
  let finest = file.tiles->Array.reduce(1, (most, tile) =>
    tile.layers->Array.reduce(most, (most, layer) => Math.Int.max(most, layer.scale))
  )
  let scale = finest > 1 ? finest : Wet.ofScreen()
  let paper = Wet.make(~scale)
  for index in 0 to file.tiles->Array.length - 1 {
    let tile = await readsTile(file, file.tiles->Array.getUnsafe(index), ~scale, ~webp)
    paper.tiles->Dict.set(Wet.keyOf(tile.column, tile.row), Wet.sharpened(tile, scale))
  }
  paper
}

/** The preview of a file, read with nothing else. The start of the file is
 * enough. None when the file has no preview, or when `data` ends before the
 * preview does. */
let previewOf = (data: bytes): option<preview> => {
  let r = {data, at: 0}
  if data->byteCount < 12 || !reads(readsVarint(r)) || readsVarint(r) == 0 || readsVarint(r) != 7 {
    None
  } else {
    let length = readsVarint(r)
    let finish = r.at + length
    if finish > data->byteCount {
      None
    } else {
      let code = readsVarint(r)
      let width = readsVarint(r)
      let height = readsVarint(r)
      let frame = readsBox(r)
      let known = switch code {
      | 0 => Some(Jpeg)
      | 1 => Some(Png)
      | 2 => Some(Webp)
      | _ => None
      }
      known->Option.map(image => {image, width, height, frame, data: data->sliceBytes(r.at, finish)})
    }
  }
}

/** The type of the picture of a preview, for a browser. */
let mimeOf = image =>
  switch image {
  | Jpeg => "image/jpeg"
  | Png => "image/png"
  | Webp => "image/webp"
  }

let addresses: (bytes, string) => string = %raw(`(data, type) => URL.createObjectURL(new Blob([data], {type}))`)

/** The address of the picture, for the `src` of an `<img>`. The browser keeps
 * the picture until `revokes`. */
let urlOf = ({image, data}: preview) => addresses(data, mimeOf(image))
let revokes: string => unit = %raw(`url => URL.revokeObjectURL(url)`)

let readsPoint = (r: reader, last: ref<(int, int)>): Ink.point => {
  let (lx, ly) = last.contents
  let (x, y) = (lx + readsZigzag(r), ly + readsZigzag(r))
  last := (x, y)
  {x: ofQuarter(x), y: ofQuarter(y), p: 1.}
}

/** The strokes of one band, decompressed: a stroke's `raw` holds points along
 * its curves. */
let readsBand = (file: table, band: band): array<Pad.stroke> => {
  let slice = file.data->sliceBytes(band.offset, band.offset + band.length)
  let body = band.deflated ? inflate(slice) : slice
  let r = {data: body, at: 0}
  let bandTop = band.number * bandHeight->Float.toInt
  let previous = ref(0)
  Array.fromInitializer(~length=band.strokes, _ => {
    let order = previous.contents + readsVarint(r)
    previous := order
    let ink = file.inks->Array.getUnsafe(readsVarint(r))
    let brushAt = readsVarint(r)
    let brush = file.brushes->Array.getUnsafe(brushAt)
    let mix =
      file.modes[brushAt]
      ->Option.flatMap(mode => mode == 0 ? None : Mix.modes[mode])
      ->Option.map(mode => mode.name)
    let width = file.widths->Array.getUnsafe(readsVarint(r))
    let flags = readsVarint(r)
    let straight = mod(flags, 2) == 1
    let isArea = mod(flags / 2, 2) == 1
    let dot = mod(flags / 4, 2) == 1
    let pressure = mod(flags / 8, 2) == 1
    let gravity = mod(flags / 16, 2) == 1
    let isCut = mod(flags / 32, 2) == 1
    ignore(readsZigzag(r))
    ignore(readsZigzag(r) + bandTop)
    ignore(readsVarint(r))
    ignore(readsVarint(r))
    let count = readsVarint(r)
    let length = readsVarint(r)
    let curveBytes = readsVarint(r)
    let curvesEnd = r.at + curveBytes
    let finish = r.at + length
    let x = readsZigzag(r)
    let y = readsZigzag(r)
    let start = (x, y)
    let last = ref(start)
    let startPoint: Ink.point = {x: ofQuarter(x), y: ofQuarter(y), p: 1.}
    let ends = []
    let line: Ink.line = if dot {
      Single(startPoint)
    } else if straight {
      Straight([
        startPoint,
        ...Array.fromInitializer(~length=count, _ => {
          let one = readsPoint(r, last)
          ends->Array.push(one)
          one
        }),
      ])
    } else {
      let previous = ref(startPoint)
      Bezier(
        Array.fromInitializer(~length=count, _ => {
          let c1 = readsPoint(r, last)
          let c2 = readsPoint(r, last)
          let p3 = readsPoint(r, last)
          ends->Array.push(p3)
          let curve: Ink.cubic = {p0: previous.contents, c1, c2, p3, from: 0, to: 0}
          previous := p3
          curve
        }),
      )
    }
    let cuts = if isArea || isCut {
      let cuts = readsVarint(r)
      Some(
        Array.fromInitializer(~length=cuts, _ => {
          let a = readsPoint(r, last)
          let b = readsPoint(r, last)
          let width = Int.toFloat(readsVarint(r)) /. 100.
          ({a, b, width}: Ink.cut)
        }),
      )
    } else {
      None
    }
    r.at = curvesEnd
    let points = [startPoint, ...ends]
    let readsEach = (write: (Ink.point, float) => unit) => {
      let value = ref(0)
      points->Array.forEach(point => {
        value := value.contents + readsZigzag(r)
        write(point, Int.toFloat(value.contents))
      })
    }
    // One factor for each point of `raw`, which has `places` points on each curve.
    let widths = ref(None)
    let readsWidths = (~finish) => {
      let count = readsVarint(r)
      let value = ref(0)
      let values = []
      while r.at < finish {
        value := value.contents + readsZigzag(r)
        values->Array.push(Int.toFloat(value.contents) /. 1000.)
      }
      let each = switch line {
      | Bezier(_) => places / Math.Int.max(1, count)
      | _ => 1
      }
      let last = values->Array.length - 1
      widths :=
        Some(
          Array.fromInitializer(~length=last * each + 1, index => {
            let a = values->Array.getUnsafe(index / each)
            let b = values[index / each + 1]->Option.getOr(a)
            a +. (b -. a) *. Int.toFloat(mod(index, each)) /. Int.toFloat(each)
          }),
        )
    }
    let channels = readsVarint(r)
    for _ in 1 to channels {
      let id = readsVarint(r)
      let bytes = readsVarint(r)
      let channelEnd = r.at + bytes
      switch id {
      | 1 => readsEach((point, value) => point->setPressure(value /. 100.))
      | 2 => readsEach((point, value) => point->setTime(value))
      | 3 => readsEach((point, value) => point->setAltitude(value /. 100.))
      | 4 => readsEach((point, value) => point->setAzimuth(value /. 100.))
      | 5 => readsWidths(~finish=channelEnd)
      | _ => ()
      }
      r.at = channelEnd
    }
    r.at = finish
    let raw = Ink.along(line)
    let stroke: Pad.stroke = {
      id: order->Int.toString,
      order,
      raw,
      // A count that does not fit the points comes from a pen that this one does not know.
      widths: ?(
        widths.contents->Option.flatMap(all =>
          all->Array.length == raw->Array.length ? Some(all) : None
        )
      ),
      ink,
      brush,
      ?mix,
      width,
      line,
      area: ?(isArea ? cuts : None),
      cuts: ?(isCut && !isArea ? cuts : None),
      pressure: ?(pressure ? Some(true) : None),
      gravity: ?(gravity ? Some(true) : None),
    }
    stroke
  })
}

/** Every stroke of a file, in the time order of their numbers. */
let decode = (data: bytes): array<Pad.stroke> => {
  let file = table(data)
  file.bands
  ->Array.flatMap(band => readsBand(file, band))
  ->Array.toSorted((a, b) => Int.toFloat(a.order->Option.getOr(0)) -. Int.toFloat(b.order->Option.getOr(0)))
}

/** The page settings of a file: a file from an older pen has none. */
let pageOf = (data: bytes): option<Pages.t> => table(data).page

/** These bytes are the whole file, not only its start. */
let isWhole = (data: bytes) =>
  switch table(data) {
  | exception _ => false
  | {bands, tiles} => {
      let ends = [
        ...bands->Array.map(band => band.offset + band.length),
        ...tiles->Array.flatMap(tile => tile.layers->Array.map(layer => layer.offset + layer.length)),
      ]
      ends->Array.every(finish => finish <= data->byteCount)
    }
  }

/** How far the person left the drawing turned, in radians, clockwise: 0 in a file from
 * an older pen. The frame of the preview is turned by it, around its middle. */
let angleOf = (data: bytes) => table(data).angle

/** The canvas of the drawing, or none for a paper with no end. */
let canvasOf = (data: bytes) => table(data).canvas

let toBase64: bytes => string = %raw(`bytes => {
  let text = ""
  for (let i = 0; i < bytes.length; i += 32766) text += String.fromCharCode.apply(null, bytes.subarray(i, i + 32766))
  return btoa(text)
}`)

let ofBase64: string => bytes = %raw(`text => Uint8Array.from(atob(text), one => one.charCodeAt(0))`)
