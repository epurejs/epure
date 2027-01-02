import { appendFileSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

// What the chat page asks of its server.

/** The tries of the curves of the brush on the phone and the bench: each
 * POST appends a line with its time to tune.log, not kept in git; GET gives
 * the settings of the last line of the bench, as JSON. Temporary. */
export const tunes = {
  name: 'pen-tunes',
  configureServer(server) {
    server.middlewares.use('/__tune', (request, response) => {
      const file = join(import.meta.dirname, 'tune.log')
      if (request.method === 'GET') {
        let lines = []
        try { lines = readFileSync(file, 'utf8').split('\n').filter((line) => line.includes(' bench: ') && line.includes(' | ')) } catch {}
        const last = lines.at(-1)
        response.setHeader('content-type', 'application/json')
        response.end(last ? last.slice(last.indexOf(' | ') + 3) : 'null')
        return
      }
      if (request.method !== 'POST') {
        response.statusCode = 405
        response.end()
        return
      }
      let body = ''
      request.on('data', (chunk) => (body += chunk))
      request.on('end', () => {
        const line = body.replace(/\s+/g, ' ').slice(0, 4000)
        appendFileSync(file, `${new Date().toISOString()} ${line}\n`)
        response.end()
      })
    })
  },
}

/** The trace of a device: each POST appends its lines to trace.log, not
 * kept in git, after a line with the time. Temporary. */
export const trace = {
  name: 'pen-trace',
  configureServer(server) {
    server.middlewares.use('/__trace', (request, response) => {
      if (request.method !== 'POST') {
        response.statusCode = 405
        response.end()
        return
      }
      let body = ''
      request.on('data', (chunk) => (body += chunk))
      request.on('end', () => {
        appendFileSync(join(import.meta.dirname, 'trace.log'), `# ${new Date().toISOString()}\n${body.slice(0, 200000)}\n`)
        response.end()
      })
    })
  },
  // The acts of ink at the lift and at an undo, before each one and after it: the last one that
  // began is the one that hung the GPU. Temporary.
  transform: (code, id) => {
    if (!id.endsWith('/view/TipGpu.mjs')) return
    return code.replace('return { engine, draws, warms }', `if (navigator.maxTouchPoints > 1) for (const name of ['rests', 'packs', 'ends', 'swaps']) {
    const was = engine[name]
    engine[name] = (...all) => {
      window.penSays?.('ink ' + name + ' starts, cells ' + cells + ', tiles ' + tiles.size)
      const from = performance.now()
      const out = was(...all)
      gl.flush()
      window.penSays?.('ink ' + name + ' ends, ms ' + (performance.now() - from).toFixed(0) + (gl.isContextLost() ? ' LOST' : ''))
      return out
    }
  }
  return { engine, draws, warms }`)
  },
  // The errors of the page and what happens to its GPU go to the trace too: the iPad has no
  // console at hand.
  transformIndexHtml: () => [{ tag: 'script', injectTo: 'head-prepend', children: `(() => {
    let left = 3000
    const says = (...all) => left-- > 0 && fetch('/__trace', { method: 'POST', body: ' LOG ' + location.pathname + ' ' + (navigator.maxTouchPoints > 1 ? 'touch ' : 'mouse ') + all.map((one) => (one && one.stack ? one + ' ' + one.stack : String(one))).join(' ').slice(0, 1500) }).catch(() => {})
    window.penSays = says
    says('opens', innerWidth + 'x' + innerHeight)
    for (const kind of ['error', 'warn']) { const was = console[kind]; console[kind] = (...all) => { says(kind, ...all); was.apply(console, all) } }
    addEventListener('error', (event) => says('uncaught', event.message ?? event.target?.src ?? '', event.error ?? ''), true)
    addEventListener('unhandledrejection', (event) => says('rejected', event.reason))
    // Can a new canvas get the GPU, with the settings of the pen and with none?
    const tries = (when) => {
      const all = [['plain', {}], ['pen', { antialias: true, alpha: true, premultipliedAlpha: true, depth: true, stencil: true }]].map(([name, settings]) => {
        try {
          const gl = document.createElement('canvas').getContext('webgl2', settings)
          const answer = !gl ? 'none' : gl.isContextLost() ? 'lost' : 'works ' + gl.getParameter(gl.VERSION)
          gl?.getExtension('WEBGL_lose_context')?.loseContext()
          return name + ': ' + answer
        } catch (error) { return name + ': ' + error }
      })
      says('gpu', when, all.join(', '), 'canvases', [...document.querySelectorAll('canvas')].map((one) => one.width + 'x' + one.height).join(' '), 'root', document.querySelector('#root, #chat')?.innerHTML.length, document.visibilityState, navigator.standalone ? 'app' : 'tab')
    }
    if (navigator.maxTouchPoints > 1) {
      tries('at the start')
      for (const wait of [1000, 5000, 20000]) setTimeout(() => tries('after ' + wait + ' ms'), wait)
    }
    for (const name of ['webglcontextlost', 'webglcontextrestored', 'webglcontextcreationerror']) addEventListener(name, (event) => says(name, event.statusMessage ?? ''), true)
  })()` }],
}

/** The chat page never reloads by itself: a reload erased the drawing (Anna,
 * 2026-12-24). It comes with no client of Vite, so a save, a restart of the
 * server or a lost socket does nothing there. Its reload button takes the new
 * code. */
export const still = {
  name: 'pen-still',
  apply: 'serve',
  transformIndexHtml: {
    order: 'post',
    handler: (html, { path }) =>
      path === '/chat.html' ? html.replace(/<script type="module" src="[^"]*@vite\/client"><\/script>/, '') : html,
  },
}
