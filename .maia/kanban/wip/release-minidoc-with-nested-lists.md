# Release minidoc with nested lists

## Plan

- [x] epure: the versions, the changelogs and the forced indent are committed
- [x] minidoc: the sheet, live 0.2.1 and cli 0.2.2 are committed (`8f31112`)
- [ ] `pnpm check` passes in minidoc: no result is written here
- [ ] The tree of `~/git/minidoc` is clean: its publish script needs it
- [ ] Anna logs in to npm on this machine
- [ ] Publish text 0.2.0, editor 0.2.0, live 0.2.1, then cli 0.2.2

## Settled by Anna (2026-12-15)

- minidoc loads the `editor.css` of `@epure/editor`. Refused: a copy of its rules in minidoc's own `editor.css`.
- The `editor.css` of epure forces the indent of a nested list, with `!important`. A template's margin on its lists made each step flat. A host sets the indent with `--editor-step`, `1.6em` by default. (Her answer came through the minidoc session.)
- blocks stays at 0.2.0. Refused: patches of text and editor, since cli 0.2.1 accepts them and its nested lists go flat.

## Known on 2026-12-29

- npm still has text 0.1.1, editor 0.1.2, live 0.2.0 and cli 0.2.1.
- `~/git/minidoc` has uncommitted work in `packages/core`, the docs and its kanban.
- The scenarios of the indent are in `editor/src/design/render/Style.yaml`.
- The three Callout scenarios that failed in the browser are fixed.

## Not for this release

The deploy of minidoc's docs fails: the CI does not find `@epure/text` and `@epure/editor`, which the workspace links to `../epure`.
