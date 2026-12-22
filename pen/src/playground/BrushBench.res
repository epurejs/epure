// brush.html: the bench of the brush on wet paper (Anna, 2026-12-22: a try
// on the phone, load, draw, load, draw, was too tiring). Every setting of
// the brush is a slider at the left; at the right, a fake finger draws a
// spiral of blue at once over a ground of paint, on the CPU, at each change.
// Under it, the brush along the stroke: its color, and its load as its
// height. "I like this" writes the settings in pen/tune.log. On the dev
// server only: no host shows it.

type spot = Gesture.spot

/** The rule of the board, with its constants as settings (Anna,
 * 2026-12-22: the board feels right; restart from it, with few settings).
 * The bench paints a grid of cells as the board does, `Board.dab`. */
type board = {
  /** The px of a cell. */
  cell: float,
  /** The radius of the brush, px. */
  radius: float,
  /** The space between two touches, px. */
  step: float,
  /** The px of stroke that empty a full brush. */
  reach: float,
  /** The load from which the brush stays pure: it covers and picks
   * nothing. */
  cover: float,
  /** What an empty brush lays over paint, at its center: the brush lays
   * between it and 1 as its load goes to `cover`. */
  lays: float,
  /** What an empty brush takes from the paint under its center, per
   * touch. */
  picks: float,
  /** Under this load, the band on an empty place narrows. */
  narrow: float,
  /** The paint the board gives back per touch, and the load it stops at. */
  wetRate: float,
  wetCap: float,
  /** The px of the rim where the edge of the brush fades out, so the edge
   * is smooth at the pen's resolution (Anna, 2026-12-22: no steps). 0: a
   * hard edge, as on the board. */
  rim: float,
}

let boardRule = {
  cell: Board.cell,
  radius: Board.brush,
  step: Board.step,
  reach: Board.reach,
  cover: 0.5,
  lays: 0.2,
  picks: 0.3,
  narrow: 0.2,
  wetRate: 0.03,
  wetCap: Board.wet,
  rim: 0.,
}

/** The board's rule at the pen's resolution: cells of 1 px, and a rim of
 * 1.5 px. */
let penRule = {...boardRule, cell: 1., rim: 1.5}

/** The settings of the bench: the model, "board" or "paper", the brush's
 * models, and what the stroke starts with. */
type bench = {
  kind: string,
  board: board,
  model: Tune.model,
  /** The paint in the brush at the start, 0 to 1. */
  start: float,
  radius: float,
  opacity: float,
  /** The ground under the spiral: "pink", "squares", "lines" or "bare". */
  ground: string,
}

/** The paper has a quarter of the pixels of the canvas that shows it, so a
 * change draws four times faster (Anna, 2026-12-22): its cells are 2 px of
 * the 600 px of the bench, and the lengths and the radius in px of the bench
 * are halved. */
let side = 300
let size = Int.toFloat(side)
let scale = 0.5

let pink = Color.ofHex("#e85aa8")
let yellow = Color.ofHex("#f2c94c")
let blue = Color.ofHex("#2f6fd0")

/** The ground, laid as paint of amount 1. */
let lays = (paper: Wet.t, ground: string) => {
  let kept = Dict.make()
  for cy in 0 to side - 1 {
    for cx in 0 to side - 1 {
      let paint = switch ground {
      | "squares" => mod(cx / 50 + cy / 50, 2) == 0 ? Some(pink) : Some(yellow)
      | "lines" => mod(cx / 24, 2) == 0 ? Some(pink) : Some(yellow)
      | "bare" => None
      | _ => Some(pink)
      }
      paint->Option.forEach(paint => {
        let (tile, index) = Wet.writable(paper, kept, cx, cy)
        Wet.sets(tile, index, paint, 1.)
      })
    }
  }
}

/** The spiral of the fake finger: from the middle out, five turns, a point
 * each 3 px. */
