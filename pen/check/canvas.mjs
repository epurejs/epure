// Looks at the pixels of a canvas in Chrome: each brush draws from inside to
// outside, on a straight paper and on a turned one. On the screen, the margin of the
// canvas stays bare and the line continues past it. In a picture, nothing is out of the
// canvas. `node check/canvas.mjs <folder>` also writes the pictures there.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const root = new URL('../', import.meta.url).pathname
const out = process.argv[2]
if (out) mkdirSync(out, { recursive: true })
const server = await createServer({ root, server: { port: 8291, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
const page = await (await browser.newContext({ viewport: { width: 420, height: 640 }, deviceScaleFactor: 2 })).newPage()
const errors = []
page.on('pageerror', (error) => errors.push(String(error)))
page.on('console', (message) => message.type() === 'error' && errors.push(message.text()))
await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
await page.goto('http://127.0.0.1:8291/chat.html')
await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme{display:none!important}' })
await page.evaluate(async () => {
  const { pad } = await import('/src/playground/ChatPen.mjs')
  const [pads, saving] = await Promise.all(['domain/Pad', 'view/Saving'].map((name) => import(`/src/${name}.mjs`)))
  const wait = (count) => new Promise((done) => { const next = () => (count-- ? requestAnimationFrame(next) : done()); next() })
  const toScreen = (x, y) => {
    const { x: left, y: top, zoom, angle = 0 } = pad.view
    const [dx, dy, c, s] = [(x - left) * zoom, (y - top) * zoom, Math.cos(angle), Math.sin(angle)]
    return { x: c * dx - s * dy, y: s * dx + c * dy }
  }
  let t = 0
  window.check = {
    pad, pads, saving, wait,
    starts: async (degrees) => {
      pad.clears()
      pad.canvas = { width: 300, height: 300, around: '#d9ccb4ff' }
      pad.setsDesk('#f8f0dfff')
      pad.sets({ ...pad.settings, rotate: true, gravity: false, pressure: false, width: 30, opacity: 1 })
      pad.view = pads.canvasView(pad, pad.canvas, degrees * Math.PI / 180)
      await wait(4)
    },
    line: async (settings, points) => {
      pad.sets({ ...pad.settings, ...settings })
      const at = (TAG, x, y) => pad.takes({ TAG, _0: { id: 1, kind: 'Pen', ...toScreen(x, y), pressure: 0.5, t: (t += 10), mouse: false } })
      at('Down', ...points[0])
      for (let i = 1; i < points.length; i++) for (let k = 1; k <= 12; k++) {
        at('Move', points[i - 1][0] + (points[i][0] - points[i - 1][0]) * k / 12, points[i - 1][1] + (points[i][1] - points[i - 1][1]) * k / 12)
        if (k % 3 === 0) await wait(1)
      }
      return () => at('Up', ...points.at(-1))
    },
    // The pixels with ink, in and out of the canvas, in a picture of 400 by 400
    // units around it. One pixel on the limit is of both sides.
    counts: async () => {
      const png = pads.shoot(pad, -50, -50, 400, 400, 2, true)
      const image = new Image()
      image.src = 'data:image/png;base64,' + png
      await image.decode()
      const canvas = Object.assign(document.createElement('canvas'), { width: 800, height: 800 })
      const context = canvas.getContext('2d')
      context.drawImage(image, 0, 0)
      const { data } = context.getImageData(0, 0, 800, 800)
      let [inside, outside] = [0, 0]
      for (let y = 0; y < 800; y++) for (let x = 0; x < 800; x++) {
        if (data[4 * (800 * y + x) + 3] < 8) continue
        if (x < 99 || y < 99 || x > 700 || y > 700) outside++
        else inside++
      }
      return { inside, outside }
    },
  }
})
// The pixels with ink on the screen: in the canvas, in its margin and past it. The
// limit, 2 units on each side, is of no part.
const onScreen = async () => {
  const png = (await page.screenshot()).toString('base64')
  return page.evaluate(async (png) => {
    const { pad } = window.check
    const image = new Image()
    image.src = 'data:image/png;base64,' + png
    await image.decode()
    const context = Object.assign(document.createElement('canvas'), { width: image.width, height: image.height }).getContext('2d')
    context.drawImage(image, 0, 0)
    const { data } = context.getImageData(0, 0, image.width, image.height)
    const pane = document.querySelector('.scribble__surface canvas').getBoundingClientRect()
    const { x: left, y: top, zoom, angle = 0 } = pad.view
    const [c, s] = [Math.cos(angle), Math.sin(angle)]
    const found = { canvas: 0, margin: 0, past: 0 }
    for (let py = 0; py < image.height; py++) for (let px = 0; px < image.width; px++) {
      const [sx, sy] = [(px + 0.5) / 2 - pane.x, (py + 0.5) / 2 - pane.y]
      if (sx < 0 || sy < 0 || sx > pane.width || sy > pane.height) continue
      const [x, y] = [left + (c * sx + s * sy) / zoom, top + (c * sy - s * sx) / zoom]
      const far = Math.max(-x, -y, x - 300, y - 300)
      const part = far < -2 ? 'canvas' : far > 2 && far < 22 ? 'margin' : far > 26 ? 'past' : null
      const paper = far < 0 ? [248, 240, 223] : [217, 204, 180]
      if (part && paper.some((value, k) => Math.abs(value - data[4 * (image.width * py + px) + k]) > 6)) found[part]++
    }
    return found
  }, png)
}
const styles = {
  vector: { tool: 'ink', paper: 'strokes', brushOn: false },
  fill: { tool: 'paint', paper: 'strokes', brushOn: false },
  gouache: { tool: 'ink', paper: 'wet', brushOn: false, drop: 'half' },
  ink: { tool: 'ink', paper: 'strokes', brushOn: true, brushName: 'ink', drop: 'half' },
  pencil: { tool: 'ink', paper: 'strokes', brushOn: true, brushName: 'pencil', drop: 'half' },
}
let failed = false
for (const degrees of [0, 30]) for (const [name, settings] of Object.entries(styles)) {
  const seen = {}
  const sees = async (when) => { seen[when] = { ...(await page.evaluate(() => window.check.counts())), ...(await onScreen()) } }
  await page.evaluate(async ([settings, degrees]) => {
    const { starts, line, wait } = window.check
    await starts(degrees)
    window.lifts = await line(settings, [[60, 80], [345, 120], [345, 260], [-45, 240], [150, 345]])
    await wait(3)
  }, [settings, degrees])
  await sees('live')
  await page.evaluate(async () => { window.lifts(); await window.check.wait(3) })
  await sees('dry')
  await page.evaluate(async () => { await new Promise((done) => window.check.pad.flattens(done)); await window.check.wait(3) })
  await sees('soaked')
  if (out) await page.screenshot({ path: `${out}/canvas-${name}-${degrees}.png` })
  const bad = Object.values(seen).some(({ inside, outside, canvas, margin, past }) => outside > 0 || inside < 1000 || canvas < 1000 || margin > 0 || past < 200)
  failed ||= bad
  console.log(bad ? 'BAD ' : 'good', name, `${degrees}°`, JSON.stringify(seen))
}
// The smudge comes back in from outside, over an edge that is full of paint.
const edge = await page.evaluate(async (styles) => {
  const { starts, line, wait, pad } = window.check
  await starts(0)
  for (const x of [250, 270, 290, 310]) (await line({ ...styles.gouache, width: 60 }, [[x, 40], [x, 260]]))()
  await wait(3)
  const at = async () => {
    const png = window.check.pads.shoot(pad, 270, 120, 29, 60, 1, true)
    const image = new Image()
    image.src = 'data:image/png;base64,' + png
    await image.decode()
    const context = Object.assign(document.createElement('canvas'), { width: 29, height: 60 }).getContext('2d')
    context.drawImage(image, 0, 0)
    const { data } = context.getImageData(0, 0, 29, 60)
    return Math.min(...Array.from({ length: 29 * 60 }, (_, k) => data[4 * k + 3]))
  }
  const before = await at()
  for (const y of [130, 150, 170]) (await line({ ...styles.gouache, drop: 'empty', width: 40 }, [[380, y], [340, y], [240, y]]))()
  await wait(4)
  return { before, after: await at() }
}, styles)
const thinned = edge.after < edge.before - 6
failed ||= thinned
console.log(thinned ? 'BAD ' : 'good', 'the smudge from outside keeps the paint of the edge', JSON.stringify(edge))
// The color around the canvas is on the screen, and never in a picture.
const colors = await page.evaluate(async () => {
  const { starts, wait, pad, pads } = window.check
  await starts(0)
  const image = new Image()
  image.src = 'data:image/png;base64,' + pads.shoot(pad, -50, -50, 400, 400, 1)
  await image.decode()
  const context = Object.assign(document.createElement('canvas'), { width: 400, height: 400 }).getContext('2d')
  context.drawImage(image, 0, 0)
  const { data } = context.getImageData(0, 0, 400, 400)
  const seen = new Set()
  for (let k = 0; k < data.length; k += 4) seen.add([data[k], data[k + 1], data[k + 2]].join())
  const { x, y } = document.querySelector('.scribble__surface canvas').getBoundingClientRect()
  const spot = (px, py) => [x + (px - pad.view.x) * pad.view.zoom, y + (py - pad.view.y) * pad.view.zoom]
  return { picture: [...seen], spots: [spot(150, 60), spot(150, -10)] }
})
const shown = await page.screenshot(out ? { path: `${out}/canvas-around.png` } : {})
const seen = await page.evaluate(async ([png, spots]) => {
  const image = new Image()
  image.src = 'data:image/png;base64,' + png
  await image.decode()
  const context = Object.assign(document.createElement('canvas'), { width: image.width, height: image.height }).getContext('2d')
  context.drawImage(image, 0, 0)
  return spots.map(([x, y]) => [...context.getImageData(Math.round(x * 2), Math.round(y * 2), 1, 1).data].slice(0, 3).join())
}, [shown.toString('base64'), colors.spots])
const wrong = colors.picture.join(' ') !== '248,240,223' || seen.join(' ') !== '248,240,223 217,204,180'
failed ||= wrong
console.log(wrong ? 'BAD ' : 'good', 'the color around is on the screen, and not in the picture', JSON.stringify({ picture: colors.picture, seen }))
if (errors.length) console.log('errors', errors)
await browser.close()
await server.close()
process.exit(failed || errors.length ? 1 : 0)
