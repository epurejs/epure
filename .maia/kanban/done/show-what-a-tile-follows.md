---
title: Show what a tile follows
tags: anna
order: -10
wip: show-what-a-tile-follows.md
---

**Intention.** A person sees which item their text follows, with no boxes on the page. During a drag, they see where the text goes before they lift the finger.

**Built and committed (2026-12-07).** `pad.links` is `Never`, `Selected` (the default) or `Always`. The rules are on the Surface page, "The API". The scenarios are in `Tiles.feature` and `Follow.feature`. The croquis has a row "links".

**Measured.** A move of the finger computes the lines again: 1 ms for 40 selected strokes of 2000, and 10 ms for 400.

**To check by Anna.** The lines on the iPad: a loop, a drag, "always".
