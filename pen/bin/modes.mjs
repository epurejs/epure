// Draws the picture of each mixing mode for the page "Mixing modes" of the editor docs, with the
// real pen in Chrome: gouache at the left, vector lines at the right. Run `npx rescript` first, then
// `node bin/modes.mjs`. It takes about 20 s.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const out = new URL('../../editor/docs/assets/screens/modes/', import.meta.url).pathname
mkdirSync(out, { recursive: true })
const server = await createServer({
  root: new URL('../', import.meta.url).pathname,
  server: { port: 8296, strictPort: true, host: '127.0.0.1', hmr: false, watch: null },
  logLevel: 'error',
})
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
try {
  const page = await (await browser.newContext({ viewport: { width: 900, height: 700 }, deviceScaleFactor: 2 })).newPage()
  page.setDefaultTimeout(20000)
  await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
  await page.goto('http://127.0.0.1:8296/chat.html')
  await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
  await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder{display:none!important}' })
  const names = await page.evaluate(async () => {
    const { pad } = await import('/src/playground/ChatPen.mjs')
    const { modes } = await import('/src/domain/Mix.mjs')
    const wait = (count) => new Promise((done) => { const next = () => (count-- ? requestAnimationFrame(next) : done()); next() })
    let t = 1000
    const line = async (settings, [x0, y0], [x1, y1]) => {
      const at = (TAG, k) => pad.takes({ TAG, _0: { id: 1, kind: 'Pen', x: x0 + (x1 - x0) * k, y: y0 + (y1 - y0) * k, pressure: 0.5, t: (t += 8), mouse: false } })
      pad.sets({ ...pad.settings, tool: 'ink', pressure: false, gravity: false, screenWidth: false, width: 30, ...settings })
      at('Down', 0)
      for (let k = 1; k <= 24; k++) at('Move', k / 24)
      at('Up', 1)
      await wait(2)
    }
    window.draws = async (mode) => {
      pad.clears()
      pad.view = { x: 0, y: 0, zoom: 1 }
      pad.trayAt = { x: 20, y: 560 }
      // These two differ in the opacities: half of it, and one paint that is the same as a band.
      const half = mode === 'flat' || mode === 'over'
      const opacity = half ? 0.5 : 1
      const bands = ['#f2c230', '#d8403a', '#3c9a50', '#2f6fd0', '#20242c']
      const paints = [half ? '#d8403a' : '#d83c8c', '#2b9fc4', '#f08a24']
      for (const [left, brush] of [[24, { paper: 'wet', brushOn: true, brushName: 'gouache' }], [300, { paper: 'strokes', brushOn: false }]]) {
        for (const [i, color] of bands.entries()) await line({ ...brush, opacity, color: color + 'ff', mix: 'over' }, [left, 52 + i * 44], [left + 236, 52 + i * 44])
        for (const [i, color] of paints.entries()) await line({ ...brush, opacity, color: color + 'ff', mix: mode }, [left + 42 + i * 76, 24], [left + 42 + i * 76, 256])
      }
      await wait(20)
    }
    return modes.map(({ name }) => name)
  })
  for (const name of names) {
    await page.evaluate((name) => window.draws(name), name)
    await page.screenshot({ path: `${out}${name}.jpg`, type: 'jpeg', quality: 85, clip: { x: 0, y: 0, width: 560, height: 280 } })
  }
  console.log(`${names.length} pictures in ${out}`)
} finally {
  await browser.close()
  await server.close()
}
