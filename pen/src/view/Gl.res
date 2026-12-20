// Moved to @epure/surface. The pen keeps the name.
include EpureSurface.Gl

/** A place to draw off screen, as `offscreen`, whose `reads` gives its
 * pixels as they are: rows from the top, their colors multiplied by their
 * alpha. It frees the place. None when the GPU refuses the size. */
type bytesOff = {binds: unit => unit, reads: unit => Uint8Array.t}

let bytesOff: (t, int, int) => option<bytesOff> = %raw(`(gl, w, h) => {
  if (w < 1 || h < 1 || Math.max(w, h) > gl.getParameter(gl.MAX_RENDERBUFFER_SIZE)) return undefined
  const samples = Math.min(4, gl.getParameter(gl.MAX_SAMPLES))
  const store = (format, attachment, count) => {
    const buffer = gl.createRenderbuffer()
    gl.bindRenderbuffer(gl.RENDERBUFFER, buffer)
    if (count > 0) gl.renderbufferStorageMultisample(gl.RENDERBUFFER, count, format, w, h)
    else gl.renderbufferStorage(gl.RENDERBUFFER, format, w, h)
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, attachment, gl.RENDERBUFFER, buffer)
    return buffer
  }
  const drawn = gl.createFramebuffer()
  gl.bindFramebuffer(gl.FRAMEBUFFER, drawn)
  const buffers = [
    store(gl.RGBA8, gl.COLOR_ATTACHMENT0, samples),
    store(gl.DEPTH24_STENCIL8, gl.DEPTH_STENCIL_ATTACHMENT, samples),
  ]
  const drawnOk = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE
  const flat = gl.createFramebuffer()
  gl.bindFramebuffer(gl.FRAMEBUFFER, flat)
  buffers.push(store(gl.RGBA8, gl.COLOR_ATTACHMENT0, 0))
  const flatOk = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE
  gl.bindFramebuffer(gl.FRAMEBUFFER, null)
  const frees = () => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, null)
    gl.bindRenderbuffer(gl.RENDERBUFFER, null)
    buffers.forEach(buffer => gl.deleteRenderbuffer(buffer))
    gl.deleteFramebuffer(drawn)
    gl.deleteFramebuffer(flat)
  }
  if (!drawnOk || !flatOk) {
    frees()
    return undefined
  }
  return {
    binds: () => gl.bindFramebuffer(gl.FRAMEBUFFER, drawn),
    reads: () => {
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, drawn)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, flat)
      gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT, gl.NEAREST)
      gl.bindFramebuffer(gl.FRAMEBUFFER, flat)
      const pixels = new Uint8Array(w * h * 4)
      gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, pixels)
      frees()
      // The GPU's rows start at the bottom.
      const rows = new Uint8Array(w * h * 4)
      for (let row = 0; row < h; row++) rows.set(pixels.subarray((h - 1 - row) * w * 4, (h - row) * w * 4), row * w * 4)
      return rows
    },
  }
}`)
