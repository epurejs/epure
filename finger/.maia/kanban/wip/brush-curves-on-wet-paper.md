# Brush curves on wet paper

Anna, 2026-12-22: the brush starts to mix only at the end, which is boring. The mix should depend on how much paint the brush still holds and on where the paper is under it: less at its center, more at its edge.

![The three curves](../../drawings/brush-curves.png)

Drawing: `.maia/drawings/brush-curves.png` (source `brush-curves.html`).

## Plan

- [x] Three rows on the phone, on wet paper, always: each with its curve, its title and value, and a slider
- [x] Each slide writes a line with its time in `pen/tune.log` at the lift; "I like the last one" = the last line
- [x] The curves drawn as Anna reads them: the shape as the underside of the brush (pointy points down), the fill and the pickup along a stroke, from full at the left
- [ ] ~~Anna tries the curves on her phone~~ too tiring: load, draw, load, draw (Anna, 2026-12-22). A bench instead, below
- [x] Brush bench: Anna said "you can build"
- [x] Bench, step 1: the page, every setting in a column, a pink ground, a spiral drawn at once at each change (about 0.5 s on the Mac)
- [x] Bench, step 2: other grounds: squares, lines, bare paper
- [ ] Anna tries the bench: `brush.html` on the pen dev server
- [x] Pointy did not show (Anna): each cell takes many touches, so the edge filled in. Now, with the curves, a stroke covers at most the weight of its shape over the paint it had before (a later, lighter touch keeps what an earlier one laid), and on bare paper the touch lays its weight, so the edge stays soft
- [x] New setting "Ink g": a touch lays min(1, g × load^q × (1 − d^p)); above 1 the center stays full while the edge fades, and the line narrows as the brush empties
- [x] The bench draws a quarter of the pixels (300 × 300, shown at 600): about 150 ms a change, from 530
- [x] The bench starts from Anna's first liked setting (18:32); "Last liked" loads the last one, and a new browser starts from it. The log kept only 200 characters, so that line lost its opacity and its ground (taken as 1 and pink); a line now keeps 4000, with its JSON
- [x] Anna: a wide brush looks like a marker, too clean. Two settings: "Soft edge", a share of the radius that fades, whole from a radius of 10 px, none at 1 px (a thin brush stays precise); "Smudge", each touch drags the paint half a radius behind it into the cells under it
- [x] Anna: the smudge does not work (artifacts), and nothing good comes from the paper's settings: restart from the board, with few settings. The bench has a model "board" (the default): the board's rule on a grid of cells over the whole square, its constants as sliders (cell 3 px, radius 10 px, step 2 px, reach 600 px, cover 0.5, lays 0.2, picks 0.3, narrowing 0.2, wetting 0.03 up to 0.12). About 35 ms a change. Next: understand how to scale it to the paper's resolution
- [x] The board's rule at the pen's resolution (Anna: no steps): cells of 1 px, and a rim of 1.5 px where the edge fades; a cell keeps an amount, under 1 only where a rim laid it. The bench starts there; "Board pixels" and "Pen resolution" switch. About 220 ms a change
- [x] Anna: the board's rule at the pen's resolution goes on the phone. Wet paper (CPU and GPU) takes it: a rim of 1.5 px, a brush empty after 600 px (1500 before); the tray rows of the curves are hidden and their settings no longer apply. A finger's tap on the paper lays a dot (refused now: the tap that filled the brush); on the board, a finger's tap loads and never lays a dot
- [x] Bug (Anna): the color toggle of a well kept the pen's color (pink) while the color button showed the brush's paint (yellow). It keeps the button's paint now (`Pad.keptColor`)
- [x] On wet paper, the drop takes the fill's place in the bar, the fill goes to the brush options (Anna: she changes the drop all the time)
- [x] The switch to wet always gives the drop half; with the finger, the drop is no longer forced empty
- [x] The fill paints wet paper (Anna said build): at the lift, the shape takes the brush's paint as the center of a touch of the board's rule, with the mixing mode, each cell by its covered share (two lines a row), as one step of undo (`Wet.fills`, `Filled`). On the CPU: with the GPU, the tiles come back and go again. The brush keeps its load
- [x] Anna (iPad): a line with pressure always started with a dot. The first pressure is now the one where the pen moves 3 units or stays 150 ms; the points before take it (`Ink.decides`), on dry and wet paper; the wet brush lays nothing until then
- [ ] Anna tries it on her phone
- [ ] Later: remove the tray rows of the curves and their settings from the code
- [ ] Anna chooses a setting; it becomes the brush of wet paper (CPU and GPU), and the tray rows go away

