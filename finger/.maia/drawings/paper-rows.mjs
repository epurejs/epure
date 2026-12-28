// Draws the paper options with their two rows: node paper-rows.mjs
import {createRequire} from "node:module"
import {writeFileSync} from "node:fs"
const {Resvg} = createRequire(new URL("../../../../lea/app/package.json", import.meta.url))("@resvg/resvg-js")
// The margin: the top and the left side of the page only.
const corner = `<path d="M19 4H6.5A1.5 1.5 0 0 0 5 5.5V20.5"/>`
const sheet = `<path d="M6.5 3.5H14L18.5 8V19A1.5 1.5 0 0 1 17 20.5H6.5A1.5 1.5 0 0 1 5 19V5A1.5 1.5 0 0 1 6.5 3.5Z`
const text = t => ({t})
const rows = [
  [[sheet + `M14 3.5V8H18.5"/>`, "paper"], [sheet + `M9 11L15 17M15 11L9 17"/>`, "clear"],
   [`<path d="M8.5 3.5H17.5A1.5 1.5 0 0 1 19 5V16.5"/><rect x="5" y="6.5" width="11" height="14" rx="1.5"/>`, "pages", 1],
   [`<rect x="4" y="4" width="16" height="16" rx="4" fill="#fff"/>`, "page color"]],
  [[`<path d="M6 18L18 6"/>`, "none"], [`<path d="M5 5H19M5 12H19M5 19H19"/>`, "lines", 1],
   [`<path d="M4 4H20V20H4ZM4 12H20M12 4V20"/>`, "squares"], null,
   [corner, "none"], [corner + `<path d="M9.5 4V20.5"/>`, "normal", 1],
   [corner + `<path d="M15 4V20.5"/>`, "wide"]],
  [[text("5"), ""], [text("7"), ""], [text("8"), "", 1], [text("12"), ""], [text("16"), ""], [text("mm"), "", 0, 1]],
]
const W = 100, H = 112, X = 40, Y = 40
let out = ""
rows.forEach((row, r) => row.forEach((cell, c) => {
  if (!cell) return
  const [face, label, on, quiet] = cell, x = X + c * W + W / 2, y = Y + r * H + 40
  if (on) out += `<circle cx="${x}" cy="${y}" r="35" fill="none" stroke="#0e7896" stroke-width="4"/>`
  out += face.t
    ? `<text x="${x}" y="${y + 10}" font-size="${quiet ? 22 : 30}" font-weight="${quiet ? 400 : 600}" fill="${quiet ? "#777" : "#121212"}" text-anchor="middle">${face.t}</text>`
    : `<g transform="translate(${x - 24} ${y - 24}) scale(2)" fill="none" stroke="#121212" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${face}</g>`
  if (label) out += `<text x="${x}" y="${y + 58}" font-size="17" fill="#777" text-anchor="middle">${label}</text>`
}))
const w = X * 2 + 7 * W, h = Y * 2 + 3 * H - 20
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" font-family="Helvetica"><rect width="100%" height="100%" rx="34" fill="#fff"/>${out}</svg>`
writeFileSync(new URL("paper-rows-6.png", import.meta.url), new Resvg(svg, {fitTo: {mode: "zoom", value: 1.5}, background: "#e9e9e6"}).render().asPng())
