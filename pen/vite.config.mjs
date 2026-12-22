import { appendFileSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { defineConfig } from 'vite'
import { maiaPublic } from './vite.maia.mjs'

// The iPad reaches this server through tailscale:
//   tailscale serve --bg --https 8444 http://127.0.0.1:8080
// Without a client port, the HMR socket takes the page's own port, so a
// save reloads the iPad (wss on 8444) and the Mac (ws on 8080) alike.

const casesDir = join(import.meta.dirname, 'cases')

/** The recorded cases: GET lists them, POST writes a new one as
 * cases/case-<n>.json. They are the ink's test data, kept in git. */
const cases = {
  name: 'pen-cases',
  configureServer(server) {
    server.middlewares.use('/__cases', (request, response) => {
      mkdirSync(casesDir, { recursive: true })
      const files = () => readdirSync(casesDir).filter((name) => /^case-\d+\.json$/.test(name))
      const number = (name) => Number(name.match(/\d+/)[0])
      if (request.method === 'GET') {
        const all = files()
          .sort((a, b) => number(a) - number(b))
          .map((name) => ({ name: name.replace('.json', ''), ...JSON.parse(readFileSync(join(casesDir, name), 'utf8')) }))
        response.setHeader('content-type', 'application/json')
        response.end(JSON.stringify(all))
      } else if (request.method === 'POST') {
        let body = ''
        request.on('data', (chunk) => (body += chunk))
        request.on('end', () => {
          const next = files().reduce((most, name) => Math.max(most, number(name)), 0) + 1
          const name = `case-${next}`
          writeFileSync(join(casesDir, `${name}.json`), JSON.stringify(JSON.parse(body)))
          response.setHeader('content-type', 'application/json')
          response.end(JSON.stringify({ name }))
        })
      } else {
        response.statusCode = 405
        response.end()
      }
    })
  },
}

/** The tries of the curves of the brush on the phone and the bench: each
 * POST appends a line with its time to tune.log, not kept in git; GET gives
 * the settings of the last line of the bench, as JSON. Temporary. */
const tunes = {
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

export default defineConfig({
  plugins: [cases, tunes],
  publicDir: maiaPublic,
  server: {
    // In a container, maia gives HOST and PORT.
    host: process.env.HOST ?? '127.0.0.1',
    port: Number(process.env.PORT ?? 8080),
    strictPort: true,
    allowedHosts: ['ma.tail8e99c9.ts.net'],
    // maia's themes are read from the maia repository, beside this one.
    fs: { allow: ['.', '../../maia/app/src/view'] },
    // A new case must not reload the pages.
    watch: { ignored: ['**/cases/**'] },
  },
  build: {
    outDir: 'dist',
    emptyOutDir: true,
    rollupOptions: { input: { pad: 'index.html', lab: 'lab.html' } },
  },
})
