---
title: Release minidoc with nested lists
tags: release, minidoc, editor
order: -2
wip: release-minidoc-with-nested-lists.md
---

**Intention.** minidoc gets the nested lists and the `editor.css` fix. Asked by Anna on 2026-12-15.

**Settled by Anna (2026-12-15).**
- minidoc loads the `editor.css` of `@epure/editor`. Refused: a copy of its rules in minidoc's own `editor.css`.
- The `editor.css` of epure forces the indent of a nested list, with `!important`. A template's margin on its lists made each step flat. A host sets the indent with `--editor-step`, `1.6em` by default. (Her answer came through the minidoc session.)
- text 0.2.0, editor 0.2.0, live 0.2.1 (its peers change), cli 0.2.2. blocks stays at 0.2.0. Refused: patches of text and editor, since cli 0.2.1 accepts them and its nested lists go flat.

**Status.**
- epure: the versions, the changelogs and the forced indent are committed. The scenarios are in `editor/src/design/render/Style.yaml`. The unit tests and the style tests of the editor pass.
- minidoc: the minidoc session (`minidoc-9a`) builds the sheet, live and cli. Its `pnpm check` is awaited.

**Order.** The minidoc session is ready. Then Anna asks for the commits. Then text, editor, live, cli go to npm.

**Before the publication.**
- npm is not logged in on this machine.
- `~/git/minidoc` has uncommitted work (`CONTRIBUTING.md`, `SESSION.md` removed), and its publish script needs a clean tree.

**Found, not for this release.**
- 3 browser tests of the editor fail, in "Callout": the dev page does not declare the key `tikz` of the fixture. The tests of the model pass.
- The deploy of minidoc's docs fails: the CI does not find `@epure/text` and `@epure/editor`, which the workspace links to `../epure`.
