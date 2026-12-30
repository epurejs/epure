// A small area of a picture, drawn again with the pencil at the scale of a full 13" iPad
// (1024 pt wide), beside the picture. The paper and the black are those of the picture. The
// lines follow its dark places, and each round reads what the pen really drew.
//   node pencil-areas.mjs <picture> <left> <top> <width> <height> <result>
// The numbers are pixels of the picture.
import { createRequire } from 'node:module'
import { readFileSync } from 'node:fs'
const [picture, left, top, wide, high, result] = process.argv.slice(2)
const pen = new URL('../../pen/', import.meta.url)
const { chromium } = createRequire(new URL('../editor/package.json', pen))('@playwright/test')
const { createServer } = await import(createRequire(new URL('package.json', pen)).resolve('vite').replace('index.cjs', 'dist/node/index.js'))
const PORT = 8300 + Math.floor(Math.random() * 90)
const server = await createServer({ root: pen.pathname, server: { port: PORT, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
const url = `data:image/png;base64,${readFileSync(picture).toString('base64')}`
try {
  const shots = []
  let size
  {
    const context = await browser.newContext({ viewport: { width: 700, height: 600 }, deviceScaleFactor: 2 })
    const page = await context.newPage()
    await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
    await page.goto(`http://127.0.0.1:${PORT}/chat.html`)
    await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
    await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme,.tray{display:none!important}' })
    size = await page.evaluate(async ({ url, box }) => {
      const { pad } = await import('/src/playground/ChatPen.mjs')
      const wait = () => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)))
      const image = await createImageBitmap(await (await fetch(url)).blob())
      const zoom = 1024 / image.width
      const [w, h] = [Math.round(box[2] * zoom), Math.round(box[3] * zoom)]
      const context = new OffscreenCanvas(w, h).getContext('2d')
      context.imageSmoothingQuality = 'high'
      context.drawImage(image, ...box, 0, 0, w, h)
      const data = context.getImageData(0, 0, w, h).data
      const grey = Float32Array.from({ length: w * h }, (_, i) => data[4 * i] / 255)
      const sorted = [...grey].sort((a, b) => a - b)
      const [black, white] = [sorted[Math.floor(grey.length * 0.004)], sorted[Math.floor(grey.length * 0.96)]]
      const colorOf = (share) => { const place = Math.floor(grey.length * share); let near = 0; grey.forEach((one, i) => { if (Math.abs(one - sorted[place]) < Math.abs(grey[near] - sorted[place])) near = i }); return '#' + [0, 1, 2].map((k) => data[4 * near + k].toString(16).padStart(2, '0')).join('') + 'ff' }
      const [ink, paper] = [colorOf(0.004), colorOf(0.96)]
      const darkOf = (one) => Math.min(1, Math.max(0, (white - one) / (white - black)))
      const dark = grey.map(darkOf)
      const at = (field, x, y) => field[Math.min(h - 1, Math.max(0, Math.round(y))) * w + Math.min(w - 1, Math.max(0, Math.round(x)))]
      // The way of the lines at a place: along its edges, in a disc of 5 pt.
      const wayAt = (x, y) => {
        let [xx, yy, xy] = [0, 0, 0]
        for (let v = -5; v <= 5; v++) for (let u = -5; u <= 5; u++) {
          const gx = at(dark, x + u + 1, y + v) - at(dark, x + u - 1, y + v), gy = at(dark, x + u, y + v + 1) - at(dark, x + u, y + v - 1)
          xx += gx * gx; yy += gy * gy; xy += gx * gy
        }
        const angle = 0.5 * Math.atan2(2 * xy, xx - yy) + Math.PI / 2
        return [Math.cos(angle), Math.sin(angle)]
      }
      let seed = 11
      const chance = () => (seed = (seed * 16807) % 2147483647) / 2147483647
      const laid = new Float32Array(w * h)
      const lacks = (x, y, r) => {
        let [sum, count] = [0, 0]
        const step = Math.max(1, r / 2)
        for (let v = -r; v <= r; v += step) for (let u = -r; u <= r; u += step) if (u * u + v * v <= r * r + 0.1) { sum += at(dark, x + u, y + v) - at(laid, x + u, y + v); count++ }
        return sum / count
      }
      pad.clears(); pad.setsDesk(paper); pad.view = { x: 0, y: 0, zoom: 1 }
      pad.sets({ ...pad.settings, paper: 'strokes', brushOn: true, brushName: 'pencil', tool: 'ink', drop: 'half', gravity: false, pressure: true, screenWidth: false, opacity: 1, mix: 'over', brushForm: 0, color: ink })
      await wait()
      const n = pad.settings.normal
      let t = 0
      const draws = (width, points) => {
        pad.sets({ ...pad.settings, width })
        points.forEach(([x, y, force], i) => pad.takes({ TAG: i ? 'Move' : 'Down', _0: { id: 1, kind: 'Pen', x: x + 20, y: y + 20, pressure: force * n, t: (t += 8), mouse: false } }))
        const [x, y] = points.at(-1)
        pad.takes({ TAG: 'Up', _0: { id: 1, kind: 'Pen', x: x + 20, y: y + 20, pressure: 0, t: (t += 8), mouse: false } })
      }
      let count = 0
      const canvas = document.querySelector('.scribble__surface canvas'), gl = canvas.getContext('webgl2')
      // What the pen drew, as the dark map of the picture.
      const reads = async () => {
        await wait()
        // A view that moves by nothing makes the painter draw a frame, and the reading comes after it.
        pad.view = { ...pad.view, x: pad.view.x ? 0 : 1e-7 }
        await new Promise((done) => requestAnimationFrame(() => {
        const [W, H] = [2 * w, 2 * h], bytes = new Uint8Array(4 * W * H)
        gl.readPixels(40, canvas.height - 40 - H, W, H, gl.RGBA, gl.UNSIGNED_BYTE, bytes)
        for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
          let sum = 0
          for (const [u, v] of [[0, 0], [1, 0], [0, 1], [1, 1]]) sum += bytes[4 * ((H - 1 - (2 * y + v)) * W + 2 * x + u)]
          laid[y * w + x] = darkOf(sum / 1020)
        }
        if (bytes[3] === 0) throw new Error('the canvas is empty')
        done()
      }))
      }
      const misses = () => { let sum = 0; for (let i = 0; i < w * h; i++) sum += Math.abs(dark[i] - laid[i]); return sum / (w * h) }
      const pass = async (width, rounds, least, longest) => {
        const r = width / 2
        for (let round = 0; round < rounds; round++) {
          await reads()
          let drawn = 0
          for (let k = 0; k < 45; k++) {
            let best = [0, 0, least]
            for (let tries = 0; tries < 60; tries++) {
              const [x, y] = [chance() * w, chance() * h]
              const lack = lacks(x, y, r)
              if (lack > best[2]) best = [x, y, lack]
            }
            if (best[2] === least) continue
            const sides = [1, -1].map((sense) => {
              const points = []
              let [x, y] = best, way = wayAt(x, y).map((one) => one * sense)
              for (let far = 0; far < longest / 2; far += 3) {
                const next = wayAt(x, y)
                const same = next[0] * way[0] + next[1] * way[1] < 0 ? -1 : 1
                way = way.map((one, i) => 0.6 * one + 0.4 * same * next[i])
                const size = Math.hypot(...way)
                way = way.map((one) => one / size)
                x += 3 * way[0]; y += 3 * way[1]
                // The line stays on the middle of the dark place.
                let [side, most] = [0, lacks(x, y, r)]
                for (const off of [-0.8, 0.8]) { const lack = lacks(x - off * way[1], y + off * way[0], r); if (lack > most + 0.02) [side, most] = [off, lack] }
                x -= side * way[1]; y += side * way[0]
                if (x < 0 || y < 0 || x >= w || y >= h || most < least * 0.6) break
                points.push([x, y, most])
              }
              return points
            })
            const line = [...sides[1].reverse(), best, ...sides[0]]
            if (line.length < 4) { for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const i = Math.round(best[1] + v) * w + Math.round(best[0] + u); if (i >= 0 && i < w * h) laid[i] += 0.2 } continue }
            const points = line.map(([x, y, lack], i) => [x, y, Math.min(3, 0.3 + 3 * lack) * Math.min(1, 0.4 + Math.min(i, line.length - 1 - i) / 4)])
            draws(width, points)
            drawn++; count++
            for (const [x, y, force] of points) for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) {
              const i = Math.round(y + v) * w + Math.round(x + u)
              if (u * u + v * v <= r * r + 0.3 && i >= 0 && i < w * h) laid[i] += 0.2 * force * Math.min(1, 2 / r)
            }
          }
          if (drawn < 6) return
        }
      }
      await pass(18, 3, 0.25, 200)
      await pass(9, 6, 0.16, 140)
      await pass(4, 12, 0.13, 110)
      await pass(2, 20, 0.12, 80)
      await pass(1.3, 28, 0.12, 60)
      await reads()
      const missed = Math.round(1000 * misses()) / 10
      return { w, h, count, ink, paper, missed }
    }, { url, box: [left, top, wide, high].map(Number) })
    await page.waitForTimeout(300)
    shots.push(['The pencil of epure', `data:image/png;base64,${(await page.screenshot({ clip: { x: 20, y: 20, width: size.w, height: size.h } })).toString('base64')}`])
    await context.close()
  }
  console.log(size)
  const { w, h } = size
  const page = await (await browser.newContext({ viewport: { width: 2 * w + 48, height: 100 }, deviceScaleFactor: 2 })).newPage()
  const zoom = 1024 / await page.evaluate(async (url) => (await createImageBitmap(await (await fetch(url)).blob())).width, url)
  const cells = [`<figure><b>The picture</b><div style="width:${w}px;height:${h}px;background:url(${url}) ${-left * zoom}px ${-top * zoom}px / 1024px auto"></div></figure>`,
    ...shots.map(([name, shot]) => `<figure><b>${name}</b><img width="${w}" src="${shot}" style="display:block"></figure>`)]
  await page.setContent(`<body style="margin:16px;font:600 16px system-ui;color:#222;display:grid;grid-template-columns:repeat(2,${w}px);gap:14px 16px"><style>figure{margin:0}b{display:block;margin-bottom:4px}</style>${cells.join('')}`)
  await page.waitForTimeout(200)
  await page.screenshot({ path: result, fullPage: true })
} finally {
  await browser.close()
  await server.close()
}
