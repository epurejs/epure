# A brush with a circle of paint

Anna: the wet brush should act like a brush. It picks paint at its front, the paint moves through it, and it comes out at its back: fast at the edges, where the brush is thin, slow at the center, where it is thick. A big brush takes longer, a small one is quick. Across its width it lays the mix it holds, not one color from A to B. Red on a rainbow: red first, then the rainbow comes out, at the edges first, at the center later. Out of an object onto bare paper, the brush pushes the paint on, and each part of it empties to transparent: the paint dies. It does not get thinner.

The pen now paints wet paper with a brush that holds one color for its whole width. The lanes below are the next model. A first version of them is on the brush bench (`pen/brush.html?kind=lanes`).

## Plan

- [ ] Anna tries the tuned brush on the phone page
- [ ] 1. Fixtures in `pen/src/design/Wet.feature`, below
- [ ] 2. The lanes on the CPU (`Wet`), with the scenarios
- [ ] 3. The brush bench draws with the lanes of `Wet`, on a ground of stripes of colors
- [ ] 4. The phone draws with the lanes, the GPU off for the paint; Anna tries
- [ ] 5. The lanes on the GPU (`WetGpu`)

## Decisions on the pen's brush (Anna)

They are for the drawing only: the board keeps its own rule. The CPU (`Wet`) and the GPU (`WetGpu`) hold the same rule, so a change in one goes in the other; `pen/wet.html` compares them.

- The mix starts at 30 px and is strongest from 240 px (`Tune.pure`, `Tune.mixed`). The brush is empty after 600 px.
- A long press fills the brush up to a load of 70%; above, it empties it.
- A real move is never held back as a long press: a line that starts after a rest begins where the finger rested.
- The small drop is the refill, on or off. A tap cleans the brush and puts it off; a hold puts it on. It shows the last color set, not the one picked up. With the refill off, the brush stays dirty.
- An empty brush lays nothing before its center meets paint that was there before the stroke.

Known: when the brush runs out, a wide line ends in separate dots.

## The model (proposed), the lanes

The brush is a disc cut in lanes, one lane for each unit of its width, across the direction of the line. A lane is as long as the disc there: its chord, about the width at the center and near nothing at the edges. Each lane holds a row of paint, one place for each unit of its length: a color and an amount.

At each unit of the line:

1. The front of each lane takes paint from the cell under it, into its first place.
2. The places move back by one, and the paint mixes with the ink that is already at the back.
3. The last place lays its paint on the cell under the back of the lane, and mixes with what is there.

So a color picked at the front comes out after the length of its lane: at once at the edges, after the whole width at the center. A full brush starts with every place full of the pen's color. On bare paper the front takes nothing, so each lane empties after its own length, the edges first.

With the refill on, the lanes fill with the pen's color at the lift. With the refill off, they keep what they hold (Anna).

The bench version is in `BrushBench.res`. Lanes and steps are half a cell apart: 0.7 gave a moiré. At the lift, each place lays on the cell under it, so the line ends round. The open points are sliders there: `pick`, `takes`, `lay`, `flow`, `feed`.

## Fixtures

- A full red brush on bare paper lays red, as today.
- Red across a band of blue: the edges of the line turn blue first, the center later, after about the width of the brush.
- A brush twice as wide brings the blue to its center twice later.
- Out of the blue onto bare paper, the line goes on blue, then fades to nothing, the edges first.
- A dot (no direction) lays the paint of all its places, mixed.
- Undo lays the paint again from the points, the same.

## Open for Anna

- How much the front takes: all the paint of the cell, or a share of it. Does the cell lose what the brush takes (the paper gets lighter)?
- How a lane lays: its last place only, or a little of each place, so the colors blend more.

## Tried and refused

- The wet brush, a square of texels that exchanges paint with the paper: tried in the pen, then taken out. It stays on the bench as an experiment (`pen/brush.html?kind=wet`, `WetRule.res`, `WetBrush.res`).
- A brush that keeps its load on bare paper and paints on forever.
- A shade where the edge fades to the paint under it before the center: two colors did not mix.
- A refill at the lift with the color that the brush holds then.
