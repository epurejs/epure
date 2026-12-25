// The first engine of the brushes that paint: one paper for all the lines, which
// it paints again from the first one. The bench `brushes.html` draws with it, and
// the check of the brushes compares with it. The pad paints with `TipGpu`.

include Tip
include TipShaders

/** The points of a stroke of the pad, with the radius of the tip at each. */
let rawOf = (pad: Pad.t, stroke: Pad.stroke, ~tips: option<tips>=?) =>
  pointsOf(
    stroke.raw,
    {
      ...pad.settings,
      pressure: stroke.pressure == Some(true),
      width: stroke.width->Option.getOr(pad.settings.width),
    },
    ~tips?,
  )

let hexOf = (stroke: Pad.stroke) =>
  switch stroke.ink {
  | Some(Plain(hex)) => hex
  | Some(Cell({light})) | Some(Lane({light})) => light
  | None => "#222222ff"
  }

/** What the brush held when a stroke started, as the case recorded it: a
 * brush cleaned in the tray is empty, and only moves the paint it meets. A
 * case that recorded none starts each stroke full. */
let setAt = (case: Case.t, t) =>
  case.events->Array.filter(event => event.kind == "set" && event.t <= t)->Array.at(-1)

/** The strokes that a pad wrote for this case. */
let strokesOf = (pad: Pad.t, case: Case.t, ~mode=0, ~tips: option<tips>=?): array<stroke> =>
  pad.strokes->Array.map(stroke => {
    let start = stroke.raw[0]->Option.flatMap(point => point.t)->Option.getOr(0.)
    let points = smoothed(rawOf(pad, stroke, ~tips?))
    let hex = hexOf(stroke)
    let set = setAt(case, start)
    let held = set->Option.flatMap(event => event.brush)
    {
      points: packed(points),
      count: points->Array.length,
      live: false,
      density: densityOf(
        held->Option.flatMap(held => held.color)->Option.getOr(Color.ofHex(hex)),
      ),
      load: held->Option.mapOr(1., held => held.load),
      endless: false,
      keeps: false,
      opacity: opacityOf(hex),
      mode,
    }
  })

type sheet = {box: EpureSurface.Model.rect, cells: float, scale: float}

/** A painting that goes on: `goes` paints up to a time of the case, in ms,
 * and says if all is painted and dry; `shows` draws it in the canvas. It
 * reads the strokes at each call: a live stroke can get points, and the list
 * can get strokes at its end. */
/** `level` is the reserve of the brush after its last step, from 1 to 0. */
type painting = {goes: float => bool, shows: unit => unit, level: unit => float, mb: float}

type t = {
  canvas: Dom.element,
  starts: (sheet, rule, array<stripe>, array<stroke>) => painting,
  /** Waits for the GPU. */
  waits: unit => unit,
}

/** None without a GPU that draws into float textures. With `clear`, the
 * canvas is clear where the paper has no paint. */
