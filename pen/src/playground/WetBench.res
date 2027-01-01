// wet.html: the CPU and the GPU paint the same strokes on two papers. The
// page compares their cells and their brushes, then times the widest brush
// on each. The GPU paper must give the CPU's cells, within the precision of
// its half floats.

let out: string => unit = %raw(`(text) => { document.getElementById("out").textContent = text }`)
let canvas: unit => Dom.element = %raw(`() => document.body.appendChild(document.createElement("canvas"))`)
let now: unit => float = %raw(`() => performance.now()`)
let renderer: Gl.t => string = %raw(`(gl) => {
  const info = gl.getExtension("WEBGL_debug_renderer_info")
  return info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER)
}`)

/** The lanes of a brush that mixes: 1 with `?lanes=1`, as on a phone. */
let count: int = %raw(`Number(new URLSearchParams(location.search).get("lanes")) || 24`)

/** The cells for a unit: `?scale=3`, as on a phone. */
let scale: int = %raw(`Number(new URLSearchParams(location.search).get("scale") ?? 1)`)

/** The mixing mode of each stroke: `?mix=grain`. */
let mix: string = %raw(`new URLSearchParams(location.search).get("mix") ?? "over"`)

type spot = Gesture.spot

let red: Wet.brush = {color: Some({l: 0.6, c: 0.2, h: 25.}), load: 1.}
let blue: Wet.brush = {color: Some({l: 0.5, c: 0.15, h: 260.}), load: 1.}
let yellow: Wet.brush = {color: Some({l: 0.85, c: 0.17, h: 95.}), load: 0.4}

/** A stroke in pieces of `step` units, as a finger gives its points. */
let strokes = (paper: Wet.t, brush: Wet.brush, a: spot, b: spot, ~radius, ~opacity=1., ~nib=?, ~step=4., ~kept=Dict.make(), ~model=?) => {
  let length = Math.hypot(b.x -. a.x, b.y -. a.y)
  let count = Math.max(1., Math.ceil(length /. step))->Float.toInt
  let brush = ref(brush)
  for k in 1 to count {
    let at = t => ({x: a.x +. (b.x -. a.x) *. t, y: a.y +. (b.y -. a.y) *. t}: spot)
    brush :=
      Wet.stroke(
        paper,
        kept,
        brush.contents,
        at(Int.toFloat(k - 1) /. Int.toFloat(count)),
        at(Int.toFloat(k) /. Int.toFloat(count)),
        ~radii=(radius, radius),
        ~opacity,
        ~mode=Mix.indexOf(mix),
        ~nib?,
        ~model?,
      )
  }
  Wet.settled(paper, brush.contents)
}