let spiral = () => {
  let points = []
  let turns = 5.
  let inner = 24. *. scale
  let outer = size /. 2. -. 30. *. scale
  let t = ref(0.)
  while t.contents < 1. {
    let angle = t.contents *. turns *. 2. *. Math.Constants.pi
    let r = inner +. (outer -. inner) *. t.contents
    points->Array.push(({x: size /. 2. +. r *. Math.cos(angle), y: size /. 2. +. r *. Math.sin(angle)}: spot))
    // A step of about 3 px along the curve.
    t := t.contents +. 3. *. scale /. (r *. turns *. 2. *. Math.Constants.pi)
  }
  points
}

/** The grounds, laid once: each change copies their tiles. */
let grounds: Dict.t<Wet.t> = Dict.make()

let groundOf = (ground: string) => {
  let laid = switch grounds->Dict.get(ground) {
  | Some(laid) => laid
  | None => {
      let laid = Wet.make()
      lays(laid, ground)
      grounds->Dict.set(ground, laid)
      laid
    }
  }
  let paper = Wet.make()
  laid.tiles->Dict.forEachWithKey((tile, key) => paper.tiles->Dict.set(key, Wet.copy(tile)))
  paper
}

/** The paper after the spiral, and the brush after each piece. */
let paints = (bench: bench) => {
  let paper = groundOf(bench.ground)
  let kept = Dict.make()
  let points = spiral()
  let brush = ref(({color: Some(blue), load: bench.start}: Wet.brush))
  let brushes = [brush.contents]
  for index in 1 to points->Array.length - 1 {
    brush :=
      Wet.stroke(
        paper,
        kept,
        brush.contents,
        points->Array.getUnsafe(index - 1),
        points->Array.getUnsafe(index),
        ~radii=(bench.radius *. scale, bench.radius *. scale),
        ~opacity=bench.opacity,
        ~model={...bench.model, length: bench.model.length *. scale, cell: 1. /. scale},
      )
    brushes->Array.push(brush.contents)
  }
  (paper, brushes)
}

// The board's rule on a grid of the bench's size.

let mix = (a, b, t) => a +. (b -. a) *. t

/** The grid: a color or none for each cell, `count` on a side, and the
 * amount of paint of each cell, 0 to 1: under 1 only where a rim laid it. */
type grid = {cells: array<option<Color.t>>, amounts: array<float>, count: int, rule: board}

let gridOf = (rule: board, ground: string) => {
  let count = Math.ceil(size /. scale /. rule.cell)->Float.toInt
  let cells = Array.make(~length=count * count, None)
  for row in 0 to count - 1 {
    for column in 0 to count - 1 {
      // The ground at the middle of the cell, in px.
      let cx = (Int.toFloat(column) +. 0.5) *. rule.cell
      let cy = (Int.toFloat(row) +. 0.5) *. rule.cell
      let x = Float.toInt(cx)
      let y = Float.toInt(cy)
      cells->Array.setUnsafe(
        row * count + column,
        switch ground {
        | "squares" => mod(x / 50 + y / 50, 2) == 0 ? Some(pink) : Some(yellow)
        | "lines" => mod(x / 24, 2) == 0 ? Some(pink) : Some(yellow)
        | "bare" => None
        | _ => Some(pink)
        },
      )
    }
  }
  {cells, amounts: cells->Array.map(cell => cell == None ? 0. : 1.), count, rule}
}

/** The share of a cell at `dpx` px from the center that a disc of `radius`
 * px covers: with a rim, it fades over its px. */
let covers = (rule: board, ~dpx, ~radius) =>
  rule.rim > 0. ? Math.max(0., Math.min(1., (radius -. dpx) /. rule.rim +. 0.5)) : dpx <= radius ? 1. : 0.

let gridIndex = (grid: grid, p: spot) => {
  let column = Math.floor(p.x /. grid.rule.cell)->Float.toInt
  let row = Math.floor(p.y /. grid.rule.cell)->Float.toInt
  column >= 0 && row >= 0 && column < grid.count && row < grid.count ? Some(row * grid.count + column) : None
}

let gridAt = (grid: grid, p: spot) =>
  gridIndex(grid, p)->Option.flatMap(index =>
    grid.amounts->Array.getUnsafe(index) > 0.5 ? grid.cells->Array.getUnsafe(index) : None
  )

