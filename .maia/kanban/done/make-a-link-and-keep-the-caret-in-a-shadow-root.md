---
title: Make a link, and keep the caret in a shadow root
tags: anna, editor
order: 6
---

**Built (2026-12-15).** The decisions are in `editor/SESSION.md` of commit `522ed91`.

- The caret stays in a shadow root. `caret.spec.mjs` types letter by letter in a section, in a block editor, and in a block editor inside a shadow root.
- Three ways to make a link: Cmd+K on a selection, an address pasted over a selection, and a typed `[compactness](/compactness)`.

**To check by Anna.** Cmd+K in maia, and the caret in a card of maia: not tested there.
