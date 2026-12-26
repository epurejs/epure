import { join } from 'node:path'
import { defineConfig, mergeConfig } from 'vite'
import pen from '../pen/vite.config.mjs'

// The chat of the pen, for the phone: the pages of `pen/`, on this project's
// port.

const cacheDir = join(import.meta.dirname, 'node_modules/.vite-chat')

const home = {
  name: 'finger-home',
  configureServer(server) {
    server.middlewares.use((request, response, next) => {
      if (request.url.split('?')[0] !== '/') return next()
      response.statusCode = 302
      response.setHeader('location', '/chat.html')
      response.end()
    })
  },
}

export default defineConfig(
  mergeConfig(pen, {
    root: join(import.meta.dirname, '../pen'),
    // Its own cache, so the server of the pen can run too.
    cacheDir,
    clearScreen: false,
    plugins: [home],
    server: {
      host: true,
      port: Number(process.env.PORT ?? 5220),
      allowedHosts: ['.ts.net', '.midasum.com'],
      fs: { allow: [cacheDir] },
    },
  }),
)
