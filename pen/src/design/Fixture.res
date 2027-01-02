// What the scenarios share: a host that keeps the pad's settings and hears
// their changes, a pad on it, and the pointer events of a pen and of
// fingers, in screen points.

/** The host: the settings it saved, and every change it heard. */
type host = {mutable saved: option<JSON.t>, heard: array<JSON.t>}

let host = (): host => {saved: None, heard: []}

/** The saved settings with the finger mode on, and no pen met: one finger draws. A
 * line keeps its width on the screen. */
let withFinger = (saved: option<JSON.t>, ~on=true): option<JSON.t> =>
  on
    ? Some(
        Object(
          Dict.fromArray([
            ("finger", JSON.Boolean(true)),
            ("screenWidth", JSON.Boolean(true)),
            ...switch saved {
            | Some(Object(fields)) => fields->Dict.toArray->Array.filter(((name, _)) => name != "finger" && name != "screenWidth")
            | _ => []
            },
          ]),
        ),
      )
    : saved

/** A pad made from what the host saved, that tells the host each change.
 * With `finger`, one finger draws. */
let pad = (~finger=false, host: host) =>
  Pad.make(
    ~settings=?host.saved->withFinger(~on=finger),
    ~onSettings=json => {
      host.saved = Some(json)
      host.heard->Array.push(json)
    },
  )

/** "x,y x,y …" as points, at full pressure. */
let points = (text: string): array<Ink.point> =>
  text
  ->String.trim
  ->String.split(" ")
  ->Array.filter(word => word != "")
  ->Array.map(word =>
    switch word->String.split(",")->Array.map(Float.fromString) {
    | [Some(x), Some(y)] => ({x, y, p: 1.}: Ink.point)
    | _ => JsError.throwWithMessage(`not a point: ${word}`)
    }
  )

let written = (points: array<Ink.point>) =>
  points
  ->Array.map(point => `${Ink.number(point.x)},${Ink.number(point.y)}`)
  ->Array.join(" ")

let pen = 1
let fingers = ref(10)

let pointer = (~id, ~kind, ~x, ~y, ~pressure=1., ~t=?): Gesture.pointer => {id, kind, x, y, pressure, ?t}

/** A hold on the mix button, a slide to the pixels above the modes and a lift. */
let turnsToPixels = (pad: Pad.t, ~kind: Gesture.kind=Pen) => {
  let above = Pad.mixGrid(pad).beyond->Option.getOrThrow(~message="the modes show no pixels")
  let place = Pad.trayPlace(pad)
  let at: Tray.pointer = {id: pen, kind, x: place.x, y: place.y}
  let to = {...at, x: above.x, y: above.y}
  pad.trays(Down(at, Extra(Blend)))
  pad.trays(Held(pen))
  pad.trays(Move(to))
  pad.trays(Up(to))
}

/** The pen draws through screen points. */
let draws = (pad: Pad.t, points: array<Ink.point>) =>
  points->Array.forEachWithIndex((point, index) => {
    let at = pointer(~id=pen, ~kind=Pen, ~x=point.x, ~y=point.y, ~pressure=point.p, ~t=?point.t)
    let at = {...at, turn: ?point.turn}
    pad.takes(index == 0 ? Down(at) : Move(at))
    if index == points->Array.length - 1 {
      pad.takes(Up(at))
    }
  })

let finger = () => {
  fingers := fingers.contents + 1
  fingers.contents
}

let taps = (pad: Pad.t, x, y) => {
  let id = finger()
  pad.takes(Down(pointer(~id, ~kind=Touch, ~x, ~y)))
  pad.takes(Up(pointer(~id, ~kind=Touch, ~x, ~y)))
}

let drags = (pad: Pad.t, (x0, y0), (x1, y1)) => {
  let id = finger()
  pad.takes(Down(pointer(~id, ~kind=Touch, ~x=x0, ~y=y0)))
  [0.25, 0.5, 0.75, 1.]->Array.forEach(t =>
    pad.takes(Move(pointer(~id, ~kind=Touch, ~x=x0 +. (x1 -. x0) *. t, ~y=y0 +. (y1 -. y0) *. t)))
  )
  pad.takes(Up(pointer(~id, ~kind=Touch, ~x=x1, ~y=y1)))
}

/** One finger goes from one screen point to another in that many ms,
 * stays still for `rest` ms, then lifts. */
