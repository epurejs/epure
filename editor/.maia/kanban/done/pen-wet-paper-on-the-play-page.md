---
title: "Pen: wet paper on the play page"
tags: pen
order: 3
---

Eddy-wet built it.

- Fixture: `packages/pen/src/design/Wet.feature` (20 scenarios).
- The pen lays paint in cells of one pad unit, in tiles of 256 by 256, drawn under the ink with no smoothing.
- The brush has a load. The drop is empty (no refill, empties at once), half (refill at pen up) or full (never runs out).
- The brush and the live ink wait for the pen's first true pressure.
- The play page allows wet paper, keeps the paint and all its settings in the browser, and shows a version.
- Not now: the paint in the pen file, and a switch that turns strokes into paint.