## Brush bench (built)

A dev page, `pen/brush.html` on the dev server: on no phone and in no host. Left, a column of sliders: every setting of the brush. Right, a large canvas: a ground of pink paint, and a spiral of blue drawn by a fake finger, computed at once (CPU, `Wet.stroke`) at each change. Each frame of the spiral shows where the ink stays too long, mixes badly, or stops. A button "I like this" writes the settings in `pen/tune.log`.

The settings, with their units:

1. **Length**: px of stroke that empty a full brush (now 1500).
2. **Start**: the paint in the brush at the start, 0 to 1.
3. **Shape p**: where the edge mixes more than the center: lays 1 − d^p (d = distance ÷ radius).
4. **Fill q**: how much it lays as the load ends: load^q.
5. **Load and edges**: how the load changes the shape: an emptying brush mixes more at its edges, p × load^s.
6. **Narrowing**: near the end, the paint stays at the center: the band that lays on bare paper is radius × load^n.
7. **Pickup m**: the share of the paper's color that enters the brush at each touch, m · (1 − load^q).
8. **Pickup where**: from the center only, or from the whole disc, more from its edge.
9. **Wetting**: the paint the paper gives back to an empty brush: + per touch, up to a cap (now 0.03 and 0.12).
10. **Radius** (px) and **spacing** of the touches (÷ radius, now ⅓).
11. **Opacity**.

The model is `Tune.model`, with today's values as defaults, so nothing changes elsewhere; `Wet.dab` and `Wet.stroke` take it (`~model`). The bench starts with the fill 1 (not the board's rule) and a radius of 14 px; it keeps its settings in the browser. The GPU follows the shape, the fill and the pickup only; it follows the rest once Anna chooses. Page: `pen/brush.html`, code `pen/src/playground/BrushBench.res`.

## The problem

Today (the board's rule): a brush with more than half its paint covers 100% and picks nothing up. It mixes only once half empty.

## The three curves and their units

1. **Shape p**: the underside of the brush, from its center to its edge. x = distance from the center ÷ radius (radius = half the line width), 0 to 1. y = the height of the brush over the paper, d^p: low, it lays its paint; high, it mixes. It lays 1 − d^p. Slider: p from 1 (pointy, a cone, y = x) to 10 (flat), on a log scale.
2. **Fill q**: along the stroke. x = the distance drawn from a full brush, 0 to 1500 px: a full brush is empty after 1500 px of stroke on the paper; no time. y = how much it lays at its center, 1 = it replaces the paint under it, 0 = it leaves it: load^q, with load = 1 − distance ÷ 1500 px. Slider: q from 1/20 (lays long, then drops) to 20 (drops at once), 1 in the middle (a straight line), on a log scale; the far left (8%) is the board's rule.
3. **Pickup m**: along the stroke. y = the share of the paper's color that enters the brush at each touch (one touch each ⅓ of the radius): m · (1 − load^q). Slider: m from 0 to 1.

One touch over paint: the cell goes toward the brush's paint by k = load^q × (1 − d^p) × opacity. On bare paper, the brush lays its paint whole, and its band narrows as the load ends. With the board's rule, the shape and the pickup change nothing.

## Decisions

- No address argument: the rows show all the time on the phone, on wet paper (Anna: she is the only user of the phone page).
- The rows are temporary: once Anna chooses, the values become constants and the rows go.
- The board keeps its rule, to compare.
- The settings `brushShape`, `brushFill`, `brushPick` stay on the device; undo replays a stroke with its own.
