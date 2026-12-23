// brush.html: the bench of the brush on wet paper (Anna, 2026-12-22: a try
// on the phone, load, draw, load, draw, was too tiring). Every setting of
// the brush is a slider at the left; at the right, a fake finger draws a
// spiral of blue at once over a ground of paint, on the CPU, at each change.
// Under it, the brush along the stroke: its color, and its load as its
// height. "I like this" writes the settings in pen/tune.log. On the dev
// server only: no host shows it. Each model draws the same spiral with the same blue
// on the same ground, to compare. The model "wet" is the wet brush on the
// GPU, `WetBrush`. The model "lanes" is the CPU experiment of
// the brush with a circle of paint (Anna, 2026-12-23): its discs show what
// the brush holds at one step, its colors and its amounts.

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

/** The settings of the brush of lanes (Anna, 2026-12-23: the brush picks
 * paint at its front, the paint moves through it, and it comes out at its
 * back). The brush is a disc cut in lanes across the line, a lane for each
 * half cell of its width; a lane holds a row of places along its chord, a
 * place for each half cell, each a color and an amount. At each half cell
 * of the line, each lane lays its last place at its back, its places
 * move back, its front picks from the paper, and the brush's reserve fills
 * its places with the pen's paint. */
type lanes = {
  /** The radius of the brush, px of the bench. */
  radius: float,
  /** The share of the paint of a cell that the front of a lane takes. */
  pick: float,
  /** The share of the paint taken that the cell loses. */
  takes: float,
  /** The share of each place that moves to the next place, per step: 1 is
   * a shift, and less leaves some paint in the place. */
  flow: float,
  /** How much the last place covers the cell under it: it lays
   * min(1, lay × its amount) of its color. */
  lay: float,
  /** The share of the room of each place that the reserve fills with the
   * pen's paint, per step. */
  feed: float,
  /** The px of line a half brush feeds, its reserve going down to nothing. */
  hold: float,
  /** "full": the reserve never ends. "half": it ends after `hold` px.
   * "empty": no reserve; the lanes start full. */
  drop: string,
  /** Where the discs show the brush: a share of the spiral. */
  at: float,
}

/** The settings of the bench: the model, "wet", "lanes", "board" or
 * "paper", the brush's models, and what the stroke starts with. */
