// Makes the pen file of each sample of the chat, with the pen itself, then
// checks it: the file opens, its paint moved by 1 of 255 at most, and it says
// its size and the time of the save.
//   CHROMIUM=<path of a headless chromium> node storage/pens.mjs [--all]
// It reads the dev server on 8080. Without --all, only the samples with none.
import { createRequire } from 'node:module'
import { existsSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const { chromium } = createRequire(join(import.meta.dirname, '../../editor/package.json'))('@playwright/test')
const samples = join(import.meta.dirname, '../samples')
const all = process.argv.includes('--all')
const ids = readdirSync(samples).filter((id) => /^sample-\d+$/.test(id) && (all || !existsSync(join(samples, id, 'drawing.pen'))))

const make = async (id) => {
  // The modules of the page, as the page loads them.
  const urls = performance.getEntriesByType('resource').map((one) => one.name)
  const of = (name) => import(urls.find((url) => url.includes(name)))
  const [Sample, Saving, Webp, File, Layers, View, R, D] = await Promise.all(
    ['/Sample.mjs', '/Saving.mjs', '/Webp.mjs', '/File.mjs', '/Layers.mjs', '/ScribbleView.mjs', '/deps/react.js', '/deps/react-dom_client.js'].map(of),
  )
  const blob = await (await fetch(`/__samples/${id}/drawing.gz`)).blob()
  const sample = await Sample.read(blob)
  const pad = Sample.shows(sample, { width: innerWidth, height: innerHeight })
  const div = document.createElement('div')
  div.style.cssText = 'position:fixed;inset:0;z-index:999'
  document.body.append(div)
  const { createElement } = R.default ?? R
  ;(D.default ?? D).createRoot(div).render(createElement(View.make, { pad, tray: null }))
  await new Promise((done) => setTimeout(done, 1500))
  let start = performance.now()
  const pen = await Saving.encode(pad, undefined, undefined, Webp.encode)
  const saved = performance.now() - start
  start = performance.now()
  const paper = await File.paperOf(pen, Webp.decode)
  const opened = performance.now() - start
  const raw = await Sample.read(blob)
  let most = 0
  for (const tile of raw.tiles) {
    const other = paper.tiles[`${tile.column},${tile.row}`]
    const far = (a, b) => {
      if (!a && !b) return
      const one = a ?? new Uint8Array(b.length)
      for (let k = 0; k < one.length; k++) most = Math.max(most, Math.abs(one[k] - (b ? b[k] : 0)))
    }
    far(Layers.cellsOf(tile), other && Layers.cellsOf(other))
    far(tile.crisp?.pixels, other?.crisp?.pixels)
    far(tile.dry?.pixels, other?.dry?.pixels)
  }
  const { frame, width, height, data } = File.previewOf(pen)
  let text = ''
  for (let k = 0; k < pen.length; k += 32766) text += String.fromCharCode(...pen.subarray(k, k + 32766))
  return { pen: btoa(text), saved, opened, most, tiles: Object.keys(paper.tiles).length, strokes: File.decode(pen).length, frame, width, height, preview: data.length }
}

const browser = await chromium.launch({ executablePath: process.env.CHROMIUM, args: ['--use-angle=metal'] })
const makes = async (id) => {
  const page = await browser.newPage({ viewport: { width: 1376, height: 900 }, deviceScaleFactor: 2 })
  page.on('pageerror', (error) => console.error(id, error.message))
  await page.goto('http://127.0.0.1:8080/chat.html')
  await page.waitForSelector('.chat__messages figure')
  const { pen, ...made } = await page.evaluate(make, id)
  const bytes = Buffer.from(pen, 'base64')
  if (made.most > 1) throw new Error(`${id}: a byte moved by ${made.most}`)
  writeFileSync(join(samples, id, 'drawing.pen'), bytes)
  console.log(id, `${Math.round(bytes.length / 1024)} KiB`, JSON.stringify(made))
  await page.close()
}
// Three at a time.
const left = [...ids]
await Promise.all([1, 2, 3].map(async () => {
  while (left.length) await makes(left.shift())
}))
await browser.close()
