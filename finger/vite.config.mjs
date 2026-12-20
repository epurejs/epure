import { defineConfig } from 'vite'

// maia serves the app under `/serve/<project>/` and names that base.
export default defineConfig({
  base: process.env.MAIA_BASE ?? '/',
  clearScreen: false,
  server: { port: 5220, strictPort: true, host: true, allowedHosts: ['.ts.net'] },
})
