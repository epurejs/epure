---
title: Show the blocks that changed since an earlier text
tags: anna, editor, minidoc
order: 4
---

**Built and committed (2026-12-15).** It is in epure (`text/`, `editor/`) and in `~/git/minidoc`. The rules are in `editor/src/design/Changed.feature`, and the minidoc part on its page "minidoc live".

**What it does.** A host gives an earlier text: `since` of `MarkdownField` and `Markdown`, or `state.since` for a section. Each block that the earlier text does not hold has the class `editor__changed`. In `minidoc live`, the earlier text is the last commit.

**Settled by Anna (2026-12-15).**
- The rules: a moved or a deleted block has no mark, and the marks follow the typing.
- The default look is a green bar at the right of the block. `--editor-changed` sets its color, `#2da44e66` by default. Refused: the tint on every block, "way too invasive" (tried on 2026-12-15).
- A row of a table has its bar at the right edge of the table. This replaces the tint on a row: "all green is not okay". Refused: a dot in the changed cell, a colored line under the row, a bar in the margin. The drawing is `editor/.maia/drawings/2026-12-15-changed-table.png`. Built in `editor.css` and committed. It goes in the release of the editor 0.2.0.
- minidoc shows the marks only while the page is edited. The pen hides them.
- A drawing that reads a file is marked when that file changed. The mark is on the whole drawing.

**Changed at the build.**
- The blocks compare by their content, not by their ids: `Since` in `text/`. It needs no match of ids, and a block that moved has no mark.
- The number of an item does not count: a new first item does not mark the items under it.
- A file that git ignores has no mark, since it is never committed.
- minidoc does not load the `editor.css` of the editor. It has its own copy of the rule.

**For a release.** minidoc needs the next `@epure/text` and `@epure/editor`: publish them first, then raise the two versions in `packages/core/package.json`.
