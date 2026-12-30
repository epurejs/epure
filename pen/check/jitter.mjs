// A tiny drawing far out must not jitter in a slow pan: its middle follows the view, and its
// ink keeps its weight. `node check/jitter.mjs` takes about 25 s.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const root = new URL('../', import.meta.url).pathname
const out = process.argv[2]
if (out) mkdirSync(out, { recursive: true })
const server = await createServer({ root, server: { port: 8294, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
const page = await (await browser.newContext({ viewport: { width: 900, height: 700 }, deviceScaleFactor: 2 })).newPage()
const errors = []
page.on('pageerror', (error) => errors.push(String(error)))
page.on('console', (message) => message.type() === 'error' && errors.push(message.text()))
await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
await page.goto('http://127.0.0.1:8294/chat.html')
await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme{display:none!important}' })
const answer = await page.evaluate(async () => {
  const { pad } = await import('/src/playground/ChatPen.mjs')
  const [pads, mix, colors, trays] = await Promise.all(['Pad', 'Mix', 'Color', 'Tray'].map((name) => import(`/src/domain/${name}.mjs`)))
  const wait = (count) => new Promise((done) => { const next = () => (count-- ? requestAnimationFrame(next) : done()); next() })
  const toPixels = async () => {
    const place = pads.trayPlace(pad)
    const above = trays.offerPlace(pads.trayLayout(pad), 'PixelsOffer')
    const held = { id: 1, kind: 'Pen', x: place.x, y: place.y }
    const slid = { ...held, x: above.x, y: above.y }
    pad.trays({ TAG: 'Down', _0: held, _1: { TAG: 'Extra', _0: 'Blend' } })
    pad.trays({ TAG: 'Held', _0: 1 })
    pad.trays({ TAG: 'Move', _0: slid })
    pad.trays({ TAG: 'Up', _0: slid })
    await wait(6)
  }
  const failures = []
  const checks = { count: 0 }
  let t = 0
  const starts = async () => {
    pad.clears()
    pad.setsDesk('#ffffffff')
    pad.sets({ ...pad.settings, paper: 'strokes', brushOn: false, tool: 'ink', gravity: false, pressure: false, screenWidth: false, width: 24, opacity: 1, mix: 'over' })
    pad.view = { x: 0, y: 0, zoom: 1 }
    await wait(2)
  }
  const at = (TAG, [x, y]) => pad.takes({ TAG, _0: { id: 1, kind: 'Pen', x: (x - pad.view.x) * pad.view.zoom, y: (y - pad.view.y) * pad.view.zoom, pressure: 0.5, t: (t += 10), mouse: false } })
  const down = (settings, points) => {
    pad.sets({ ...pad.settings, ...settings })
    at('Down', points[0])
    for (let i = 1; i < points.length; i++) for (let k = 1; k <= 12; k++)
      at('Move', [0, 1].map((n) => points[i - 1][n] + (points[i][n] - points[i - 1][n]) * k / 12))
    return () => at('Up', points.at(-1))
  }
  const line = (settings, points) => down(settings, points)()

  const canvas = document.querySelector('.scribble__surface canvas'); const gl = canvas.getContext('webgl2')
  const vector = { paper: 'strokes', brushOn: false }
  const blue='#2060c0', yellow='#e0a040'
  const sees = () => new Promise((done) => requestAnimationFrame(() => {
    const n = 240, a = new Uint8Array(n*n*4)
    gl.readPixels(0, canvas.height - n, n, n, gl.RGBA, gl.UNSIGNED_BYTE, a)
    let m=0,sx=0,sy=0,min=255
    for (let y=0;y<n;y++) for (let x=0;x<n;x++) { const d=255-a[4*(y*n+x)]; m+=d; sx+=d*x; sy+=d*(n-1-y); }
    done([m/255, sx/m, sy/m])
  }))
  const out = {}
  const blob = (paint, count) => { for (let k=0;k<count;k++) line({ ...(paint?{}:vector), color: k%2?blue+'ff':yellow+'ff', width: 6, mix: k?'multiply':'over' }, [[400+(k*37)%60, 300+(k*53)%60],[400+(k*71)%60, 300+(k*29)%60],[400+(k*13)%60,300+(k*91)%60]]) }
  for (const [name, paint, count] of [['lines that mix', 0, 40], ['paint', 1, 40], ['thin paint', 1, 3]]) {
    await starts(); blob(0, count)
    if (paint) { pad.selection = pad.strokes.map(({ id }) => id); await toPixels() }
    for (const zoom of [0.4, 0.2, 0.1]) {
      pad.view = { x: 400 - 30/zoom, y: 300 - 30/zoom, zoom }
      await new Promise((d) => setTimeout(d, 900))
      const rows=[]
      for (let k=0;k<40;k++) {
        const dx = k*0.37/2/zoom
        pad.view = { x: 400 - 30/zoom - dx, y: 300 - 30/zoom - dx/2, zoom }
        const [m,x,y] = await sees(); rows.push([m, x-k*0.37, y-k*0.185])
      }
      const spread = (i) => { const v=rows.map(r=>r[i]); return (Math.max(...v)-Math.min(...v)) }
      const mean = rows.reduce((s,r)=>s+r[0],0)/rows.length
      out[name+' @'+zoom] = { mass: mean.toFixed(1), massVar: (100*spread(0)/mean).toFixed(1)+'%', xJitter: spread(1).toFixed(2), yJitter: spread(2).toFixed(2) }
    }
  }
  return out
})
await browser.close(); await server.close(); console.table(answer)
const bad = Object.entries(answer).filter(([, one]) => !(one.xJitter <= 0.2 && one.yJitter <= 0.2 && parseFloat(one.massVar) <= 5))
for (const [name] of bad) console.log('✗', name)
process.exit(bad.length ? 1 : 0)
