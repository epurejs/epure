// The caret in the box of a task. Left arrow at the start of the text enters
// it, and its keys set the state. The model has no box caret, so these
// scenarios run here and not in the model's fixtures.

import {expect, test} from "@playwright/test"
import {read, write} from "@epure/text/src/domain/feature/Notation.mjs"

const settle = page => page.evaluate(() => new Promise(done => setTimeout(done, 40)))

const examples = [
  {
    scenario: "x in the box makes the task done",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", "x"],
    after: "- [x] |Prove it.",
  },
  {
    scenario: "slash makes it doing, minus cancelled, and o opens it again",
    before: "- [x] |Prove it.",
    keys: ["ArrowLeft", "/", "-", "o"],
    after: "- [ ] |Prove it.",
  },
  {
    scenario: "space cycles open, doing, done, and open again",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", " ", " "],
    after: "- [x] |Prove it.",
  },
  {
    scenario: "enter in the box toggles open and done",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", "Enter", "Enter", "Enter"],
    after: "- [x] |Prove it.",
  },
  {
    scenario: "tab leaves the box, and a letter is then text",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", "Tab", "x"],
    after: "- [ ] x|Prove it.",
  },
  {
    scenario: "right arrow leaves the box and keeps the caret",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", "ArrowRight", "x"],
    after: "- [ ] x|Prove it.",
  },
  {
    scenario: "left arrow in the middle of a task moves the caret and not into the box",
    before: "- [ ] P|rove it.",
    keys: ["ArrowLeft", "x"],
    after: "- [ ] x|Prove it.",
  },
  {
    scenario: "a numbered task keeps its number",
    before: "1. [ ] |Prove it.",
    keys: ["ArrowLeft", "x"],
    after: "1. [x] |Prove it.",
  },
  {
    scenario: "backspace in the box of an empty task removes the box and keeps an item",
    before: "- [ ] |",
    keys: ["ArrowLeft", "Backspace"],
    after: "- |",
  },
  {
    scenario: "backspace in the box removes it and keeps the text",
    before: "- [x] |Prove it.",
    keys: ["ArrowLeft", "Backspace"],
    after: "- |Prove it.",
  },
  {
    scenario: "delete in the box removes it and keeps the text",
    before: "- [ ] |Prove it.",
    keys: ["ArrowLeft", "Delete"],
    after: "- |Prove it.",
  },
  {
    scenario: "backspace in the box of a numbered task keeps the number",
    before: "1. [ ] |Prove it.",
    keys: ["ArrowLeft", "Backspace"],
    after: "1. |Prove it.",
  },
  {
    scenario: "backspace in the box of a nested task keeps its step",
    before: "- [ ] Open sets\n  - [ ] |Prove it.",
    keys: ["ArrowLeft", "Backspace"],
    after: "- [ ] Open sets\n  - |Prove it.",
  },
  {
    scenario: "backspace in the box of a task just made removes the box",
    before: "|",
    keys: ["[", "]", " ", "ArrowLeft", "Backspace"],
    after: "- |",
  },
  {
    scenario: "left arrow in the box enters the number that starts the list, and a new number replaces it",
    before: "1. [ ] |",
    keys: ["ArrowLeft", "ArrowLeft", "Backspace", "2", ".", "x"],
    after: "2. [ ] x|",
  },
  {
    scenario: "a digit in the number replaces it without a delete",
    before: "1. [x] |Prove it.",
    keys: ["ArrowLeft", "ArrowLeft", "1", "2", "."],
    after: "12. [x] |Prove it.",
  },
  {
    scenario: "a new first number counts on in the tasks under it",
    before: "1. [ ] |Prove it.\n2. [ ] Draw it.",
    keys: ["ArrowLeft", "ArrowLeft", "4", "."],
    after: "4. [ ] |Prove it.\n5. [ ] Draw it.",
  },
  {
    scenario: "an empty number leaves the number as it was",
    before: "3. [ ] |Prove it.",
    keys: ["ArrowLeft", "ArrowLeft", "Backspace", "Tab"],
    after: "3. [ ] |Prove it.",
  },
  {
    scenario: "right arrow goes from the number to the box",
    before: "1. [ ] |Prove it.",
    keys: ["ArrowLeft", "ArrowLeft", "ArrowRight", "x"],
    after: "1. [x] |Prove it.",
  },
  {
    scenario: "left arrow in the box of a task under the first goes to the end of the task above",
    before: "1. [ ] Draw it.\n2. [ ] |Prove it.",
    keys: ["ArrowLeft", "ArrowLeft"],
    after: "1. [ ] Draw it.|\n2. [ ] Prove it.",
  },
]

for (const example of examples) {
  test(example.scenario, async ({page}) => {
    await page.goto("/", {waitUntil: "domcontentloaded"})
    await page.waitForSelector(".editor", {state: "attached"})
    await page.locator(".editor").first().focus()
    await page.evaluate(source => window.editor.load(source, {}, null), example.before)
    await settle(page)
    for (const key of example.keys) {
      await page.keyboard.press(key)
      await settle(page)
    }
    const {doc, labeled} = read(example.after, false, false)
    expect(await page.evaluate(labels => window.editor.notation(labels), labeled)).toBe(write(doc, labeled))
  })
}

test("a click in another task leaves the number", async ({page}) => {
  await page.goto("/", {waitUntil: "domcontentloaded"})
  await page.waitForSelector(".editor", {state: "attached"})
  await page.locator(".editor").first().focus()
  await page.evaluate(source => window.editor.load(source, {}, null), "1. [ ] |Prove it.\n2. [ ] Draw it.")
  await settle(page)
  await page.keyboard.press("ArrowLeft")
  await page.keyboard.press("ArrowLeft")
  await page.keyboard.press("7")
  await expect(page.locator(".task__number")).toHaveText("7")
  await page.locator(".editor li").nth(1).click()
  await expect(page.locator(".task__number")).toHaveCount(0)
  await expect(page.locator(".editor ol").first()).toHaveAttribute("start", "7")
})

test("a cancelled task is struck through and half opaque without a host style", async ({page}) => {
  await page.goto("/", {waitUntil: "domcontentloaded"})
  await page.waitForSelector(".editor", {state: "attached"})
  await page.evaluate(source => window.editor.load(source, {}, null), "- [-] |Prove it.")
  await settle(page)
  const look = await page.locator("li.task--cancelled").evaluate(li => {
    const style = getComputedStyle(li)
    return {line: style.textDecorationLine, opacity: style.opacity}
  })
  expect(look).toEqual({line: "line-through", opacity: "0.5"})
})