/** The same strokes, crossing, so the brushes take paint and mix it. */
let paints = (paper: Wet.t) => {
  let one = strokes(paper, red, {x: 20., y: 40.}, {x: 300., y: 60.}, ~radius=12.)
  let two = strokes(paper, blue, {x: 100., y: 0.}, {x: 140., y: 200.}, ~radius=20., ~opacity=0.6)
  let three = strokes(paper, yellow, {x: 240., y: 10.}, {x: 60., y: 180.}, ~radius=6.)
  let four = strokes(paper, {color: None, load: 0.}, {x: 0., y: 100.}, {x: 300., y: 120.}, ~radius=8.)
  Wet.wipe(paper, Dict.make(), {x: 150., y: 0.}, {x: 150., y: 250.}, ~width=10.)
  // One line there and back, at 70%, over a ground of paint: the way back must
  // keep what the way there laid.
  ignore(strokes(paper, {...yellow, load: 1.}, {x: 20., y: 300.}, {x: 420., y: 300.}, ~radius=30.))
  ignore(strokes(paper, {...yellow, load: 1.}, {x: 420., y: 300.}, {x: 20., y: 300.}, ~radius=30.))
  let kept = Dict.make()
  let there = strokes(paper, blue, {x: 30., y: 300.}, {x: 400., y: 300.}, ~radius=10., ~opacity=0.7, ~kept)
  let back = strokes(paper, there, {x: 400., y: 300.}, {x: 30., y: 300.}, ~radius=10., ~opacity=0.7, ~kept)
  // The smudge out of the paint, into it, and over its edge at 60%.
  let model = Tune.smudge
  let smudge = (a: spot, b: spot, ~opacity=1.) => strokes(paper, {color: None, load: 0.}, a, b, ~radius=14., ~opacity, ~model)
  let out = smudge({x: 200., y: 300.}, {x: 200., y: 400.})
  let into = smudge({x: 260., y: 400.}, {x: 260., y: 290.})
  let light = smudge({x: 300., y: 280.}, {x: 340., y: 360.}, ~opacity=0.6)
  // A fast finger: a wide smudge down two colors and out of them, in long steps.
  ignore(strokes(paper, red, {x: 520., y: 40.}, {x: 520., y: 330.}, ~radius=40.))
  ignore(strokes(paper, blue, {x: 590., y: 330.}, {x: 590., y: 40.}, ~radius=40.))
  let fast = strokes(paper, {color: None, load: 0.}, {x: 540., y: 60.}, {x: 580., y: 420.}, ~radius=44., ~model, ~step=90.)
  // The eraser at 30% and at 70%, there and back in one stroke.
  [(0.3, 80.), (0.7, 160.)]->Array.forEach(((opacity, x)) => {
    let kept = Dict.make()
    let (a, b): (spot, spot) = ({x, y: 260.}, {x: x +. 30., y: 340.})
    Wet.wipe(paper, kept, a, b, ~width=30., ~opacity)
    Wet.wipe(paper, kept, b, a, ~width=30., ~opacity)
  })
  // Uneven and flat brushes, on bare paper, over paint, and as the smudge.
  let uneven = strokes(paper, red, {x: 60., y: 450.}, {x: 240., y: 520.}, ~radius=16., ~nib=Nib.make(~form=0.15, ~angle=0., ~time=Some(3000.)))
  let nib = Nib.make(~form=0.86, ~angle=40., ~time=Some(9000.))
  let flat = strokes(paper, blue, {x: 300., y: 440.}, {x: 120., y: 500.}, ~radius=20., ~nib)
  let smear = strokes(paper, {color: None, load: 0.}, {x: 150., y: 420.}, {x: 180., y: 540.}, ~radius=20., ~nib, ~model)
  [uneven, flat, smear, one, two, three, four, there, back, out, into, light, fast]
}

let hueGap = (a, b) => Math.abs(Float.mod(a -. b +. 540., 360.) -. 180.)

let compares = (cpu: Wet.t, gpu: Wet.t) => {
  let worst = [0., 0., 0., 0.]
  let off = ref(0)
  let cells = ref(0)
  let keys = Set.fromArray([...cpu.tiles->Dict.keysToArray, ...gpu.tiles->Dict.keysToArray])
  keys->Set.forEach(key => {
    let one = cpu.tiles->Dict.get(key)
    let other = gpu.tiles->Dict.get(key)
    other->Option.forEach(Wet.cpu)
    for index in 0 to Wet.countOf(cpu.scale.contents) / 4 - 1 {
      let read = (tile: option<Wet.tile>) =>
        tile->Option.mapOr((({l: 0., c: 0., h: 0.}: Color.t), 0.), tile => (Wet.colorOf(tile, index), Wet.amountOf(tile, index)))
      let (a, amountA) = read(one)
      let (b, amountB) = read(other)
      if amountA > 0. || amountB > 0. {
        cells := cells.contents + 1
        let gaps = [
          Math.abs(a.l -. b.l),
          Math.abs(a.c -. b.c),
          a.c > 0.02 && b.c > 0.02 ? hueGap(a.h, b.h) : 0.,
          Math.abs(amountA -. amountB),
        ]
        gaps->Array.forEachWithIndex((gap, k) => worst->Array.setUnsafe(k, Math.max(worst->Array.getUnsafe(k), gap)))
        if gaps->Array.getUnsafe(0) > 0.01 || gaps->Array.getUnsafe(1) > 0.01 || gaps->Array.getUnsafe(2) > 2. || gaps->Array.getUnsafe(3) > 0.01 {
          off := off.contents + 1
        }
      }
    }
  })
  (cells.contents, off.contents, worst)
}

