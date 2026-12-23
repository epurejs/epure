# Brush curves on wet paper

Anna, 2026-12-22: the brush starts to mix only at the end, which is boring. The mix should depend on how much paint the brush still holds and on where the paper is under it: less at its center, more at its edge.

## Plan

- [ ] Anna tries the bench: `brush.html` on the pen dev server
- [ ] Anna tries wet paper on her phone
- [ ] Remove the tray rows of the curves and their settings from the code

## Decisions

- Wet paper takes the board's rule at the pen's resolution, with no steps (Anna): cells of 1 px, a rim of 1.5 px where the edge fades, a brush empty after 600 px. The tray rows of the curves are hidden, and their settings no longer apply.
- The board keeps its rule, to compare.
- Refused: trying the curves on the phone, too tiring (load, draw, load, draw). The bench is the place to try.
- Refused: the smudge (artifacts), and the paper's own curves. The brush starts from the board's rule, with few settings.
- Anna: a wide brush that looks like a marker is too clean.
- On wet paper, the drop takes the fill's place in the bar, and the fill goes to the brush options (Anna: she changes the drop all the time).

## To go on

- The bench: `pen/brush.html`, code `pen/src/playground/BrushBench.res`. Its default model is "board"; "Board pixels" and "Pen resolution" switch the resolution. "I like this" writes a line in `pen/tune.log`; "Last liked" loads the last line, and a new browser starts from it.
- The curves to remove: `Tune.model` and its `~model` argument on `Wet.dab` and `Wet.stroke`; the settings `brushShape`, `brushFill`, `brushPick` (`Ink.res`, `Pad.res`) and the tray rows (`TrayView.res`). They stay on the device, and undo replays a stroke with its own: a removal must keep old strokes readable.
