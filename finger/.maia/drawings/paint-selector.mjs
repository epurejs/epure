// The drawing of the paint selector: `node paint-selector.mjs` writes
// paint-selector.html, and a headless Chrome takes its picture.
import { writeFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'

const dir = import.meta.dirname
const INK = '#222', PAPER = '#fffef9', BAR = '#f1efe8', HUE = '#2f6fd0', EDGE = '#bbb'

// Each symbol is drawn in a 24 unit square, around (0,0). `tip` is the color
// of the pen, or 'none' when the tool only smudges.
const symbols = {
  vector: () => `<path d="M-7 6C-7 -5 7 5 7 -6"/><rect x="-9.5" y="4" width="5" height="5" rx="1" fill="#fff"/><rect x="4.5" y="-9" width="5" height="5" rx="1" fill="#fff"/>`,
  fill: tip => `<path d="M-8 2C-9 -5 -3 -9 2 -7C5 -6 9 -5 8.5 0C8 4 5 4 3 7C0 10 -7 8 -8 2Z" fill="${tip}"/>`,
  pencil: tip => `<path d="M-9 9L-7 3L4.5 -8.5L8.5 -4.5L-3 7Z" fill="#fff"/><path d="M2 -6L6 -2"/><path d="M-9 9L-7 3L-3 7Z" fill="${tip}"/>`,
  ink: tip => `<path d="M0 10L-6 0L-3.5 -5H3.5L6 0Z" fill="${tip}"/><path d="M-3.5 -5V-9.5H3.5V-5" fill="#fff"/><path d="M0 10V2.5" stroke="${tip === 'none' ? INK : '#fff'}"/><circle cy="1" r="1.5" fill="#fff" stroke="${tip === 'none' ? INK : '#fff'}"/>`,
  gouache: tip => `<path d="M-1.5 -2V-10H1.5V-2" fill="#fff"/><path d="M-5.5 -2H5.5V2H-5.5Z" fill="#fff"/><path d="M-5.5 2H5.5V9C3.5 7.5 2 10.5 0 9C-2 7.5 -3.5 10.5 -5.5 9Z" fill="${tip}"/>`,
}
const smear = `<path d="M-9 13.5C-6 11.5 -3 15.5 0 13.5S6 11.5 9 13.5"/>`
const sym = (name, x, y, { k = 1, tip = HUE, smudge = false } = {}) =>
  `<g transform="translate(${x} ${y - (smudge ? 2.5 * k : 0)}) scale(${k})" fill="none" stroke="${INK}" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round">${symbols[name](smudge ? 'none' : tip)}${smudge ? smear : ''}</g>`
const disc = (x, y, r, more = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" stroke="${EDGE}" ${more}/>`
const text = (x, y, s, more = '') => `<text x="${x}" y="${y}" text-anchor="middle" ${more}>${s}</text>`
const sign = (x, y, s, size = 24) => text(x, y + size * 0.34, s, `font-size="${size}"`)

const W = 390, H = 372, low = 312, A = 97, B = 293
// The options stand in a rectangle of 2 columns right above their button, the
// first ones the closest to it.
const cell = 48
const spot = (x, i) => [x + (i % 2 ? 1 : -1) * cell / 2, low - 56 - Math.floor(i / 2) * cell]
const panel = (x, count) => {
  const rows = Math.ceil(count / 2)
  return `<rect x="${x - cell - 3}" y="${low - 56 - (rows - 0.5) * cell - 3}" width="${2 * cell + 6}" height="${rows * cell + 6}" rx="27" fill="#fff" stroke="${EDGE}" style="filter:drop-shadow(0 2px 5px #0002)"/>`
}
const chosen = (x, y) => `<circle cx="${x}" cy="${y}" r="21" fill="none" stroke="${HUE}" stroke-width="3"/>`

const bar = ({ style, smudge, mix = '=', held }) => {
  const line = name => name === 'vector' || name === 'fill'
  const ring = 'stroke-width="3"'
  return `<rect y="255" width="${W}" height="117" fill="${BAR}"/>
  ${disc(35, low, 22)}<path d="M29 310H38a5 5 0 0 1 0 10H34M33 305L28 310L33 315" fill="none" stroke="${INK}" stroke-width="1.8"/>
  ${held === 'style' ? `<circle cx="${A}" cy="${low}" r="28" fill="${HUE}" opacity=".25"/>` : ''}${disc(A, low, 22)}${sym(style, A, low, { smudge, k: 1.15 })}
  <circle cx="163" cy="306" r="27" fill="${HUE}" stroke="${INK}" stroke-width="2"/>
  <circle cx="228" cy="300" r="33" fill="#fff" stroke="${INK}" ${ring.replace('3', '2')}/><circle cx="228" cy="300" r="6" fill="${HUE}"/>
  ${held === 'mix' ? `<circle cx="${B}" cy="${low}" r="28" fill="${HUE}" opacity=".25"/>` : ''}<g opacity="${line(style) ? .35 : 1}">${disc(B, low, 22)}${sign(B, low, mix)}</g>
  ${disc(355, low, 22)}<path d="M347 316L357 304L364 310L354 321H350ZM352 310L359 316" fill="none" stroke="${INK}" stroke-width="1.8" stroke-linejoin="round"/>`
}
const styles = on => panel(A, 5) + ['vector', 'fill', 'pencil', 'ink', 'gouache'].map((name, i) => {
  const [x, y] = spot(A, i)
  return (name === on ? chosen(x, y) : '') + sym(name, x, y, { k: 1.15 })
}).join('')
const modes = on => panel(B, 10) + [...'=×+−∨∧Δλ∠∷'].map((s, i) => {
  const [x, y] = spot(B, i)
  return (s === on ? chosen(x, y) : '') + sign(x, y, s)
}).join('')
const frame = (title, body) => `<figure><figcaption>${title}</figcaption><svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="${W}" height="${H}" fill="${PAPER}"/>${body}</svg></figure>`

const pair = (x, name, off, label, other, offLabel) => `${sym(name, x, 45, { k: 1.9 })}${text(x, 92, label)}${off ? `${sym(other ?? name, x, 145, { k: 1.9, smudge: !other })}${text(x, 194, offLabel)}` : text(x, 150, 'no smudge', 'fill="#999"')}`
const sheet = `<svg width="796" height="210" viewBox="0 0 796 210" font-size="15"><rect width="796" height="210" fill="#fff"/>
<text x="16" y="50" fill="#777">lays</text><text x="16" y="150" fill="#777">after a tap</text>
${pair(190, 'vector', true, 'vector', 'fill', 'fill')}${pair(340, 'pencil', false, 'pencil')}${pair(500, 'ink', true, 'ink', null, 'smudge')}${pair(660, 'gouache', true, 'gouache', null, 'smudge')}</svg>`

writeFileSync(join(dir, 'paint-selector.html'), `<!doctype html><meta charset="utf-8"><style>body{margin:0;padding:16px;width:796px;background:#e6e6e6;font:15px system-ui;color:#222}
main{display:grid;grid-template-columns:390px 390px;gap:14px 16px;margin-top:14px}figure{margin:0}figcaption{font-weight:600;margin:0 2px 6px}svg{display:block;border-radius:12px}</style>
<figcaption>The symbols: the tip has the color of the pen, and an empty tip smudges</figcaption>${sheet}<main>
${frame('Hold the paint button: the styles', bar({ style: 'ink', held: 'style' }) + styles('ink'))}
${frame('Hold the mix button: the modes', bar({ style: 'ink', mix: '×', held: 'mix' }) + modes('×'))}
${frame('Tap the paint button: ink smudges', bar({ style: 'ink', smudge: true, mix: '×' }))}
${frame('Vector: a tap goes to fill, mix waits', bar({ style: 'vector' }))}
</main>`)

const chrome = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
execFileSync(chrome, ['--headless', '--hide-scrollbars', '--force-device-scale-factor=2', '--window-size=828,1090', `--screenshot=${join(dir, 'paint-selector.png')}`, join(dir, 'paint-selector.html')], { stdio: 'ignore', timeout: 60000 })