/** One touch, as `Board.dab`, with the rule's constants. */
let boardDab = (grid: grid, held: Wet.brush, p: spot, ~ahead=p) => {
  let rule = grid.rule
  let {color, load} = held
  let pure = Math.min(1., load /. Math.max(rule.cover, 1e-6))
  let color = switch (gridAt(grid, p), color) {
  | (Some(under), Some(color)) if load > 0. => Some(Board.blend(color, under, mix(rule.picks, 0., pure)))
  | (Some(under), _) => Some(under)
  | (None, color) => color
  }
  switch color {
  | None => held
  | Some(paint) => {
      let x = p.x /. rule.cell
      let y = p.y /. rule.cell
      let r = rule.radius /. rule.cell
      let dry = rule.narrow > 0. ? r *. Math.min(1., load /. rule.narrow) : r
      let lays = mix(rule.lays, 1., pure)
      let last = grid.count - 1
      let reach = r +. rule.rim /. rule.cell
      for cy in Math.Int.max(0, Math.floor(y -. reach)->Float.toInt) to Math.Int.min(last, Math.ceil(y +. reach)->Float.toInt) {
        for cx in Math.Int.max(0, Math.floor(x -. reach)->Float.toInt) to Math.Int.min(last, Math.ceil(x +. reach)->Float.toInt) {
          let d = Math.hypot(Int.toFloat(cx) +. 0.5 -. x, Int.toFloat(cy) +. 0.5 -. y)
          let dpx = d *. rule.cell
          // The disc and the band, with their rims.
          let disc = covers(rule, ~dpx, ~radius=rule.radius)
          let band = covers(rule, ~dpx, ~radius=dry *. rule.cell)
          if disc > 0. {
            let index = cy * grid.count + cx
            let had = grid.amounts->Array.getUnsafe(index)
            switch grid.cells->Array.getUnsafe(index) {
            | Some(old) if had > 0. => {
                let k = lays *. mix(Math.max(0., 1. -. d /. r), 1., pure) *. disc
                grid.cells->Array.setUnsafe(index, Some(Board.blend(old, paint, k)))
                grid.amounts->Array.setUnsafe(index, had +. (1. -. had) *. band)
              }
            | _ if band > 0. => {
                grid.cells->Array.setUnsafe(index, Some(paint))
                grid.amounts->Array.setUnsafe(index, band)
              }
            | _ => ()
            }
          }
        }
      }
      let load = Math.max(0., load -. rule.step /. rule.reach)
      let load = gridAt(grid, ahead) != None ? Math.max(load, Math.min(rule.wetCap, load +. rule.wetRate)) : load
      {color, load}
    }
  }
}

/** The brush from a to b, a touch every `step` px, as `Board.smear`. */
let boardSmear = (grid: grid, held: Wet.brush, a: spot, b: spot) => {
  let rule = grid.rule
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let count = Math.ceil(length /. Math.max(rule.step, 0.25))->Float.toInt
  let front = length > 0. ? (rule.radius +. rule.cell) /. length : 0.
  let at = t => ({x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}: spot)
  let after = ref(held)
  for k in 1 to count {
    let t = Int.toFloat(k) /. Int.toFloat(count)
    after := boardDab(grid, after.contents, at(t), ~ahead=at(t +. front))
  }
  after.contents
}

/** The spiral at the size of the canvas, a point each 3 px. */
let fullSpiral = () =>
  spiral()->Array.map(point => ({x: point.x /. scale, y: point.y /. scale}: spot))

/** The grid after the spiral, and the brush after each piece. */
let boardPaints = (bench: bench) => {
  let grid = gridOf(bench.board, bench.ground)
  let points = fullSpiral()
  let brush = ref(({color: Some(blue), load: bench.start}: Wet.brush))
  let brushes = [brush.contents]
  for index in 1 to points->Array.length - 1 {
    brush := boardSmear(grid, brush.contents, points->Array.getUnsafe(index - 1), points->Array.getUnsafe(index))
    brushes->Array.push(brush.contents)
  }
  (grid, brushes)
}

