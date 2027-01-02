// The GL state of the painter, kept around an act of an engine that shares its
// context: the wet paper (`WetGpu`) and the brushes that paint (`TipGpu`).

/** Runs an act, and gives the GL state back after it. */
type keeper

let known = %raw(`new WeakMap()`)

/** A new keeper: a context that came back starts with a new state. */
let make: Gl.t => keeper = %raw(`(gl) => {
  // The GL state that an engine changes, shadowed: the context's setters
  // note each change, so a read needs no round trip to the GPU. The engine
  // keeps that state and gives it back around each act.
  const UNITS = [0, 1, 2, 3, 4, 5]
  const CAPS = [gl.BLEND, gl.SCISSOR_TEST, gl.STENCIL_TEST, gl.DEPTH_TEST, gl.CULL_FACE]
  const STORES = [gl.UNPACK_FLIP_Y_WEBGL, gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, gl.UNPACK_ALIGNMENT, gl.PACK_ALIGNMENT]
  const shadow = {
    draw: gl.getParameter(gl.DRAW_FRAMEBUFFER_BINDING),
    read: gl.getParameter(gl.READ_FRAMEBUFFER_BINDING),
    viewport: Array.from(gl.getParameter(gl.VIEWPORT)),
    program: gl.getParameter(gl.CURRENT_PROGRAM),
    vao: gl.getParameter(gl.VERTEX_ARRAY_BINDING),
    unit: gl.getParameter(gl.ACTIVE_TEXTURE),
    textures: {},
    caps: new Map(CAPS.map((cap) => [cap, gl.isEnabled(cap)])),
    stores: new Map(STORES.map((name) => [name, gl.getParameter(name)])),
    clear: Array.from(gl.getParameter(gl.COLOR_CLEAR_VALUE)),
    blend: [gl.BLEND_SRC_RGB, gl.BLEND_DST_RGB, gl.BLEND_SRC_ALPHA, gl.BLEND_DST_ALPHA].map((name) => gl.getParameter(name)),
  }
  UNITS.forEach((unit) => {
    gl.activeTexture(gl.TEXTURE0 + unit)
    shadow.textures[gl.TEXTURE0 + unit] = gl.getParameter(gl.TEXTURE_BINDING_2D)
  })
  gl.activeTexture(shadow.unit)
  const notes = (name, note) => {
    const original = gl[name].bind(gl)
    gl[name] = (...args) => {
      note(...args)
      return original(...args)
    }
  }
  notes("bindFramebuffer", (target, framebuffer) => {
    if (target !== gl.READ_FRAMEBUFFER) shadow.draw = framebuffer
    if (target !== gl.DRAW_FRAMEBUFFER) shadow.read = framebuffer
  })
  notes("viewport", (x, y, w, h) => (shadow.viewport = [x, y, w, h]))
  notes("useProgram", (program) => (shadow.program = program))
  notes("bindVertexArray", (vao) => (shadow.vao = vao))
  notes("activeTexture", (unit) => (shadow.unit = unit))
  notes("bindTexture", (target, texture) => {
    if (target === gl.TEXTURE_2D) shadow.textures[shadow.unit] = texture
  })
  // A texture that goes leaves its units: it must not come back there.
  const gone = new WeakSet()
  notes("deleteTexture", (texture) => {
    if (!texture) return
    gone.add(texture)
    for (const unit in shadow.textures) if (shadow.textures[unit] === texture) shadow.textures[unit] = null
  })
  notes("enable", (cap) => shadow.caps.set(cap, true))
  notes("disable", (cap) => shadow.caps.set(cap, false))
  notes("pixelStorei", (name, value) => shadow.stores.set(name, value))
  notes("clearColor", (r, g, b, a) => (shadow.clear = [r, g, b, a]))
  notes("blendFunc", (from, to) => (shadow.blend = [from, to, from, to]))
  notes("blendFuncSeparate", (...all) => (shadow.blend = all))
  const vao = gl.createVertexArray()
  const keeps = (act) => {
    const kept = {
      ...shadow,
      viewport: [...shadow.viewport],
      textures: { ...shadow.textures },
      caps: new Map(shadow.caps),
      stores: new Map(shadow.stores),
      clear: [...shadow.clear],
    }
    CAPS.forEach((cap) => gl.disable(cap))
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false)
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
    gl.pixelStorei(gl.UNPACK_ALIGNMENT, 4)
    gl.pixelStorei(gl.PACK_ALIGNMENT, 4)
    gl.bindVertexArray(vao)
    try {
      return act()
    } finally {
      kept.caps.forEach((on, cap) => (on ? gl.enable(cap) : gl.disable(cap)))
      kept.stores.forEach((value, name) => gl.pixelStorei(name, value))
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, kept.draw)
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, kept.read)
      gl.viewport(...kept.viewport)
      gl.useProgram(kept.program)
      gl.bindVertexArray(kept.vao)
      UNITS.forEach((unit) => {
        gl.activeTexture(gl.TEXTURE0 + unit)
        const texture = kept.textures[gl.TEXTURE0 + unit]
        gl.bindTexture(gl.TEXTURE_2D, texture && !gone.has(texture) ? texture : null)
      })
      gl.activeTexture(kept.unit)
      gl.clearColor(...kept.clear)
      gl.blendFuncSeparate(...kept.blend)
    }
  }
  known.set(gl, keeps)
  return keeps
}`)

/** The keeper that this context has. */
let of_: Gl.t => keeper = %raw(`(gl) => known.get(gl) ?? make(gl)`)
