# Clean the pen and measure its memory

This card comes from the board of `finger/`, on 2026-12-29.

## Plan

- [ ] Remove the dead code of the old ring in `pen/src/domain/Tray.res` and its views: the `Choosing`, `Hexagons` and ring `Lining` phases, `centerAround`, `choices`, `optionChoices`, `dropChoices`, and some step helpers. Check first that nothing reaches them: the hexagons of the fixed colors are in use
- [ ] Remove the brush curves: `Tune.model` and its `~model` argument on `Wet.dab` and `Wet.stroke`, the settings `brushShape`, `brushFill` and `brushPick`, and their tray rows. Old strokes must stay readable
- [ ] Take the trace of the device out of the chat page and of the pad (`onTrace`): it is temporary
- [ ] Anna measures the memory on her iPhone: the budget of 100 tiles (`Pad.soakBudget`) comes from no measure
- [ ] Only if the drawings need more than about 100 tiles: the tiles out of view leave the GPU, and a zoom out uses smaller levels

## The page of the tiles, from `finger/`

The steps 4 and 5 below are the last step of the plan. Step 6, the paint in the pen file, is built.

Anna, 2026-12-23: draw with curves, Wet them, paint, draw more ink, Wet again, on a near infinite canvas. Wet turns the ink into pixels, in tiles; a zoom shows the pixels. The first part is built and committed. The proposal is on the editor docs page "Wet storage" (`editor/docs/content/pages/WET-STORAGE.md`).

### Decisions

- Steps 4 and 5 come only if the drawings need more than about 100 tiles (Anna, 2026-12-23).
- Pixels stay lossless (Anna, 2026-12-23): no lossy encoding.
- The chat image and the preview of the pen file are the screen at its pan and zoom when the person checks or saves (Anna, 2026-12-23). Refused: the first screen fixed at the first stroke.
- The whole canvas is paper (Anna, 2026-12-23): no wet page, no desk around it.
- Over the budget (Anna, 2026-12-23): wet what fits. A line in tiles already wet soaks for free; the others soak while the budget has room, the nearest the middle of the screen first; the rest stay ink, and a message says how many. Refused: a zone frame with a check and a cross.
- The pencil soaks too, after step 6 (Anna, 2026-12-23): its reason to keep strokes was the pen file with no paint.
- A tile: 256 by 256 pad units; its paint cells at one pad unit (RGBA16F, 512 KiB) and the picture of its ink at 3× (RGBA8, 2.25 MiB). Refused: cells at 3 for each pad unit, 9 times the memory for no gain on paint.
- The budget counts the tiles with a picture: 100 (`Pad.soakBudget`), 2.75 MiB each at 3×. The real value comes from the iPhone.
- The picture of a tile is at the screen's sharpness at zoom 1, 3 pixels for a pad unit at most, whatever the zoom of the switch (`Painter.rasters`). A switch at a zoom over 1 makes the ink a little softer.
- Refused (Anna, 2026-12-23): the debugging outlines of the tiles on the phone.

### To go on

- The soak: `Pad.soakedOf` (selection or all, then the budget), `Pad.tilesOfInk`, `Pad.pictured`, one raster for each tile with `~only` the soaked strokes; the message in `pad.notice` and `ScribbleView.Notice`; the eraser frees a tile it leaves bare (`Wet.dropsBare`).
- The recorder on `phone.html` keeps cases in `pen/cases`, with the page's settings.
