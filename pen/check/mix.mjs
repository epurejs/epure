// Compares the painter with `Mix.lays` in Chrome: a vector line in each mode over another
// line, over paint and over bare paper, then its change to pixels, the line in hand, a line that moves and a
// line that crosses itself. Then it times the frames of many lines
// that mix. `node check/mix.mjs <folder>` also writes a picture there. It takes about 30 s.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const root = new URL('../', import.meta.url).pathname
const out = process.argv[2]
if (out) mkdirSync(out, { recursive: true })
const server = await createServer({ root, server: { port: 8292, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
const page = await (await browser.newContext({ viewport: { width: 900, height: 700 }, deviceScaleFactor: 2 })).newPage()
const errors = []
page.on('pageerror', (error) => errors.push(String(error)))
page.on('console', (message) => message.type() === 'error' && errors.push(message.text()))
await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
await page.goto('http://127.0.0.1:8292/chat.html')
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
  const picture = async (clear) => {
    const image = new Image()
    image.src = 'data:image/png;base64,' + pads.shoot(pad, 0, 0, 400, 400, 2, clear)
    await image.decode()
    const context = Object.assign(document.createElement('canvas'), { width: 800, height: 800 }).getContext('2d')
    context.drawImage(image, 0, 0)
    return (x, y) => [...context.getImageData(2 * x, 2 * y, 1, 1).data]
  }
  const bytes = (hex) => [1, 3, 5].map((k) => parseInt(hex.slice(k, k + 2), 16))
  const near = (name, shown, wanted, by = 4) => {
    checks.count++
    const far = Math.max(...wanted.map((value, k) => Math.abs(value - shown[k])))
    if (far > by) failures.push(`${name}: ${shown} is not ${wanted}`)
  }
  const [blue, yellow] = ['#2060c0', '#e0a040']
  const over = (mode, opacity) => {
    const [color, alpha] = mix.lays(mix.indexOf(mode), [colors.ofHex(blue), 1], colors.ofHex(yellow), opacity, undefined)
    return [...bytes(colors.hex(color)), Math.round(alpha * 255)]
  }
  for (const { name } of mix.modes) for (const opacity of [1, 0.5]) {
    if (name === 'grain') continue
    await starts()
    line({ color: blue + 'ff', opacity: 1, mix: 'over' }, [[40, 100], [360, 100]])
    line({ color: yellow + 'ff', opacity, mix: name }, [[200, 40], [200, 160], [260, 160], [260, 130], [170, 130]])
    await wait(2)
    let color = await picture(true)
    const label = `${name} at ${opacity}`
    near(label, color(200, 100), over(name, opacity))
    near(`${label} on bare paper`, color(200, 60), [...bytes(yellow), Math.round(opacity * 255)])
    near(`${label} on itself`, color(200, 130), color(200, 60), 2)
    const white = (await picture(false))(200, 60)
    near(`${label} on the page`, white, bytes(yellow).map((v) => Math.round(v * opacity + 255 * (1 - opacity))))
    // All the lines as pixels, then the last one alone.
    if (opacity === 1) {
      const was = [color(200, 100), color(200, 60), color(80, 100)]
      pad.selection = pad.strokes.map(({ id }) => id)
      await toPixels()
      if (pad.strokes.length) failures.push(`${label}: the lines did not become pixels`)
      color = await picture(true)
      near(`${label} as pixels`, color(200, 100), was[0])
      near(`${label} as pixels on bare paper`, color(200, 60), was[1])
      near(`${label} as pixels, the other line`, color(80, 100), was[2])
      // Now over paint.
      line({ color: yellow + 'ff', mix: name, paper: 'strokes', brushOn: false }, [[300, 40], [300, 160]])
      await wait(2)
      near(`${label} over paint`, (await picture(true))(300, 100), over(name, 1))
    }
  }
  // The line in hand looks as the finished one, and the picture under it stays.
  await starts()
  line({ color: blue + 'ff', mix: 'over' }, [[40, 100], [360, 100]])
  line({ color: '#40a060ff', mix: 'multiply' }, [[40, 200], [360, 200]])
  const lifts = down({ color: yellow + 'ff', mix: 'multiply' }, [[200, 40], [200, 260]])
  await wait(3)
  const live = await picture(true)
  lifts()
  await wait(3)
  const lifted = await picture(true)
  for (const y of [60, 100, 150, 200]) near(`in hand at ${y}`, live(200, y), lifted(200, y), 1)
  // One selected line becomes pixels over paint, and the other line stays.
  await starts()
  line({ color: blue + 'ff', mix: 'over' }, [[40, 100], [360, 100]])
  await toPixels()
  const vector = { paper: 'strokes', brushOn: false }
  line({ ...vector, color: yellow + 'ff', mix: 'multiply' }, [[200, 40], [200, 160]])
  line({ ...vector, color: '#40a060ff', mix: 'multiply' }, [[300, 40], [300, 160]])
  pad.selection = [pad.strokes[0].id]
  await toPixels()
  if (pad.strokes.length !== 1) failures.push(`${pad.strokes.length} lines stay, not 1`)
  near('one line as pixels', (await picture(true))(200, 100), over('multiply', 1))
  // A line that the finger moves mixes where it is, then where it lands.
  await starts()
  line({ ...vector, color: blue + 'ff', mix: 'over' }, [[40, 100], [360, 100]])
  line({ ...vector, color: yellow + 'ff', mix: 'multiply' }, [[200, 240], [320, 240]])
  pad.selection = [pad.strokes[1].id]
  const touch = (TAG, x, y) => pad.takes({ TAG, _0: { id: 7, kind: 'Touch', x, y, pressure: 0.5, t: (t += 40), mouse: false } })
  touch('Down', 260, 240)
  for (let k = 1; k <= 14; k++) touch('Move', 260, 240 - k * 10)
  await wait(3)
  if (pad.hand !== 'Moving') failures.push(`the finger does not move the line: ${JSON.stringify(pad.hand)}`)
  near('a line that moves', (await picture(true))(260, 100), over('multiply', 1))
  touch('Up', 260, 100)
  await wait(3)
  near('a line that moved', (await picture(true))(260, 100), over('multiply', 1))
  // Many lines that mix.
  const times = {}
  const canvas = document.querySelector('.scribble__surface canvas')
  const gl = canvas.getContext('webgl2')
  const pixel = new Uint8Array(4)
  for (const count of [0, 1, 20, 200]) {
    await starts()
    for (let k = 0; k < 200; k++) {
      const [a, b] = [(k * 137) % 800 + 40, (k * 211) % 600 + 40]
      line({ color: yellow + 'ff', width: 12, mix: k < count ? 'multiply' : 'over' }, [[a, b], [a / 2 + 200, 640 - b], [800 - a, b / 2 + 100]])
    }
    await wait(3)
    const frames = []
    for (let k = 0; k < 40; k++) {
      pad.view = { x: k % 7, y: k % 5, zoom: 1 + (k % 10) / 20 }
      await new Promise((done) => requestAnimationFrame(done))
      const start = performance.now()
      await new Promise((done) => setTimeout(done, 0))
      gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel)
      frames.push(performance.now() - start)
    }
    frames.sort((a, b) => a - b)
    const go = down({ color: blue + 'ff', mix: 'multiply' }, [[50, 50], [400, 300]])
    const hand = []
    for (let k = 0; k < 20; k++) {
      at('Move', [400 + k * 5, 300 + k * 5])
      await new Promise((done) => requestAnimationFrame(done))
      const start = performance.now()
      await new Promise((done) => setTimeout(done, 0))
      gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel)
      hand.push(performance.now() - start)
    }
    go()
    hand.sort((a, b) => a - b)
    times[`${count} of 200 lines mix`] = { panMs: +frames[20].toFixed(1), panWorstMs: +frames.at(-1).toFixed(1), handMs: +hand[10].toFixed(1) }
  }
  await starts()
  mix.modes.forEach(({ name }, k) => {
    const y = 40 + k * 36
    line({ color: blue + 'ff', mix: 'over', width: 20 }, [[40, y], [200, y]])
    line({ color: yellow + 'ff', mix: name, width: 20 }, [[120, y], [360, y]])
  })
  await wait(4)
  return { failures, checks: checks.count, times }
})
if (out) await page.screenshot({ path: `${out}/modes.png` })
await browser.close()
await server.close()
console.table(answer.times)
console.log(`${answer.checks} colors checked`)
for (const failure of [...answer.failures, ...errors]) console.log('✗', failure)
process.exit(answer.failures.length || errors.length ? 1 : 0)
