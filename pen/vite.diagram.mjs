import { defineConfig } from 'vite'
import { maiaPublic } from './vite.maia.mjs'

// The diagram page alone, at the root of a fixed port, so the dev cell of
// maia always finds it. maia serves the app under `/serve/<project>/`, path
// unchanged, and names that base in MAIA_BASE.
const base = process.env.MAIA_BASE ?? '/'

const opens = {
  name: 'diagram-at-the-root',
  configureServer(server) {
    server.middlewares.use((request, _, next) => {
      if (request.url === '/' || request.url === base) request.url = `${base}diagram.html`
      next()
    })
  },
}

export default defineConfig({
  base,
  plugins: [opens],
  publicDir: maiaPublic,
  clearScreen: false,
  cacheDir: 'node_modules/.vite-diagram',
  // The engine loads with the first game: without this, vite finds it only
  // then, and loads the page again.
  optimizeDeps: { include: ['@epure/surface > @epure/physics > @dimforge/rapier2d-simd-compat'] },
  server: {
    port: 5210,
    strictPort: true,
    allowedHosts: ['.ts.net'],
    fs: { allow: ['..', '../../maia/app/src/view'] },
  },
})
