# Changelog

@epure/text.

- Unreleased
  - Add the task states doing `[/]` and cancelled `[-]`. `Doc.Task` and a numbered task's `box` hold a `check`, and not a boolean. A dash with or without a space may come before the box typed: `-[x] `.
  - Fix an empty nested item that goes one step up: it takes the form of the item before it there, so under `1. [x]` it is `2. [ ]`.
- 2026-12-15 **0.2.0**
  - Add nested lists: an item, a task and a numbered item have a step, in the model, the rows, the notation and a file. A file's nested list was one opaque block.
  - Add numbered tasks at a step: the reader takes two spaces under a numbered item as one step, a file writes three, and Enter on an empty nested numbered task puts it one step up.
  - Add headings of level four.
  - Add `Since`: the blocks that changed since an earlier section, by their content.
  - Add links from a typed `[words](address)` and from an address pasted over words.
  - Add `Html` and `Clipboard.pasteHtml`: a tree of html read into blocks and pasted as markdown.
  - Fix a paste of several lines in a block editor: a blank line adds no second space.
  - Fix a paragraph that a file read as text of the item or the title above, after the item or the title changed its form.
- 2026-12-03 **0.1.1**
  - Leave the design files out of the package: the features, their steps and the fixtures.
  - Leave the stale compiled `.res.mjs` files out of the package.
  - Add `llms.txt`, the guide of the package for LLMs.

- 2026-12-03 **0.1.0**
  - Add the first release: the types, the pure model, the notation, markdown in and out, and the storage port of a block editor over sections of markdown. It depends on nothing.
