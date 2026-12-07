// The diagram page while it is worked on: ReScript is built once, then watched,
// and vite serves the page at a fixed port.

import {spawn, spawnSync} from "node:child_process"
import {existsSync, readFileSync, rmSync} from "node:fs"
import {fileURLToPath} from "node:url"

const pkg = fileURLToPath(new URL("../", import.meta.url))
const bin = name => `${pkg}node_modules/.bin/${name}`

// A watcher that was killed leaves `lib/watch.lock` with its process id. The
// next watcher then compiles once and exits. So a lock whose process is gone
// is removed first.
const lock = `${pkg}lib/watch.lock`
const alive = pid => {
  try {
    process.kill(pid, 0)
    return true
  } catch {
    return false
  }
}
if (existsSync(lock) && !alive(Number(readFileSync(lock, "utf8").trim()))) rmSync(lock)

const built = spawnSync(bin("rescript"), [], {cwd: pkg, stdio: "inherit"})
if (built.status !== 0) process.exit(built.status ?? 1)

// Each tool is started by its own file, not through pnpm: the signal of
// `leaving` then reaches the watcher, and it removes its lock.
const run = (name, ...args) => spawn(bin(name), args, {cwd: pkg, stdio: ["ignore", "inherit", "inherit"]})
const children = [run("rescript", "watch"), run("vite", "--config", "vite.diagram.mjs")]
console.log(`\n  The croquis, a class diagram under the pen: http://localhost:5210${process.env.MAIA_BASE ?? "/"}\n`)

const leaving = () => {
  for (const child of children) child.kill("SIGTERM")
  process.exit(0)
}
process.on("SIGINT", leaving)
process.on("SIGTERM", leaving)
