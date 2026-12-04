import {fileURLToPath} from "node:url"
import {defineConfig} from "vite"

// The demo and the try page on the docs site: each one ES module, React and
// tilia inside, no hash, so the site copies it by a fixed name. The demo
// builds by default, and `--mode try` builds the try page beside it.
export default defineConfig(({mode}) => {
  const name = mode === "try" ? "try" : "demo"
  const entry = mode === "try" ? "src/app/Try.mjs" : "src/app/Demo.mjs"
  return {
    publicDir: false,
    build: {
      outDir: "dist-demo",
      emptyOutDir: name === "demo",
      rollupOptions: {
        input: fileURLToPath(new URL(entry, import.meta.url)),
        output: {format: "es", entryFileNames: `${name}.js`},
      },
    },
  }
})
