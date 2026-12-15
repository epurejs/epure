// The caret and the selection while a person types, letter by letter, and
// goes to the address of a link and back. The browser tells each caret move
// between two letters. In a shadow root, it tells it after the letter is
// read and before the redraw.

import {expect, test} from "@playwright/test"
import {read, write} from "@epure/text/src/domain/feature/Notation.mjs"
import {hold} from "./browser.mjs"

const places = [
  {name: "in a section", url: "/", lone: false, shadow: false},
  {name: "in a block editor", url: "/?block", lone: true, shadow: false},
  {name: "in a block editor inside a shadow root", url: "/?block&shadow", lone: true, shadow: true},
]

const settle = page => page.evaluate(() => new Promise(done => setTimeout(done, 40)))

const examples = [
  {
    scenario: "letters typed in an empty block stay in order",
    before: "|",
    run: page => page.keyboard.type("disc", {delay: 40}),
    after: "disc|",
  },
  {
    scenario: "letters typed at the end of a text stay at its end",
    before: "A compact space|",
    run: page => page.keyboard.type(" is closed", {delay: 40}),
    after: "A compact space is closed|",
  },
  {
    scenario: "letters typed inside a text stay at the caret",
    before: "A | space is closed.",
    run: page => page.keyboard.type("compact", {delay: 40}),
    after: "A compact| space is closed.",
  },
  {
    scenario: "a letter after Enter in the address of a link goes where the caret was",
    before: "A closed subset of a [comp|act](/compactness) space is compact.",
    run: async page => {
      await page.locator(".link-card button", {hasText: "Edit"}).click()
      await settle(page)
      await page.keyboard.press("ControlOrMeta+a")
      await page.keyboard.type("/compact-spaces")
      await page.keyboard.press("Enter")
      await settle(page)
      await page.keyboard.type("xy", {delay: 40})
    },
    after: "A closed subset of a [compxy|act](/compact-spaces) space is compact.",
  },
  {
    scenario: "Cmd+K and an address link the selected words, which stay selected",
    before: "A closed subset of a {compact} space is compact.",
    run: async page => {
      await page.keyboard.press("ControlOrMeta+k")
      await page.keyboard.type("/compactness", {delay: 10})
      await page.keyboard.press("Enter")
    },
    after: "A closed subset of a {[compact](/compactness)} space is compact.",
  },
  {
    scenario: "Escape in the address gives the selection back, and a letter replaces it",
    before: "A closed subset of a {compact} space is compact.",
    run: async page => {
      await page.keyboard.press("ControlOrMeta+k")
      await page.keyboard.type("/comp", {delay: 10})
      await page.keyboard.press("Escape")
      await settle(page)
      await page.keyboard.type("Hausdorff", {delay: 40})
    },
    after: "A closed subset of a Hausdorff| space is compact.",
  },
]

const open = async (page, place, before) => {
  await page.goto(place.url, {waitUntil: "domcontentloaded"})
  await page.waitForSelector("[data-editor], .editor", {state: "attached"})
  await page.locator(place.lone ? "[data-editor]" : ".editor").first().focus()
  await page.evaluate(source => window.editor.load(source, {}, null), before)
  await settle(page)
  if (place.lone) await hold(page, before, place)
}

for (const place of places) {
  test.describe(place.name, () => {
    for (const example of examples) {
      test(example.scenario, async ({page}) => {
        await open(page, place, example.before)
        await example.run(page)
        await settle(page)
        const {doc, labeled} = read(example.after, false, place.lone)
        expect(await page.evaluate(labels => window.editor.notation(labels), labeled)).toBe(write(doc, labeled))
      })
    }

    test("the address of a new link stands under its words", async ({page}) => {
      await open(page, place, "A closed subset of a {compact} space is compact.")
      const words = await page.evaluate(() => {
        const root = document.querySelector("#block-host")?.shadowRoot ?? document
        const {left, bottom} = root.getSelection().getRangeAt(0).getBoundingClientRect()
        return {left, bottom}
      })
      await page.keyboard.press("ControlOrMeta+k")
      await settle(page)
      const card = await page.locator(".link-card").boundingBox()
      expect(Math.abs(card.x - words.left)).toBeLessThan(2)
      expect(card.y - words.bottom).toBeGreaterThan(0)
      expect(card.y - words.bottom).toBeLessThan(12)
    })
  })
}
