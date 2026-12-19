---
title: A thin frame around a selected drawing
tags: editor
order: 2
---

**Built (2026-12-15), not committed.** It goes in the release of the editor 0.2.0. The rule is in `editor/editor.css`, the choice in `editor/src/design/Atoms.feature`.

**Problem.** The bar on the left of a selected display was behind its content, so a white card cut it. Anna: "It always feels like a bug."

**Settled by Anna (2026-12-15).** A thin frame around the display, 6 px from its edge, in `--editor-accent` at 20%. Refused: a tint over the drawing, and no mark. The drawing is `editor/.maia/drawings/2026-12-15-selected-display.png`.