let flicks = (pad: Pad.t, (x0, y0), (x1, y1), ~ms, ~rest=0.) => {
  let id = finger()
  pad.takes(Down(pointer(~id, ~kind=Touch, ~x=x0, ~y=y0, ~t=0.)))
  [0.25, 0.5, 0.75, 1.]->Array.forEach(t =>
    pad.takes(
      Move(pointer(~id, ~kind=Touch, ~x=x0 +. (x1 -. x0) *. t, ~y=y0 +. (y1 -. y0) *. t, ~t=ms *. t)),
    )
  )
  pad.takes(Up(pointer(~id, ~kind=Touch, ~x=x1, ~y=y1, ~t=ms +. rest)))
}

/** One animation frame, in ms. */
let frame = 16.

/** The view's timer, frame by frame: the finger `id` stays down until
 * `ms` after it touched. */
let rests = (pad: Pad.t, id, ms) => {
  let t = ref(frame)
  while t.contents < ms {
    pad.rests(id, t.contents)
    t := t.contents +. frame
  }
  pad.rests(id, ms)
}

/** One finger touches a screen point and stays still for `ms`, with the
 * view's timer. It does not lift: the answer is its id. */
let staysStill = (pad: Pad.t, x, y, ms) => {
  let id = finger()
  pad.takes(Down(pointer(~id, ~kind=Touch, ~x, ~y, ~t=0.)))
  rests(pad, id, ms)
  id
}

/** The glide runs for that many ms, frame by frame. */
let waits = (pad: Pad.t, ms) => {
  let left = ref(ms)
  while left.contents > 0. {
    pad.glides(Math.min(frame, left.contents))
    left := left.contents -. frame
  }
}

/** The glide runs until it stops, or for one minute at most. */
let glidesToEnd = (pad: Pad.t) => {
  let left = ref(60000.)
  while pad.glide->Option.isSome && left.contents > 0. {
    pad.glides(frame)
    left := left.contents -. frame
  }
}

/** Two fingers go from a0 and b0 to a1 and b1, one after the other. */
let pinches = (pad: Pad.t, (a0x, a0y), (b0x, b0y), (a1x, a1y), (b1x, b1y)) => {
  let a = finger()
  let b = finger()
  pad.takes(Down(pointer(~id=a, ~kind=Touch, ~x=a0x, ~y=a0y)))
  pad.takes(Down(pointer(~id=b, ~kind=Touch, ~x=b0x, ~y=b0y)))
  pad.takes(Move(pointer(~id=a, ~kind=Touch, ~x=a1x, ~y=a1y)))
  pad.takes(Move(pointer(~id=b, ~kind=Touch, ~x=b1x, ~y=b1y)))
  pad.takes(Up(pointer(~id=a, ~kind=Touch, ~x=a1x, ~y=a1y)))
  pad.takes(Up(pointer(~id=b, ~kind=Touch, ~x=b1x, ~y=b1y)))
}

let only = (pad: Pad.t) =>
  switch pad.strokes {
  | [one] => one
  | strokes => JsError.throwWithMessage(`expected one stroke, the pad has ${strokes->Array.length->Int.toString}`)
  }

/** One finger goes through screen points, from its first to its last, and
 * lifts unless told not to. */
let traces = (pad: Pad.t, points: array<Ink.point>, ~lifts=true) => {
  let id = finger()
  points->Array.forEachWithIndex((point, index) => {
    let at = pointer(~id, ~kind=Touch, ~x=point.x, ~y=point.y)
    pad.takes(index == 0 ? Down(at) : Move(at))
  })
  if lifts {
    points->Array.at(-1)->Option.forEach(last => pad.takes(Up(pointer(~id, ~kind=Touch, ~x=last.x, ~y=last.y))))
  }
}

/** The distance of two colors in Oklab. */
let apart = (a: Color.t, b: Color.t) => {
  let lab = (color: Color.t) => (
    color.c *. Math.cos(color.h *. Math.Constants.pi /. 180.),
    color.c *. Math.sin(color.h *. Math.Constants.pi /. 180.),
  )
  let (aa, ab) = lab(a)
  let (ba, bb) = lab(b)
  Math.sqrt((a.l -. b.l) ** 2. +. (aa -. ba) ** 2. +. (ab -. bb) ** 2.)
}

/** Whether a color is apart from each of two colors, and nearer to each than
 * they are to each other. */
