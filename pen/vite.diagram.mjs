import { defineConfig } from 'vite'
import { maiaPublic } from './vite.maia.mjs'
import { still, trace, tunes } from './vite.phone.mjs'
import { cases } from './vite.cases.mjs'
import { samples } from './vite.samples.mjs'
import { docs } from './vite.docs.mjs'

// The diagram page at the root of a fixed port, so the dev cell of maia
// always finds it. Its tabs open the chat page: Anna is on a phone, and taps
// from page to page. maia serves the app under `/serve/<project>/`, path
// unchanged, and names that base in MAIA_BASE.
const base = process.env.MAIA_BASE ?? '/'

const opens = {
  name: 'diagram-at-the-root',
  configureServer(server) {
    server.middlewares.use((request, _, next) => {
      if (request.url === '/' || request.url === base) request.url = `${base}diagram.html`
      // The plugins answer at the root, before Vite takes the base away.
      else if (request.url.startsWith(`${base}__`)) request.url = `/${request.url.slice(base.length)}`
      next()
    })
  },
}

export default defineConfig({
  base,
  plugins: [opens, docs, cases, samples, tunes, trace, still],
  publicDir: maiaPublic,
  clearScreen: false,
  cacheDir: 'node_modules/.vite-diagram',
  // The engine loads with the first game: without this, vite finds it only
  // then, and loads the page again.
  optimizeDeps: { exclude: ['@jsquash/webp'], include: ['@epure/surface > @epure/physics > @dimforge/rapier2d-simd-compat'] },
  server: {
    port: 5210,
    strictPort: true,
    allowedHosts: ['.ts.net'],
    fs: { allow: ['..', '../../maia/app/src/view'] },
    // A new drawing or case must not reload the pages.
    watch: { ignored: ['**/cases/**', '**/samples/**'] },
  },
})
