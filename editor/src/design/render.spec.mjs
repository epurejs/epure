// The render fixtures of headings and nested lists, on the dev page: each
// page is a markdown file, and `draws` the elements that show it. Chrome's
// own attributes and wrappers are left out.

import {readFileSync} from "node:fs"
import {expect, test} from "@playwright/test"
import {parse} from "yaml"
import {write} from "@epure/text/src/domain/feature/Notation.mjs"
import {read as readPage} from "@epure/text/src/domain/feature/Page.mjs"
import {read as readRows} from "@epure/text/src/domain/feature/Storage.mjs"

const drawn = () => {
  const shown = node => {
    if (node.nodeType === 3) return node.nodeValue.replaceAll("​", "")
    const tag = node.localName
    const inner = [...node.childNodes].map(shown).join("")
    if (!/^(h\d|ul|ol|li|p)$/.test(tag) && !node.classList.contains("task__box")) return inner
    const held = ["class", "data-depth", "start"]
      .filter(name => node.hasAttribute(name))
      .map(name => ` ${name}="${node.getAttribute(name)}"`)
    return `<${tag}${held.join("")}>${inner}</${tag}>`
  }
  return [...document.querySelector(".editor").children].map(shown)
}

for (const name of ["Heading", "Nest"]) {
  const fixture = parse(readFileSync(new URL(`render/${name}.yaml`, import.meta.url), "utf8"))
  test.describe(`${fixture.feature}, drawn`, () => {
    for (const example of fixture.examples) {
      test(example.scenario, async ({page}) => {
        await page.goto("/", {waitUntil: "domcontentloaded"})
        await page.waitForSelector("#block-a", {state: "attached"})
        const source = write(readRows(readPage(example.page).section), false)
        await page.evaluate(source => window.editor.load(source, {}, null), source)
        await expect.poll(() => page.evaluate(drawn)).toEqual(example.draws)
      })
    }
  })
}