let mixes = (mixed: Color.t, a: Color.t, b: Color.t) => {
  let far = apart(a, b)
  (apart(mixed, a) > 0.02 && apart(mixed, a) < far, apart(mixed, b) > 0.02 && apart(mixed, b) < far)
}

/** A tap of the pen on a tool of the tray. */
let presses = (pad: Pad.t, tool) => {
  let at: Tray.pointer = {id: pen, kind: Pen, x: 0., y: 0.}
  pad.trays(Down(at, Tool(tool)))
  pad.trays(Up(at))
}

let undo = pad => presses(pad, Undo)
let redo = pad => presses(pad, Redo)

/** A line of the brushes in the scenarios: its color, and its points with
 * their radius. */
type tipLine = {start: Tip.start, color: (int, int, int), points: array<(float, float, float)>}

/** The brushes that paint, with no GPU: the paint is a list of lines, and a
 * patch is the list as it was. `lines` gives them, for the painter of the
 * scenarios. */
module Tips = {
  external patchOf: ((option<Tip.kind>, array<tipLine>)) => Tip.patch = "%identity"
  external ofPatch: Tip.patch => (option<Tip.kind>, array<tipLine>) = "%identity"

  /** `wiped` is the opacity of the last move of the eraser. */
  type t = {engine: Tip.engine, lines: unit => array<tipLine>, wiped: ref<float>}

  /** A point more, and the line to it, in steps of 1 unit. */
  let joins = (points, (x, y, r)) =>
    switch points->Array.at(-1) {
    | None => [(x, y, r)]
    | Some((x0, y0, r0)) => {
        let count = Math.Int.max(1, Math.ceil(Math.hypot(x -. x0, y -. y0))->Float.toInt)
        [
          ...points,
          ...Array.fromInitializer(~length=count, index => {
            let k = Int.toFloat(index + 1) /. Int.toFloat(count)
            (x0 +. (x -. x0) *. k, y0 +. (y -. y0) *. k, r0 +. (r -. r0) *. k)
          }),
        ]
      }
    }

  let make = (): t => {
    let kind = ref(None)
    let lines: ref<array<tipLine>> = ref([])
    let before = ref(None)
    let color = ref((0, 0, 0))
    let live = ref(false)
    let laid = ref(0)
    let steps = ref(0)
    let wiped = ref(0.)
    let taking = ref(None)
    let keys = () => {
      let found = Set.make()
      lines.contents->Array.forEach(line =>
        line.points->Array.forEach(((x, y, r)) =>
          Wet.tilesIn({left: x -. r, top: y -. r, right: x +. r, bottom: y +. r})->Array.forEach((
            (column, row),
          ) => found->Set.add(Wet.keyOf(column, row)))
        )
      )
      found->Set.values->Array.fromIterator
    }
    let now = () => patchOf((kind.contents, lines.contents))
    {
      lines: () => lines.contents,
      wiped,
      engine: {
        held: () => lines.contents == [] ? None : kind.contents,
        keys,
        begins: start => {
          before := Some(lines.contents)
          taking := start.takes
          start.takes->Option.forEach(({share}) => wiped := share)
          if start.takes == None {
          kind := Some(start.kind)
          let one = k => {
            let lin = Math.exp(0. -. start.density->Array.getUnsafe(k))
            Math.round(255. *. (lin <= 0.0031308 ? 12.92 *. lin : 1.055 *. Math.pow(lin, ~exp=1. /. 2.4) -. 0.055))->Float.toInt
          }
          color := (one(0), one(1), one(2))
          live := true
          laid := 0
            lines := [...lines.contents, {start, color: color.contents, points: []}]
          }
          laid := 0
        },
        goes: (points, count) => if taking.contents != None {
          // The clean brush at 100% takes each point under it.
          if taking.contents->Option.mapOr(false, ({share}: Tip.takes) => share == 1.) {
            let under = Array.fromInitializer(~length=count, index => {
              let at = k => points->TypedArray.get(6 * index + k)->Option.getOr(0.)
              (at(0), at(1), at(2))
            })->Array.reduce([], joins)
            lines := lines.contents->Array.map(line => {
              ...line,
              points: line.points->Array.filter(((x, y, _)) => !(under->Array.some(((a, b, r)) => Math.hypot(a -. x, b -. y) <= r))),
            })
          }
        } else {
          let more = Array.fromInitializer(~length=Math.Int.max(0, count - laid.contents), index => {
            let at = k => points->TypedArray.get(6 * (laid.contents + index) + k)->Option.getOr(0.)
            (at(0), at(1), at(2))
          })
          steps := steps.contents + more->Array.length
          laid := Math.Int.max(count, laid.contents)
          let last = lines.contents->Array.length - 1
          // As the GPU: no paint where the paper has no room.
          let fits = (line: tipLine, points) =>
            switch line.start.allows {
            | None => points
            | Some(allows) =>
              points->Array.filter(((x, y, r)) =>
                Wet.tilesIn({left: x -. r, top: y -. r, right: x +. r, bottom: y +. r})->Array.every((
                  (column, row),
                ) => {
                  let key = Wet.keyOf(column, row)
                  keys()->Array.includes(key) || allows(key)
                })
              )
            }
          lines :=
            lines.contents->Array.mapWithIndex((line, index) =>
              index == last ? {...line, points: fits(line, more->Array.reduce(line.points, joins))} : line
            )
        },
        level: () => 1.,
        ends: () => {
          let was = before.contents
          before := None
          live := false
          was->Option.map(was => patchOf((kind.contents, was)))
        },
        wipes: (a, b, reach, opacity, _) => {
          wiped := opacity
          if before.contents == None {
            before := Some(lines.contents)
          }
          lines :=
            lines.contents->Array.map(line => {
              ...line,
              points: opacity < 1. ? line.points : line.points->Array.filter(((x, y, _)) => Board.toSegment({x, y}, a, b) > reach),
            })
        },
        lifts: (_, _) => (),
        rests: () => (),
        packs: (_, _) => None,
        swaps: patch => {
          let back = now()
          let (was, list) = ofPatch(patch)
          kind := was
          lines := list
          back
        },
        clears: () =>
          if lines.contents == [] {
            None
          } else {
            let back = now()
            lines := []
            Some(back)
          },
        floods: (_, _) => (),
        bytes: _ => 0.,
        at: ({x, y}) =>
          lines.contents
          ->Array.toReversed
          ->Array.find(line => line.points->Array.some(((px, py, r)) => Math.hypot(px -. x, py -. y) <= r))
          ->Option.map(line => line.color),
        steps: () => steps.contents,
      },
    }
  }
}

