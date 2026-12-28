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