/** The bytes of the grid over white, RGBA, at the size of the canvas: each
 * cell a square of its px. */
let gridBytes = (grid: grid) => {
  let side = Float.toInt(size /. scale)
  let out = Uint8ClampedArray.fromLength(side * side * 4)
  let paperRgb = [255., 253., 247.]
  let shown = grid.cells->Array.mapWithIndex((cell, index) =>
    cell->Option.map(color => {
      let seen = Color.shown(color)
      let a = grid.amounts->Array.getUnsafe(index)
      Color.linear(seen.l, seen.c, seen.h)->Array.mapWithIndex((value, k) =>
        Math.round(
          Color.toScreen(Math.max(0., Math.min(1., value))) *. 255. *. a +. paperRgb->Array.getUnsafe(k) *. (1. -. a),
        )->Float.toInt
      )
    })
  )
  for y in 0 to side - 1 {
    for x in 0 to side - 1 {
      let o = 4 * (y * side + x)
      let index = gridIndex(grid, {x: Int.toFloat(x) +. 0.5, y: Int.toFloat(y) +. 0.5})
      let (r, g, b) = switch index->Option.flatMap(index => shown->Array.getUnsafe(index)) {
      | Some(rgb) => (rgb->Array.getUnsafe(0), rgb->Array.getUnsafe(1), rgb->Array.getUnsafe(2))
      | None => (255, 253, 247)
      }
      out->TypedArray.set(o, r)
      out->TypedArray.set(o + 1, g)
      out->TypedArray.set(o + 2, b)
      out->TypedArray.set(o + 3, 255)
    }
  }
  out
}

/** The bytes of the paper over white, RGBA. */
let bytes = (paper: Wet.t) => {
  let out = Uint8ClampedArray.fromLength(side * side * 4)
  for cy in 0 to side - 1 {
    for cx in 0 to side - 1 {
      let o = 4 * (cy * side + cx)
      let (r, g, b) = switch Wet.cellAt(paper, cx, cy) {
      | Some((tile, index)) => {
          let shown = Wet.screenBytes(tile, index)
          let a = Int.toFloat(shown->Array.getUnsafe(3)) /. 255.
          let over = value => Int.toFloat(value) +. 255. *. (1. -. a)
          (over(shown->Array.getUnsafe(0)), over(shown->Array.getUnsafe(1)), over(shown->Array.getUnsafe(2)))
        }
      | None => (255., 253., 247.)
      }
      out->TypedArray.set(o, r->Float.toInt)
      out->TypedArray.set(o + 1, g->Float.toInt)
      out->TypedArray.set(o + 2, b->Float.toInt)
      out->TypedArray.set(o + 3, 255)
    }
  }
  out
}

/** The brushes along the stroke as text for the strip: a hex color, or
 * none, and the load. */
let strip = (brushes: array<Wet.brush>) =>
  brushes->Array.map(brush => (brush.color->Option.mapOr("", Color.hex), brush.load))

/** The sliders: a name, a title with its unit, a range and a step, and how
 * the bench reads and takes the value. */
type slider = {
  name: string,
  title: string,
  min: float,
  max: float,
  step: float,
  get: bench => float,
  set: (bench, float) => bench,
  label: float => string,
}

let fixed = (digits, value: float) => value->Float.toFixed(~digits)
let fixed2 = value => fixed(2, value)
let fixed3 = value => fixed(3, value)

