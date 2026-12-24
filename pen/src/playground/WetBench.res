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

type spot = Gesture.spot

let red: Wet.brush = {color: Some({l: 0.6, c: 0.2, h: 25.}), load: 1.}
let blue: Wet.brush = {color: Some({l: 0.5, c: 0.15, h: 260.}), load: 1.}
let yellow: Wet.brush = {color: Some({l: 0.85, c: 0.17, h: 95.}), load: 0.4}

/** A stroke in pieces of `step` units, as a finger gives its points. */
let strokes = (paper: Wet.t, brush: Wet.brush, a: spot, b: spot, ~radius, ~opacity=1., ~step=4., ~kept=Dict.make()) => {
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
  [one, two, three, four, there, back]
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
    for index in 0 to Wet.size * Wet.size - 1 {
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

let times = (paper: Wet.t, ~radius) => {
  let start = now()
  ignore(strokes(paper, red, {x: 0., y: 300.}, {x: 400., y: 300.}, ~radius))
  now() -. start
}

let run = () =>
  switch Gl.context(canvas(), {"preserveDrawingBuffer": false}) {
  | None => out("No WebGL2.")
  | Some(gl) =>
    switch WetGpu.make(gl) {
    | None => out("No float textures to draw into (EXT_color_buffer_float): wet paper stays on the CPU here.")
    | Some(engine) => {
        let cpu = Wet.make()
        let gpu = Wet.make()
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
            let onCpu = times(Wet.make(), ~radius)
            let paper = Wet.make()
            paper.engine := Some(engine)
            let onGpu = times(paper, ~radius)
            `  radius ${radius->Float.toString}: CPU ${onCpu->Float.toFixed(~digits=1)} ms, GPU ${onGpu->Float.toFixed(~digits=1)} ms`
          }),
        ]
        out(lines->Array.join("\n"))
      }
    }
  }

run()
