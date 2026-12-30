// With the finger mode on, a finger smudges gouache, ink and the dry lines of the pencil. The pen keeps its brush, and undo gives the same pixels back.
// `node check/finger.mjs [folder]` takes about 15 s, and keeps its pictures in the folder.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { join } from 'node:path'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const root = new URL('../', import.meta.url).pathname
const folder = process.argv[2]
if (folder) mkdirSync(folder, { recursive: true })
const server = await createServer({ root, server: { port: 8295, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
let failed = false
try {
  const page = await (await browser.newContext({ viewport: { width: 900, height: 700 }, deviceScaleFactor: 2 })).newPage()
  const errors = []
  page.on('pageerror', (error) => errors.push(String(error)))
  page.on('console', (message) => message.type() === 'error' && errors.push(message.text()))
  await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
  await page.goto('http://127.0.0.1:8295/chat.html')
  await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
  await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme,.tray{display:none!important}' })
  const steps = {
    // Three lines of the pen on a clean pad.
    lines: async (brush) => {
      const { pad } = await import('/src/playground/ChatPen.mjs')
      const wait = (count) => new Promise((done) => { const next = () => (count-- ? requestAnimationFrame(next) : done()); next() })
      let t = performance.now()
      globalThis.finger = {
        pad, wait,
        draw: async (kind, points) => {
          const at = (TAG, [x, y]) => pad.takes({ TAG, _0: { id: kind === 'Pen' ? 1 : 7, kind, x, y, pressure: 0.5, t: (t += 10), mouse: false } })
          at('Down', points[0])
          for (let i = 1; i < points.length; i++) for (let k = 1; k <= 20; k++) {
            at('Move', [0, 1].map((n) => points[i - 1][n] + (points[i][n] - points[i - 1][n]) * k / 20))
            if (k % 4 === 0) await wait(1)
          }
          at('Up', points.at(-1))
          await wait(4)
        },
      }
      pad.clears()
      pad.setsDesk('#ffffffff')
      pad.view = { x: 0, y: 0, zoom: 1 }
      const gouache = brush === 'gouache'
      pad.sets({ ...pad.settings, finger: true, paper: gouache ? 'wet' : 'strokes', brushOn: !gouache, brushName: brush, tool: 'ink', drop: 'half', gravity: false, pressure: false, screenWidth: false, width: 40, opacity: 1, mix: 'over', brushForm: 0 })
      await wait(3)
      const { draw } = globalThis.finger
      for (const [color, y] of [['#c03030ff', 200], ['#2060c0ff', 240], ['#e0a040ff', 280]]) {
        pad.sets({ ...pad.settings, color })
        pad.brush = undefined
        await draw('Pen', [[150, y], [700, y]])
      }
    },
    smudge: () => globalThis.finger.draw('Touch', [[300, 130], [300, 380], [340, 130], [340, 380]]),
    line: () => globalThis.finger.draw('Pen', [[150, 450], [700, 450]]),
    undo: async () => {
      const { pad, wait } = globalThis.finger
      const at = { id: 1, kind: 'Pen', x: 0, y: 0 }
      pad.trays({ TAG: 'Down', _0: at, _1: { TAG: 'Tool', _0: 'Undo' } })
      pad.trays({ TAG: 'Up', _0: at })
      await wait(4)
    },
    held: () => { const { settings, brush, glimpse } = globalThis.finger.pad; return JSON.stringify([settings, brush ?? null, glimpse ?? null]) },
  }
  const clip = { x: 100, y: 100, width: 650, height: 400 }
  // The pixels of the first picture that the second changes, by more than 8 of 255.
  const differ = (a, b) => page.evaluate(async (urls) => {
    const [one, two] = await Promise.all(urls.map(async (url) => {
      const image = await createImageBitmap(await (await fetch(url)).blob())
      const context = new OffscreenCanvas(image.width, image.height).getContext('2d')
      context.drawImage(image, 0, 0)
      return context.getImageData(0, 0, image.width, image.height).data
    }))
    let count = 0
    for (let i = 0; i < one.length; i += 4) if ([0, 1, 2].some((k) => Math.abs(one[i + k] - two[i + k]) > 8)) count++
    return count
  }, [a, b].map((shot) => `data:image/png;base64,${shot.toString('base64')}`))
  for (const brush of ['gouache', 'ink', 'pencil']) {
    const takes = async (name) => page.screenshot({ clip, ...(folder ? { path: join(folder, `${brush}-${name}.png`) } : {}) })
    await page.evaluate(steps.lines, brush)
    const held = await page.evaluate(steps.held)
    const before = await takes('1-lines')
    await page.evaluate(steps.smudge)
    const kept = held === await page.evaluate(steps.held)
    const smudged = await differ(before, await takes('2-smudged'))
    await page.evaluate(steps.undo)
    const back = await differ(before, await takes('3-undone'))
    await page.evaluate(steps.smudge)
    await page.evaluate(steps.line)
    await takes('4-line')
    const good = kept && smudged > 5000 && back < 200
    failed ||= !good
    console.log(good ? 'good' : 'BAD ', brush, JSON.stringify({ smudged, back, kept }))
  }
  if (errors.length) { failed = true; console.log('BAD ', errors.slice(0, 5)) }
} finally {
  await browser.close()
  await server.close()
}
process.exit(failed ? 1 : 0)
