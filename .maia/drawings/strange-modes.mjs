// Trials of new mixing modes: three paints at full opacity over six colors.
// Run: node strange-modes.mjs <result.png>
import { createRequire } from 'node:module'
const root = new URL('../../', import.meta.url).pathname
const Mix = await import(`${root}pen/src/domain/Mix.mjs`)
const Color = await import(`${root}pen/src/domain/Color.mjs`)
const { chromium } = createRequire(`${root}editor/package.json`)('@playwright/test')
const rad = Math.PI / 180
const clamp = (x) => Math.max(0, Math.min(1, x))
const mix = (a, b, t) => a + (b - a) * t
const lab = ({ l, c, h }) => [l, c * Math.cos(h * rad), c * Math.sin(h * rad)]
const ofLab = ([l, a, b]) => ({ l: clamp(l), c: Math.hypot(a, b), h: (Math.atan2(b, a) / rad + 360) % 360 })
// On linear light, on the light of the screen, and in Oklab.
const light = (f) => (u, v) => Mix.ofRgb(f(Mix.rgbOf(u), Mix.rgbOf(v)).map(clamp))
const screen = (f) => light((u, v) => f(u.map(Color.toScreen), v.map(Color.toScreen)).map(clamp).map(Color.ofScreen))
const modes = [
  // A warm paint is an acid, a cool one is a base: the hue under it turns one way or the other.
  ['⇌', 'Litmus', (u, v) => { const [p, q] = [lab(u), lab(v)], dye = 0.6 * (1 - Math.min(1, u.c * 10)); const t = ofLab([u.l, p[1] + dye * q[1], p[2] + dye * q[2]]); return { ...t, h: (t.h + 700 * v.c * Math.cos((v.h - 50) * rad) + 720) % 360 } }],
  // The paint takes the blue and green light under it and gives it back as its own color.
  ['∗', 'Fluorescent', light((u, v) => { const taken = 0.3 * u[1] + 0.7 * u[2] + 0.15 * u[0]; return u.map((x, k) => x * (1 - [0.1, 0.45, 0.85][k]) + 1.5 * taken * v[k]) })],
  // Interference: the light of both is the thickness of a film.
  ['∿', 'Oil film', screen((u, v) => { const sum = (c) => 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]; const d = 0.35 + 1.1 * sum(u) + 0.9 * sum(v); return [650, 540, 440].map((w, k) => mix(0.5 - 0.5 * Math.cos(2 * Math.PI * d * 540 / w), v[k], 0.15)) })],
  // Hering: light and the blue to yellow axis stay, the red to green axis is the paint's.
  ['⊥', 'Opponent', (u, v) => { const [l, , b] = lab(u), [, a] = lab(v); return ofLab([l, a * 1.3, b]) }],
  // Each channel of the paint says which other channel takes its place.
  ['σ', 'Permute', screen((u, v) => [mix(u[1], u[2], v[0]), mix(u[2], u[0], v[1]), mix(u[0], u[1], v[2])])],
  // Sabattier: past full light, a channel folds back to the dark.
  ['∩', 'Solar', screen((u, v) => u.map((x, k) => 1 - Math.abs(1 - x - v[k])))],
  // Chevreul: the color under it flees the paint.
  ['≠', 'Contrast', (u, v) => { const [p, q] = [lab(u), lab(v)]; return ofLab([p[0] + 0.35 * (p[0] - q[0]), p[1] * 1.3 - q[1], p[2] * 1.3 - q[2]]) }],
  // The four bits of each channel: a bit that is the same in both goes out.
  ['⊕', 'Exclusive or', screen((u, v) => u.map((x, k) => (Math.round(x * 15) ^ Math.round(v[k] * 15)) / 15))],
]
const unders = ['#f5efe0', '#f2c230', '#d8403a', '#3c9a50', '#2f6fd0', '#20242c'].map(Color.ofHex)
const paints = ['#f08a24', '#d83c8c', '#2b9fc4'].map(Color.ofHex)
const shown = (color) => `rgb(${Mix.rgbOf(color).map((v) => Math.round(255 * Color.toScreen(v))).join()})`
const cell = ([sign, title, f]) => {
  const bands = unders.map((u, i) => `<rect x="${20 + i * 34}" width="34" height="150" fill="${shown(u)}"/>`).join('')
  const strokes = paints.map((v, j) => `<rect y="${12 + j * 46}" width="244" height="34" rx="17" fill="${shown(v)}"/>` + unders.map((u, i) => `<rect x="${20 + i * 34}" y="${12 + j * 46}" width="34.5" height="34" fill="${shown(f(u, v))}"/>`).join('')).join('')
  return `<figure><b><i>${sign}</i> ${title}</b><svg width="244" height="150">${bands}${strokes}</svg></figure>`
}
const browser = await chromium.launch({ channel: 'chrome' })
try {
  const page = await (await browser.newContext({ viewport: { width: 560, height: 100 }, deviceScaleFactor: 2 })).newPage()
  await page.setContent(`<body style="margin:16px;font:17px system-ui;color:#222;background:#fff"><style>section{display:grid;grid-template-columns:repeat(2,244px);gap:20px 32px}figure{margin:0}b{display:block;margin-bottom:6px}i{display:inline-block;min-width:24px;font:500 24px Times}svg{display:block}</style><section>${modes.map(cell).join('')}</section>`)
  await page.screenshot({ path: process.argv[2], fullPage: true })
} finally { await browser.close() }
