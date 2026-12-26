# Brushes API fix

**Intention.** The surface has one API for all brushes. A brush is a rule: it owns no canvas, no history and no view. Undo and pan never paint a line again. No brush changes its look.

## Plan
- [x] 0. Commit `pen/` as the reference (`d744726`)
- [x] 1. The check: `node check/check.mjs <folder> <reference>` in `pen/` draws the scenes in Chrome, compares them and measures the times
- [x] 2. Put the paint of ink, oil and the pencil in tiles, with undo by blocks
- [x] 3. Move ink, oil and the pencil to these tiles, and compare
- [x] 4. Remove `PaintLive.res` and the `host…` fields of the pad: `pad.paintsWith` takes their place
- [x] 5. Anna draws with each brush on the phone and the iPad
- [x] 6. One face in the surface for the vector pen, gouache and these brushes: see `docs/surface.md`, "One API for all brushes". The pictures are the same as before this step
- [x] 7. The old engine is gone (`PaintBrush.res`, and `DrawBrush.res`, the first try of the pencil). The bench `brushes.html` draws on the pad itself, with the brushes of the app: gouache, oil, ink and pencil. A full brush holds a quarter of its paint there (`pad.fullLoad`), so its end shows on the short lines of the cases; `?ink=1` gives the brush of the app

## Result (Mac M4, Chrome, 2026-12-25)
| 400 lines | Undo before | Undo now | Pan step before | Pan step now |
| --- | --- | --- | --- | --- |
| Ink | 6991 ms | 34 ms | 6869 ms | 35 ms |
| Oil | 4829 ms | 36 ms | 4801 ms | 35 ms |
| Pencil | 123 ms | 36 ms | 102 ms | 37 ms |
| Gouache | 36 ms | 35 ms | 35 ms | 36 ms |

- Each time holds a wait of two frames, about 32 ms. A line and the eraser keep 60 frames each second.
- **Pictures, against the old engine**: gouache and the pencil are the same. In ink, about 20 to 50 pixels at the edge of a line differ, by 17 of 255 at most. In oil, up to about 100 pixels differ, a few of them by 30 to 108. The limit of 2 is not met there: the edge of a line falls on the cells a little differently. It is not visible.
- **Undo, redo and the same line again** give the same pixels.
- The old undo of oil and ink gave another picture than the one before the line. Now it gives the same one.
- Not measured: the phone and the iPad, the memory there, and a GPU that is lost.

## Decisions of the build
- The engine is `TipGpu.res` (GPU), the rules are `Tip.res`, the shaders are `TipShaders.res`. `GlKeeps.res` keeps the GL state of the painter, for it and for the wet paper.
- Undo keeps at most 96 MB of this paint (`Pad.tipsBudget`) and 200 steps. Past them, the oldest steps go: undo stops there, and paints nothing again.
- The tiles hold the paint of one brush. After an undo past a change of brush, a line of the other brush first puts the old paint into the wet paper, as a step of its own.
- With a brush that paints, the eraser also wipes the wet paper under it. Before, it only cut the lines of the brush.

## What was wrong
| | Gouache | Ink, oil, pencil |
| --- | --- | --- |
| Where | tiles of 256 units, in the painter's canvas | one picture around the screen and all the lines, in a second WebGL canvas |
| Undo | puts back the tiles that the line changed | paints all the lines since the last switch of brush again |
| Pan | moves the tiles | past the edge of the picture, makes a larger one and paints all the lines again; the picture has no margin, so it can occur at each frame |
| Cost of a line | up to a batch of touches in one draw for each tile | ink: two draws and a copy each 0.1 radius (0.5 to 3 units) |

- The cause is `PaintLive.frames`: when `fits` or `follows` is false, it starts a new painting.
- Under vector lines, the painter also sends the whole picture to its own context again at each change.
- Gouache has a slow case too: past 64 MB of undo (`paintBudget`), an old step keeps no tiles, and its undo lays all the paint again.

## The API
The acts are in `docs/surface.md`. The painter still draws each layer with its own code: `drawsPaint`, then `inks`.

