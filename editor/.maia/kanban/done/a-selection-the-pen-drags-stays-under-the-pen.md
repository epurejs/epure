---
title: A selection the pen drags stays under the pen
tags: editor
order: 5
---

Eddy builds it.

- Fixture: `packages/editor/src/design/Selection.feature` (6 scenarios).
- While a pointer is down, the view writes no selection to the browser.
- It reads the selection once in each frame, and once at the lift.
- A key or an edit still writes the selection.
