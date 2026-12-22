# Wet paint as fast as ink on a phone

## Plan

- [x] Bug, wet paper only: a dot was narrower than the preview of the width. The wet brush ignored the gravity's tilt; it takes it now
- [x] Wet paper: the color and line buttons show the brush's color, after a rest loads it and after a mix on the paper
- [ ] Anna tries both on the phone
- [ ] Anna checks my choice: the image of a dry drawing is the page, as the wet one
- [x] Opacity on wet paper: one stroke covers at most its opacity, so a tap looks like the width preview (CPU and GPU)

## Decisions that count

- Wet paint mixes on the GPU (`pen/src/view/WetGpu.res`). `Wet` keeps its rules on the CPU, and the scenarios run them; the view gives the engine (`paper.engine`). Without `EXT_color_buffer_float`, the paper stays on the CPU.
- The width keeps no limit on wet paper, and its preview neither.
- Pan and zoom go anywhere; the home button brings the page back.
- With `finger`, the page is the first screen, fixed at the first stroke, and it shows on dry paper too. The pen draws out of it, and the switch to wet drops that ink.
- The switch to wet shows its progress: a ring turns and fills around the wet option.
- A finger's rest on wet paper or on the board loads an empty brush, and empties a brush with paint at the same speed: it starts after 330 ms and takes 1000 ms (Anna, 2026-12-22: 180 and 400 ms, then 600 ms, were too fast).
- The help of "Paint in the brush": full never runs out, half fills again at each lift, empty does not fill again.
- One stroke covers at most its opacity over the paint it had before, and moves the color toward its paint by the opacity at most (Anna, 2026-12-21: a tap must look like the preview). `Wet.stroke` takes `before`, the tiles before the whole stroke; a replay of several steps gives each its own.

## To go on

- Anna, 2026-12-22: the board feels right, the wet paper does not: it keeps layers. Checked on the phone page (CPU and GPU the same): a touch on wet paper lays at most 70% of its color over paint (`Wet.dab`, `k` up to 0.7), where a full brush on the board covers 100% (`Board.dab`). Each cell keeps an amount, so a stroke is see-through on bare paper and mixed over ink: the soaked ink shows through each new stroke. Built (Anna said yes): the paper takes the board's rule, CPU and GPU: a full brush covers, a brush with less paint mixes; a cell is one layer of paint with its amount.
- Mixing modes (Anna, 2026-12-22): a long press on the wet button opens the modes around it, as little rounds with math signs; the mode is a brush option, kept in a well; after a touch a cell is always one layer. Wireframe: `.maia/drawings/mixing-modes.html` (and `.png`). See "Mixing modes" below.

- `pen/wet.html` compares the cells of the CPU and the GPU, and their times.
- Not built: reads back that do not wait for the GPU (pixel buffer and fence). Later, if a save or a lift shows a hitch.

## Mixing modes

Ten modes on one layer: see the card "Wet paper behaves as the board". Refused (Anna, 2026-12-22): the live second layer and the modes of the edges, too slow.
