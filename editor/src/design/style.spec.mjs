// The looks of `editor.css`, on a page with no other style than the margin
// the grips stand in. `host` is the style of a host, put before the
// package's, `since` an earlier section, and `looks` the computed style of each element after the acts.

import {readFileSync} from "node:fs"
import {expect, test} from "@playwright/test"
import {parse} from "yaml"

const read = name => readFileSync(new URL(name, import.meta.url), "utf8")
const settle = page => page.evaluate(() => new Promise(done => setTimeout(done, 40)))

// `column 1` is the first cell of the header, `row 1` the first row under
// it, and any other name the id of a block.
const placed = (page, name) => {
  const [, kind, at] = /^(?:(row|column) )?(.+)$/.exec(name)
  if (kind === "column") return page.locator(".editor th").nth(Number(at) - 1)
  if (kind === "row") return page.locator(".editor tr").nth(Number(at)).locator("td").first()
  return page.locator(`#block-${at}`)
}

const middle = async locator => {
  const {x, y, width, height} = await locator.boundingBox()
  return [x + width / 2, y + height / 2]
}

const acts = {
  hover: (page, name) => placed(page, name).hover(),
  menu: async (page, name) => {
    await placed(page, name).hover()
    await page.locator(".editor__grip").click()
  },
  click: (page, id) => page.locator(`[data-ref="${id}"]`).click(),
  edit: page => page.locator(".editor__edit").click(),
  link: page => page.keyboard.press("ControlOrMeta+k"),
  // The pointer stays down.
  drag: async (page, argument) => {
    const [, id, side, target] = /^(\w+), (above|below) (\w+)$/.exec(argument)
    await placed(page, id).hover()
    await page.mouse.move(...(await middle(page.locator(".editor__grip"))))
    await page.mouse.down()
    const {x, y, height} = await placed(page, target).boundingBox()
    await page.mouse.move(x + 20, side === "above" ? y + 2 : y + height - 2, {steps: 4})
  },
}

const fixture = parse(read("render/Style.yaml"))
test.describe(`${fixture.feature}, on a bare page`, () => {
  for (const example of fixture.examples) {
    test(example.scenario, async ({page}) => {
      await page.goto("/?bare", {waitUntil: "domcontentloaded"})
      await page.waitForSelector("#block-a", {state: "attached"})
      await page.evaluate(css => {
        const sheet = document.createElement("style")
        sheet.textContent = css
        document.head.prepend(sheet)
      }, `body { margin: 4rem; }\n${example.host ?? ""}`)
      await page.locator(".editor").focus()
      const atoms = Object.fromEntries(
        Object.entries(example.atoms ?? {}).map(([id, atom]) => [id, {placement: {}, ...atom}]),
      )
      await page.evaluate(([source, atoms]) => window.editor.load(source, atoms, null), [example.before, atoms])
      if (example.since !== undefined) await page.evaluate(source => window.editor.since(source), example.since)
      await settle(page)
      for (const act of [example.when ?? []].flat()) {
        const [, name, argument] = /^(\w+)(?:\((.*)\))?$/.exec(act)
        await acts[name](page, argument)
        await settle(page)
      }
      for (const [named, looks] of Object.entries(example.looks)) {
        const [selector, part] = named.split("::")
        const found = await page.locator(selector).first().evaluate(
          (element, [names, part]) =>
            Object.fromEntries(names.map(name => [name, getComputedStyle(element, part).getPropertyValue(name)])),
          [Object.keys(looks), part && `::${part}`],
        )
        expect(found, named).toEqual(looks)
      }
    })
  }
})

// The frame only holds the place of the parts.
test("each part that the view adds has a rule in the stylesheet", () => {
  const view = read("../view/View.res") + read("../view/Browser.res")
  const parts = new Set(view.match(/\beditor__[a-z]+(?:-[a-z]+)*(?:--[a-z]+)?/g))
  parts.delete("editor__frame")
  const css = read("../../editor.css")
  expect([...parts].filter(part => !new RegExp(`\\.${part}(?![\\w-])`).test(css))).toEqual([])
})
