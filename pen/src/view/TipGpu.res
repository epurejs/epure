// The brushes that paint, on the GPU of the painter: ink and the pencil.
// `Tip` says what they do, and `TipShaders` holds their rules.
//
// The paint lies in tiles, as on wet paper: a tile is a texture of 256 units on
// a side, with some cells for each unit, and one cell more on each side, the
// edge of the tile beside it, so the smooth sampling shows no seam.
//
// Ink reads the paint around the tip, across the tiles. It paints in a
// window: a texture that holds a copy of the cells around the tip. It goes with
// the tip, and what it painted there goes back to the tiles at each call. The
// pencil reads only the cell that it paints, so it paints each tile alone.
//
// A line keeps a copy of each tile before its first change. At the lift, only
// the blocks of 32 units that it changed stay, in one small texture for each
// tile: undo puts them back. So undo and a pan cost the same after any number
// of lines.

let keeperOf = GlKeeps.of_
let eraserRim = Tune.eraserRim
let wholeVertex = TipShaders.wholeVertex
let discVertex = TipShaders.discVertex
let sweepVertex = TipShaders.sweepVertex
let tipFragment = TipShaders.tipFragment
let paperFragment = TipShaders.paperFragment
let liftFragment = TipShaders.liftFragment
let oldFragment = TipShaders.oldFragment
let leftFragment = TipShaders.leftFragment
let landFragment = TipShaders.landFragment
let sweepFragment = TipShaders.sweepFragment
let coverFragment = TipShaders.coverFragment
let common = TipShaders.common

/** A tile of paint on the screen, from its corner in pad units. The
 * pencil covers by its amount. Ink darkens what is under it. A canvas cannot multiply, so
 * the shader reads the wet paper under the ink (`u_wet`): the two then show as one paint,
 * and a lift from one to the other changes no color. Exact on a white page only. */
let showVertex = `#version 300 es
${EpureSurface.Placed.glsl}
uniform vec4 u_tile;   // the corner of the tile, its side, and its cells for a unit
out vec2 v_uv;
void main() {
  vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  gl_Position = placed(u_tile.xy + corner * u_tile.z, 0.0);
  v_uv = (corner * u_tile.z * u_tile.w + 1.0) / (u_tile.z * u_tile.w + 2.0);
}`

let showFragment = `#version 300 es
precision highp float;
uniform highp sampler2D u_paper;
uniform bool u_covers; // the pencil covers, and ink darkens
uniform highp sampler2D u_wet;
uniform highp sampler2D u_dry;
uniform int u_over; // 0: no wet paper there; 1: its paint; 2: its paint and its dry lines
in vec2 v_uv;
out vec4 o;
${WetGpu.common}
${TipShaders.screens}
// The wet paper in a cell, as it shows on white.
vec3 wetAt(ivec2 at) {
  at = clamp(at, ivec2(0), textureSize(u_wet, 0) - 1);
  vec4 cell = texelFetch(u_wet, at, 0);
  vec3 rgb = vec3(1.0);
  if (cell.w > 0.0) rgb = mix(rgb, screenOf(clamp(toLinear(cell.x, fitChroma(cell.x, cell.y, cell.z), cell.z), 0.0, 1.0)), cell.w);
  if (u_over == 2) {
    vec4 line = texelFetch(u_dry, at, 0);
    rgb = line.rgb + rgb * (1.0 - line.a);
  }
  return rgb;
}
vec3 wetUnder(vec2 place, float across) {
  if (u_over == 0) return vec3(1.0);
  // The tiles of ink have one cell more on each side.
  place -= 1.0;
  if (across <= 1.2) return wetAt(ivec2(floor(place)));
  vec3 sum = vec3(0.0);
  for (int v = 0; v < 3; v++) for (int u = 0; u < 3; u++) sum += wetAt(ivec2(floor(place + (vec2(u, v) - 1.0) / 3.0 * across)));
  return sum / 9.0;
}
void main() {
  // A cell is one flat square, as on wet paper. Only at a small zoom do cells blend.
  vec2 place = v_uv * vec2(textureSize(u_paper, 0));
  float across = length(vec2(dFdx(place.x), dFdy(place.x)));
  vec4 paint = across > 1.2 ? texture(u_paper, v_uv) : texelFetch(u_paper, ivec2(place), 0);
  float amount = clamp(paint.a, 0.0, 1.0);
  if (!u_covers) {
    vec3 through = screenOf(clamp(exp(-paint.rgb), 0.0, 1.0));
    float alpha = 1.0 - min(through.r, min(through.g, through.b));
    o = vec4((through - 1.0 + alpha) * (alpha > 0.0 ? wetUnder(place, across) : vec3(1.0)), alpha);
    return;
  }
  o = vec4(screenOf(exp(-paint.rgb / max(paint.a, 1e-4))) * amount, amount);
}`

