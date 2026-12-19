---
title: "Editor: a default stylesheet for the operations"
tags: editor, docs
order: 2
---

Built on 2026-12-15. A host that did not style the parts of the editor got a drag with no feedback (seen in vs/admin).

- `@epure/editor/editor.css`, in `@layer epure.editor`: a host rule in no layer wins over it. Import it once.
- It holds the gutter, the grips, the edit button, the line, the ghost, the carried block, the menus, the box, the pane, the link card, the selection, the image placement and the indent of nested lists. No fonts and no colors of prose.
- The ghost shows three lines at most, as they wrap.
- Two variables: `--editor-accent` and `--editor-surface`.
- In development, an editor with no stylesheet warns once.
- The docs site, the dev page and vs/admin load it.
- Fixtures: `src/design/render/Style.yaml` (20 scenarios, browser) and `src/design/Style.feature` (5 scenarios, the warning).

Known: a host that sets the margins of `ul` loses the indent of nested lists, and indents `[data-depth]` itself. The docs site and vs/admin do.