let sliders: array<slider> = [
  {
    name: "length",
    title: "Length: px of stroke that empty a full brush",
    min: 100.,
    max: 6000.,
    step: 50.,
    get: b => b.model.length,
    set: (b, v) => {...b, model: {...b.model, length: v}},
    label: v => `${fixed(0, v)} px`,
  },
  {
    name: "start",
    title: "Start: the paint in the brush, 0 to 1",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.start,
    set: (b, v) => {...b, start: v},
    label: fixed2,
  },
  {
    name: "shape",
    title: "Shape p: pointy 1 to flat 10 (lays 1 − d^p)",
    min: 0.,
    max: 1.,
    step: 0.005,
    get: b => Tune.placeOf(Shape, b.model.shape),
    set: (b, v) => {...b, model: {...b.model, shape: Tune.valueAt(Shape, v)}},
    label: v => `p = ${fixed(2, Tune.valueAt(Shape, v))}`,
  },
  {
    name: "fill",
    title: "Fill q: lays load^q; far left: the board",
    min: 0.,
    max: 1.,
    step: 0.005,
    get: b => Tune.placeOf(Fill, b.model.fill),
    set: (b, v) => {...b, model: {...b.model, fill: Tune.valueAt(Fill, v)}},
    label: v => Tune.labelOf(Fill, Tune.valueAt(Fill, v)),
  },
  {
    name: "edges",
    title: "Load and edges: p × load^s, an emptying brush mixes at its edge",
    min: 0.,
    max: 4.,
    step: 0.05,
    get: b => b.model.edges,
    set: (b, v) => {...b, model: {...b.model, edges: v}},
    label: v => `s = ${fixed(2, v)}`,
  },
  {
    name: "ink",
    title: "Ink g: min(1, g × load^q × (1 − d^p)), above 1 the center stays full",
    min: 1.,
    max: 8.,
    step: 0.05,
    get: b => b.model.ink,
    set: (b, v) => {...b, model: {...b.model, ink: v}},
    label: v => `g = ${fixed(2, v)}`,
  },
  {
    name: "soft",
    title: "Soft edge: share of the radius that fades, for a wide brush",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.soft,
    set: (b, v) => {...b, model: {...b.model, soft: v}},
    label: fixed2,
  },
  {
    name: "smudge",
    title: "Smudge: the brush drags the paint behind it, at its center",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.smudge,
    set: (b, v) => {...b, model: {...b.model, smudge: v}},
    label: fixed2,
  },
  {
    name: "narrow",
    title: "Narrowing: under this load, the band on bare paper narrows",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.narrow,
    set: (b, v) => {...b, model: {...b.model, narrow: v}},
    label: fixed2,
  },
  {
    name: "pick",
    title: "Pickup m: share of the paper's color per touch, m · (1 − load^q)",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.pick,
    set: (b, v) => {...b, model: {...b.model, pick: v}},
    label: v => `m = ${fixed(2, v)}`,
  },
  {
    name: "pickEdge",
    title: "Pickup where: 0 the center, 1 the whole disc, more at its edge",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.pickEdge,
    set: (b, v) => {...b, model: {...b.model, pickEdge: v}},
    label: fixed2,
  },
  {
    name: "wetRate",
    title: "Wetting: paint the paper gives back per touch",
    min: 0.,
    max: 0.2,
    step: 0.005,
    get: b => b.model.wetRate,
    set: (b, v) => {...b, model: {...b.model, wetRate: v}},
    label: fixed3,
  },
  {
    name: "wetCap",
    title: "Wetting stops at this load",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.model.wetCap,
    set: (b, v) => {...b, model: {...b.model, wetCap: v}},
    label: fixed2,
  },
  {
    name: "radius",
    title: "Radius: px",
    min: 2.,
    max: 40.,
    step: 0.5,
    get: b => b.radius,
    set: (b, v) => {...b, radius: v},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "spacing",
    title: "Spacing: between two touches, ÷ radius",
    min: 0.05,
    max: 1.,
    step: 0.01,
    get: b => b.model.spacing,
    set: (b, v) => {...b, model: {...b.model, spacing: v}},
    label: fixed2,
  },
  {
    name: "opacity",
    title: "Opacity",
    min: 0.05,
    max: 1.,
    step: 0.01,
    get: b => b.opacity,
    set: (b, v) => {...b, opacity: v},
    label: fixed2,
  },
]

