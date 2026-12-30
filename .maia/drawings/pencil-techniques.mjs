// Six ways to shade with a pencil, drawn with the gestures of a hand, beside a picture of them:
// hatching, crosshatching, back and forth, scumbling, the smudge of a finger, stippling.
//   node pencil-techniques.mjs <picture> <result> [the drawing alone, at 2 pixels a point]
import { createRequire } from 'node:module'
import { readFileSync } from 'node:fs'
const [picture, result, raw] = process.argv.slice(2)
const pen = new URL('../../pen/', import.meta.url)
const { chromium } = createRequire(new URL('../editor/package.json', pen))('@playwright/test')
const { createServer } = await import(createRequire(new URL('package.json', pen)).resolve('vite').replace('index.cjs', 'dist/node/index.js'))
const server = await createServer({ root: pen.pathname, server: { port: 8297, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
const [W, H] = [1024, 1400]
const url = `data:image/png;base64,${readFileSync(picture).toString('base64')}`
try {
  const page = await (await browser.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 2 })).newPage()
  page.on('pageerror', (error) => console.log(String(error)))
  await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
  await page.goto('http://127.0.0.1:8297/chat.html')
  await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
  await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme,.tray{display:none!important}' })
  await page.evaluate(async () => {
    const { pad } = await import('/src/playground/ChatPen.mjs')
    const wait = () => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)))
    // The places are those of a picture 1190 wide.
    const S = 1024 / 1190
    let seed = 5, t = 0, count = 0
    const chance = () => (seed = (seed * 16807) % 2147483647) / 2147483647
    const about = (by) => (chance() - 0.5) * 2 * by
    pad.clears(); pad.setsDesk('#fefefeff'); pad.view = { x: 0, y: 0, zoom: 1 }
    pad.sets({ ...pad.settings, finger: true, penMet: true, paper: 'strokes', brushOn: true, brushName: 'pencil', tool: 'ink', drop: 'half', gravity: false, pressure: true, screenWidth: false, opacity: 1, mix: 'over', brushForm: 0, color: '#4c4c56ff' })
    await wait()
    const n = pad.settings.normal
    const draw = async (width, points, kind = 'Pen') => {
      if (kind === 'Pen') pad.sets({ ...pad.settings, width })
      const at = (TAG, [x, y, force]) => pad.takes({ TAG, _0: { id: kind === 'Pen' ? 1 : 7, kind, x: x * S, y: y * S, pressure: force * n, t: (t += 8), mouse: false } })
      points.forEach((point, i) => at(i ? 'Move' : 'Down', point))
      at('Up', points.at(-1))
      if (++count % 10 === 0) await wait()
    }
    // One quick line of the hand: hard at its start, light at its end.
    const flick = (from, to, force, bend = 2) => Array.from({ length: 25 }, (_, i) => {
      const k = i / 24
      return [from[0] + (to[0] - from[0]) * k + bend * Math.sin(k * Math.PI), from[1] + (to[1] - from[1]) * k, force * Math.min(1, 0.4 + 5 * k) * (1.15 - 0.75 * k)]
    })
    const fades = (k, most, least) => least + (most - least) * (1 - k) ** 1.6
    // Hatching.
    for (let i = 0; i < 74; i++) {
      const k = i / 73, x = 280 + 710 * k + about(3), top = 100 + 14 * Math.min(1, 4 * k) + about(8)
      await draw(5, flick([x, top], [x - 58 + about(5), 236 + about(9) - 14 * k], fades(k, 2.3, 0.35) * (chance() < 0.07 ? 1.9 : 0.75 + 0.45 * chance())))
    }
    // Crosshatching: one way, then the other.
    for (let i = 0; i < 74; i++) {
      const k = i / 73, x = 228 + 800 * k + about(3)
      await draw(3.6, flick([x, 318 + 30 * Math.min(1, 3 * k) + about(8)], [x - 72 + about(5), 480 - 26 * k + about(9)], fades(k, 2, 0.3) * (0.75 + 0.5 * chance())))
    }
    for (let i = 0; i < 62; i++) {
      const k = i / 61, x = 150 + 800 * k + about(4), high = k < 0.1 ? 90 * (1 - 10 * k) : 0
      await draw(3.6, flick([x + 40, 330 + high + about(8)], [x + 145 + about(8) - high * 0.6, 488 - 30 * k + about(10)], fades(k, 2, 0.3) * (0.7 + 0.6 * chance())))
    }
    // Back and forth: one line that never lifts, and stops at each end.
    const zigzag = (x0, x1, top, bottom, slant, gap, force, wobble = 6) => {
      const points = [], turns = Math.round((x1 - x0) / gap)
      for (let i = 0; i < turns; i++) {
        const k = i / turns, up = i % 2, a = [x0 + (x1 - x0) * k, up ? bottom(k) : top(k)], b = up ? top(k) : bottom(k), lean = up ? slant : -slant
        const [y0, y1] = [a[1] + about(wobble), b + about(wobble)], press = force(k) * (0.75 + 0.5 * chance())
        for (let j = 0; j < 14; j++) points.push([a[0] + (up ? -slant : 0) + lean * j / 14 + gap * j / 14, y0 + (y1 - y0) * j / 14, press * (0.8 + 0.35 * Math.abs(j / 7 - 1))])
      }
      return points
    }
    await draw(8, zigzag(200, 1050, (k) => 595 + 30 * k, (k) => 735 - 15 * k, 66, 5.2, (k) => fades(k, 1.9, 0.35), 9))
    // Scumbling: small loops that wander, denser at the left.
    const loops = (x0, x1, y0, y1, turns, force, size) => {
      const points = []
      let y = (y0 + y1) / 2, turn = 0, r = size
      for (let i = 0; i < turns * 16; i++) {
        const k = i / (turns * 16)
        if (i % 16 === 0) { y = Math.min(y1, Math.max(y0, y + about(44))); r = size * (0.7 + 0.6 * chance()) }
        turn += Math.PI / 8
        points.push([x0 + (x1 - x0) * k + about(0.8) + r * Math.cos(turn), y + r * 1.1 * Math.sin(turn) + about(0.8), force(k)])
      }
      return points
    }
    for (let i = 0; i < 6; i++) await draw(4, loops(165, 330 + 60 * i, 872, 985, 110, () => 1.25, 10))
    for (let i = 0; i < 4; i++) await draw(4, loops(200, 1015, 890, 985, 150, (k) => fades(k, 1.3, 0.75), 13))
    // The smudge: shaded with the pencil, then a finger drags it out.
    for (let i = 0; i < 3; i++) await draw(8, zigzag(208, 380 + 70 * i, () => 1118, () => 1268, 4, 5.5, (k) => fades(k, 1.6, 0.4), 8))
    for (let i = 0; i < 3; i++) await draw(6, zigzag(208, 232, () => 1115, () => 1265, 3, 4, () => 1.9, 8))
    await wait()
    for (let pass = 0; pass < 3; pass++) for (let i = 0; i < 6; i++) {
      const y = 1135 + 23 * i + about(5)
      await draw(0, Array.from({ length: 60 }, (_, j) => [300 + 60 * pass + (560 + about(40)) * j / 59, y + 4 * Math.sin(j / 9), 1]), 'Touch')
      await wait()
    }
    // Stippling: short touches.
    for (let i = 0; i < 1000; i++) {
      const k = chance() ** 1.7, x = 205 + 650 * k + about(18), y = 1460 + about(72) * (chance() < 0.5 ? 1 : 0.7)
      const [dx, dy] = [about(3), about(3)], force = fades(k, 2.2, 0.5) * (0.6 + 0.7 * chance())
      await draw(4, [[x, y, force], [x + dx / 2, y + dy / 2, force], [x + dx, y + dy, force * 0.7]])
    }
    await wait()
  })
  await page.waitForTimeout(400)
  const shot = (await page.screenshot(raw ? { path: raw } : {})).toString('base64')
  const both = await (await browser.newContext({ viewport: { width: 2 * W + 48, height: 100 }, deviceScaleFactor: 1 })).newPage()
  await both.setContent(`<body style="margin:16px;font:600 24px system-ui;color:#222;display:grid;grid-template-columns:${W}px ${W}px;gap:16px"><div>The picture<div style="height:${H}px;background:url(${url}) 0 0 / ${W}px auto no-repeat"></div></div><div>The pencil of epure<img width="${W}" style="display:block" src="data:image/png;base64,${shot}"></div>`)
  await both.waitForTimeout(200)
  await both.screenshot({ path: result, fullPage: true })
} finally {
  await browser.close()
  await server.close()
}
