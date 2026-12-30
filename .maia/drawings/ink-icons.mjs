// Draws the proposals for the icon of the ink brush: `node .maia/drawings/ink-icons.mjs`.
import { createRequire } from 'node:module'
const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const f = 'fill="#2f6fd0"', none = 'fill="none"', cut = 'stroke="#f6f3ec"'
const pen = `<path d="M-3.5 -5V-9.5H3.5V-5"/><path d="M0 10L-6 0L-3.5 -5H3.5L6 0Z" ${f}/><path d="M0 8.5V2.5M0 -.5A1.5 1.5 0 1 0 .01 -.5" ${cut}/>`
const fill = `<path d="M-8 2C-9 -5 -3 -9 2 -7C5 -6 9 -5 8.5 0C8 4 5 4 3 7C0 10 -7 8 -8 2Z" ${f}/>`
const pencil = `<path d="M-9 9L-7 3L4.5 -8.5L8.5 -4.5L-3 7ZM2 -6L6 -2"/><path d="M-9 9L-7 3L-3 7Z" ${f}/>`
const flat = `<path d="M-1.5 -2V-10H1.5V-2M-5.5 2V-2H5.5V2"/><path d="M-5.5 2H5.5V9C3.5 7.5 2 10.5 0 9C-2 7.5 -3.5 10.5 -5.5 9Z" ${f}/>`
const inks = {
  'A  Pointed brush': (f) => `<path d="M-1.3 -3.5V-10.5H1.3V-3.5M-2.8 -.5L-2.3 -3.5H2.3L2.8 -.5Z"/><path d="M-2.8 -.5C-5.2 3 -3.4 6.5 0 10.5C3.4 6.5 5.2 3 2.8 -.5Z" ${f}/>`,
  'B  Ink bottle': (f) => `<path d="M-3.5 -5.5V-9.5H3.5V-5.5M-3.5 -5.5C-7 -4.5 -8.5 -3 -8.5 0V9H8.5V0C8.5 -3 7 -4.5 3.5 -5.5Z"/><path d="M-8.5 2.5C-5.5 1 -3 4 0 2.5S5.5 1 8.5 2.5V9H-8.5Z" ${f}/>`,
  'C  Drop': (f) => `<path d="M0 -10C3.8 -4.8 6.8 -1.5 6.8 2.8A6.8 6.8 0 0 1 -6.8 2.8C-6.8 -1.5 -3.8 -4.8 0 -10Z" ${f}/>`,
  'D  Brush line': (f) => `<path d="M-9.5 6.5C-7 -1.5 -3.5 -7.5 -.5 -7C2.8 -6.4 -2.6 3.6 .6 4.4C3.4 5 5.4 -1 9.8 -3.6C7.6 1.6 5.4 8.8 .4 8.4C-4.4 8 -1 -.6 -2.2 -1.6C-3.6 -2.4 -6.4 4.6 -9.5 6.5Z" ${f}/>`,
}
const smear = '<path d="M-9 13C-6 11 -3 15 0 13S6 11 9 13"/>'
const icon = (d, size, empty) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24"><g transform="translate(12 ${empty ? 9.5 : 12})">${d}${empty ? smear : ''}</g></svg>`
const cell = (d, on) => `<span class="cell ${on ? 'on' : ''}">${icon(d, 30)}</span>`
const cards = Object.entries(inks).map(([name, ink]) => `<div class="card"><h2>${name}</h2>
<div class="big">${icon(ink(f), 110)}${icon(ink(none), 60, true)}</div>
<div class="grid">${cell(pen)}${cell(fill)}${cell(pencil)}${cell(ink(f), true)}${cell(flat)}<span class="cell">${icon(flat.replace(f, none), 30, true)}</span></div></div>`).join('')
const html = `<style>body{margin:0;padding:24px;background:#fff;font:16px -apple-system,sans-serif;width:812px}
.all{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}.card{background:#f6f3ec;border-radius:16px;padding:14px;text-align:center}
h2{font-size:15px;margin:0 0 10px}.big{display:flex;align-items:center;justify-content:center;gap:12px;height:120px}
.grid{display:inline-grid;grid-template-columns:repeat(2,50px);gap:4px;margin-top:12px;padding:6px;border-radius:14px;background:#fff}
.cell{display:grid;place-items:center;height:46px;border-radius:10px}.on{background:#e4e9f5}
svg{fill:none;stroke:#333;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}</style><div class="all">${cards}</div>`
const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage({ viewport: { width: 860, height: 440 }, deviceScaleFactor: 2 })
await page.setContent(html)
await page.screenshot({ path: new URL('ink-icons.png', import.meta.url).pathname, fullPage: true })
await browser.close()