/** The sliders of the board's rule. */
let boardSliders: array<slider> = [
  {
    name: "rim",
    title: "Rim: px where the edge fades, 0 for a hard edge",
    min: 0.,
    max: 6.,
    step: 0.1,
    get: b => b.board.rim,
    set: (b, v) => {...b, board: {...b.board, rim: v}},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "cell",
    title: "Cell: px of a cell of the board",
    min: 1.,
    max: 8.,
    step: 0.5,
    get: b => b.board.cell,
    set: (b, v) => {...b, board: {...b.board, cell: v}},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "radius",
    title: "Radius: px",
    min: 2.,
    max: 40.,
    step: 0.5,
    get: b => b.board.radius,
    set: (b, v) => {...b, board: {...b.board, radius: v}},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "step",
    title: "Step: px between two touches",
    min: 0.5,
    max: 10.,
    step: 0.5,
    get: b => b.board.step,
    set: (b, v) => {...b, board: {...b.board, step: v}},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "reach",
    title: "Reach: px of stroke that empty a full brush",
    min: 50.,
    max: 5000.,
    step: 50.,
    get: b => b.board.reach,
    set: (b, v) => {...b, board: {...b.board, reach: v}},
    label: v => `${fixed(0, v)} px`,
  },
  {
    name: "start",
    title: "Start: the paint in the brush, 0 to 1",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.start,
    set: (b, v) => {...b, start: v},
    label: fixed2,
  },
  {
    name: "cover",
    title: "Cover: from this load the brush stays pure, covers and picks nothing",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.board.cover,
    set: (b, v) => {...b, board: {...b.board, cover: v}},
    label: fixed2,
  },
  {
    name: "lays",
    title: "Lays: what an empty brush lays over paint, at its center",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.board.lays,
    set: (b, v) => {...b, board: {...b.board, lays: v}},
    label: fixed2,
  },
  {
    name: "picks",
    title: "Picks: what an empty brush takes from the paint under it, per touch",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.board.picks,
    set: (b, v) => {...b, board: {...b.board, picks: v}},
    label: fixed2,
  },
  {
    name: "narrow",
    title: "Narrowing: under this load, the band on an empty place narrows",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.board.narrow,
    set: (b, v) => {...b, board: {...b.board, narrow: v}},
    label: fixed2,
  },
  {
    name: "wetRate",
    title: "Wetting: paint the board gives back per touch",
    min: 0.,
    max: 0.2,
    step: 0.005,
    get: b => b.board.wetRate,
    set: (b, v) => {...b, board: {...b.board, wetRate: v}},
    label: fixed3,
  },
  {
    name: "wetCap",
    title: "Wetting stops at this load",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.board.wetCap,
    set: (b, v) => {...b, board: {...b.board, wetCap: v}},
    label: fixed2,
  },
]

/** The bench starts with the setting Anna liked first (2026-12-22, 18:32),
 * with a soft edge and a smudge to try. */
let start = {
  kind: "board",
  board: penRule,
  model: {
    length: 5550.,
    shape: 1.23,
    fill: 0.3,
    edges: 4.,
    ink: 4.8,
    narrow: 0.19,
    pick: 0.81,
    pickEdge: 0.51,
    wetRate: 0.05,
    wetCap: 0.52,
    spacing: 0.29,
    soft: 0.5,
    // Anna: the smudge did not work, with artifacts.
    smudge: 0.,
    rim: 0.,
    cell: 1.,
  },
  start: 1.,
  radius: 12.,
  opacity: 1.,
  ground: "pink",
}

/** The bench as one line of the log. */
let lineOf = (bench: bench) =>
  `${bench.kind}: ` ++
  (bench.kind == "board" ? boardSliders : sliders)
  ->Array.map(slider => `${slider.name} ${slider.label(slider.get(bench))}`)
  ->Array.join(", ") ++
  `, ground ${bench.ground}`

