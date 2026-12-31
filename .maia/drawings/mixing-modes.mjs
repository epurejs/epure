// The mixing modes on white paper, by the rule of `Mix.lays`, and the flat mode as proposed.
// Run: node mixing-modes.mjs <result.png>
import { createRequire } from 'node:module'
const root = new URL('../../', import.meta.url).pathname
const Mix = await import(`${root}pen/src/domain/Mix.mjs`)
const Color = await import(`${root}pen/src/domain/Color.mjs`)
const { chromium } = createRequire(`${root}editor/package.json`)('@playwright/test')
const [orange, blue] = ['#f08a24', '#2f7fd0'].map(Color.ofHex)
const rgb = (color) => Mix.rgbOf(color).map(Color.toScreen)
const onPaper = ([color, a]) => `rgb(${rgb(color).map((v) => Math.round(255 * (1 - a + a * v))).join()})`
const lays = (mode, under, paint, a) => {
  const over = Mix.lays(mode === 'flat' ? 0 : mode, under, paint, a, 1)
  return mode === 'flat' ? [over[0], Math.max(a, under[1])] : over
}
const cross = (mode, below, above) => {
  const [under, top] = [[below, 0.5], [above, 0.5]]
  return `<svg width="120" height="96"><rect y="34" width="120" height="30" rx="15" fill="${onPaper(under)}"/><rect x="45" width="30" height="96" rx="15" fill="${onPaper(top)}"/><rect x="45" y="34" width="30" height="30" fill="${onPaper(lays(mode, under, above, 0.5))}"/></svg>`
}
const cell = ([mode, sign, title, use]) => `<figure><b><i>${sign}</i> ${title}</b><div>${cross(mode, orange, orange)}${cross(mode, orange, blue)}</div><span>${use}</span></figure>`
const keeps = [['flat', '≡', 'Flat, new', 'The same color on itself changes nothing'], [0, '=', 'Over', 'Covers, and layers add up'], [1, '×', 'Multiply', 'Darkens: shadows and glazes'], [2, '+', 'Add', 'Lights up: glow on a dark page']]
const goes = [[3, '−', 'Subtract', ''], [4, '∨', 'Lighten', ''], [5, '∧', 'Darken', ''], [6, 'Δ', 'Difference', ''], [7, 'λ', 'Pigment', ''], [8, '∠', 'Hue', ''], [9, '∷', 'Grain', '']]
const browser = await chromium.launch({ channel: 'chrome' })
try {
  const page = await (await browser.newContext({ viewport: { width: 1140, height: 100 }, deviceScaleFactor: 2 })).newPage()
  await page.setContent(`<body style="margin:16px;font:15px system-ui;color:#222;background:#fff"><style>section{display:grid;grid-template-columns:repeat(4,264px);gap:18px 14px;margin-bottom:22px}figure{margin:0}b{display:block;margin-bottom:6px}i{font:500 20px Times;margin-right:4px}svg{margin-right:8px}h2{font-size:17px;margin:0 0 10px}span{color:#555}</style><h2>Stay: two strokes at 50%, orange on orange, then blue on orange</h2><section>${keeps.map(cell).join('')}</section><h2>Go</h2><section style="margin:0">${goes.map(cell).join('')}</section>`)
  await page.screenshot({ path: process.argv[2], fullPage: true })
} finally { await browser.close() }