/** The eraser. At 100%, the cells whose center is in its band go bare. Under it, the least of
 * what a cell holds and a share of what it held before the stroke: the blend keeps the least.
 * Ink holds densities, so the share counts on the color that shows, with the wet paper under
 * it: two layers that each lose 50% would show 75% of a black (Anna, 2027-01-02). */
let wipeFragment = `${common}
#define LANE_COUNT 1 // the rules of Tune have lanes, and the eraser none
${Tune.glsl}
${WetGpu.common}
${TipShaders.screens}
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_reach;
uniform float u_cells;
uniform float u_opacity;
uniform bool u_covers;
uniform bool u_over;
uniform highp sampler2D u_before;
uniform highp sampler2D u_wet; // the paper before the stroke
out vec4 o;
void main() {
  vec2 at = u_box.xy + gl_FragCoord.xy / u_cells;
  vec2 along = u_b - u_a;
  float k = clamp(dot(at - u_a, along) / max(dot(along, along), 1e-9), 0.0, 1.0);
  float far = distance(at, u_a + k * along);
  if (u_opacity >= 1.0) {
    if (far > u_reach) discard;
    o = vec4(0.0);
    return;
  }
  float left = 1.0 - tuneErases(u_opacity, max(0.0, far * u_cells - 0.5), u_reach * u_cells);
  if (left >= 1.0) discard;
  ivec2 place = ivec2(gl_FragCoord.xy);
  vec4 before = texelFetch(u_before, place, 0);
  o = before * left;
  if (u_covers) return;
  vec3 wet = vec3(1.0);
  if (u_over) {
    vec4 cell = texelFetch(u_wet, clamp(place - 1, ivec2(0), textureSize(u_wet, 0) - 1), 0);
    vec3 rgb = screenOf(clamp(toLinear(cell.x, fitChroma(cell.x, cell.y, cell.z), cell.z), 0.0, 1.0));
    wet = mix(wet, rgb, clamp(cell.w, 0.0, 1.0));
  }
  vec3 shown = 1.0 - (1.0 - screenOf(exp(-before.rgb)) * wet) * left;
  vec3 paper = 1.0 - (1.0 - wet) * left;
  o.rgb = -log(clamp(linOf(min(shown / max(paper, 1e-4), vec3(1.0))), 1e-6, 1.0));
}`

/** A tile of the wet paper under the ink: its paint and its dry lines. */
type wet = {paint: Gl.texture, dry: option<Gl.texture>}

/** The frame that the tiles show in, as `Placed.sets` gives it to a program, the
 * box of the pad around it, and its size in pixels. */
type shown = {frame: EpureSurface.Placed.frame, turn: (float, float), box: Ink.bounds, w: int, h: int, wet: string => option<wet>}

type t = {
  engine: Tip.engine,
  /** Draws the tiles in view, with the blend and the vertex array that the
   * painter set. */
  draws: shown => unit,
  /** Makes the programs of a brush, before its first line. */
  warms: Tip.kind => unit,
}

let ruleOf = Tip.ruleOf

/** The engine for this context, if the GPU draws into float textures. `scale`
 * gives the cells of the paper for a pad unit: a brush paints with the same. */