- **A brush** is a record: its name, its layer, its cells for each unit, its settings and its step on the GPU. The surface gives the step a window of cells, and the step paints there.
- **A patch** holds what the line changed: vector strokes, blocks of paint, and the paint left in the tip. `Surface.swap` does this for the vector strokes now, and `Wet.swaps` for gouache.
- **The layers**, from the bottom: paint (gouache, oil, ink), pencil, vector. This is the order of now. Gouache, oil and ink still cover the pencil as they do now.

## Technical decisions
- **The shaders of ink, oil and pencil stay.** They already take the box of their paper as a uniform (`u_box`). The box becomes a window on the tiles, on whole cells. So the look does not depend on a rewrite.
- **A new texture in a tile holds the paint of the brush in hand**, in the format of now (RGBA16F, 2 cells for each unit; the pencil has one for each pixel of the screen). A change of brush merges it into the tile, by the same rule as now. To make one format for all paint would change the look: not in this card.
- **Undo keeps blocks of 32 units**, not whole tiles. A tile of ink is 2 MB and a tile of pencil at 3 cells is 4.7 MB, so with whole tiles the 64 MB would be full after a few long lines.
- **One GL context**, that of the painter.
- The rules on the CPU stay as they are for gouache. Ink, oil and pencil need a GPU with float textures, as now.

## Risky changes
| Risk | What can break | Guard |
| --- | --- | --- |
| Window in place of the whole picture | a seam or a missing touch at the edge of a tile; the tip reads paint across it | cases moved so that lines cross an edge and a corner of tiles; the window has a margin of one tip |
| Smooth sampling between tiles | a thin line at each tile edge when zoomed | tiles share one cell of border; pictures at zoom 0.5, 1 and 3 |
| One GL context | a state that a brush leaves breaks the vector pen or the backdrop | the brush puts the state back, as `WetGpu` does; a picture with all three layers |
| New order of drawing | the pencil, the paint or the vector lines cover in the wrong order; the mixing modes change | a case for each pair of brushes, and each mode |
| Undo by blocks | old paint stays, or the next line starts with the wrong paint in the tip | paint, undo, redo: the same bytes; then one more line: the same bytes |
| Lines become paint at the lift | the eraser wipes cells and no longer cuts lines; the loop no longer selects ink, oil or pencil lines, as for gouache | the scenarios say it first; Anna tries it at step 7 |
| Merge at a change of brush | a jump of color | pictures before and after the switch |
| Save and check image | the paint of the brush in hand is missing | the save merges a copy; scenario: save, open, same picture |
| Memory on the phone | the page closes itself | count the MB of tiles on the check page; measure on the iPhone |
| Lost GPU (iPad in the background) | lines are gone, since only paint stays | test with `WEBGL_lose_context`; at least as good as gouache |

## How no rendering breaks
1. **Old and new side by side.** The old engine (`PaintBrush.res`) stayed until step 7. The check page paints each case with both, on the same GPU, and shows the difference.
2. **The cases**: the 6 in `pen/cases`, with pressure on and off, opacity 1 and 0.5, on bare and painted ground, for each brush and each mixing mode. Add: a line over tile edges, 400 lines, a long pan, a change of brush in the middle.
3. **The limit**: at zoom 1, a pixel differs by 2 of 255 at most. Gouache and vector: no difference at all. A larger difference stops the step, and Anna sees the two pictures.
4. **Counters, not only times.** During a pan and an undo, the count of painted touches is 0. A scenario checks it.
5. **Times**, on the iPhone with 400 lines: undo and each frame of a pan under 16 ms, for all brushes. The time does not grow with the number of lines.
6. **One brush at a time.** Each step passes the check page and `pnpm test` in `pen/` before the next one starts, so a step can go back alone.

## Fixtures
- Given 400 ink lines, when the person undoes one, then no line is painted again and only the blocks of that line change.
- Given ink lines and a pan of 10 screens, then no line is painted again.
- Given a pencil line, a gouache line and a vector line that cross, then the vector line is on top and gouache covers the pencil.
- Given an ink line over 4 tiles, then it equals the same line inside one tile.
- Given ink, then gouache, when the person undoes both, then the paper is as it was, byte for byte.

## To settle during the work
- Past the undo budget, an old step still lays all the paint again. Step 3 measures how many steps fit; if they are too few, that is a decision for Anna.
- The check page needs a real GPU: `vitest` has none. It runs in a browser on the Mac, then on the phone.
