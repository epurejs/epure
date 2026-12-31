// The menu of the mixing modes, as proposed: three columns. Run: node mixing-layout.mjs <result.png>
import { createRequire } from 'node:module'
const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url).pathname)('@playwright/test')
const rows = [
  [['λ', 'Pigment'], ['∷', 'Grain'], null],
  [['∧', 'Darken'], ['∨', 'Lighten'], ['−', 'Subtract']],
  [['×', 'Multiply'], ['+', 'Add'], ['∠', 'Hue']],
  [['≡', 'Flat'], ['=', 'Over'], ['Δ', 'Difference']],
]
const cell = (c, i) => `<div class="c${c && c[1] === 'Flat' ? ' on' : ''}">${c ? `<i>${c[0]}</i><span>${c[1]}</span>` : ''}</div>`
const browser = await chromium.launch({ channel: 'chrome' })
try {
  const page = await (await browser.newContext({ viewport: { width: 400, height: 100 }, deviceScaleFactor: 2 })).newPage()
  await page.setContent(`<body style="margin:0;padding:18px;width:max-content;background:#fffef9;color:#111;font:13px system-ui"><style>.g{display:grid;grid-template-columns:repeat(3,84px);padding:10px;border:1px solid #ccc;border-radius:26px;background:#fff;box-shadow:0 2px 8px #0002}.h{display:grid;grid-template-columns:168px 84px;padding:0 11px 6px;text-align:center;color:#666}.c{height:66px;display:grid;place-items:center;align-content:center;gap:4px}i{font:500 28px/1 Times}span{color:#666}.b{width:46px;height:46px;margin:12px 0 0 30px;border:1.5px solid #999;border-radius:50%;display:grid;place-items:center;background:#fff}</style><div class="h"><div>Common, in pairs</div><div>Strange</div></div><div class="g">${rows.flat().map(cell).join('')}</div><div class="b"><i>≡</i></div>`)
  await (await page.$('body')).screenshot({ path: process.argv[2] })
} finally { await browser.close() }
