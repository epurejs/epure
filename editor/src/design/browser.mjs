// What the browser suites share.

import {read} from "@epure/text/src/domain/feature/Notation.mjs"

// Sets the DOM selection inside one block from plain-text offsets. An atom
// counts as its reference, an offset at its edge is the position beside
// it, and a zero-width space counts as nothing. On the page of block
// editors, each editor is its own block, and block `a` is the first editor,
// `b` the second. Inside a shadow root, the editors and their selection are
// the root's.
export const select = ({id, from, to, lone, shadow}) => {
  const scope = shadow ? document.querySelector("#block-host").shadowRoot : document
  const block = lone
    ? [...scope.querySelectorAll("[data-editor]")][id.charCodeAt(0) - 97]
    : scope.querySelector(`#block-${id}`)
  const zwsp = "\u200b"
  const units = []
  const walk = node => {
    if (node.nodeType === 3) units.push({node, length: node.nodeValue.replaceAll(zwsp, "").length})
    else if (node.dataset && node.dataset.atom !== undefined) units.push({node, length: node.dataset.atom.length, atom: true})
    else [...node.childNodes].forEach(walk)
  }
  walk(block)
  const rawIndex = (node, count) => {
    let index = 0
    let seen = 0
    while (seen < count && index < node.nodeValue.length) {
      if (node.nodeValue[index] !== zwsp) seen++
      index++
    }
    return index
  }
  const beside = (atom, after) => {
    const sibling = after ? atom.nextSibling : atom.previousSibling
    if (sibling && sibling.nodeType === 3) return [sibling, after ? 0 : sibling.nodeValue.length]
    return [atom.parentNode, [...atom.parentNode.childNodes].indexOf(atom) + (after ? 1 : 0)]
  }
  const at = offset => {
    let before = 0
    for (const unit of units) {
      if (unit.atom) {
        if (offset <= before) return beside(unit.node, false)
        if (offset <= before + unit.length) return beside(unit.node, true)
      } else if (before + unit.length >= offset) return [unit.node, rawIndex(unit.node, offset - before)]
      before += unit.length
    }
    const last = units.at(-1)
    if (!last) return [block, 0]
    return last.atom ? beside(last.node, true) : [last.node, last.node.nodeValue.length]
  }
  const [a, ao] = at(from)
  const [f, fo] = at(to)
  scope.getSelection().setBaseAndExtent(a, ao, f, fo)
}

// Selects the range of `before`, inside one block editor. The page of block
// editors gives a loaded document a caret alone.
export async function hold(page, before, where) {
  const {anchor, focus} = read(before, false, true).doc.selection ?? {}
  if (!anchor || anchor.block !== focus.block || anchor.offset === focus.offset) return
  await page.evaluate(select, {id: focus.block, from: anchor.offset, to: focus.offset, ...where})
  await page.evaluate(() => new Promise(done => setTimeout(done, 25)))
}
