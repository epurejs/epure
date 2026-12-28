// Draws the paper options in their own lane: node paper-options.mjs
import {createRequire} from "node:module"
import {writeFileSync} from "node:fs"
const {Resvg} = createRequire(new URL("../../../lea/app/package.json", import.meta.url))("@resvg/resvg-js")
const sheet = `<path d="M6.5 3.5H14L18.5 8V19A1.5 1.5 0 0 1 17 20.5H6.5A1.5 1.5 0 0 1 5 19V5A1.5 1.5 0 0 1 6.5 3.5ZM14 3.5V8H18.5" fill="#fffdf7"/>`
const corner = `<path d="M19 4H6.5A1.5 1.5 0 0 0 5 5.5V20.5"/>`
const chip = color => `<circle cx="12" cy="12" r="8" fill="${color}" stroke="#0004" stroke-width="1"/>`
const bin = `<path d="M5 7H19M10 7V4.5H14V7M7 7L8 19.5H16L17 7"/>`
const none = `<circle cx="12" cy="12" r="8"/><path d="M6.5 17.5L17.5 6.5"/>`
const pages = `<path d="M5.5 3V7.5A1.5 1.5 0 0 0 7 9H17A1.5 1.5 0 0 0 18.5 7.5V3M5.5 21V16.5A1.5 1.5 0 0 1 7 15H17A1.5 1.5 0 0 1 18.5 16.5V21"/>`
const turn = {
  A: `<path d="M19 19.5A13 13 0 0 0 6 6.5M10.2 2.5L6 6.5L10.2 10.7"/>`,
  B: `<path d="M17.5 18A11.5 11.5 0 0 0 6 6.5M9.6 2.9L6 6.5L9.6 10.1M13.9 14.4L17.5 18L21.1 14.4"/>`,
}
const pick = `<path d="M4 20L5 16L13 8L16 11L8 19L4 20M12 5L19 12M14.5 9.5L17 7A2.1 2.1 0 0 0 14 4L11.5 6.5"/>`
const ring = `<circle cx="12" cy="12" r="5"/>`
const eq = `<path d="M5 9.5H19M5 14.5H19"/>`
const t = (text, quiet) => ({text, quiet})
const W = 41, H = 37
const draw = (kind, label) => {
  const rows = [
    [[pick], null, null, [ring], [sheet, "open"], [eq], [t("1")]],
    kind === "two" ? [[chip("#fffdf7")], [bin], null, [pages, "on"], [chip("#ffffff")], null, [turn.B, "on"]]
      : [[chip("#f6e3b8")], [pages, "on"], [turn.B, "on"], null, null, null, [none]],
    [[`<path d="M6 18L18 6"/>`], [`<path d="M5 5H19M5 12H19M5 19H19"/>`, "on"], [`<path d="M4 4H20V20H4ZM4 12H20M12 4V20"/>`], null, [corner], [corner + `<path d="M9.5 4V20.5"/>`, "on"], [corner + `<path d="M15 4V20.5"/>`]],
    [[t("5")], [t("7")], [t("8"), "on"], [t("12")], [t("16")], [t("mm", 1)]],
  ]
  const lane = 4, y1 = 4, y2 = y1 + H + 7
  let out = `<rect width="${7 * W + 8}" height="${4 * H + 19}" rx="17" fill="#fff"/>
  <rect x="4" y="${y1}" width="${7 * W}" height="${H}" rx="10" fill="#dcebf0"/>
  <rect x="4" y="${y2}" width="${7 * W}" height="${3 * H + 4}" rx="10" fill="#b9dbe6"/>
  <rect x="${4 + 4 * W + W / 2 - 3}" y="${y1 + H / 2}" width="6" height="${H}" fill="#b9dbe6"/>`
  rows.forEach((row, r) => row.forEach((cell, c) => {
    if (!cell) return
    const [face, on] = cell, x = 4 + c * W + W / 2, y = r === 0 ? y1 + H / 2 : y2 + 2 + (r - 1) * H + H / 2
    if (on === "open") out += `<circle cx="${x}" cy="${y}" r="16.5" fill="#b9dbe6"/>`
    if (on === "on") out += `<circle cx="${x}" cy="${y}" r="14.5" fill="none" stroke="#0e7896" stroke-width="1.6"/>`
    out += face.text ? `<text x="${x}" y="${y + 5}" font-size="${face.quiet ? 12 : 15}" font-weight="${face.quiet ? 400 : 600}" fill="#222" text-anchor="middle">${face.text}</text>`
      : `<g transform="translate(${x - 8.6} ${y - 8.6}) scale(.717)" fill="none" stroke="#111" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${face}</g>`
  }))
  return out + `<text x="${3.5 * W + 4}" y="${4 * H + 42}" font-size="15" font-weight="600" fill="#444" text-anchor="middle">${label}</text>`
}
const w = 7 * W + 8
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${2 * w + 60}" height="225" font-family="Helvetica"><g transform="translate(20 16)">${draw("two", "before: two colors and a bin")}</g><g transform="translate(${w + 40} 16)">${draw("one", "now: one color, no color at the right")}</g></svg>`
writeFileSync(new URL("paper-options-2.png", import.meta.url), new Resvg(svg, {fitTo: {mode: "zoom", value: 2.5}, background: "#efede6"}).render().asPng())
