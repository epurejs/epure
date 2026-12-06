import {fileURLToPath} from "node:url"
import {defineConfig} from "vite"

// The croquis. A fixed port, so the dev cell always finds it. A tailnet name
// reaches it too: vite refuses a host name that it does not know. maia
// serves the app under `/serve/<project>/`, path unchanged, and names that
// base in MAIA_BASE: with the base at `/`, the page's scripts were asked at
// the root and the page stayed blank.
export default defineConfig({
  root: fileURLToPath(new URL("src/croquis", import.meta.url)),
  base: process.env.MAIA_BASE ?? "/",
  clearScreen: false,
  server: {port: 5210, strictPort: true, allowedHosts: [".ts.net"]},
})