let make: bool => option<t> = %raw(`(clear) => {
  const canvas = document.createElement("canvas")
  const gl = canvas.getContext("webgl2", { antialias: false, alpha: clear, preserveDrawingBuffer: true })
  if (!gl || !gl.getExtension("EXT_color_buffer_float")) return undefined
  const compile = (vertex, fragment) => {
    const program = gl.createProgram()
    for (const [kind, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
      const shader = gl.createShader(kind)
      gl.shaderSource(shader, source)
      gl.compileShader(shader)
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader))
      gl.attachShader(program, shader)
    }
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program))
    const places = {}
    return { program, at: (name) => (name in places ? places[name] : (places[name] = gl.getUniformLocation(program, name))) }
  }
  const holds = compile(wholeVertex, holdFragment)
  const lays = compile(combVertex, layFragment)
  const tips = compile(wholeVertex, tipFragment)
  const papersOf = compile(discVertex, paperFragment)
  const oilHold = compile(wholeVertex, oilHoldFragment)
  const oilLay = compile(combVertex, oilLayFragment)
  const flows = compile(wholeVertex, flowFragment)
  const sweepOf = compile(sweepVertex, sweepFragment)
  const covers = compile(wholeVertex, coverFragment)
  const shows = compile(wholeVertex, showFragment)
  const textureOf = (format, width, height) => {
    const texture = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, width, height)
    for (const side of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, side, gl.LINEAR)
    for (const side of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, side, gl.CLAMP_TO_EDGE)
    return texture
  }
  const target = (...textures) => {
    const frame = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
    textures.forEach((texture, i) => gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, texture, 0))
    gl.drawBuffers(textures.map((_, i) => gl.COLOR_ATTACHMENT0 + i))
    return { frame, textures }
  }
  const frees = ({ frame, textures }) => { textures.forEach((texture) => gl.deleteTexture(texture)); gl.deleteFramebuffer(frame) }
  const BRISTLES = 128
  const PLACES = 128
  const HAIRS = 64
  // A bristle changes a small share of its paint at each step, so the error
  // of a half float adds up along a line, and shows as stripes.
  const exact = gl.getExtension("OES_texture_float_linear") ? gl.RGBA32F : gl.RGBA16F
  let hairs = [0, 1].map(() => target(textureOf(exact, HAIRS, 4)))
  let held = [0, 1].map(() => target(textureOf(gl.RGBA16F, BRISTLES, 1)))
  let disc = [0, 1].map(() => target(textureOf(gl.RGBA16F, PLACES, PLACES)))
  // The pieces of a line of the pencil: each point, then the next one.
  const POINT = 5
  const lines = gl.createVertexArray()
  const buffer = gl.createBuffer()
  gl.bindVertexArray(lines)
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
  for (const [place, size, from] of [[0, 3, 0], [1, 1, 4], [2, 3, POINT], [3, 1, POINT + 4]]) {
    gl.enableVertexAttribArray(place)
    gl.vertexAttribPointer(place, size, gl.FLOAT, false, 4 * POINT, 4 * from)
    gl.vertexAttribDivisor(place, 1)
  }
  const plain = gl.createVertexArray()
  gl.bindVertexArray(plain)
  const reads = (program, name, unit, texture) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.uniform1i(program.at(name), unit)
  }
  let sheet
  const sheetOf = (wide, high, flows, count) => {
    if (sheet && sheet.wide === wide && sheet.high === high && sheet.flows === flows && sheet.papers.length === count) return sheet
    if (sheet) { sheet.papers.forEach(frees); if (sheet.base) frees(sheet.base); if (sheet.mask) frees(sheet.mask) }
    // Ink has a second paper: to read one while the other takes the paint.
    // Oil needs one only.
    const paper = () => flows
      ? target(textureOf(gl.RGBA16F, wide, high), textureOf(gl.RG16F, wide, high))
      : target(textureOf(gl.RGBA16F, wide, high))
    sheet = { wide, high, flows, papers: Array.from({ length: count }, paper) }
    return sheet
  }

  const starts = ({ box, cells, scale }, rule, stripes, strokes) => {
    const wide = Math.ceil(box.width * cells)
    const high = Math.ceil(box.height * cells)
    const { moves: paints, flows: runs, oils, tips: draws } = rule
    const { papers } = sheetOf(wide, high, !!runs, oils ? 1 : 2)
    const paper = papers[0]
    /** Keeps the paper as it is before a line with a mixing mode. */
    const keepsBase = () => {
      sheet.base ??= target(textureOf(gl.RGBA16F, wide, high))
      gl.disable(gl.SCISSOR_TEST)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, paper.frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, sheet.base.frame)
      gl.blitFramebuffer(0, 0, wide, high, 0, 0, wide, high, gl.COLOR_BUFFER_BIT, gl.NEAREST)
    }
    /** The paper that the tip takes from. */
    const under = (stroke) => (stroke.mode ? sheet.base : paper).textures[0]
    const modeSets = (program, stroke) => {
      gl.uniform1i(program.at("u_mode"), stroke.mode)
      reads(program, "u_base", 2, stroke.mode ? sheet.base.textures[0] : null)
    }
    const boxed = (program) => gl.uniform4f(program.at("u_box"), box.x, box.y, wide / cells, high / cells)
    const all = () => { gl.disable(gl.SCISSOR_TEST); gl.disable(gl.BLEND) }
    all()
    gl.clearColor(0, 0, 0, 0)
    for (const { frame } of papers) { gl.bindFramebuffer(gl.FRAMEBUFFER, frame); gl.clear(gl.COLOR_BUFFER_BIT) }
    gl.enable(gl.SCISSOR_TEST)
    for (const { frame } of papers) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
      for (const { x, width, density } of stripes) {
        const left = Math.round((x - box.x) * cells)
        gl.scissor(left, 0, Math.round((x + width - box.x) * cells) - left, high)
        gl.clearBufferfv(gl.COLOR, 0, [...density, 1])
      }
    }
    all()

    // The pencil: papers[1] is the paper before the stroke in hand, and the
    // mask is clear between two strokes.
    let touched // the cells of the stroke in hand
    if (draws) {
      sheet.mask ??= target(textureOf(gl.R8, wide, high))
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
    }

    let index = 0
    let next = 0
    let level = 1
    let tip // the tip while it is down
    // The water: the time it reached, when all is dry, and where it may be.
    const TICK = 1000 / 30
    const DRIES = 4500
    let clock = 0
    let wetUntil = 0
    let wet
    let turn = 0

    const cellsOf = (left, top, right, bottom, more) => [
      Math.max(0, Math.floor((left - box.x) * cells) - more),
      Math.max(0, Math.floor((top - box.y) * cells) - more),
      Math.min(wide, Math.ceil((right - box.x) * cells) + more),
      Math.min(high, Math.ceil((bottom - box.y) * cells) + more),
    ]

    const dries = () => {
      const [x0, y0, x1, y1] = wet
      if (x1 <= x0 || y1 <= y0) return
      gl.disable(gl.BLEND)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.viewport(0, 0, wide, high)
      gl.useProgram(flows.program)
      boxed(flows)
      gl.uniform1f(flows.at("u_cells"), cells)
      gl.uniform1f(flows.at("u_dries"), TICK / DRIES / 2)
      gl.uniform4i(flows.at("u_rect"), x0, y0, x1, y1)
      // Two steps bring the paint back to the first paper. The far steps carry
      // it quickly, the near ones make it smooth.
      for (const [from, to] of [[0, 1], [1, 0]]) {
        gl.uniform1i(flows.at("u_far"), Math.max(1, Math.round([3, 1, 2, 1][turn++ % 4] * cells)))
        reads(flows, "u_paper", 0, papers[from].textures[0])
        reads(flows, "u_body", 1, papers[from].textures[1])
        gl.bindFramebuffer(gl.FRAMEBUFFER, papers[to].frame)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      }
      all()
    }
    /** The water goes on up to a time. */
    const waters = (time) => {
      if (!runs) return
      while (clock + TICK <= time) {
        if (clock >= wetUntil) { clock = time; break }
        clock += TICK
        dries()
      }
    }

    /** The bristles take, then lay, from one place of the tip to the next. */
    const sweeps = (stroke, from, to, step) => {
      const reserve = stroke.endless ? 1 : stroke.load * Math.exp(-tip.walked / runs.reach)
      gl.disable(gl.BLEND)
      gl.useProgram(holds.program)
      boxed(holds)
      reads(holds, "u_held", 0, held[0].textures[0])
      reads(holds, "u_paper", 1, paper.textures[0])
      gl.uniform4f(holds.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform2f(holds.at("u_dir"), to.dx, to.dy)
      gl.uniform4f(holds.at("u_own"), ...stroke.density, reserve)
      gl.uniform1f(holds.at("u_step"), step)
      gl.uniform1f(holds.at("u_pick"), runs.pick)
      gl.uniform1f(holds.at("u_feed"), runs.feed)
      gl.bindFramebuffer(gl.FRAMEBUFFER, held[1].frame)
      gl.viewport(0, 0, BRISTLES, 1)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      held.reverse()

      gl.useProgram(lays.program)
      boxed(lays)
      reads(lays, "u_held", 0, held[0].textures[0])
      reads(lays, "u_paper", 1, null)
      gl.uniform4f(lays.at("u_from"), from.x, from.y, from.r, from.arc)
      gl.uniform4f(lays.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform4f(lays.at("u_dirs"), from.dx, from.dy, to.dx, to.dy)
      gl.uniform1f(lays.at("u_opacity"), stroke.opacity)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.FUNC_ADD)
      gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.viewport(0, 0, wide, high)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 50)
      gl.disable(gl.BLEND)

      const more = Math.ceil(40 * cells)
      const [x0, y0, x1, y1] = cellsOf(Math.min(from.x, to.x) - to.r, Math.min(from.y, to.y) - to.r, Math.max(from.x, to.x) + to.r, Math.max(from.y, to.y) + to.r, more)
      const old = wetUntil > clock && wet ? wet : [x0, y0, x1, y1]
      wet = [Math.min(old[0], x0), Math.min(old[1], y0), Math.max(old[2], x1), Math.max(old[3], y1)]
    }

    const oilSets = (program, stroke) => {
      gl.useProgram(program.program)
      boxed(program)
      gl.uniform4f(program.at("u_oil"), oils.wets * stroke.opacity, oils.holds * tip.most, oils.thin, oils.takes)
      gl.uniform1f(program.at("u_thick"), stroke.opacity)
      gl.uniform3f(program.at("u_shape"), oils.sides, oils.round, oils.slope)
      gl.uniform1f(program.at("u_spends"), oils.reach > 0 ? 1 : 0)
      reads(program, "u_held", 0, hairs[0].textures[0])
    }
    /** The bristles of oil after a step to a place; a load fills them at the
     * start of a line. */
    const oilHolds = (stroke, to, step, lands, load) => {
      gl.disable(gl.BLEND)
      oilSets(oilHold, stroke)
      reads(oilHold, "u_paper", 1, under(stroke))
      gl.uniform4f(oilHold.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform2f(oilHold.at("u_dir"), to.dx, to.dy)
      gl.uniform4f(oilHold.at("u_own"), ...stroke.density, stroke.endless ? 1 : 0)
      gl.uniform1f(oilHold.at("u_belly"), oils.reach > 0 ? oils.reach : oils.carries * tip.most)
      gl.uniform1f(oilHold.at("u_step"), step)
      gl.uniform1f(oilHold.at("u_lands"), lands)
      gl.uniform1f(oilHold.at("u_load"), load)
      gl.bindFramebuffer(gl.FRAMEBUFFER, hairs[1].frame)
      gl.viewport(0, 0, HAIRS, 4)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      hairs.reverse()
      reads(oilHold, "u_paper", 1, null)
    }
    /** The bristles of oil take, then the paper behind them gives its share
     * and takes theirs. While the tip comes down, a bristle exchanges only a
     * share of its chord. */
    const oilSweeps = (stroke, from, to, step, lands = 0) => {
      oilHolds(stroke, to, step, lands, -1)
      oilSets(oilLay, stroke)
      modeSets(oilLay, stroke)
      gl.uniform4f(oilLay.at("u_from"), from.x, from.y, from.r, from.arc)
      gl.uniform4f(oilLay.at("u_to"), to.x, to.y, to.r, to.arc)
      gl.uniform4f(oilLay.at("u_dirs"), from.dx, from.dy, to.dx, to.dy)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.FUNC_ADD)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.viewport(0, 0, wide, high)
      const passes = [[gl.ONE_MINUS_DST_ALPHA, gl.ONE], [gl.ZERO, gl.ONE_MINUS_SRC_ALPHA], [gl.DST_ALPHA, gl.ONE]]
      passes.forEach(([mine, theirs], pass) => {
        gl.uniform1i(oilLay.at("u_pass"), pass)
        gl.blendFunc(mine, theirs)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 50)
      })
      gl.disable(gl.BLEND)
    }
    const sweep = oils ? oilSweeps : sweeps

    /** The tip and the paper under it exchange their paint, once: step is the
     * way of the tip, and press 1 when it comes down, 2 when it lifts. */
    const exchanges = (stroke, step, press) => {
      const { x, y, r, dx, dy } = tip
      const [x0, y0, x1, y1] = cellsOf(x - r, y - r, x + r, y + r, 1)
      if (x1 <= x0 || y1 <= y0) return
      // Thin ink has less color in as much water.
      const mixes = paints.mixes
      const reserve = stroke.endless ? 1 : stroke.load * Math.exp(-tip.walked / paints.reach)
      level = reserve
      const full = paints.full * Math.min(1, reserve)
      const color = stroke.opacity
      const sets = (program) => {
        gl.useProgram(program.program)
        boxed(program)
        gl.uniform4f(program.at("u_tip"), x, y, r, cells)
        gl.uniform2f(program.at("u_dir"), dx, dy)
        gl.uniform1f(program.at("u_step"), step / (2 * r))
        gl.uniform1f(program.at("u_mixes"), mixes)
        gl.uniform1i(program.at("u_press"), press)
        gl.uniform1f(program.at("u_takes"), paints.takes)
        reads(program, "u_held", 0, disc[0].textures[0])
        reads(program, "u_paper", 1, papers[0].textures[0])
      }
      all()
      sets(tips)
      reads(tips, "u_paper", 1, under(stroke))
      gl.uniform4f(tips.at("u_own"), ...stroke.density.map((one) => one * color * full), full)
      gl.uniform1f(tips.at("u_fill"), press === 1 ? 1 : 1 - Math.exp(-step / (paints.fills * r)))
      gl.bindFramebuffer(gl.FRAMEBUFFER, disc[1].frame)
      gl.viewport(0, 0, PLACES, PLACES)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      // The paper goes to the second one and back, for these cells alone.
      sets(papersOf)
      modeSets(papersOf, stroke)
      gl.bindFramebuffer(gl.FRAMEBUFFER, papers[1].frame)
      gl.viewport(0, 0, wide, high)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      gl.disable(gl.SCISSOR_TEST)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, papers[1].frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, papers[0].frame)
      gl.blitFramebuffer(x0, y0, x1, y1, x0, y0, x1, y1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      disc.reverse()
    }

    /** The pencil draws the pieces of its line up to a point. */
    const sweepsTo = (stroke, end) => {
      const first = Math.max(0, next - 1)
      let data = stroke.points.subarray(POINT * first, POINT * end)
      // A dot is a piece from a point to itself.
      if (end - first === 1) data = new Float32Array([...data, ...data])
      let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
      for (let i = 0; i < data.length; i += POINT) {
        left = Math.min(left, data[i] - data[i + 2])
        right = Math.max(right, data[i] + data[i + 2])
        top = Math.min(top, data[i + 1] - data[i + 2])
        bottom = Math.max(bottom, data[i + 1] + data[i + 2])
      }
      const [x0, y0, x1, y1] = cellsOf(left, top, right, bottom, 1)
      if (x1 <= x0 || y1 <= y0) return
      touched = touched
        ? [Math.min(touched[0], x0), Math.min(touched[1], y0), Math.max(touched[2], x1), Math.max(touched[3], y1)]
        : [x0, y0, x1, y1]
      gl.viewport(0, 0, wide, high)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.useProgram(sweepOf.program)
      boxed(sweepOf)
      gl.uniform1f(sweepOf.at("u_cells"), cells)
      gl.uniform3f(sweepOf.at("u_look"), draws.hardness, draws.grain, draws.loose)
      // The chance comes from the start of the line, so the same line is the
      // same at each drawing.
      gl.uniform2f(sweepOf.at("u_seed"), (Math.abs(stroke.points[0]) * 71.3) % 911, (Math.abs(stroke.points[1]) * 57.7) % 787)
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.bindVertexArray(lines)
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
      gl.bufferData(gl.ARRAY_BUFFER, data, gl.STREAM_DRAW)
      gl.enable(gl.BLEND)
      gl.blendEquation(gl.MAX)
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, data.length / POINT - 1)
      gl.blendEquation(gl.FUNC_ADD)
      gl.disable(gl.BLEND)
      gl.bindVertexArray(plain)
      gl.useProgram(covers.program)
      boxed(covers)
      reads(covers, "u_mask", 0, sheet.mask.textures[0])
      reads(covers, "u_base", 2, papers[1].textures[0])
      gl.uniform1i(covers.at("u_mode"), stroke.mode)
      gl.uniform3f(covers.at("u_density"), ...stroke.density)
      gl.uniform1f(covers.at("u_opacity"), stroke.opacity)
      gl.bindFramebuffer(gl.FRAMEBUFFER, paper.frame)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      gl.disable(gl.SCISSOR_TEST)
      reads(covers, "u_base", 2, null)
    }
    /** At the end of its line, the paper is the ground of the next one. */
    const keepsLine = () => {
      if (!touched) return
      const [x0, y0, x1, y1] = touched
      touched = undefined
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, paper.frame)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, papers[1].frame)
      gl.blitFramebuffer(x0, y0, x1, y1, x0, y0, x1, y1, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      gl.bindFramebuffer(gl.FRAMEBUFFER, sheet.mask.frame)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x0, y0, x1 - x0, y1 - y0)
      gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
      gl.disable(gl.SCISSOR_TEST)
    }
    /** All the pieces up to a time go in one draw. */
    const drawsTo = (until) => {
      while (index < strokes.length) {
        const stroke = strokes[index]
        let end = next
        while (end < stroke.count && pointAt(stroke, end).t <= until) end++
        if (end > next) {
          sweepsTo(stroke, end)
          next = end
        }
        if (next < stroke.count || stroke.live) return false
        keepsLine()
        index++
        next = 0
      }
      return true
    }

    const pointAt = (stroke, i) => {
      const k = POINT * i
      return { x: stroke.points[k], y: stroke.points[k + 1], r: stroke.points[k + 2], t: stroke.points[k + 3] }
    }

    const lands = (stroke) => {
      if (stroke.mode && !runs) keepsBase()
      const first = pointAt(stroke, 0)
      // The direction of the start, from the first point far enough.
      let dx = 1, dy = 0
      for (let i = 1; i < stroke.count; i++) {
        const one = pointAt(stroke, i)
        const far = Math.hypot(one.x - first.x, one.y - first.y)
        if (far > 0.3 * first.r || (i === stroke.count - 1 && far > 0)) { dx = (one.x - first.x) / far; dy = (one.y - first.y) / far; break }
      }
      gl.disable(gl.BLEND)
      tip = { x: first.x, y: first.y, r: first.r, dx, dy, tail: { x: first.x - dx * first.r * 0.6, y: first.y - dy * first.r * 0.6 }, walked: 0, opened: first.r, most: first.r }
      if (paints) {
        const full = paints.full * (stroke.endless ? 1 : Math.min(1, stroke.load))
        if (!stroke.keeps) {
          gl.bindFramebuffer(gl.FRAMEBUFFER, disc[0].frame)
          gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * full * stroke.opacity), full])
        }
        exchanges(stroke, 0, 1)
        return
      }
      const PARTS = 8
      const place = (k) => ({ ...tip, arc: (2 * k) / PARTS - 1 })
      if (oils) {
        for (let i = 1; i < stroke.count; i++) tip.most = Math.max(tip.most, pointAt(stroke, i).r)
        oilHolds(stroke, place(PARTS), 0, 0, stroke.endless ? 1 : stroke.load)
        for (let k = 0; k < PARTS; k++) oilSweeps(stroke, place(k), place(k + 1), (2 * first.r) / PARTS, 0.25)
        return
      }
      gl.bindFramebuffer(gl.FRAMEBUFFER, held[0].frame)
      gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * stroke.load), Math.min(1, stroke.load * 4)])
      // The tip comes down: its bristles go from its back to its front.
      for (let k = 0; k < PARTS; k++) sweeps(stroke, place(k), place(k + 1), (2 * first.r) / PARTS)
    }

    const moves = (stroke, to) => {
      const far = Math.hypot(to.x - tip.x, to.y - tip.y)
      const most = Math.min(3, Math.max(0.5, 0.1 * tip.r))
      const count = Math.ceil(far / most)
      const from = { ...tip }
      for (let i = 1; i <= count; i++) {
        const k = i / count
        const x = from.x + (to.x - from.x) * k
        const y = from.y + (to.y - from.y) * k
        const r = from.r + (to.r - from.r) * k
        // The tip drags its tail, so it turns as a brush does.
        const away = Math.hypot(x - tip.tail.x, y - tip.tail.y)
        const lag = 0.6 * r
        let { dx, dy } = tip
        if (away > 1e-3) { dx = (x - tip.tail.x) / away; dy = (y - tip.tail.y) / away }
        const tail = away > lag ? { x: x - dx * lag, y: y - dy * lag } : tip.tail
        const before = { ...tip, arc: 1 }
        tip = { x, y, r, dx, dy, tail, walked: tip.walked + far / count, opened: tip.opened, most: Math.max(tip.most, r) }
        if (paints) { exchanges(stroke, far / count, 0); continue }
        sweep(stroke, before, { ...tip, arc: 1 }, far / count)
        // At its start, a tip that opens faster than it moves leaves a hole
        // behind its front: its whole disc touches, each time it is a tenth
        // wider.
        if (tip.walked < tip.r && tip.r > 1.1 * tip.opened) {
          tip.opened = tip.r
          sweep(stroke, { ...tip, arc: -1 }, { ...tip, arc: 1 }, 0)
        }
      }
    }

    const lifts = (stroke) => {
      if (paints) exchanges(stroke, 0, 2)
      tip = undefined
    }

    return {
      mb: (wide * high * (oils ? 8 : runs ? 24 : draws ? 17 : 16)) / 1e6,
      goes: (until) => {
        all()
        if (draws) return drawsTo(until)
        while (index < strokes.length) {
          const stroke = strokes[index]
          if (next >= stroke.count) {
            // A live stroke waits for its next points, with the tip down.
            if (stroke.live) break
            if (next > 0) lifts(stroke)
            index++
            next = 0
            continue
          }
          const point = pointAt(stroke, next)
          // A live stroke lands once it shows its way: else the tip came down
          // turned to the right, and left a notch at the start of the line.
          if (stroke.live && next === 0) {
            const last = pointAt(stroke, stroke.count - 1)
            if (Math.hypot(last.x - point.x, last.y - point.y) <= 0.3 * point.r) break
          }
          if (point.t > until) break
          waters(point.t)
          if (next === 0) {
            if (runs && wetUntil <= clock) clock = point.t
            lands(stroke)
          } else moves(stroke, point)
          wetUntil = point.t + DRIES
          next++
          if (next >= stroke.count && !stroke.live) { lifts(stroke); index++; next = 0 }
        }
        const last = index >= strokes.length
        waters(last && until === Infinity ? wetUntil : until)
        return last && (!runs || clock + TICK > wetUntil)
      },
      level: () => level,
      shows: () => {
        all()
        const w = Math.ceil(box.width * scale)
        const h = Math.ceil(box.height * scale)
        if (canvas.width !== w) canvas.width = w
        if (canvas.height !== h) canvas.height = h
        gl.bindFramebuffer(gl.FRAMEBUFFER, null)
        gl.viewport(0, 0, w, h)
        gl.useProgram(shows.program)
        boxed(shows)
        reads(shows, "u_paper", 0, paper.textures[0])
        gl.uniform1i(shows.at("u_covers"), draws ? 2 : oils ? 1 : 0)
        gl.uniform1i(shows.at("u_clear"), clear ? 1 : 0)
        gl.uniform1f(shows.at("u_scale"), scale)
        gl.uniform1f(shows.at("u_high"), h)
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
      },
    }
  }
  const waits = () => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, held[0].frame)
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, new Float32Array(4))
  }
  return { canvas, starts, waits }
}`)
