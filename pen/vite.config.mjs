import { defineConfig } from 'vite'
import { cases } from './vite.cases.mjs'
import { samples } from './vite.samples.mjs'
import { docs } from './vite.docs.mjs'
import { maiaPublic } from './vite.maia.mjs'
import { still, trace, tunes } from './vite.phone.mjs'

// The iPad reaches this server through tailscale:
//   tailscale serve --bg --https 8444 http://127.0.0.1:8080
// Without a client port, the HMR socket takes the page's own port, so a
// save reloads the iPad (wss on 8444) and the Mac (ws on 8080) alike. Not
// the chat page: see `still`.

export default defineConfig({
  plugins: [docs, cases, samples, tunes, trace, still],
  publicDir: maiaPublic,
  // It finds its WebAssembly beside its own files.
  optimizeDeps: { exclude: ['@jsquash/webp'] },
  server: {
    // In a container, maia gives HOST and PORT.
    host: process.env.HOST ?? '127.0.0.1',
    port: Number(process.env.PORT ?? 8080),
    strictPort: true,
    allowedHosts: ['ma.tail8e99c9.ts.net'],
    // maia's themes are read from the maia repository, beside this one.
    fs: { allow: ['.', '../node_modules', '../../maia/app/src/view'] },
    // A new case must not reload the pages.
    watch: { ignored: ['**/cases/**', '**/samples/**'] },
  },
  build: {
    outDir: 'dist',
    emptyOutDir: true,
    rollupOptions: { input: { pad: 'index.html', lab: 'lab.html' } },
  },
})
