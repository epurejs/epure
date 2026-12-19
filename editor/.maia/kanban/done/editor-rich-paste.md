---
title: "Editor: rich paste"
tags: editor, docs
order: 1
---

Built on 2026-12-18. A paste from another app reads its `text/html` as markdown, then pastes that markdown as `pasteText` does.

- Fixtures: `text/src/design/operations/html.yaml` (27 scenarios, in the model and in Chromium) and `editor/src/design/Paste.feature` (4 scenarios, the view). The cards are on the Operations page, section Rich paste, with the html and the `plain` beside it.
- `Html.res` in `@epure/text` reads a tree (text or element) into blocks. `Clipboard.pasteHtml` writes them as markdown with the port's writer, which escapes the markers.
- The view parses with `DOMParser`. The text steps parse with jsdom, a dev dependency of `@epure/text`.
- The html wins only when it holds a mark or a form; else `text/plain` wins. Into a code block `text/plain` pastes.
- A copy of the editor wraps its html in a `div` marked `data-epure`; a paste that finds it reads `text/plain`.
- A `<blockquote>` gives a `::: quote` callout. Images, colors, fonts, sizes, classes, scripts and strike go away.
- Fixed on the way: a blank line pasted in a block editor added a second space.
- Known: the trailing space of a pasted fragment goes away, as with plain text, and the caret stays inside a mark that ends the paste.

**Later**
- Math: a KaTeX or MathML annotation gives `{{latex …}}`.
- Word lists (`mso-list`).
