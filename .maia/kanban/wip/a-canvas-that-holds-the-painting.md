# A canvas that holds the painting

Anna, 2026-12-29: "Add an option to have a canvas (used a region when saving preview). The canvas is shown as a thin limit while painting. No painting goes out of the canvas."

## Decisions

- The app gives the canvas, before the drawing starts: `Pen.make(~canvas={width: 300., height: 400.})`. The pen has no button for it (Anna).
- The choice of the canvas and the defaults of the tray live in pen.midasum.com, the project `pen` (Anna). So the chat of the playground has no choice.
- At a save, the pen asks for no region: the canvas is the preview. The file keeps it.
- The canvas turns with the paper. It is saved straight, or on its side after a large turn, to the nearest quarter turn (Anna, 2026-12-29). Refused: the canvas saved at its free angle, with four empty corners. A drawing with no canvas keeps its free angle.
- The drawing starts with the whole canvas in view, at the first zoom of the pen at most.
- A smudge that comes back in from outside reads the nearest cell inside, so it brings no bare paper.
- Refused: a button in the paper options with the region tool. The choice comes once, and paint could then lie outside.

## To go on

- `Canvas.feature` holds the scenarios. `node check/canvas.mjs <folder>` in `pen/` looks at the pixels of each brush in Chrome, at 0° and at 30°.
- The painter lays the paper again around the canvas (`Painter.coversAround`). With pages, the guides show only in the canvas.
- A vector line keeps its points out of the canvas. An export to SVG or PDF still draws them.
- A brush spends its paint out of the canvas too.

## Plan

- [x] Settle that the host gives the canvas
- [x] The scenarios
- [x] The clip of the lines, on a turned paper too
- [x] The paint, the soak and the smudge
- [x] The limit, and the first view
- [x] The file, the save, the preview and the viewer
- [x] Tests, lea and the pack
- [ ] Anna tries a canvas in pen.midasum.com
