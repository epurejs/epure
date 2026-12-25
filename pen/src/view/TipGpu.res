// The brushes that paint, on the GPU of the painter: oil, ink and the pencil.
// `Tip` says what they do, and `TipShaders` holds their rules.
//
// The paint lies in tiles, as on wet paper: a tile is a texture of 256 units on
// a side, with some cells for each unit, and one cell more on each side, the
// edge of the tile beside it, so the smooth sampling shows no seam.
//
// Oil and ink read the paint around the tip, across the tiles. They paint in a
// window: a texture that holds a copy of the cells around the tip. It goes with
// the tip, and what they painted there goes back to the tiles at each call. The
// pencil reads only the cell that it paints, so it paints each tile alone.
//
// A line keeps a copy of each tile before its first change. At the lift, only
// the blocks of 32 units that it changed stay, in one small texture for each
// tile: undo puts them back. So undo and a pan cost the same after any number
// of lines.

let keeperOf = GlKeeps.of_
let wholeVertex = TipShaders.wholeVertex
let combVertex = TipShaders.combVertex
let discVertex = TipShaders.discVertex
let sweepVertex = TipShaders.sweepVertex
let tipFragment = TipShaders.tipFragment
let paperFragment = TipShaders.paperFragment
let oilHoldFragment = TipShaders.oilHoldFragment
let oilLayFragment = TipShaders.oilLayFragment
let sweepFragment = TipShaders.sweepFragment
let coverFragment = TipShaders.coverFragment
let common = TipShaders.common

/** A tile of paint on the screen, from its corner in pad units. Oil and the
 * pencil cover by their amount. Ink darkens what is under it: a canvas cannot
 * multiply, so this is exact on white only. */
let showVertex = `#version 300 es
uniform vec4 u_frame;  // the corner of the view, and its size, in pad units
uniform vec4 u_tile;   // the corner of the tile, its side, and its cells for a unit
out vec2 v_uv;
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec2 clip = (u_tile.xy + corner * u_tile.z - u_frame.xy) / u_frame.zw * 2.0 - 1.0;
  gl_Position = vec4(clip.x, -clip.y, 0.0, 1.0);
  v_uv = (corner * u_tile.z * u_tile.w + 1.0) / (u_tile.z * u_tile.w + 2.0);
}`

let showFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_paper;
uniform int u_covers; // 0 ink, 1 oil, 2 the pencil
in vec2 v_uv;
out vec4 o;
vec3 screenOf(vec3 lin) {
  return mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
}
void main() {
  vec4 paint = texture(u_paper, v_uv);
  float amount = clamp(paint.a, 0.0, 1.0);
  if (u_covers == 0) {
    vec3 through = screenOf(clamp(exp(-paint.rgb), 0.0, 1.0));
    float alpha = 1.0 - min(through.r, min(through.g, through.b));
    o = vec4(through - 1.0 + alpha, alpha);
    return;
  }
  float cover = u_covers == 1 ? 1.0 - pow(1.0 - amount, 1.5) : amount;
  o = vec4(screenOf(exp(-paint.rgb / max(paint.a, 1e-4))) * cover, cover);
}`

/** The eraser: the cells whose center is in its band go bare. */
let wipeFragment = `${common}
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_reach;
uniform float u_cells;
out vec4 o;
void main() {
  vec2 at = u_box.xy + gl_FragCoord.xy / u_cells;
  vec2 along = u_b - u_a;
  float k = clamp(dot(at - u_a, along) / max(dot(along, along), 1e-9), 0.0, 1.0);
  if (distance(at, u_a + k * along) > u_reach) discard;
  o = vec4(0.0);
}`

/** The view that the tiles show in: its corner, its pixels for a unit and its
 * size in pixels. */
type shown = {x: float, y: float, k: float, w: int, h: int}

type t = {
  engine: Tip.engine,
  /** Draws the tiles in view, with the blend and the vertex array that the
   * painter set. */
  draws: shown => unit,
  /** Makes the programs of a brush, before its first line. */
  warms: Tip.kind => unit,
}

let ruleOf = Tip.ruleOf

/** The engine for this context, if the GPU draws into float textures. `ratio`
 * gives the pixels of the screen for a pad unit. */
let make: (Gl.t, unit => float) => option<t> = %raw(`(gl, ratio) => {
  if (!gl.getExtension("EXT_color_buffer_float")) return undefined
  const keeps = keeperOf(gl)
  const SIDE = 256
  const BLOCK = 32
  const PLACES = 128
  const HAIRS = 64
  const POINT = 5

  // The programs, each made at its first use.
  const sources = {
    tips: [wholeVertex, tipFragment],
    papers: [discVertex, paperFragment],
    oilHold: [wholeVertex, oilHoldFragment],
    oilLay: [combVertex, oilLayFragment],
    sweep: [sweepVertex, sweepFragment],
    covers: [wholeVertex, coverFragment],
    wipe: [wholeVertex, wipeFragment],
    show: [showVertex, showFragment],
  }
  const programs = {}
  const programOf = (name) => {
    if (programs[name]) return programs[name]
    const program = gl.createProgram()
    const [vertex, fragment] = sources[name]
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
    return (programs[name] = { program, at: (name) => (name in places ? places[name] : (places[name] = gl.getUniformLocation(program, name))) })
  }
  const uses = (name) => { const one = programOf(name); gl.useProgram(one.program); return one }

  // A texture with its framebuffer. It goes with its handle, or when freed.
  const gone = new FinalizationRegistry(({ texture, frame }) => {
    if (gl.isContextLost()) return
    gl.deleteTexture(texture)
    gl.deleteFramebuffer(frame)
  })
  const target = (format, wide, high = wide) => {
    const texture = gl.createTexture()
    gl.activeTexture(gl.TEXTURE0)
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, wide, high)
    for (const side of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, side, gl.LINEAR)
    for (const side of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, side, gl.CLAMP_TO_EDGE)
    const frame = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0)
    const made = { texture, frame, wide, high }
    gone.register(made, { texture, frame }, made)
    return made
  }
  const frees = (one) => {
    gone.unregister(one)
    gl.deleteTexture(one.texture)
    gl.deleteFramebuffer(one.frame)
  }
  const clears = (one) => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, one.frame)
    gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
  }
  /** Copies a rectangle of cells, from its corner to another corner. */
  const blits = (from, to, x, y, wide, high, x1 = x, y1 = y) => {
    if (wide <= 0 || high <= 0) return
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, from.frame)
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, to.frame)
    gl.blitFramebuffer(x, y, x + wide, y + high, x1, y1, x1 + wide, y1 + high, gl.COLOR_BUFFER_BIT, gl.NEAREST)
  }
  const reads = (one, name, unit, from) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    gl.bindTexture(gl.TEXTURE_2D, from ? from.texture : null)
    gl.uniform1i(one.at(name), unit)
  }
  const quad = () => gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)

  // The tiles, by "column,row". All hold the paint of one brush.
  let tiles = new Map()
  let kind
  let cells = 2
  let steps = 0
  const keyOf = (column, row) => column + "," + row
  const placeOf = (key) => key.split(",").map(Number)
  const sideOf = () => SIDE * cells + 2
  const spare = []
  const taken = () => (spare.length > 0 && spare[0].wide === sideOf() ? spare.pop() : target(gl.RGBA16F, sideOf()))
  const spares = (one) => {
    if (spare.length < 6 && one.wide === sideOf()) spare.push(one)
    else frees(one)
  }
  const setsCells = (next) => {
    if (next === cells) return
    cells = next
    spare.splice(0).forEach(frees)
    masks.splice(0).forEach(frees)
  }

  // What the line, or the eraser, changes: the tiles as they were, and the
  // blocks of 32 units, by their place on the pad.
  let open
  const opens = () => { open = { before: new Map(), marks: new Set(), tip: undefined, masks: new Map() } }
  const markOf = (x, y) => (x + 32768) * 65536 + y + 32768
  /** Marks a rectangle of cells of the pad. */
  const marks = (x0, y0, x1, y1) => {
    const block = BLOCK * cells
    for (let y = Math.floor(y0 / block); y * block < y1; y++)
      for (let x = Math.floor(x0 / block); x * block < x1; x++) open.marks.add(markOf(x, y))
  }
  /** The tile, ready for a change: its copy is kept before the first one. */
  const touches = (column, row) => {
    const key = keyOf(column, row)
    let tile = tiles.get(key)
    if (!open.before.has(key)) {
      let copy = null
      if (tile) { copy = taken(); blits(tile, copy, 0, 0, tile.wide, tile.high) }
      open.before.set(key, copy)
    }
    // A new tile takes the edge of the tiles beside it.
    if (!tile) { tile = taken(); clears(tile); tiles.set(key, tile); view.reach.add(key) }
    return tile
  }
  /** The edge cells of a tile and of the tiles beside it take each other's. */
  const NEAR = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
  const edges = (key) => {
    const [column, row] = placeOf(key)
    const tile = tiles.get(key)
    const inner = SIDE * cells
    // The cells of the edge on one side: where they are inside a tile, and
    // where they lie in the frame around the tile beside it.
    const span = (d) => (d === 0 ? [1, 1, inner] : d < 0 ? [inner, 0, 1] : [1, inner + 1, 1])
    for (const [dx, dy] of NEAR) {
      const other = tiles.get(keyOf(column + dx, row + dy))
      const [fromX, toX, wide] = span(dx)
      const [fromY, toY, high] = span(dy)
      if (tile && other) blits(other, tile, fromX, fromY, wide, high, toX, toY)
      if (!other && !tile) continue
      const [backX, intoX] = span(-dx)
      const [backY, intoY] = span(-dy)
      if (tile && other) blits(tile, other, backX, backY, wide, high, intoX, intoY)
      else if (tile || other) {
        // The tile beside it is bare: so is this edge.
        const [one, x, y] = tile ? [tile, toX, toY] : [other, intoX, intoY]
        gl.bindFramebuffer(gl.FRAMEBUFFER, one.frame)
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(x, y, wide, high)
        gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0])
        gl.disable(gl.SCISSOR_TEST)
      }
    }
  }

  // The window of oil and ink: the paper, a second one, and the paper before
  // the line, for a mixing mode.
  let view = { side: 0, papers: [], base: undefined, x: 0, y: 0, valid: false, dirty: undefined, reach: new Set() }
  const inTiles = (x0, y0, x1, y1, act) => {
    const inner = SIDE * cells
    for (let row = Math.floor(y0 / inner); row * inner < y1; row++)
      for (let column = Math.floor(x0 / inner); column * inner < x1; column++) {
        const left = Math.max(x0, column * inner), top = Math.max(y0, row * inner)
        const right = Math.min(x1, (column + 1) * inner), bottom = Math.min(y1, (row + 1) * inner)
        if (right > left && bottom > top) act(column, row, left, top, right - left, bottom - top, left - column * inner + 1, top - row * inner + 1)
      }
  }
  const flushes = () => {
    if (!view.dirty) return
    const [x0, y0, x1, y1] = view.dirty
    view.dirty = undefined
    const inner = SIDE * cells
    const left = view.x * cells, top = view.y * cells
    inTiles(left + x0, top + y0, left + x1, top + y1, (column, row, x, y, wide, high, inX, inY) => {
      blits(view.papers[0], touches(column, row), x - left, y - top, wide, high, inX, inY)
      if (inX === 1 || inY === 1 || inX + wide > inner || inY + high > inner) view.reach.add(keyOf(column, row))
    })
  }
  const fills = (paper, of) => {
    clears(paper)
    const left = view.x * cells, top = view.y * cells
    inTiles(left, top, left + paper.wide, top + paper.high, (column, row, x, y, wide, high, inX, inY) => {
      const tile = of(keyOf(column, row))
      if (tile) blits(tile, paper, inX, inY, wide, high, x - left, y - top)
    })
  }
  const loads = (mode) => {
    fills(view.papers[0], (key) => tiles.get(key))
    if (mode) fills(view.base, (key) => (open.before.has(key) ? open.before.get(key) : tiles.get(key)))
    view.valid = true
  }
  /** The window holds this box of the pad: it moves, or gets larger, when it
   * does not. */
  const holds = (left, top, right, bottom, mode) => {
    const wants = Math.max(256, 2 ** Math.ceil(Math.log2(2 * Math.max(right - left, bottom - top) + 64)))
    if (mode && !view.base && view.side) { view.base = target(gl.RGBA16F, view.side * cells); view.valid = false }
    if (view.side < wants || view.cells !== cells) {
      flushes()
      view.papers.forEach(frees)
      if (view.base) frees(view.base)
      view.side = wants
      view.cells = cells
      view.papers = [0, 1].map(() => target(gl.RGBA16F, wants * cells))
      view.base = mode ? target(gl.RGBA16F, wants * cells) : undefined
      view.valid = false
    }
    const { x, y, side } = view
    if (view.valid && left >= x && top >= y && right <= x + side && bottom <= y + side) return
    flushes()
    view.x = Math.round((left + right - side) / 2)
    view.y = Math.round((top + bottom - side) / 2)
    loads(mode)
  }
  const boxed = (one) => gl.uniform4f(one.at("u_box"), view.x, view.y, view.side, view.side)
  /** A box of the pad as cells of the window, with some cells more. It is
   * dirty from then on. */
  const dirties = (left, top, right, bottom, more) => {
    const wide = view.side * cells
    const x0 = Math.max(0, Math.floor((left - view.x) * cells) - more)
    const y0 = Math.max(0, Math.floor((top - view.y) * cells) - more)
    const x1 = Math.min(wide, Math.ceil((right - view.x) * cells) + more)
    const y1 = Math.min(wide, Math.ceil((bottom - view.y) * cells) + more)
    const old = view.dirty ?? [x0, y0, x1, y1]
    view.dirty = [Math.min(old[0], x0), Math.min(old[1], y0), Math.max(old[2], x1), Math.max(old[3], y1)]
    marks(view.x * cells + x0, view.y * cells + y0, view.x * cells + x1, view.y * cells + y1)
    return [x0, y0, x1, y1]
  }

  // The tip.
  const exact = gl.getExtension("OES_texture_float_linear") ? gl.RGBA32F : gl.RGBA16F
  let disc, hairs, lastDisc
  const tipsMade = () => {
    disc ??= [0, 1].map(() => { const one = target(gl.RGBA16F, PLACES); clears(one); return one })
    hairs ??= [0, 1].map(() => target(exact, HAIRS, 4))
  }
  const copyOfTip = () => { const one = target(gl.RGBA16F, PLACES); blits(disc[0], one, 0, 0, PLACES, PLACES); return one }

  const plain = gl.createVertexArray()
  let lines, buffer
  const linesMade = () => {
    if (lines) return
    lines = gl.createVertexArray()
    buffer = gl.createBuffer()
    gl.bindVertexArray(lines)
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    for (const [place, size, from] of [[0, 3, 0], [1, 1, 4], [2, 3, POINT], [3, 1, POINT + 4]]) {
      gl.enableVertexAttribArray(place)
      gl.vertexAttribPointer(place, size, gl.FLOAT, false, 4 * POINT, 4 * from)
      gl.vertexAttribDivisor(place, 1)
    }
    gl.bindVertexArray(plain)
  }

  let stroke // the line in hand
  let rule
  let tip // the tip while it is down
  let next = 0
  let level = 1
  const pointAt = (i) => {
    const k = POINT * i
    return { x: stroke.points[k], y: stroke.points[k + 1], r: stroke.points[k + 2] }
  }
  const under = () => (stroke.mode ? view.base : view.papers[0])
  const modeSets = (one) => {
    gl.uniform1i(one.at("u_mode"), stroke.mode)
    reads(one, "u_base", 2, stroke.mode ? view.base : undefined)
  }

  /** Ink: the tip and the paper under it exchange their paint, once. */
  const exchanges = (step, press) => {
    steps++
    const { x, y, r, dx, dy } = tip
    const { moves } = rule
    holds(x - r - 2, y - r - 2, x + r + 2, y + r + 2, stroke.mode)
    const [x0, y0, x1, y1] = dirties(x - r, y - r, x + r, y + r, 1)
    const reserve = stroke.load * Math.exp(-tip.walked / moves.reach)
    level = reserve
    const full = moves.full * Math.min(1, reserve)
    const sets = (name) => {
      const one = uses(name)
      boxed(one)
      gl.uniform4f(one.at("u_tip"), x, y, r, cells)
      gl.uniform2f(one.at("u_dir"), dx, dy)
      gl.uniform1f(one.at("u_step"), step / (2 * r))
      gl.uniform1f(one.at("u_mixes"), moves.mixes)
      gl.uniform1i(one.at("u_press"), press)
      gl.uniform1f(one.at("u_takes"), moves.takes)
      reads(one, "u_held", 0, disc[0])
      return one
    }
    const tips = sets("tips")
    reads(tips, "u_paper", 1, under())
    gl.uniform4f(tips.at("u_own"), ...stroke.density.map((one) => one * stroke.opacity * full), full)
    gl.uniform1f(tips.at("u_fill"), press === 1 ? 1 : 1 - Math.exp(-step / (moves.fills * r)))
    gl.bindFramebuffer(gl.FRAMEBUFFER, disc[1].frame)
    gl.viewport(0, 0, PLACES, PLACES)
    quad()
    const papers = sets("papers")
    reads(papers, "u_paper", 1, view.papers[0])
    modeSets(papers)
    gl.bindFramebuffer(gl.FRAMEBUFFER, view.papers[1].frame)
    gl.viewport(0, 0, view.side * cells, view.side * cells)
    gl.enable(gl.SCISSOR_TEST)
    gl.scissor(x0, y0, x1 - x0, y1 - y0)
    quad()
    gl.disable(gl.SCISSOR_TEST)
    blits(view.papers[1], view.papers[0], x0, y0, x1 - x0, y1 - y0)
    disc.reverse()
  }

  const oilSets = (name) => {
    const { oils } = rule
    const one = uses(name)
    boxed(one)
    gl.uniform4f(one.at("u_oil"), oils.wets * stroke.opacity, oils.holds * tip.most, oils.thin, oils.takes)
    gl.uniform1f(one.at("u_thick"), stroke.opacity)
    gl.uniform3f(one.at("u_shape"), oils.sides, oils.round, oils.slope)
    gl.uniform1f(one.at("u_spends"), oils.reach > 0 ? 1 : 0)
    reads(one, "u_held", 0, hairs[0])
    return one
  }
  /** The bristles of oil after a step to a place; a load fills them at the
   * start of a line. */
  const oilHolds = (to, step, lands, load) => {
    const { oils } = rule
    gl.disable(gl.BLEND)
    const one = oilSets("oilHold")
    reads(one, "u_paper", 1, under())
    gl.uniform4f(one.at("u_to"), to.x, to.y, to.r, to.arc)
    gl.uniform2f(one.at("u_dir"), to.dx, to.dy)
    gl.uniform4f(one.at("u_own"), ...stroke.density, 0)
    gl.uniform1f(one.at("u_belly"), oils.reach > 0 ? oils.reach : oils.carries * tip.most)
    gl.uniform1f(one.at("u_step"), step)
    gl.uniform1f(one.at("u_lands"), lands)
    gl.uniform1f(one.at("u_load"), load)
    gl.bindFramebuffer(gl.FRAMEBUFFER, hairs[1].frame)
    gl.viewport(0, 0, HAIRS, 4)
    quad()
    hairs.reverse()
    reads(one, "u_paper", 1, undefined)
  }
  /** Room for the tip at two places. */
  const oilRoom = (from, to) => {
    const r = Math.max(from.r, to.r) + 2
    const box = [Math.min(from.x, to.x) - r, Math.min(from.y, to.y) - r, Math.max(from.x, to.x) + r, Math.max(from.y, to.y) + r]
    holds(...box, stroke.mode)
    return box
  }
  /** The bristles of oil take, then the paper behind them gives its share and
   * takes theirs. While the tip comes down, a bristle exchanges only a share
   * of its chord. */
  const oilSweeps = (from, to, step, lands = 0) => {
    steps++
    dirties(...oilRoom(from, to), 0)
    oilHolds(to, step, lands, -1)
    const one = oilSets("oilLay")
    modeSets(one)
    gl.uniform4f(one.at("u_from"), from.x, from.y, from.r, from.arc)
    gl.uniform4f(one.at("u_to"), to.x, to.y, to.r, to.arc)
    gl.uniform4f(one.at("u_dirs"), from.dx, from.dy, to.dx, to.dy)
    gl.enable(gl.BLEND)
    gl.blendEquation(gl.FUNC_ADD)
    gl.bindFramebuffer(gl.FRAMEBUFFER, view.papers[0].frame)
    gl.viewport(0, 0, view.side * cells, view.side * cells)
    const passes = [[gl.ONE_MINUS_DST_ALPHA, gl.ONE], [gl.ZERO, gl.ONE_MINUS_SRC_ALPHA], [gl.DST_ALPHA, gl.ONE]]
    passes.forEach(([mine, theirs], pass) => {
      gl.uniform1i(one.at("u_pass"), pass)
      gl.blendFunc(mine, theirs)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 50)
    })
    gl.disable(gl.BLEND)
  }

  const lands = () => {
    const first = pointAt(0)
    // The direction of the start, from the first point far enough.
    let dx = 1, dy = 0
    for (let i = 1; i < stroke.count; i++) {
      const one = pointAt(i)
      const far = Math.hypot(one.x - first.x, one.y - first.y)
      if (far > 0.3 * first.r || (i === stroke.count - 1 && far > 0)) { dx = (one.x - first.x) / far; dy = (one.y - first.y) / far; break }
    }
    tip = { x: first.x, y: first.y, r: first.r, dx, dy, tail: { x: first.x - dx * first.r * 0.6, y: first.y - dy * first.r * 0.6 }, walked: 0, opened: first.r, most: first.r }
    // A mixing mode reads the paper as it is now.
    if (stroke.mode) view.valid = false
    if (rule.moves) {
      const full = rule.moves.full * Math.min(1, stroke.load)
      if (!stroke.keeps) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, disc[0].frame)
        gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * full * stroke.opacity), full])
      }
      exchanges(0, 1)
      return
    }
    const PARTS = 8
    const place = (k) => ({ ...tip, arc: (2 * k) / PARTS - 1 })
    for (let i = 1; i < stroke.count; i++) tip.most = Math.max(tip.most, pointAt(i).r)
    oilRoom(tip, tip)
    oilHolds(place(PARTS), 0, 0, stroke.load)
    for (let k = 0; k < PARTS; k++) oilSweeps(place(k), place(k + 1), (2 * first.r) / PARTS, 0.25)
  }

  const walks = (to) => {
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
      if (rule.moves) { exchanges(far / count, 0); continue }
      oilSweeps(before, { ...tip, arc: 1 }, far / count)
      // At its start, a tip that opens faster than it moves leaves a hole
      // behind its front: its whole disc touches, each time it is a tenth
      // wider.
      if (tip.walked < tip.r && tip.r > 1.1 * tip.opened) {
        tip.opened = tip.r
        oilSweeps({ ...tip, arc: -1 }, { ...tip, arc: 1 }, 0)
      }
    }
  }

  // The masks of the pencil, one for each tile of the line.
  const masks = []
  const maskOf = (key) => {
    let mask = open.masks.get(key)
    if (!mask) {
      mask = masks.pop() ?? target(gl.R8, sideOf())
      clears(mask)
      open.masks.set(key, mask)
    }
    return mask
  }
  /** The pencil draws the pieces of its line up to a point, in each tile. */
  const sweeps = (end) => {
    steps++
    const { tips } = rule
    const first = Math.max(0, next - 1)
    let data = stroke.points.subarray(POINT * first, POINT * end)
    // A dot is a piece from a point to itself.
    if (end - first === 1) data = new Float32Array([...data, ...data])
    let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
    for (let i = 0; i < data.length; i += POINT) {
      const [x, y, r] = [data[i], data[i + 1], data[i + 2]]
      left = Math.min(left, x - r)
      right = Math.max(right, x + r)
      top = Math.min(top, y - r)
      bottom = Math.max(bottom, y + r)
      if (i > 0) {
        const [a, b, c] = [data[i - POINT], data[i - POINT + 1], data[i - POINT + 2]]
        marks(Math.floor((Math.min(x - r, a - c)) * cells) - 1, Math.floor((Math.min(y - r, b - c)) * cells) - 1,
          Math.ceil((Math.max(x + r, a + c)) * cells) + 1, Math.ceil((Math.max(y + r, b + c)) * cells) + 1)
      }
    }
    linesMade()
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    gl.bufferData(gl.ARRAY_BUFFER, data, gl.STREAM_DRAW)
    const inner = SIDE * cells
    const side = sideOf()
    inTiles(Math.floor(left * cells) - 1, Math.floor(top * cells) - 1, Math.ceil(right * cells) + 1, Math.ceil(bottom * cells) + 1,
      (column, row, x, y, wide, high, inX, inY) => {
        // The tile is made only where a block of it changes.
        const block = BLOCK * cells
        let meets = false
        for (let by = Math.floor(y / block); by * block < y + high && !meets; by++)
          for (let bx = Math.floor(x / block); bx * block < x + wide && !meets; bx++) meets = open.marks.has(markOf(bx, by))
        if (!meets) return
        const key = keyOf(column, row)
        const tile = touches(column, row)
        const mask = maskOf(key)
        const boxes = (one) => gl.uniform4f(one.at("u_box"), column * SIDE - 1 / cells, row * SIDE - 1 / cells, side / cells, side / cells)
        gl.viewport(0, 0, side, side)
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(inX, inY, wide, high)
        const sweep = uses("sweep")
        boxes(sweep)
        gl.uniform1f(sweep.at("u_cells"), cells)
        gl.uniform3f(sweep.at("u_look"), tips.hardness, tips.grain, tips.loose)
        // The chance comes from the start of the line, so the same line is
        // the same at each drawing.
        gl.uniform2f(sweep.at("u_seed"), (Math.abs(stroke.points[0]) * 71.3) % 911, (Math.abs(stroke.points[1]) * 57.7) % 787)
        // No tile that this draw paints stays in a unit.
        reads(sweep, "u_mask", 0, undefined)
        gl.bindFramebuffer(gl.FRAMEBUFFER, mask.frame)
        gl.bindVertexArray(lines)
        gl.enable(gl.BLEND)
        gl.blendEquation(gl.MAX)
        gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, data.length / POINT - 1)
        gl.blendEquation(gl.FUNC_ADD)
        gl.disable(gl.BLEND)
        gl.bindVertexArray(plain)
        // Made first: a new texture takes the first unit.
        const base = open.before.get(key) ?? bare()
        const covers = uses("covers")
        boxes(covers)
        reads(covers, "u_mask", 0, mask)
        reads(covers, "u_base", 2, base)
        gl.uniform1i(covers.at("u_mode"), stroke.mode)
        gl.uniform3f(covers.at("u_density"), ...stroke.density)
        gl.uniform1f(covers.at("u_opacity"), stroke.opacity)
        gl.bindFramebuffer(gl.FRAMEBUFFER, tile.frame)
        quad()
        gl.disable(gl.SCISSOR_TEST)
        reads(covers, "u_base", 2, undefined)
        if (inX === 1 || inY === 1 || inX + wide > inner || inY + high > inner) view.reach.add(key)
      })
  }
  // A tile with no paint, as the paper before a line.
  let bareOne
  const bare = () => {
    if (bareOne && bareOne.wide !== sideOf()) { frees(bareOne); bareOne = undefined }
    // A new texture is clear.
    if (!bareOne) bareOne = target(gl.RGBA16F, sideOf())
    return bareOne
  }

  const runs = (live) => {
    if (rule.tips) {
      if (stroke.count > next) { sweeps(stroke.count); next = stroke.count }
    } else while (next < stroke.count) {
      const point = pointAt(next)
      // A line lands once it shows its way: else the tip came down turned to
      // the right, and left a notch at the start of the line.
      if (live && next === 0) {
        const last = pointAt(stroke.count - 1)
        if (Math.hypot(last.x - point.x, last.y - point.y) <= 0.3 * point.r) break
      }
      if (next === 0) lands()
      else walks(point)
      next++
    }
    if (!live && tip) { if (rule.moves) exchanges(0, 2); tip = undefined }
    flushes()
    view.reach.forEach(edges)
    view.reach.clear()
  }

  // The blocks of a tile, in one texture: 16 on a row.
  const packed = (tile, blocks) => {
    const block = BLOCK * cells
    const pack = target(gl.RGBA16F, block * Math.min(16, blocks.length), block * Math.ceil(blocks.length / 16))
    blocks.forEach((one, i) => blits(tile, pack, (one % 8) * block + 1, Math.floor(one / 8) * block + 1, block, block, (i % 16) * block, Math.floor(i / 16) * block))
    return pack
  }
  const unpacks = (pack, blocks, tile) => {
    const block = BLOCK * cells
    blocks.forEach((one, i) => blits(pack, tile, (i % 16) * block, Math.floor(i / 16) * block, block, block, (one % 8) * block + 1, Math.floor(one / 8) * block + 1))
  }
  const closes = () => {
    const { before, marks, tip, masks: used } = open
    open = undefined
    used.forEach((mask) => (masks.length < 6 ? masks.push(mask) : frees(mask)))
    if (before.size === 0) { if (tip) frees(tip); return undefined }
    const blocksOf = new Map()
    marks.forEach((mark) => {
      const x = Math.floor(mark / 65536) - 32768, y = (mark % 65536) - 32768
      const key = keyOf(Math.floor(x / 8), Math.floor(y / 8))
      if (!blocksOf.has(key)) blocksOf.set(key, [])
      blocksOf.get(key).push((y - 8 * Math.floor(y / 8)) * 8 + x - 8 * Math.floor(x / 8))
    })
    const kept = new Map()
    before.forEach((copy, key) => {
      if (!copy) return kept.set(key, null)
      const blocks = blocksOf.get(key) ?? []
      if (blocks.length > 0) kept.set(key, { blocks, pack: packed(copy, blocks) })
      spares(copy)
    })
    return { kept, tip, kind, cells }
  }
  /** Puts a patch back, and answers the patch that undoes it. */
  const swaps = (patch) =>
    keeps(() => {
      const back = { kept: new Map(), tip: undefined, kind, cells }
      view.valid = false
      if (patch.cells !== cells) setsCells(patch.cells)
      kind = patch.kind
      patch.kept.forEach((entry, key) => {
        const now = tiles.get(key)
        if (entry?.blocks) {
          back.kept.set(key, { blocks: entry.blocks, pack: packed(now, entry.blocks) })
          unpacks(entry.pack, entry.blocks, now)
          frees(entry.pack)
        } else {
          back.kept.set(key, now ? { whole: now } : null)
          if (entry) tiles.set(key, entry.whole)
          else tiles.delete(key)
        }
      })
      patch.kept.forEach((_, key) => edges(key))
      if (patch.tip) {
        back.tip = copyOfTip()
        blits(patch.tip, disc[0], 0, 0, PLACES, PLACES)
        frees(patch.tip)
      }
      return back
    })

  const sharp = (next) => (next === "Pencil" ? Math.max(1, Math.min(3, Math.ceil(ratio() - 0.01))) : 2)
  const engine = {
    held: () => (tiles.size > 0 ? kind : undefined),
    keys: () => [...tiles.keys()],
    begins: (start) =>
      keeps(() => {
        if (tiles.size === 0) { kind = start.kind; setsCells(sharp(kind)) }
        rule = ruleOf(kind)
        stroke = { ...start, points: undefined, count: 0 }
        tip = undefined
        next = 0
        level = start.load
        tipsMade()
        opens()
        if (rule.moves) open.tip = copyOfTip()
      }),
    goes: (points, count) =>
      keeps(() => {
        if (!stroke || count <= stroke.count) return
        stroke.points = points
        stroke.count = count
        runs(true)
      }),
    level: () => level,
    ends: () =>
      keeps(() => {
        if (!open) return undefined
        if (stroke) { runs(false); stroke = undefined }
        return closes()
      }),
    wipes: (a, b, reach) =>
      keeps(() => {
        if (tiles.size === 0) return
        if (!open) opens()
        view.valid = false
        const [x0, y0, x1, y1] = [Math.min(a.x, b.x) - reach, Math.min(a.y, b.y) - reach, Math.max(a.x, b.x) + reach, Math.max(a.y, b.y) + reach].map((one) => one * cells)
        inTiles(Math.floor(x0), Math.floor(y0), Math.ceil(x1), Math.ceil(y1), (column, row, x, y, wide, high, inX, inY) => {
          const key = keyOf(column, row)
          if (!tiles.has(key)) return
          const tile = touches(column, row)
          marks(x, y, x + wide, y + high)
          const one = uses("wipe")
          gl.uniform4f(one.at("u_box"), column * SIDE - 1 / cells, row * SIDE - 1 / cells, SIDE, SIDE)
          gl.uniform2f(one.at("u_a"), a.x, a.y)
          gl.uniform2f(one.at("u_b"), b.x, b.y)
          gl.uniform1f(one.at("u_reach"), reach)
          gl.uniform1f(one.at("u_cells"), cells)
          gl.bindFramebuffer(gl.FRAMEBUFFER, tile.frame)
          gl.viewport(0, 0, sideOf(), sideOf())
          gl.enable(gl.SCISSOR_TEST)
          gl.scissor(inX, inY, wide, high)
          quad()
          gl.disable(gl.SCISSOR_TEST)
          edges(key)
        })
      }),
    swaps,
    floods: (next, rects) =>
      keeps(() => {
        if (tiles.size === 0) { kind = next; setsCells(sharp(kind)) }
        view.valid = false
        opens()
        rects.forEach(([{ x, y, width, height }, density]) =>
          inTiles(Math.round(x * cells), Math.round(y * cells), Math.round((x + width) * cells), Math.round((y + height) * cells), (column, row, _x, _y, wide, high, inX, inY) => {
            const tile = touches(column, row)
            gl.bindFramebuffer(gl.FRAMEBUFFER, tile.frame)
            gl.enable(gl.SCISSOR_TEST)
            gl.scissor(inX, inY, wide, high)
            gl.clearBufferfv(gl.COLOR, 0, [...density, 1])
            gl.disable(gl.SCISSOR_TEST)
          }))
        closes()
        tiles.forEach((_, key) => edges(key))
        view.reach.clear()
      }),
    clears: () => {
      view.valid = false
      if (tiles.size === 0) return undefined
      const kept = new Map([...tiles].map(([key, whole]) => [key, { whole }]))
      tiles = new Map()
      return { kept, tip: undefined, kind, cells }
    },
    bytes: ({ kept, tip }) => {
      let sum = tip ? PLACES * PLACES * 8 : 0
      kept.forEach((entry) => { const one = entry?.whole ?? entry?.pack; if (one) sum += one.wide * one.high * 8 })
      return sum
    },
    at: ({ x, y }) => {
      const [column, row] = [Math.floor(x / SIDE), Math.floor(y / SIDE)]
      const tile = tiles.get(keyOf(column, row))
      if (!tile) return undefined
      return keeps(() => {
        const out = new Float32Array(4)
        gl.bindFramebuffer(gl.FRAMEBUFFER, tile.frame)
        gl.readPixels(Math.floor((x - column * SIDE) * cells) + 1, Math.floor((y - row * SIDE) * cells) + 1, 1, 1, gl.RGBA, gl.FLOAT, out)
        if (out[3] < 0.02) return undefined
        return [0, 1, 2].map((k) => {
          const lin = Math.exp(-out[k] / out[3])
          return Math.round(255 * Math.max(0, Math.min(1, lin <= 0.0031308 ? 12.92 * lin : 1.055 * lin ** (1 / 2.4) - 0.055)))
        })
      })
    },
    steps: () => steps,
  }
  const draws = ({ x, y, k, w, h }) => {
    if (tiles.size === 0) return
    const one = uses("show")
    gl.uniform4f(one.at("u_frame"), x, y, w / k, h / k)
    gl.uniform1i(one.at("u_covers"), kind === "Pencil" ? 2 : kind === "Ink" ? 0 : 1)
    tiles.forEach((tile, key) => {
      const [column, row] = placeOf(key)
      const left = column * SIDE, top = row * SIDE
      if (left > x + w / k || top > y + h / k || left + SIDE < x || top + SIDE < y) return
      gl.uniform4f(one.at("u_tile"), left, top, SIDE, cells)
      reads(one, "u_paper", 0, tile)
      quad()
    })
  }
  const NEEDS = { Pencil: ["sweep", "covers"], Ink: ["tips", "papers"], Oil: ["oilHold", "oilLay"] }
  const warms = (kind) => keeps(() => ["show", "wipe", ...(NEEDS[kind] ?? [])].forEach(programOf))
  return { engine, draws, warms }
}`)