/** The time of a smudge as long, over a ground of paint and out of it. */
let smudges = (paper: Wet.t, ~radius) => {
  ignore(strokes(paper, red, {x: 0., y: 300.}, {x: 200., y: 300.}, ~radius))
  let start = now()
  ignore(strokes(paper, {color: None, load: 0.}, {x: 0., y: 300.}, {x: 400., y: 300.}, ~radius, ~model=Tune.smudge))
  now() -. start
}

let times = (paper: Wet.t, ~radius) => {
  let start = now()
  ignore(strokes(paper, red, {x: 0., y: 300.}, {x: 400., y: 300.}, ~radius))
  now() -. start
}

let run = () =>
  switch Gl.context(canvas(), {"preserveDrawingBuffer": false}) {
  | None => out("No WebGL2.")
  | Some(gl) =>
    switch WetGpu.make(gl, ~lanes=count) {
    | None => out("No float textures to draw into (EXT_color_buffer_float): wet paper stays on the CPU here.")
    | Some(engine) => {
        let cpu = Wet.make(~scale, ~lanes=count)
        let gpu = Wet.make(~scale, ~lanes=count)
        gpu.engine := Some(engine)
        let brushesCpu = paints(cpu)
        let brushesGpu = paints(gpu)
        let (cells, off, worst) = compares(cpu, gpu)
        let brushText = (brush: Wet.brush) =>
          `${brush.color->Option.mapOr("none", c => `${c.l->Float.toFixed(~digits=3)} ${c.c->Float.toFixed(~digits=3)} ${c.h->Float.toFixed(~digits=1)}`)}, load ${brush.load->Float.toFixed(~digits=3)}`
        let brushes =
          brushesCpu
          ->Array.mapWithIndex((one, k) => `  CPU ${brushText(one)}\n  GPU ${brushText(brushesGpu->Array.getUnsafe(k))}`)
          ->Array.join("\n")
        let lines = [
          `GPU: ${renderer(gl)}`,
          `Cells with paint: ${cells->Int.toString}; off by more than the tolerance: ${off->Int.toString}.`,
          `Worst gaps: lightness ${worst->Array.getUnsafe(0)->Float.toFixed(~digits=4)}, chroma ${worst->Array.getUnsafe(1)->Float.toFixed(~digits=4)}, hue ${worst->Array.getUnsafe(2)->Float.toFixed(~digits=2)}°, amount ${worst->Array.getUnsafe(3)->Float.toFixed(~digits=4)}.`,
          `Brushes after each stroke:\n${brushes}`,
          "",
          "A stroke of 400 units in pieces of 4, by radius:",
          ...[4., 12., 24., 48.]->Array.map(radius => {
            let onCpu = times(Wet.make(~scale, ~lanes=count), ~radius)
            let paper = Wet.make(~scale, ~lanes=count)
            paper.engine := Some(engine)
            let onGpu = times(paper, ~radius)
            `  radius ${radius->Float.toString}: CPU ${onCpu->Float.toFixed(~digits=1)} ms, GPU ${onGpu->Float.toFixed(~digits=1)} ms`
          }),
          "",
          "A smudge of 400 units in pieces of 4, by radius:",
          ...[4., 12., 24., 48.]->Array.map(radius => {
            let onCpu = smudges(Wet.make(~scale, ~lanes=count), ~radius)
            let paper = Wet.make(~scale, ~lanes=count)
            paper.engine := Some(engine)
            let onGpu = smudges(paper, ~radius)
            `  radius ${radius->Float.toString}: CPU ${onCpu->Float.toFixed(~digits=1)} ms, GPU ${onGpu->Float.toFixed(~digits=1)} ms`
          }),
        ]
        out(lines->Array.join("\n"))
      }
    }
  }

run()
