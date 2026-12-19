---
title: "Editor: run the Mark and Footnote cards"
tags: editor, docs
order: 2
---

`src/design/render/Mark.yaml` (15 scenarios) and `Footnote.yaml` (9) were agreed on 2026-11-29. They have no runner.

- Run them as `render.spec.mjs` runs `Heading.yaml` and `Nest.yaml`.
- Draw them as cards on the Operations page.
- Then `Mark.feature`, `Footnote.feature` and their steps go away.

The design, and the list of the other `.feature` files that can move to YAML, are in `editor/SESSION.md` of commit `522ed91`.