let make: (Gl.t, unit => int) => option<t> = %raw(`(gl, scale) => {
  if (!gl.getExtension("EXT_color_buffer_float")) return undefined
  const keeps = keeperOf(gl)
  const SIDE = 256
  const BLOCK = 32
  const PLACES = 128
  const POINT = 6

  // The programs, each made at its first use.
  const sources = {
    tips: [wholeVertex, tipFragment],
    papers: [discVertex, paperFragment],
    lifts: [discVertex, liftFragment],
    olds: [wholeVertex, oldFragment],
    lands: [wholeVertex, landFragment],
    lefts: [wholeVertex, leftFragment],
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
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(shader))
      gl.attachShader(program, shader)
    }
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(program))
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
  // Of the line under way: see Tip.start.
  let allows
  const opens = () => { open = { before: new Map(), marks: new Set(), tip: undefined, masks: new Map() } }
  const markOf = (x, y) => (x + 32768) * 65536 + y + 32768
  /** Marks a rectangle of cells of the pad. */
  const marks = (x0, y0, x1, y1) => {
    const block = BLOCK * cells
    for (let y = Math.floor(y0 / block); y * block < y1; y++)
      for (let x = Math.floor(x0 / block); x * block < x1; x++) open.marks.add(markOf(x, y))
  }
  /** The line may paint there: the tile is made, or the paper has room for it. */
  const allowed = (key) => tiles.has(key) || !allows || allows(key)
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

  // The window of ink: the paper, a second one, and the paper before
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
  // The old paint in the window, while the line lifts it: the density of the wet paper as the
  // window took it, and what is left of it, twice. 'pairs' draws into a paper and what is left
  // at once.
  let olds
  const freesOlds = () => {
    if (!olds) return
    ;[olds.paint, ...olds.lefts].forEach(frees)
    ;[olds.start, ...olds.pairs].forEach((one) => gl.deleteFramebuffer(one))
    olds = undefined
  }
  const pairOf = (one, two) => {
    const frame = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, frame)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, one.texture, 0)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT1, gl.TEXTURE_2D, two.texture, 0)
    gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1])
    return frame
  }
  const paper = (handle) => handle && handle.held.side === SIDE * cells ? handle.held : undefined
  /** Takes the old paint under the window. With none, the line is as on bare paper. */
  const takesOld = () => {
    view.aged = false
    if (!stroke?.lifts || !(stroke.lifts.share > 0)) return
    const wide = view.side * cells
    const left = view.x * cells, top = view.y * cells
    inTiles(left, top, left + wide, top + wide, (column, row, x, y, w, h, inX, inY) => {
      const held = paper(stroke.lifts.at(keyOf(column, row)))
      if (!held) return
      if (!view.aged) {
        view.aged = true
        if (olds?.paint.wide !== wide) {
          freesOlds()
          const [paint, one, two] = [0, 1, 2].map(() => target(gl.RGBA16F, wide))
          olds = { paint, lefts: [one, two], start: pairOf(paint, one), pairs: undefined }
        }
        // The papers of the window may be new ones.
        olds.pairs?.forEach((pair) => gl.deleteFramebuffer(pair))
        olds.pairs = [0, 1].map((i) => pairOf(view.papers[i], olds.lefts[i]))
        clears(olds.paint)
        gl.bindFramebuffer(gl.FRAMEBUFFER, olds.lefts[0].frame)
        gl.clearBufferfv(gl.COLOR, 0, [1, 1, 0, 1])
      }
      const one = uses("olds")
      reads(one, "u_wet", 0, { texture: held.paint })
      reads(one, "u_dry", 1, held.dry ? { texture: held.dry } : undefined)
      gl.uniform1i(one.at("u_dried"), held.dry ? 1 : 0)
      gl.uniform2i(one.at("u_from"), inX - 1 - (x - left), inY - 1 - (y - top))
      gl.bindFramebuffer(gl.FRAMEBUFFER, olds.start)
      gl.viewport(0, 0, wide, wide)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(x - left, y - top, w, h)
      quad()
      gl.disable(gl.SCISSOR_TEST)
      reads(one, "u_wet", 0, undefined)
    })
    if (view.aged) blits(olds.lefts[0], olds.lefts[1], 0, 0, wide, wide)
  }
  /** The wet paper gets what the line left of its paint. */
  const leaves = (x0, y0, x1, y1) => {
    const left = view.x * cells, top = view.y * cells
    inTiles(left + x0, top + y0, left + x1, top + y1, (column, row, x, y, w, h, inX, inY) => {
      const key = keyOf(column, row)
      if (!paper(stroke.lifts.at(key))) return
      const held = paper(stroke.lifts.opens(key))
      if (!held) return
      const one = uses("lefts")
      reads(one, "u_old", 0, olds.paint)
      reads(one, "u_left", 1, olds.lefts[0])
      gl.uniform2i(one.at("u_from"), x - left - (inX - 1), y - top - (inY - 1))
      gl.bindFramebuffer(gl.FRAMEBUFFER, held.target)
      gl.viewport(0, 0, held.side, held.side)
      gl.enable(gl.SCISSOR_TEST)
      gl.scissor(inX - 1, inY - 1, w, h)
      quad()
      gl.disable(gl.SCISSOR_TEST)
      // The spare of the tile is old.
      held.stale = null
    })
  }
  const flushes = () => {
    if (!view.dirty) return
    const [x0, y0, x1, y1] = view.dirty
    view.dirty = undefined
    const inner = SIDE * cells
    const left = view.x * cells, top = view.y * cells
    if (view.aged && stroke?.lifts) leaves(x0, y0, x1, y1)
    if (stroke?.only) return
    inTiles(left + x0, top + y0, left + x1, top + y1, (column, row, x, y, wide, high, inX, inY) => {
      if (!allowed(keyOf(column, row))) return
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
    takesOld()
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
  let disc
  const tipsMade = () => {
    disc ??= [0, 1].map(() => { const one = target(gl.RGBA16F, PLACES); clears(one); return one })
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
    for (const [place, size, from] of [[0, 3, 0], [1, 1, 4], [2, 3, POINT], [3, 1, POINT + 4], [4, 1, POINT + 5], [5, 1, 3], [6, 1, POINT + 3]]) {
      gl.enableVertexAttribArray(place)
      gl.vertexAttribPointer(place, size, gl.FLOAT, false, 4 * POINT, 4 * from)
      gl.vertexAttribDivisor(place, 1)
    }
    gl.bindVertexArray(plain)
  }

  let stroke // the line in hand
  let rule
  let tip // the tip while it is down
  let smudged = false // the tip holds the ink of a smudge
  let next = 0
  let level = 1
  const pointAt = (i) => {
    const k = POINT * i
    return { x: stroke.points[k], y: stroke.points[k + 1], r: stroke.points[k + 2], turn: stroke.points[k + 5] }
  }
  const modeSets = (one) => {
    gl.uniform1i(one.at("u_mode"), stroke.mode)
    reads(one, "u_base", 2, stroke.mode ? view.base : undefined)
  }

  /** The shape of the tip. */
  const nibs = (one, turn) => {
    const { ratio, reach, waves } = stroke.nib
    const angle = stroke.nib.angle + turn
    gl.uniform4f(one.at("u_nib"), ratio, Math.cos(angle), Math.sin(angle), reach)
    gl.uniform2fv(one.at("u_waves"), waves)
  }

  /** How many times shorter than a circle the tip is along its way: a flat tip
   * fills again in as much less line, and its steps are shorter. */
  const shorter = (r, dx, dy, turn) => {
    const { ratio } = stroke.nib
    const angle = stroke.nib.angle + turn
    const [c, s] = [Math.cos(angle), Math.sin(angle)]
    return Math.hypot(c * dx + s * dy, (c * dy - s * dx) / Math.max(ratio, Math.min(1, 0.8 / r)))
  }

  /** Ink: the tip and the paper under it exchange their paint, once. */
  const exchanges = (step, press) => {
    steps++
    const { x, y, r, dx, dy, turn } = tip
    const { moves } = rule
    const far = r * stroke.nib.reach
    holds(x - far - 2, y - far - 2, x + far + 2, y + far + 2, stroke.mode)
    const [x0, y0, x1, y1] = dirties(x - far, y - far, x + far, y + far, 1)
    const reserve = stroke.load * Math.exp(-tip.walked / moves.reach)
    if (!stroke.takes) level = reserve
    const full = moves.full * Math.min(1, reserve)
    const own = Math.min(1, reserve)
    const force = stroke.takes ? stroke.takes.share : own + (1 - own) * (stroke.force ?? 1)
    const sets = (name) => {
      const one = uses(name)
      boxed(one)
      gl.uniform4f(one.at("u_tip"), x, y, far, cells)
      nibs(one, turn)
      gl.uniform2f(one.at("u_dir"), dx, dy)
      gl.uniform1f(one.at("u_step"), step / (2 * r))
      gl.uniform1f(one.at("u_mixes"), moves.mixes * force)
      gl.uniform1i(one.at("u_press"), press)
      gl.uniform1f(one.at("u_takes"), moves.takes * (stroke.takes?.fresh ?? 1))
      reads(one, "u_held", 0, disc[0])
      return one
    }
    if (landing) {
      landing = false
      const one = sets("lands")
      reads(one, "u_paper", 1, view.papers[0])
      gl.bindFramebuffer(gl.FRAMEBUFFER, disc[1].frame)
      gl.viewport(0, 0, PLACES, PLACES)
      quad()
      disc.reverse()
    }
    const tips = sets("tips")
    // The paper as it is now, with the ink that the line lifted. Refused: the paper before the
    // line in a mixing mode, where the lifted ink went nowhere (Anna, 2027-01-02).
    reads(tips, "u_paper", 1, view.papers[0])
    gl.uniform1i(tips.at("u_mode"), stroke.mode)
    reads(tips, "u_base", 2, stroke.mode ? view.base : undefined)
    gl.uniform1i(tips.at("u_aged"), view.aged ? 1 : 0)
    reads(tips, "u_old", 3, view.aged ? olds.paint : undefined)
    reads(tips, "u_left", 4, view.aged ? olds.lefts[0] : undefined)
    const most = moves.lays * (stroke.load > 0 ? Math.min(1, reserve) : 1)
    gl.uniform1f(tips.at("u_most"), most)
    gl.uniform4f(tips.at("u_own"), ...stroke.density.map((one) => one * stroke.opacity * full), full)
    gl.uniform1f(tips.at("u_fill"), press === 1 ? 1 : 1 - Math.exp(-step * shorter(r, dx, dy, turn) / (moves.fills * r)))
    gl.bindFramebuffer(gl.FRAMEBUFFER, disc[1].frame)
    gl.viewport(0, 0, PLACES, PLACES)
    quad()
    const papers = sets(view.aged ? "lifts" : "papers")
    reads(papers, "u_paper", 1, view.papers[0])
    modeSets(papers)
    gl.uniform1f(papers.at("u_most"), most)
    gl.uniform1f(papers.at("u_level"), Math.min(1, reserve))
    gl.uniform1f(papers.at("u_lays"), stroke.takes ? 0 : 1)
    if (view.aged) {
      reads(papers, "u_old", 3, olds.paint)
      reads(papers, "u_left", 4, olds.lefts[0])
      // One whole pass is 'mixes' in the exponent of the exchange: see Tip.stays.
      gl.uniform1f(papers.at("u_lift"), -Math.log(1 - Math.min(0.98, stroke.lifts.share)) / moves.mixes)
    }
    gl.bindFramebuffer(gl.FRAMEBUFFER, view.aged ? olds.pairs[1] : view.papers[1].frame)
    gl.viewport(0, 0, view.side * cells, view.side * cells)
    gl.enable(gl.SCISSOR_TEST)
    gl.scissor(x0, y0, x1 - x0, y1 - y0)
    quad()
    gl.disable(gl.SCISSOR_TEST)
    blits(view.papers[1], view.papers[0], x0, y0, x1 - x0, y1 - y0)
    if (view.aged) blits(olds.lefts[1], olds.lefts[0], x0, y0, x1 - x0, y1 - y0)
    disc.reverse()
  }

  // A smudge after a smudge lands with what the last one holds: see landFragment.
  let landing = false
  const smudges = () => smudged && !(stroke.load > 0) && !stroke.takes && !stroke.only
  const lands = () => {
    const first = pointAt(0)
    // The direction of the start, from the first point far enough.
    let dx = 1, dy = 0
    for (let i = 1; i < stroke.count; i++) {
      const one = pointAt(i)
      const far = Math.hypot(one.x - first.x, one.y - first.y)
      if (far > 0.3 * first.r || (i === stroke.count - 1 && far > 0)) { dx = (one.x - first.x) / far; dy = (one.y - first.y) / far; break }
    }
    tip = { x: first.x, y: first.y, r: first.r, turn: first.turn, dx, dy, tail: { x: first.x - dx * first.r * 0.6, y: first.y - dy * first.r * 0.6 }, walked: 0 }
    // A mixing mode reads the paper as it is now.
    if (stroke.mode) view.valid = false
    const full = rule.moves.full * Math.min(1, stroke.load)
    if (smudges()) landing = true
    else if (!stroke.keeps) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, disc[0].frame)
      gl.clearBufferfv(gl.COLOR, 0, [...stroke.density.map((one) => one * full * stroke.opacity), full])
    }
    exchanges(0, 1)
  }

  const walks = (to) => {
    const far = Math.hypot(to.x - tip.x, to.y - tip.y)
    const way = far > 0 ? shorter(tip.r, (to.x - tip.x) / far, (to.y - tip.y) / far, tip.turn) : 1
    const most = Math.min(3, Math.max(0.5, 0.1 * tip.r * Math.min(1, 2.5 / way)))
    // The end of a tip that turns goes farther than its center.
    const count = far > 0 ? Math.ceil(Math.max(far, Math.abs(to.turn - tip.turn) * tip.r) / most) : 0
    const from = { ...tip }
    for (let i = 1; i <= count; i++) {
      const k = i / count
      const x = from.x + (to.x - from.x) * k
      const y = from.y + (to.y - from.y) * k
      const r = from.r + (to.r - from.r) * k
      const turn = from.turn + (to.turn - from.turn) * k
      // The tip drags its tail, so it turns as a brush does.
      const away = Math.hypot(x - tip.tail.x, y - tip.tail.y)
      const lag = 0.6 * r
      let { dx, dy } = tip
      if (away > 1e-3) { dx = (x - tip.tail.x) / away; dy = (y - tip.tail.y) / away }
      const tail = away > lag ? { x: x - dx * lag, y: y - dy * lag } : tip.tail
      tip = { x, y, r, turn, dx, dy, tail, walked: tip.walked + far / count }
      exchanges(far / count, 0)
    }
  }

  // The masks of the pencil, one for each tile of the line.
  const masks = []
  const maskOf = (key) => {
    let mask = open.masks.get(key)
    if (!mask) {
      mask = masks.pop() ?? target(gl.RGBA16F, sideOf())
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
    // The pencil needs no time: its place holds the way of the pen, in textures. The
    // texture becomes another one after a few widths of the tip.
    let data = stroke.points.slice(POINT * first, POINT * end)
    for (let i = 0; i < end - first; i++) {
      const [k, at] = [POINT * i, first + i]
      if (at > 0 && stroke.walks.length === at) {
        const [a, b] = [pointAt(at - 1), pointAt(at)]
        stroke.walks.push(stroke.walks[at - 1] + Math.hypot(b.x - a.x, b.y - a.y) / (12 + 3 * (a.r + b.r)))
      }
      data[k + 3] = stroke.walks[at]
    }
    // A dot is a piece from a point to itself.
    if (end - first === 1) data = new Float32Array([...data, ...data])
    let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
    for (let i = 0; i < data.length; i += POINT) {
      const [x, y, r] = [data[i], data[i + 1], data[i + 2] * stroke.nib.reach]
      left = Math.min(left, x - r)
      right = Math.max(right, x + r)
      top = Math.min(top, y - r)
      bottom = Math.max(bottom, y + r)
      if (i > 0) {
        const [a, b, c] = [data[i - POINT], data[i - POINT + 1], data[i - POINT + 2] * stroke.nib.reach]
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
        const key = keyOf(column, row)
        if (!meets || !allowed(key)) return
        const tile = touches(column, row)
        const mask = maskOf(key)
        const boxes = (one) => gl.uniform4f(one.at("u_box"), column * SIDE - 1 / cells, row * SIDE - 1 / cells, side / cells, side / cells)
        gl.viewport(0, 0, side, side)
        gl.enable(gl.SCISSOR_TEST)
        gl.scissor(inX, inY, wide, high)
        const sweep = uses("sweep")
        boxes(sweep)
        gl.uniform1f(sweep.at("u_cells"), cells)
        nibs(sweep, 0)
        gl.uniform3f(sweep.at("u_look"), tips.hardness, tips.grain, tips.loose)
        gl.uniform2f(sweep.at("u_bump"), tips.bump, tips.wave)
        gl.uniform1f(sweep.at("u_own"), tips.own)
        // The chance comes from the start of the line, so the same line is
        // the same at each drawing.
        gl.uniform2f(sweep.at("u_seed"), (Math.abs(stroke.points[0]) * 71.3) % 911, (Math.abs(stroke.points[1]) * 57.7) % 787)
        // No tile that this draw paints stays in a unit.
        reads(sweep, "u_mask", 0, undefined)
        gl.bindFramebuffer(gl.FRAMEBUFFER, mask.frame)
        gl.bindVertexArray(lines)
        gl.enable(gl.BLEND)
        gl.blendEquationSeparate(gl.MAX, gl.FUNC_ADD)
        gl.blendFunc(gl.ONE, gl.ONE)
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
    if (!live && tip) exchanges(0, 2)
    flushes()
    if (!live && tip) {
      // The ink that the eraser took is gone, and the brush has its own again. A smudge keeps its
      // ink for the next one: the lift changes nothing on the paper. Refused: to clean the tip, so
      // short smudges lost their ink, and to give the ink back to the paper, as a dot under the tip
      // or where it came from (Anna, 2027-01-02: "Release changes the ink!").
      if (stroke.takes) open.tip && blits(open.tip, disc[0], 0, 0, PLACES, PLACES)
      else if (!stroke.only) smudged = !(stroke.load > 0)
      tip = undefined
    }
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
  const blocksBy = (marks) => {
    const blocksOf = new Map()
    marks.forEach((mark) => {
      const x = Math.floor(mark / 65536) - 32768, y = (mark % 65536) - 32768
      const key = keyOf(Math.floor(x / 8), Math.floor(y / 8))
      if (!blocksOf.has(key)) blocksOf.set(key, [])
      blocksOf.get(key).push((y - 8 * Math.floor(y / 8)) * 8 + x - 8 * Math.floor(x / 8))
    })
    return blocksOf
  }
  const closes = () => {
    const { before, marks, tip, masks: used } = open
    open = undefined
    used.forEach((mask) => (masks.length < 6 ? masks.push(mask) : frees(mask)))
    if (before.size === 0) { if (tip) frees(tip); return undefined }
    const blocksOf = blocksBy(marks)
    const kept = new Map()
    before.forEach((copy, key) => {
      if (!copy) return kept.set(key, null)
      const blocks = blocksOf.get(key) ?? []
      if (blocks.length > 0) kept.set(key, { blocks, pack: packed(copy, blocks) })
      spares(copy)
    })
    return { kept, tip, kind, cells }
  }
  // The blocks of the wet paper: its tiles have no edge.
  const wetPacked = (held, blocks) => {
    const block = BLOCK * cells
    const pack = target(gl.RGBA16F, block * Math.min(16, blocks.length), block * Math.ceil(blocks.length / 16))
    blocks.forEach((one, i) => blits({ frame: held.target }, pack, (one % 8) * block, Math.floor(one / 8) * block, block, block, (i % 16) * block, Math.floor(i / 16) * block))
    return pack
  }
  const wetChange = (list, opens, was) => ({
    bytes: () => list.reduce((sum, { pack }) => sum + pack.wide * pack.high * 8, 0),
    swaps: () =>
      keeps(() => {
        if (was !== cells) setsCells(was)
        const block = BLOCK * cells
        view.valid = false
        const back = list.map(({ key, blocks, pack }) => {
          const held = paper(opens(key))
          if (!held) return { key, blocks, pack }
          const now = wetPacked(held, blocks)
          blocks.forEach((one, i) => blits(pack, { frame: held.target }, (i % 16) * block, Math.floor(i / 16) * block, block, block, (one % 8) * block, Math.floor(one / 8) * block))
          // The spare of the tile is old.
          held.stale = null
          frees(pack)
          return { key, blocks, pack: now }
        })
        return wetChange(back, opens, was)
      }),
  })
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

  const engine = {
    held: () => (tiles.size > 0 ? kind : undefined),
    keys: () => [...tiles.keys()],
    begins: (start) =>
      keeps(() => {
        if (tiles.size === 0) { kind = start.kind; setsCells(scale()) }
        rule = ruleOf(kind)
        allows = start.allows
        stroke = { ...start, points: undefined, count: 0, walks: [0] }
        tip = undefined
        next = 0
        if (!start.takes) level = start.load
        // The wet paper may have changed since the last line.
        if (start.lifts || view.aged) view.valid = false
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
    rests: () => keeps(() => { if (open && stroke) { runs(false); stroke = undefined } }),
    packs: (keys, lifts) =>
      keeps(() => {
        if (!open) return undefined
        const blocksOf = blocksBy(open.marks)
        const all = keys.map((key) => ({ key, blocks: blocksOf.get(key) ?? [], held: paper(lifts.was(key)) }))
        if (all.some(({ held }) => !held)) return undefined
        const list = all.filter(({ blocks }) => blocks.length > 0).map(({ key, blocks, held }) => ({ key, blocks, pack: wetPacked(held, blocks) }))
        return wetChange(list, lifts.opens, cells)
      }),
    ends: () =>
      keeps(() => {
        if (!open) return undefined
        if (stroke) { runs(false); stroke = undefined }
        return closes()
      }),
    wipes: (a, b, reach, opacity, under) =>
      keeps(() => {
        if (tiles.size === 0) return
        if (!open) opens()
        view.valid = false
        // Under 100%, the edge is softer and goes a little farther.
        const wide = reach + (opacity < 1 ? eraserRim / cells : 0)
        const [x0, y0, x1, y1] = [Math.min(a.x, b.x) - wide, Math.min(a.y, b.y) - wide, Math.max(a.x, b.x) + wide, Math.max(a.y, b.y) + wide].map((one) => one * cells)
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
          gl.uniform1f(one.at("u_opacity"), opacity)
          gl.uniform1i(one.at("u_covers"), kind === "Pencil" ? 1 : 0)
          const held = opacity < 1 ? paper(under(key)) : undefined
          gl.uniform1i(one.at("u_over"), held ? 1 : 0)
          reads(one, "u_wet", 1, held && { texture: held.paint })
          reads(one, "u_before", 0, opacity < 1 ? open.before.get(key) : undefined)
          gl.bindFramebuffer(gl.FRAMEBUFFER, tile.frame)
          gl.viewport(0, 0, sideOf(), sideOf())
          gl.enable(gl.SCISSOR_TEST)
          gl.scissor(inX, inY, wide, high)
          if (opacity < 1) { gl.enable(gl.BLEND); gl.blendEquation(gl.MIN) }
          quad()
          gl.blendEquation(gl.FUNC_ADD)
          gl.disable(gl.BLEND)
          gl.disable(gl.SCISSOR_TEST)
          edges(key)
        })
      }),
    lifts: (start, points) =>
      keeps(() => {
        if (open || !start.lifts) return
        if (tiles.size === 0) { kind = start.kind; setsCells(scale()) }
        const [was, held, ends] = [{ rule, allows, next, level }, disc && copyOfTip(), { ...start, keeps: false }]
        rule = ruleOf(start.kind)
        stroke = { ...ends, points, count: points.length / POINT, walks: [0], only: true }
        tip = undefined
        next = 0
        view.valid = false
        tipsMade()
        opens()
        runs(false)
        open = undefined
        stroke = undefined
        view.valid = false
        ;({ rule, allows, next, level } = was)
        if (held) { blits(held, disc[0], 0, 0, PLACES, PLACES); frees(held) }
      }),
    swaps,
    floods: (next, rects) =>
      keeps(() => {
        if (tiles.size === 0) { kind = next; setsCells(scale()) }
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
  const draws = ({ frame, turn, box, w, h, wet }) => {
    if (tiles.size === 0) return
    const one = uses("show")
    gl.uniform2f(one.at("u_origin"), frame.x, frame.y)
    gl.uniform1f(one.at("u_k"), frame.k)
    gl.uniform2f(one.at("u_size"), w, h)
    gl.uniform2f(one.at("u_turn"), turn[0], turn[1])
    gl.uniform1i(one.at("u_covers"), kind === "Pencil" ? 1 : 0)
    tiles.forEach((tile, key) => {
      const [column, row] = placeOf(key)
      const left = column * SIDE, top = row * SIDE
      if (left > box.right || top > box.bottom || left + SIDE < box.left || top + SIDE < box.top) return
      gl.uniform4f(one.at("u_tile"), left, top, SIDE, cells)
      const under = kind === "Ink" ? wet(key) : undefined
      gl.uniform1i(one.at("u_over"), !under ? 0 : under.dry ? 2 : 1)
      reads(one, "u_wet", 1, under && { texture: under.paint })
      reads(one, "u_dry", 2, under?.dry && { texture: under.dry })
      reads(one, "u_paper", 0, tile)
      quad()
    })
    // The tiles and the paper may delete their textures: none stays in a unit.
    for (const [unit, name] of [[2, "u_dry"], [1, "u_wet"], [0, "u_paper"]]) reads(one, name, unit, undefined)
  }
  const NEEDS = { Pencil: ["sweep", "covers"], Ink: ["tips", "papers", "lifts", "olds", "lefts", "lands"] }
  const warms = (kind) => keeps(() => ["show", "wipe", ...(NEEDS[kind] ?? [])].forEach(programOf))
  return { engine, draws, warms }
}`)
