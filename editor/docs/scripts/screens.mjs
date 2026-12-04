// Makes the screenshots of the home page from the built site, so they can
// be made again after a change:
//
//   pnpm --filter editor-docs build
//   node docs/scripts/screens.mjs
//
// It serves docs/dist on a free port, and writes docs/assets/screens/*.png
// at two pixels for each CSS pixel, each cropped to its subject. The editor's
// shots come from the try page with the sample text. The home shows each
// shot at half its width in pixels: a shot of a new size needs its new
// `width` in HOME.md, and the site test checks it.

import {mkdirSync, readFileSync} from "node:fs"
import {createServer} from "node:http"
import {createRequire} from "node:module"
import {extname} from "node:path"

// Playwright is a dev dependency of the editor's browser suite.
const require = createRequire(new URL("../../packages/editor/package.json", import.meta.url))
const {chromium} = require("@playwright/test")

const dist = new URL("../dist/", import.meta.url)
const screens = new URL("../assets/screens/", import.meta.url)
const types = {".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".png": "image/png", ".jpg": "image/jpeg", ".svg": "image/svg+xml"}

const server = createServer((request, response) => {
  const path = decodeURIComponent(new URL(request.url, "http://site").pathname).replace(/^\/+/, "") || "index.html"
  const file = new URL(path, dist)
  if (!file.href.startsWith(dist.href)) return response.writeHead(403).end()
  try {
    const body = readFileSync(file)
    response.writeHead(200, {"content-type": types[extname(path)] ?? "application/octet-stream"}).end(body)
  } catch {
    response.writeHead(404).end()
  }
})
await new Promise(done => server.listen(0, "127.0.0.1", done))
const site = `http://127.0.0.1:${server.address().port}/`

mkdirSync(screens, {recursive: true})
const browser = await chromium.launch()
const errors = []

async function open(path, options = {}) {
  const page = await browser.newPage({viewport: {width: 1000, height: 2000}, deviceScaleFactor: 2, ...options})
  page.on("pageerror", error => errors.push(`${path}: ${error.message}`))
  await page.goto(site + path)
  await page.evaluate(() => document.fonts.ready)
  return page
}

// One PNG of the union of the boxes, with a margin around it. The boxes are
// measured in the viewport, from the top of the first one.
async function shoot(page, name, locators, margin = 16) {
  await page.evaluate(y => window.scrollTo(0, window.scrollY + y - 40), (await locators[0].boundingBox()).y)
  const boxes = []
  for (const locator of locators) boxes.push(await locator.boundingBox())
  const left = Math.min(...boxes.map(box => box.x)) - margin
  const top = Math.min(...boxes.map(box => box.y)) - margin
  const right = Math.max(...boxes.map(box => box.x + box.width)) + margin
  const bottom = Math.max(...boxes.map(box => box.y + box.height)) + margin
  await page.screenshot({
    path: new URL(`${name}.png`, screens).pathname,
    clip: {x: Math.max(0, left), y: Math.max(0, top), width: right - Math.max(0, left), height: bottom - Math.max(0, top)},
  })
  console.log(`screens/${name}.png`)
}

// The editor, with the sample of the course.
{
  const page = await open("try-editor.html")
  await page.click("#try-sample")
  await page.waitForSelector("#try-editor .editor .callout")
  const block = text => page.locator("#try-editor .editor > *", {hasText: text}).first()

  await shoot(page, "math", [block("A topology on a set"), page.locator("#try-editor .editor .display").first()], 4)
  await shoot(page, "letters", [block("A map")])
  await shoot(page, "callouts", [page.locator(".callout--definition"), page.locator(".callout--theorem")])
  await shoot(page, "footnote", [block("The proof adds"), block("The sets of the cover")])
  await shoot(page, "table", [page.locator("#try-editor .editor .table")])

  await page.locator("#try-editor .task__box").nth(1).click()
  await page.locator("#try-editor h1").click()
  await shoot(page, "tasks", [block("Exercises"), page.locator("#try-editor .editor > ul").last()])
  await page.close()
}

// One card of the Operations page.
{
  const page = await open("operations.html")
  await shoot(page, "operations", [page.locator("figure.op").first()], 8)
  await page.close()
}

// The pen's play page: the mouse draws as the pen does.
{
  const page = await open("pen-demo/play.html", {viewport: {width: 1100, height: 800}, hasTouch: true})
  await page.waitForTimeout(1000)
  const stroke = async points => {
    await page.mouse.move(...points[0])
    await page.mouse.down()
    for (const point of points.slice(1)) await page.mouse.move(...point)
    await page.mouse.up()
  }
  const around = (x, y, rx, ry, wobble = 0) =>
    Array.from({length: 73}, (_, i) => {
      const a = (i / 72) * Math.PI * 2
      return [x + rx * Math.cos(a) + wobble * Math.sin(3 * a), y + ry * Math.sin(a) + wobble * Math.cos(2 * a)]
    })
  // An open set U in black, then a point x and a ball around x in red,
  // with the red taken from the tray.
  await stroke(around(420, 260, 170, 110, 18))
  await page.touchscreen.tap(660, 600)
  const tray = page.locator(".tray")
  await tray.waitFor()
  await page.locator(".tray__row").first().locator(".tray__cell").nth(2).click()
  await stroke(around(470, 250, 3, 3))
  await stroke(around(470, 250, 45, 45))
  await page.waitForTimeout(500)
  const box = await tray.boundingBox()
  await page.screenshot({
    path: new URL("pen-tray.png", screens).pathname,
    clip: {x: 230, y: 130, width: box.x + box.width + 24 - 230, height: box.y + box.height + 24 - 130},
  })
  console.log("screens/pen-tray.png")

  await page.touchscreen.tap(660, 600)
  await tray.waitFor({state: "hidden"})
  await page.waitForTimeout(300)
  await page.screenshot({path: new URL("pen-pages.png", screens).pathname, clip: {x: 0, y: 0, width: 700, height: 420}})
  console.log("screens/pen-pages.png")
  await page.close()
}

// The written lab: a statement of the course in ink.
{
  const page = await open("lab/written.html", {viewport: {width: 1100, height: 800}})
  await page.waitForTimeout(1500)
  await page.screenshot({path: new URL("pen-written.png", screens).pathname, clip: {x: 372, y: 20, width: 600, height: 310}})
  console.log("screens/pen-written.png")
  await page.close()
}

await browser.close()
server.close()
if (errors.length) {
  console.error(errors.join("\n"))
  process.exitCode = 1
}