/** The WebP codec, made ready for Node, which does not fetch its files. */
let readiesWebp: unit => promise<unit> = %raw(`(() => {
  let ready
  return () => (ready ??= (async () => {
    const [{readFileSync}, {createRequire}, encode, decode] = await Promise.all([
      import("node:fs"), import("node:module"), import("@jsquash/webp/encode.js"), import("@jsquash/webp/decode.js"),
    ])
    const {resolve} = createRequire(import.meta.url)
    const wasm = name => new WebAssembly.Module(readFileSync(resolve("@jsquash/webp/codec/" + name)))
    globalThis.ImageData ??= class { constructor(data, width, height) { Object.assign(this, {data, width, height}) } }
    await encode.init(wasm("enc/webp_enc_simd.wasm"))
    await decode.init(wasm("dec/webp_dec.wasm"))
  })())
})()`)

/** The most that a byte of the paint moved between these tiles, of 255: what
 * the screen shows of each cell, and each pixel of the dry lines. */
let farthest = (before: array<Wet.tile>, after: array<Wet.tile>, ~kinds=[Layers.Cells, Dry]) => {
  let most = ref(0)
  let bytes = (tiles: array<Wet.tile>, one: Wet.tile, kind) =>
    tiles
    ->Array.find(tile => tile.column == one.column && tile.row == one.row)
    ->Option.flatMap(tile =>
      switch kind {
      | Layers.Dry => tile.dry->Option.map(dry => dry.pixels)
      | _ => Some(Layers.cellsOf(tile))
      }
    )
  let gap: (option<Uint8Array.t>, option<Uint8Array.t>) => int = %raw(`(a, b) => {
    const one = a ?? new Uint8Array(b?.length ?? 0), two = b ?? new Uint8Array(one.length)
    if (one.length !== two.length) return 255
    return one.reduce((most, value, k) => Math.max(most, Math.abs(value - two[k])), 0)
  }`)
  before
  ->Array.concat(after)
  ->Array.forEach(tile =>
    kinds->Array.forEach(kind =>
      most := Math.Int.max(most.contents, gap(bytes(before, tile, kind), bytes(after, tile, kind)))
    )
  )
  most.contents
}
