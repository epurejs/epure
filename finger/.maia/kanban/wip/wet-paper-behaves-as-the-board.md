# Wet paper behaves as the board

Anna, 2026-12-22: the board feels right, the paper does not. On the paper the finger feels dry: it picks up nothing and runs on empty. This card holds all the wet work; the earlier card "Wet paint as fast as ink on a phone" is done.

## Plan

- [x] 1. The brush keeps its load at the lift, as on the board, also with the drop "empty"
- [x] 4. A finger tap on paint fills the brush with that paint, as on the board, and lays no dot; on bare paper it lays its dot; the long press still loads or empties
- [x] Bug, GPU only: the pad hands the brush back in a wrapper, so `Wet.stroke` never knew the GPU held it: it sent the brush again at each piece, and the brush lost the paint it took from the paper; the lift read no brush back. Now the GPU's brush is the same when its values are (`Wet.same`). This made the phone feel dry.
- [x] Anna, 17:07: during a constant drag, the color button empties on the paper and not on the board. On the GPU, the brush that the pad holds during a stroke only spends its load; the GPU's brush takes paint from the paper. Now the buttons show a glimpse of the GPU's brush, read back with no wait (a buffer and a fence), and the rest reads it too
- [ ] Anna tries wet paper on her phone
- [ ] Anna checks my choice: the image of a dry drawing is the page, as the wet one
- [ ] Later, if Anna asks: 2. the page starts as white paint; 3. the brush at least as wide as the board's on the screen

## Brush curves

Moved to the card "Brush curves on wet paper".

## Why the paper and the board differ

The rules of a touch are the same (`Board.dab` and `Wet.dab`). Four things differ:

1. **The lift.** With the finger, the drop is "empty": at each lift, a brush that only picked up paint (load ≤ 0.12) is emptied, color and all (`Pad.drops`). Each stroke starts dry. The board keeps the load at the lift.
2. **White is not paint.** A bare cell holds nothing (amount 0). An empty brush lays nothing on it and cannot pull white into a color.
3. **The size of the brush.** On the paper, the brush is the line: width 6 on the phone, a radius of 3 px. On the board, a radius of 10 board px, about 13 px on the phone.
4. **The tap.** On the board, a tap fills the brush with the paint under the tip. On the paper, a finger tap lays a dot and picks nothing.

The resolution is not the cause: the costs and the pickups go by touch, not by cell.

## Not chosen yet

- 2. The page starts as white paint: its cells hold the paper color, amount 1, and the eraser lays it back. Cost: about 8 tiles, 4 MB on the GPU, for a phone page. No blur.
- 3. On wet paper, the brush is at least as wide as the board's brush on the screen; the line dial makes it wider.

## Decisions that count

- The paper takes the board's rule (Anna, 2026-12-22): a full brush covers, a brush with less paint mixes; a cell is one layer of paint with its amount. Refused: a touch that laid at most 70% over paint, so the paint under it showed through as layers.
- Mixing modes: a long press on wet paper opens a grid of ten modes, with math signs; the drop shows the sign of the mode. Each touch mixes the cell toward what the mode makes of the paint and of the cell before the stroke: over, multiply, add, subtract, lighten, darken, difference, pigment, hue, grain. Refused: the live second layer and the modes of the edges (bleed, fractal, film, glow, arctan), too slow. Not built: the well keeps the mode.
- A finger's long press on wet paper or on the board: under 30% of paint it fills the brush, over 70% it empties it at the same speed, between it does nothing (Anna, 2026-12-22; the brush at the start of the rest decides, `Board.restOf`). It starts after 330 ms and takes 1000 ms (Anna: 180 and 400 ms, then 600 ms, were too fast).
- The help of "Paint in the brush": full never runs out, half fills again at each lift, empty does not fill again.
- Wet paint mixes on the GPU (`pen/src/view/WetGpu.res`). `Wet` keeps its rules on the CPU, and the scenarios run them. Without `EXT_color_buffer_float`, the paper stays on the CPU.
- The width keeps no limit on wet paper, and its preview neither.
- With `finger`, the page is the first screen, fixed at the first stroke. The switch to wet drops the ink out of it, and shows its progress around the wet option.
- One stroke covers at most its opacity over the paint it had before (Anna, 2026-12-21: a tap must look like the preview). `Wet.stroke` takes `before`, the tiles before the whole stroke.

## To go on

- `pen/wet.html` compares the cells of the CPU and the GPU, and their times.
- The lift still reads the brush back with a wait (`Wet.settled`): later, if it shows a hitch.