let mount: (
  array<slider>,
  array<slider>,
  bench,
  string => bench,
  bench => (Uint8ClampedArray.t, array<(string, float)>),
  bench => string,
) => unit = %raw(`(sliders, boardSliders, first, read, draw, line) => {
  const key = "pen.brush.bench"
  let bench = first
  let stored = false
  const merged = (saved) => ({...first, ...saved, model: {...first.model, ...saved.model}, board: {...first.board, ...(saved.board || {})}})
  try { const saved = JSON.parse(localStorage.getItem(key)); if (saved && saved.model) { bench = merged(saved); stored = true } } catch {}
  const side = document.getElementById("side")
  const canvas = document.getElementById("paper")
  const band = document.getElementById("band")
  const time = document.getElementById("time")
  const all = [...boardSliders.map((slider) => [slider, "board"]), ...sliders.map((slider) => [slider, "paper"])]
  const rows = all.map(([slider, kind]) => {
    const row = document.createElement("label")
    row.className = "row"
    row.innerHTML = '<span class="title"></span><b class="value"></b><input type="range">'
    row.querySelector(".title").textContent = slider.title
    const input = row.querySelector("input")
    input.min = slider.min; input.max = slider.max; input.step = slider.step
    input.addEventListener("input", () => { bench = slider.set(bench, Number(input.value)); shows(); schedules() })
    side.appendChild(row)
    return { slider, kind, row, input, value: row.querySelector(".value") }
  })
  const kinds = document.getElementById("kind")
  kinds.addEventListener("change", () => { bench = {...bench, kind: kinds.value}; shows(); schedules() })
  const grounds = document.getElementById("ground")
  grounds.addEventListener("change", () => { bench = {...bench, ground: grounds.value}; schedules() })
  document.getElementById("reset").addEventListener("click", () => { bench = first; shows(); schedules() })
  // The board as it is, or at the pen's resolution.
  document.getElementById("boardRes").addEventListener("click", () => { bench = {...bench, kind: "board", board: {...bench.board, cell: 3, rim: 0}}; shows(); schedules() })
  document.getElementById("penRes").addEventListener("click", () => { bench = {...bench, kind: "board", board: {...bench.board, cell: 1, rim: 1.5}}; shows(); schedules() })
  // The last setting liked, from the log of the dev server.
  const liked = (then) => fetch("/__tune").then((response) => response.json()).then((saved) => {
    if (saved && saved.model) { bench = merged(saved); shows(); schedules() } else if (then) then()
  }).catch(() => { if (then) then() })
  document.getElementById("last").addEventListener("click", () => liked())
  document.getElementById("like").addEventListener("click", () => {
    fetch("/__tune", {method: "POST", body: "bench: " + line(bench) + " | " + JSON.stringify(bench)}).catch(() => {})
    const liked = document.getElementById("liked"); liked.textContent = "kept in pen/tune.log"; setTimeout(() => liked.textContent = "", 2000)
  })
  const shows = () => {
    for (const {slider, kind, row, input, value} of rows) {
      row.hidden = kind !== bench.kind
      input.value = slider.get(bench); value.textContent = slider.label(slider.get(bench))
    }
    grounds.value = bench.ground
    kinds.value = bench.kind
  }
  let pending = false
  const schedules = () => { if (!pending) { pending = true; requestAnimationFrame(() => { pending = false; renders() }) } }
  const renders = () => {
    localStorage.setItem(key, JSON.stringify(bench))
    const t0 = performance.now()
    const [bytes, brushes] = draw(bench)
    const side = Math.round(Math.sqrt(bytes.length / 4))
    if (canvas.width !== side) { canvas.width = side; canvas.height = side }
    const context = canvas.getContext("2d")
    context.putImageData(new ImageData(bytes, side, side), 0, 0)
    const strip = band.getContext("2d")
    strip.clearRect(0, 0, band.width, band.height)
    const w = band.width / brushes.length
    brushes.forEach(([color, load], i) => {
      strip.fillStyle = color ? color.slice(0, 7) : "#ddd"
      strip.fillRect(i * w, band.height * (1 - load), Math.ceil(w), band.height * load)
    })
    time.textContent = (performance.now() - t0).toFixed(0) + " ms"
  }
  shows(); renders()
  // A new browser starts from the last setting liked.
  if (!stored) liked()
}`)

let draws = (bench: bench) =>
  if bench.kind == "board" {
    let (grid, brushes) = boardPaints(bench)
    (gridBytes(grid), strip(brushes))
  } else {
    let (paper, brushes) = paints(bench)
    (bytes(paper), strip(brushes))
  }

mount(sliders, boardSliders, start, _ => start, draws, lineOf)
