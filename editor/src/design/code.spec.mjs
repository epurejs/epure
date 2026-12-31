// The empty language of a code block on the dev page: its line shows only
// while the caret is in the block, and the page moves under no click.

import {expect, test} from "@playwright/test"

const source = "The cover is finite.\n```\nfinite(cover)\nballs(cover)\n```\nThe space is compact."

const settle = (page, time = 40) => page.evaluate(time => new Promise(done => setTimeout(done, time)), time)

// Longer than the time of a double click.
const rest = page => settle(page, 500)

const open = async page => {
  await page.goto("/", {waitUntil: "domcontentloaded"})
  await page.waitForSelector("#block-a", {state: "attached"})
  await page.evaluate(source => window.editor.load(source, {}, null), source)
  await page.waitForSelector("pre.code", {state: "attached"})
  await rest(page)
}

const language = page => page.locator("pre.code .code__language")

const text = page =>
  page.evaluate(() => document.querySelector("pre.code").textContent.replaceAll("\u200b", ""))

// The box of a word on the page.
const boxOf = (page, word, count = word.length) =>
  page.evaluate(
    ([word, count]) => {
      const walker = document.createTreeWalker(document.querySelector(".editor"), NodeFilter.SHOW_TEXT)
      while (walker.nextNode()) {
        const at = walker.currentNode.nodeValue.indexOf(word)
        if (at < 0) continue
        const range = document.createRange()
        range.setStart(walker.currentNode, at)
        range.setEnd(walker.currentNode, at + count)
        const {left, top, width, height} = range.getBoundingClientRect()
        return {left, right: left + width, top, middle: top + height / 2}
      }
    },
    [word, count],
  )

const caretAfter = async (page, word) => {
  const {right, middle} = await boxOf(page, word)
  await page.mouse.click(right, middle)
}

test.beforeEach(({page}) => open(page))

test("a code block with no language hides its line", async ({page}) => {
  await expect(language(page)).toBeHidden()
  const block = await page.locator("pre.code").boundingBox()
  const {top} = await boxOf(page, "finite(cover)")
  expect(top - block.y).toBeLessThan(12)
})

test("a click in the code puts the caret there, then shows the line", async ({page}) => {
  await caretAfter(page, "balls")
  await expect(language(page)).toBeHidden()
  await rest(page)
  await expect(language(page)).toBeVisible()
  await page.keyboard.type("X")
  expect(await text(page)).toBe("\nfinite(cover)\nballsX(cover)")
})

test("a click at the start of the code puts the caret in the code", async ({page}) => {
  const {left, middle} = await boxOf(page, "finite(cover)", 1)
  await page.mouse.click(left + 1, middle)
  await rest(page)
  await page.keyboard.type("X")
  expect(await text(page)).toBe("\nXfinite(cover)\nballs(cover)")
})

test("a click left of the code puts the caret in the code", async ({page}) => {
  const {left, middle} = await boxOf(page, "finite(cover)", 1)
  await page.mouse.click(left - 6, middle)
  await rest(page)
  await page.keyboard.type("X")
  expect(await text(page)).toBe("\nXfinite(cover)\nballs(cover)")
})

test("a double click selects the word under it", async ({page}) => {
  const {left, middle} = await boxOf(page, "balls")
  await page.mouse.click(left + 5, middle)
  await settle(page, 150)
  await page.mouse.click(left + 5, middle, {clickCount: 2})
  await rest(page)
  expect(await page.evaluate(() => getSelection().toString())).toBe("balls")
})

test("a drag in the code selects what it covers", async ({page}) => {
  const from = await boxOf(page, "finite(")
  const to = await boxOf(page, "balls")
  await page.mouse.move(from.left + 1, from.middle)
  await page.mouse.down()
  await page.mouse.move(to.right, to.middle, {steps: 5})
  await rest(page)
  await page.mouse.up()
  await rest(page)
  await page.keyboard.type("X")
  await settle(page)
  expect(await text(page)).toBe("\nX(cover)")
})

test("the right arrow from the text above enters the code block", async ({page}) => {
  await caretAfter(page, "is finite.")
  await rest(page)
  await page.keyboard.press("ArrowRight")
  await settle(page)
  await expect(language(page)).toBeVisible()
  await page.keyboard.press("ArrowRight")
  await page.keyboard.type("X")
  expect(await text(page)).toBe("\nXfinite(cover)\nballs(cover)")
})

test("the down arrow from the text above enters the code block", async ({page}) => {
  await caretAfter(page, "The")
  await rest(page)
  await page.keyboard.press("ArrowDown")
  await settle(page)
  await expect(language(page)).toBeVisible()
})

test("the up arrow from the text below enters the last line of the code", async ({page}) => {
  await caretAfter(page, "The space is")
  await rest(page)
  await page.keyboard.press("ArrowUp")
  await settle(page)
  await expect(language(page)).toBeVisible()
  await page.keyboard.type("X")
  expect(await text(page)).toMatch(/^\nfinite\(cover\)\n.*X/)
})

for (const key of ["ArrowUp", "ArrowLeft"]) {
  test(`${key} from the start of the code reaches the empty language`, async ({page}) => {
    const {left, middle} = await boxOf(page, "finite(cover)", 1)
    await page.mouse.click(left + 1, middle)
    await rest(page)
    await page.keyboard.press(key)
    await page.keyboard.type("python", {delay: 20})
    expect(await text(page)).toBe("python\nfinite(cover)\nballs(cover)")
    await caretAfter(page, "The space")
    await rest(page)
    await expect(language(page)).toBeVisible()
  })
}

test("a language that goes empty hides its line once the caret leaves", async ({page}) => {
  await caretAfter(page, "balls")
  await rest(page)
  await caretAfter(page, "The space")
  await rest(page)
  await expect(language(page)).toBeHidden()
})

test("a click on what stands under the block still lands", async ({page}) => {
  await caretAfter(page, "balls")
  await rest(page)
  await page.evaluate(() => {
    const button = document.createElement("button")
    button.textContent = "Under"
    button.style.height = "12px"
    button.addEventListener("click", () => (window.clicked = true))
    document.querySelector(".editor").after(button)
  })
  await page.getByRole("button", {name: "Under"}).click()
  expect(await page.evaluate(() => window.clicked)).toBe(true)
  await rest(page)
  await expect(language(page)).toBeHidden()
})

// The dev page colours no code: the layer is built as the editor draws it.
test("the layer stays level with the code", async ({page}) => {
  const level = () =>
    page.evaluate(() => {
      const code = document.querySelector("pre.code")
      code.querySelector(".code__layer")?.remove()
      const layer = document.createElement("span")
      layer.className = "code__layer"
      layer.innerHTML =
        '<span class="code__line" style="visibility:hidden"><span class="code__language code__language--empty">\u200b</span>\n</span><span class="code__text">finite(cover)\nballs(cover)</span>'
      code.append(layer)
      const top = node => {
        const range = document.createRange()
        range.selectNodeContents(node)
        return range.getClientRects()[0].top
      }
      const plain = [...code.childNodes].find(node => node.nodeType === 3 && node.nodeValue.includes("finite"))
      const away = top(layer.querySelector(".code__text").firstChild) - top(plain)
      layer.remove()
      return Math.abs(away)
    })
  expect(await level()).toBeLessThan(1)
  await caretAfter(page, "balls")
  await rest(page)
  await expect(language(page)).toBeVisible()
  expect(await level()).toBeLessThan(1)
})
