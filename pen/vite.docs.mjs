import { createReadStream, statSync } from 'node:fs'
import { extname, join, normalize, sep } from 'node:path'

// The built docs of the editor and the pen, at `docs/` on the dev servers, for the tab "modes".
// `pnpm editor:docs` builds them.
const dist = join(import.meta.dirname, '../editor/docs/dist')
const types = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.mjs': 'text/javascript', '.jpg': 'image/jpeg', '.png': 'image/png', '.svg': 'image/svg+xml', '.json': 'application/json', '.wasm': 'application/wasm', '.woff2': 'font/woff2' }

export const docs = {
  name: 'editor-docs',
  configureServer(server) {
    const at = `${server.config.base}docs/`
    server.middlewares.use((request, response, next) => {
      const path = request.url.split('?')[0]
      if (!path.startsWith(at)) return next()
      const file = normalize(join(dist, decodeURIComponent(path.slice(at.length)) || 'index.html'))
      if (!file.startsWith(dist + sep) || !statSync(file, { throwIfNoEntry: false })?.isFile()) return next()
      response.setHeader('Content-Type', types[extname(file)] ?? 'application/octet-stream')
      response.setHeader('Cache-Control', 'no-cache')
      createReadStream(file).pipe(response)
    })
  },
}