type bench = {
  kind: string,
  wet: WetBrush.settings,
  lanes: lanes,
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

/** The stripes of the ground, from left to right, each 50 px, from
 * 150 px to 450 px of the bench: bare paper on each side. */
let stripes =
  ["#f08c2a", "#f2c94c", "#3fa34d", "#2bb3c0", "#2f6fd0", "#7b4fc9"]->Array.map(Color.ofHex)

/** The paint of the ground at (x, y), in units of `px` px of the bench: each model
 * has the same ground. */
let groundAt = (ground: string, x: int, y: int, ~px=1) =>
  switch ground {
  | "squares" => mod(x * px / 50 + y * px / 50, 2) == 0 ? Some(pink) : Some(yellow)
  | "lines" => mod(x * px / 24, 2) == 0 ? Some(pink) : Some(yellow)
  | "stripes" => {
      let stripe = (x * px - 150) / 50
      x * px >= 150 && stripe < stripes->Array.length ? stripes[stripe] : None
    }
  | "band" => x * px >= 250 && x * px < 350 ? Some(blue) : None
  | "bare" => None
  | _ => Some(pink)
  }

/** The ground, laid as paint of amount 1. */
let lays = (paper: Wet.t, ground: string) => {
  let kept = Dict.make()
  for cy in 0 to side - 1 {
    for cx in 0 to side - 1 {
      let paint = groundAt(ground, cx, cy, ~px=2)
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
    points->Array.push(
      ({x: size /. 2. +. r *. Math.cos(angle), y: size /. 2. +. r *. Math.sin(angle)}: spot),
    )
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
      cells->Array.setUnsafe(row * count + column, groundAt(ground, x, y))
    }
  }
  {cells, amounts: cells->Array.map(cell => cell == None ? 0. : 1.), count, rule}
}

/** The share of a cell at `dpx` px from the center that a disc of `radius`
 * px covers: with a rim, it fades over its px. */
let covers = (rule: board, ~dpx, ~radius) =>
  rule.rim > 0.
    ? Math.max(0., Math.min(1., (radius -. dpx) /. rule.rim +. 0.5))
    : dpx <= radius
    ? 1.
    : 0.

let gridIndex = (grid: grid, p: spot) => {
  let column = Math.floor(p.x /. grid.rule.cell)->Float.toInt
  let row = Math.floor(p.y /. grid.rule.cell)->Float.toInt
  column >= 0 && row >= 0 && column < grid.count && row < grid.count
    ? Some(row * grid.count + column)
    : None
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
  | (Some(under), Some(color)) if load > 0. =>
    Some(Board.blend(color, under, mix(rule.picks, 0., pure)))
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
      for cy in Math.Int.max(0, Math.floor(y -. reach)->Float.toInt) to Math.Int.min(
        last,
        Math.ceil(y +. reach)->Float.toInt,
      ) {
        for cx in Math.Int.max(0, Math.floor(x -. reach)->Float.toInt) to Math.Int.min(
          last,
          Math.ceil(x +. reach)->Float.toInt,
        ) {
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
      let load =
        gridAt(grid, ahead) != None
          ? Math.max(load, Math.min(rule.wetCap, load +. rule.wetRate))
          : load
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
  let at = (t): spot => {x: mix(a.x, b.x, t), y: mix(a.y, b.y, t)}
  let after = ref(held)
  for k in 1 to count {
    let t = Int.toFloat(k) /. Int.toFloat(count)
    after := boardDab(grid, after.contents, at(t), ~ahead=at(t +. front))
  }
  after.contents
}

/** The spiral at the size of the canvas, a point each 3 px. */
let fullSpiral = () =>
  spiral()->Array.map((point): spot => {x: point.x /. scale, y: point.y /. scale})

/** The grid after the spiral, and the brush after each piece. */
let boardPaints = (bench: bench) => {
  let grid = gridOf(bench.board, bench.ground)
  let points = fullSpiral()
  let brush = ref(({color: Some(blue), load: bench.start}: Wet.brush))
  let brushes = [brush.contents]
  for index in 1 to points->Array.length - 1 {
    brush :=
      boardSmear(
        grid,
        brush.contents,
        points->Array.getUnsafe(index - 1),
        points->Array.getUnsafe(index),
      )
    brushes->Array.push(brush.contents)
  }
  (grid, brushes)
}

// The brush of lanes, on a grid of cells of 2 px of the bench.

/** A lane: its offset across the line and its half chord, px, and its
 * places from the front, 0, to the back. */
type lane = {
  offset: float,
  half: float,
  colors: array<option<Color.t>>,
  amounts: array<float>,
}

/** The gap between two lanes, and between two steps, in cells: under
 * 1/√2, so the backs of the lanes touch each cell of their band, and a half,
 * so a straight line touches each cell as many times (0.7 gave a moiré). */
let gap = 0.5

/** The lanes of a brush of `radius` px, each place full of `paint`. */
let lanesOf = (radius, ~cell, paint) => {
  let count = Math.Int.max(1, Math.ceil(2. *. radius /. (gap *. cell))->Float.toInt)
  Array.fromInitializer(~length=count, i => {
    let offset = -.radius +. (Int.toFloat(i) +. 0.5) *. 2. *. radius /. Int.toFloat(count)
    let half = Math.sqrt(Math.max(0., radius *. radius -. offset *. offset))
    let places = Math.Int.max(1, Math.round(2. *. half /. (gap *. cell))->Float.toInt)
    {
      offset,
      half,
      colors: Array.make(~length=places, Some(paint)),
      amounts: Array.make(~length=places, 1.),
    }
  })
}

/** `amount` of paint poured into a place that holds `had` of `color`: the
 * colors mix by their amounts. */
let poured = (color: option<Color.t>, had, paint: Color.t, amount) =>
  switch color {
  | Some(old) if had > 0. => Some(Board.blend(old, paint, amount /. (had +. amount)))
  | _ => Some(paint)
  }

/** A place lays its paint on the cell at `p`: it covers it by its amount. */
let laneLays = (grid: grid, rule: lanes, color: option<Color.t>, a, p: spot) =>
  switch (color, gridIndex(grid, p)) {
  | (Some(color), Some(index)) if a > 0.001 => {
      let k = Math.min(1., rule.lay *. a)
      let had = grid.amounts->Array.getUnsafe(index)
      switch grid.cells->Array.getUnsafe(index) {
      | Some(old) if had > 0. => {
          grid.cells->Array.setUnsafe(index, Some(Board.blend(old, color, k)))
          grid.amounts->Array.setUnsafe(index, had +. (1. -. had) *. k)
        }
      | _ => {
          grid.cells->Array.setUnsafe(index, Some(color))
          grid.amounts->Array.setUnsafe(index, k)
        }
      }
    }
  | _ => ()
  }

/** One step of a lane, its front and its back at these points. */
let laneStep = (grid: grid, rule: lanes, lane: lane, ~front: spot, ~back: spot, ~feed, ~paint) => {
  let {colors, amounts} = lane
  let last = amounts->Array.length - 1
  // The back lays the last place.
  laneLays(grid, rule, colors->Array.getUnsafe(last), amounts->Array.getUnsafe(last), back)
  // The places move back by one: a share `flow` of each goes to the next.
  let flow = rule.flow
  for k in last downto 1 {
    let moved = flow *. amounts->Array.getUnsafe(k - 1)
    let kept = (1. -. flow) *. amounts->Array.getUnsafe(k)
    let color = switch colors->Array.getUnsafe(k - 1) {
    | Some(color) if moved > 0. =>
      kept > 0. ? poured(colors->Array.getUnsafe(k), kept, color, moved) : Some(color)
    | _ => colors->Array.getUnsafe(k)
    }
    colors->Array.setUnsafe(k, color)
    amounts->Array.setUnsafe(k, kept +. moved)
  }
  amounts->Array.setUnsafe(0, (1. -. flow) *. amounts->Array.getUnsafe(0))
  // The front picks from the cell under it.
  switch gridIndex(grid, front) {
  | Some(index) =>
    switch grid.cells->Array.getUnsafe(index) {
    | Some(under) => {
        let had = grid.amounts->Array.getUnsafe(index)
        let taken = rule.pick *. had
        if taken > 0. {
          let a0 = amounts->Array.getUnsafe(0)
          colors->Array.setUnsafe(0, poured(colors->Array.getUnsafe(0), a0, under, taken))
          amounts->Array.setUnsafe(0, Math.min(1., a0 +. taken))
          let left = had -. rule.takes *. taken
          if left > 0.001 {
            grid.amounts->Array.setUnsafe(index, left)
          } else {
            grid.cells->Array.setUnsafe(index, None)
            grid.amounts->Array.setUnsafe(index, 0.)
          }
        }
      }
    | None => ()
    }
  | None => ()
  }

  // The reserve fills the room of each place with the pen's paint.
  if feed > 0. {
    for k in 0 to last {
      let a = amounts->Array.getUnsafe(k)
      let added = feed *. (1. -. a)
      if added > 0.0001 {
        colors->Array.setUnsafe(k, poured(colors->Array.getUnsafe(k), a, paint, added))
        amounts->Array.setUnsafe(k, a +. added)
      }
    }
  }
}

/** The points of a path every `step` px, each with its direction. */
let resampled = (points: array<spot>, step) => {
  let out = []
  let left = ref(0.)
  for index in 1 to points->Array.length - 1 {
    let a = points->Array.getUnsafe(index - 1)
    let b = points->Array.getUnsafe(index)
    let length = Math.hypot(b.x -. a.x, b.y -. a.y)
    if length > 0. {
      let dx = (b.x -. a.x) /. length
      let dy = (b.y -. a.y) /. length
      let t = ref(left.contents)
      while t.contents < length {
        out->Array.push((({x: a.x +. dx *. t.contents, y: a.y +. dy *. t.contents}: spot), dx, dy))
        t := t.contents +. step
      }
      left := t.contents -. length
    }
  }
  out
}

/** The brush at one step, for the discs. */
type seen = {center: spot, dx: float, dy: float, radius: float, lanes: array<lane>}

/** The grid after the spiral, the brush along it, and the brush at `at`. */
let lanesPaints = (bench: bench) => {
  let rule = bench.lanes
  let cell = 2.
  let grid = gridOf({...boardRule, cell}, bench.ground)
  let step = gap *. cell
  let radius = rule.radius
  let steps = resampled(fullSpiral(), step)
  let shown = Math.round(rule.at *. Int.toFloat(steps->Array.length - 1))->Float.toInt
  let seen = ref(None)
  let brushes = []
  let lanes = lanesOf(radius, ~cell, blue)
  steps->Array.forEachWithIndex(((center, dx, dy), index) => {
    let walked = Int.toFloat(index) *. step
    let feed = switch rule.drop {
    | "full" => rule.feed
    | "half" => rule.feed *. Math.max(0., 1. -. walked /. Math.max(rule.hold, 1.))
    | _ => 0.
    }
    lanes->Array.forEach(lane => {
      let across = (along): spot => {
        x: center.x +. dx *. along -. dy *. lane.offset,
        y: center.y +. dy *. along +. dx *. lane.offset,
      }
      laneStep(
        grid,
        rule,
        lane,
        ~front=across(lane.half),
        ~back=across(-.lane.half),
        ~feed,
        ~paint=blue,
      )
    })
    // The strip: the color of the middle lane's back, and the mean amount.
    let middle = lanes->Array.getUnsafe(lanes->Array.length / 2)
    let (sum, places) =
      lanes->Array.reduce((0., 0), ((sum, places), lane) => (
        sum +. lane.amounts->Array.reduce(0., (a, b) => a +. b),
        places + lane.amounts->Array.length,
      ))
    brushes->Array.push(
      (
        {
          color: middle.colors->Array.getUnsafe(middle.colors->Array.length - 1),
          load: sum /. Int.toFloat(places),
        }: Wet.brush
      ),
    )
    if index == shown {
      seen :=
        Some({
          center,
          dx,
          dy,
          radius,
          lanes: lanes->Array.map(lane => {
            ...lane,
            colors: lane.colors->Array.copy,
            amounts: lane.amounts->Array.copy,
          }),
        })
    }
  })
  // At the lift, each place lays its paint on the cell under it, so the
  // line ends round, as it starts.
  steps[steps->Array.length - 1]->Option.forEach(((center, dx, dy)) =>
    lanes->Array.forEach(lane => {
      let places = lane.amounts->Array.length
      for k in 0 to places - 1 {
        let along = lane.half -. (Int.toFloat(k) +. 0.5) *. 2. *. lane.half /. Int.toFloat(places)
        let p: spot = {
          x: center.x +. dx *. along -. dy *. lane.offset,
          y: center.y +. dy *. along +. dx *. lane.offset,
        }
        laneLays(grid, rule, lane.colors->Array.getUnsafe(k), lane.amounts->Array.getUnsafe(k), p)
      }
    })
  )
  (grid, brushes, seen.contents)
}

/** The px of a disc of the brush. */
let disc = 180

/** The two discs of the brush, side by side: its colors, and its amounts
 * as greys, black for full. The front is up, its left lane at the left. */
let discBytes = (seen: seen) => {
  let width = disc * 2 + 20
  let out = Uint8ClampedArray.fromLength(width * disc * 4)
  let count = seen.lanes->Array.length
  let shown = seen.lanes->Array.map(lane =>
    lane.colors->Array.map(color =>
      color->Option.map(
        color => {
          let seen = Color.shown(color)
          Color.linear(seen.l, seen.c, seen.h)->Array.map(
            value =>
              Math.round(Color.toScreen(Math.max(0., Math.min(1., value))) *. 255.)->Float.toInt,
          )
        },
      )
    )
  )
  let paints = (x, y, (r, g, b)) => {
    let o = 4 * (y * width + x)
    out->TypedArray.set(o, r)
    out->TypedArray.set(o + 1, g)
    out->TypedArray.set(o + 2, b)
    out->TypedArray.set(o + 3, 255)
  }
  for y in 0 to disc - 1 {
    for x in 0 to disc - 1 {
      // Across from the left, along from the front, in radii.
      let v = (Int.toFloat(x) +. 0.5) /. Int.toFloat(disc) *. 2. -. 1.
      let u = 1. -. (Int.toFloat(y) +. 0.5) /. Int.toFloat(disc) *. 2.
      if v *. v +. u *. u <= 1. {
        let i = Math.Int.min(
          count - 1,
          Math.floor((v +. 1.) /. 2. *. Int.toFloat(count))->Float.toInt,
        )
        let lane = seen.lanes->Array.getUnsafe(i)
        let half = lane.half /. seen.radius
        let places = lane.amounts->Array.length
        let k =
          half > 0.
            ? Math.Int.max(
                0,
                Math.Int.min(
                  places - 1,
                  Math.floor((half -. u) /. (2. *. half) *. Int.toFloat(places))->Float.toInt,
                ),
              )
            : 0
        let a = Math.max(0., Math.min(1., lane.amounts->Array.getUnsafe(k)))
        switch shown->Array.getUnsafe(i)->Array.getUnsafe(k) {
        | Some(rgb) if a > 0.001 =>
          paints(x, y, (rgb->Array.getUnsafe(0), rgb->Array.getUnsafe(1), rgb->Array.getUnsafe(2)))
        | _ => paints(x, y, mod(x / 6 + y / 6, 2) == 0 ? (225, 225, 225) : (245, 245, 245))
        }
        let grey = Math.round(255. *. (1. -. a))->Float.toInt
        paints(x + disc + 20, y, (grey, grey, grey))
      } else {
        paints(x, y, (244, 241, 234))
        paints(x + disc + 20, y, (244, 241, 234))
      }
    }
    for x in disc to disc + 19 {
      paints(x, y, (244, 241, 234))
    }
  }
  (out, width, disc)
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
      Color.linear(seen.l, seen.c, seen.h)->Array.mapWithIndex(
        (value, k) =>
          Math.round(
            Color.toScreen(Math.max(0., Math.min(1., value))) *. 255. *. a +.
              paperRgb->Array.getUnsafe(k) *. (1. -. a),
          )->Float.toInt,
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
          (
            over(shown->Array.getUnsafe(0)),
            over(shown->Array.getUnsafe(1)),
            over(shown->Array.getUnsafe(2)),
          )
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

/** The sliders of the brush of lanes. */
let laneSliders: array<slider> = [
  {
    name: "at",
    title: "Discs: the brush at this share of the spiral",
    min: 0.,
    max: 1.,
    step: 0.001,
    get: b => b.lanes.at,
    set: (b, v) => {...b, lanes: {...b.lanes, at: v}},
    label: fixed3,
  },
  {
    name: "radius",
    title: "Radius: px",
    min: 2.,
    max: 40.,
    step: 0.5,
    get: b => b.lanes.radius,
    set: (b, v) => {...b, lanes: {...b.lanes, radius: v}},
    label: v => `${fixed(1, v)} px`,
  },
  {
    name: "pick",
    title: "Pick: share of a cell's paint the front of a lane takes",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.lanes.pick,
    set: (b, v) => {...b, lanes: {...b.lanes, pick: v}},
    label: fixed2,
  },
  {
    name: "takes",
    title: "Takes away: share of what the front takes that the paper loses",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.lanes.takes,
    set: (b, v) => {...b, lanes: {...b.lanes, takes: v}},
    label: fixed2,
  },
  {
    name: "flow",
    title: "Flow: share of a place that moves back per step, 1 a shift",
    min: 0.05,
    max: 1.,
    step: 0.01,
    get: b => b.lanes.flow,
    set: (b, v) => {...b, lanes: {...b.lanes, flow: v}},
    label: fixed2,
  },
  {
    name: "lay",
    title: "Lay: the back covers min(1, lay × its amount) of the cell",
    min: 0.,
    max: 4.,
    step: 0.05,
    get: b => b.lanes.lay,
    set: (b, v) => {...b, lanes: {...b.lanes, lay: v}},
    label: fixed2,
  },
  {
    name: "feed",
    title: "Feed: share of a place's room the reserve fills per step",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.lanes.feed,
    set: (b, v) => {...b, lanes: {...b.lanes, feed: v}},
    label: fixed2,
  },
  {
    name: "hold",
    title: "Hold: px of line a half brush feeds",
    min: 20.,
    max: 2000.,
    step: 10.,
    get: b => b.lanes.hold,
    set: (b, v) => {...b, lanes: {...b.lanes, hold: v}},
    label: v => `${fixed(0, v)} px`,
  },
]

/** The three sliders of the wet brush. */
let wetSliders: array<slider> = [
  {
    name: "fill",
    title: "Fill: the paint in the brush; empty, it only moves the paint",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.wet.fill,
    set: (b, v) => {...b, wet: {...b.wet, fill: v}},
    label: fixed2,
  },
  {
    name: "point",
    title: "Point: 0 a flat brush, 1 a pointed one",
    min: 0.,
    max: 1.,
    step: 0.01,
    get: b => b.wet.point,
    set: (b, v) => {...b, wet: {...b.wet, point: v}},
    label: fixed2,
  },
  {
    name: "width",
    title: "Width: px",
    min: 4.,
    max: 80.,
    step: 1.,
    get: b => b.wet.width,
    set: (b, v) => {...b, wet: {...b.wet, width: v}},
    label: v => `${fixed(0, v)} px`,
  },
]

/** The bench starts with the setting Anna liked first (2026-12-22, 18:32),
 * with a soft edge and a smudge to try. */
let start = {
  kind: "wet",
  wet: {fill: 1., point: 0.5, width: 28.},
  lanes: {
    radius: 16.,
    pick: 0.5,
    takes: 0.5,
    flow: 1.,
    lay: 1.,
    feed: 1.,
    hold: 300.,
    drop: "half",
    at: 0.5,
  },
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
  ground: "stripes",
}

/** The bench as one line of the log. */
let lineOf = (bench: bench) =>
  `${bench.kind}: ` ++
  switch bench.kind {
  | "board" => boardSliders
  | "lanes" => laneSliders
  | "wet" => wetSliders
  | _ => sliders
  }
  ->Array.map(slider => `${slider.name} ${slider.label(slider.get(bench))}`)
  ->Array.join(", ") ++
  (bench.kind == "lanes" ? `, drop ${bench.lanes.drop}` : "") ++
  `, ground ${bench.ground}`

/** What the bench draws: the paper, the strip, and the discs of the brush
 * with the mark of the brush on the paper, for the lanes. */
type drawn = {
  bytes: Uint8ClampedArray.t,
  strip: array<(string, float)>,
  discs: option<(Uint8ClampedArray.t, int, int)>,
  mark: option<seen>,
}

let mount: (
  array<slider>,
  array<slider>,
  array<slider>,
  array<slider>,
  bench,
  bench => drawn,
  bench => string,
) => unit = %raw(`(sliders, boardSliders, laneSliders, wetSliders, first, draw, line) => {
  const key = "pen.brush.bench"
  let bench = first
  let stored = false
  const merged = (saved) => ({...first, ...saved, model: {...first.model, ...saved.model}, board: {...first.board, ...(saved.board || {})}, lanes: {...first.lanes, ...(saved.lanes || {})}, wet: {...first.wet, ...(saved.wet || {})}})
  try { const saved = JSON.parse(localStorage.getItem(key)); if (saved && saved.model) { bench = merged(saved); stored = true } } catch {}
  // brush.html?kind=wet opens a model.
  const asked = new URLSearchParams(location.search).get("kind")
  if (asked && asked !== bench.kind) bench = {...bench, kind: asked}
  const discs = document.getElementById("discs")
  const drops = document.getElementById("drop")
  drops.addEventListener("change", () => { bench = {...bench, lanes: {...bench.lanes, drop: drops.value}}; schedules() })
  const side = document.getElementById("side")
  const canvas = document.getElementById("paper")
  const band = document.getElementById("band")
  const time = document.getElementById("time")
  const all = [...wetSliders.map((slider) => [slider, "wet"]), ...laneSliders.map((slider) => [slider, "lanes"]), ...boardSliders.map((slider) => [slider, "board"]), ...sliders.map((slider) => [slider, "paper"])]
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
    drops.value = bench.lanes.drop
    for (const element of document.querySelectorAll(".lanes")) element.hidden = bench.kind !== "lanes"
  }
  let pending = false
  const schedules = () => { if (!pending) { pending = true; requestAnimationFrame(() => { pending = false; renders() }) } }
  const renders = () => {
    localStorage.setItem(key, JSON.stringify(bench))
    const t0 = performance.now()
    const {bytes, strip: brushes, discs: shown, mark} = draw(bench)
    const side = Math.round(Math.sqrt(bytes.length / 4))
    if (canvas.width !== side) { canvas.width = side; canvas.height = side }
    const context = canvas.getContext("2d")
    context.putImageData(new ImageData(bytes, side, side), 0, 0)
    // The brush at the discs' step: its disc, and a line to its front.
    if (mark) {
      context.strokeStyle = "rgba(0,0,0,.6)"; context.lineWidth = 1.5
      context.beginPath(); context.arc(mark.center.x, mark.center.y, mark.radius, 0, 2 * Math.PI); context.stroke()
      context.beginPath(); context.moveTo(mark.center.x, mark.center.y)
      context.lineTo(mark.center.x + mark.dx * mark.radius, mark.center.y + mark.dy * mark.radius); context.stroke()
    }
    if (shown) {
      const [pixels, width, height] = shown
      if (discs.width !== width) { discs.width = width; discs.height = height }
      discs.getContext("2d").putImageData(new ImageData(pixels, width, height), 0, 0)
    } else discs.getContext("2d").clearRect(0, 0, discs.width, discs.height)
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

/** The wet brush on the GPU, made at its first use. */
let wetEngine = Lazy.make(() => WetBrush.make(Float.toInt(size /. scale)))

/** The texels of a ground for the wet brush: its density and its amount. */
let groundTexels = (ground, ()) => {
  let side = Float.toInt(size /. scale)
  let out = Float32Array.fromLength(side * side * 4)
  let densities: Map.t<Color.t, array<float>> = Map.make()
  for y in 0 to side - 1 {
    for x in 0 to side - 1 {
      groundAt(ground, x, y)->Option.forEach(paint => {
        let density = switch densities->Map.get(paint) {
        | Some(density) => density
        | None => {
            let density = WetRule.density(paint)
            densities->Map.set(paint, density)
            density
          }
        }
        let o = 4 * (y * side + x)
        density->Array.forEachWithIndex((value, k) => out->TypedArray.set(o + k, value))
        out->TypedArray.set(o + 3, 1.)
      })
    }
  }
  out
}

/** The pixels after the spiral, and the brush at each touch. */
let wetPaints = (bench: bench, engine) => {
  let points =
    resampled(fullSpiral(), WetRule.spacing(bench.wet.width))->Array.map(((point, _, _)) => point)
  let stroke = WetBrush.strokeOf(bench.wet, points, blue)
  (
    engine(bench.ground, groundTexels(bench.ground, ...), stroke),
    stroke.touches->Array.map(((_, _, load)): Wet.brush => {color: Some(blue), load}),
  )
}

let draws = (bench: bench) =>
  switch bench.kind {
  | "wet" =>
    switch Lazy.get(wetEngine) {
    | Some(engine) => {
        let (bytes, brushes) = wetPaints(bench, engine)
        {bytes, strip: strip(brushes), discs: None, mark: None}
      }
    | None => JsError.throwWithMessage("The wet brush needs a GPU that draws into float textures.")
    }
  | "lanes" => {
      let (grid, brushes, seen) = lanesPaints(bench)
      {
        bytes: gridBytes(grid),
        strip: strip(brushes),
        discs: seen->Option.map(discBytes),
        mark: seen,
      }
    }
  | "board" => {
      let (grid, brushes) = boardPaints(bench)
      {bytes: gridBytes(grid), strip: strip(brushes), discs: None, mark: None}
    }
  | _ => {
      let (paper, brushes) = paints(bench)
      {bytes: bytes(paper), strip: strip(brushes), discs: None, mark: None}
    }
  }

mount(sliders, boardSliders, laneSliders, wetSliders, start, draws, lineOf)
