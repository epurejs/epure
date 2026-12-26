Point 8 of the list, the dry mix, stays open on the card "Saturday fixes".

## Mobile

1. [x] Bug: undo for vector strokes on top of gouache makes strokes disappear and reappear in random ways.
2. [x] Default on mobile : no wells, ring palette, wet paper
3. [x] No wells : drag up on eraser should slide the header (opens the board)
4. [x] Board locked : dragging should show the color picker (little round and bigger preview)
5. [x] Board should pickup other ink faster when dragging to mix (if I want to mix pink with neighbor yellow, I end up covering the yellow with the pink before they start to mix). This on both with finger mode or pen (I think pen is even worse)
6. [x] ring needs to start higher if there is no board and no well on mobile (check for distance to bottom of view ?) or we cannot select blue and get a usable rectangle for lightness.

## All devices

1. [x] Long press on undo => shows redo button above (drag and lift = redo)
2. [x] Remove oil option from code : it has too many bugs and would need much more work.
3. [x] Move ink options on the row above paint options.
4. [x] Make button and options link easier to understand. Color or ink circles bigger ring when active with lines connecting to the lanes of their option (same color as the lane, 15% and 30% theme mix), same color for the ring. Ex. ink active has ring color x, line color x, row options color x background. _Propose screens for this_.
5. [x] Pencil without pressure : repeated draw should end up black. I propose that the relation between paper texture and ink follows a rule where the pen pressure contains gaussian noise (like a slowly changing randomly bumpy pen would do) which means that after repeated strokes on the same spot, ink does accumulate in the ridges of the paper enough to make it black. _Needs an experiment to tune : 10x no pressure pass should contain 80% or more pure black. I can fine tune on the chat later._
6. [x] Without a way to select vectors, there is no way to transform ink into paint on mobile. Painting 'under' vectors is a bit counter-intuitive. _Proposition to discuss: long press on pen when in vector mode shows the pixelise option above, drag on it and release pixel all and enter wet paper._
7. [x] Move the right/left hand option to the far right.
9. [x] Make the default 'teacher' large width (right-most well) 6x bigger (respecting steps of width).
10. [x] When changing width/opacity, show the values as small numbers, discreet. **Line width should step, no ? Or step only in teacher mode ?** Having infinite possible line steps is bad : it's hard to have consistent written text. Vector mode should step I think and this should be seen while selecting line width.\
    Make line steps change a bit faster (at least on iPad).
    1. [x] opacity change bugs
       1. [x] do not show 100%. Only show if opacity < 100
       2. [x] I start at 100% in the center, move right (it stays 100%) then tiny move left => 99%. **I should only get 99%** if I am on the left if I start at 100%.
       3. [x] I'm at 50%, I move right => 60%, I move left 55%. Center = 50%.
    2. [x] width does not increase fast enough on iPad yet in zoom mode. The growth is ok without zoom on. Make the change speed the same with or without line width zoom. Copy the speed of no zoom.
11. [x] On save propose a native way to set the preview (close, etc, or drawn rectangle) region. I propose that it shows the close rectangle as maia does for zone selection in 'look' 50% black opacity outside the region and we can either draw a new region or drag edges.
12. [x] I propose to unlock the board only when the paint options is open. Remove the lock icon.

## Causes and decisions

- **Undo of vector lines**: while the pad changed its strokes, a view read them half way, and the pad took its own list for a list of the host. It then rebuilt the history from the wrong strokes. Fixed in `Pad.changing`. Checked in Chrome: 8 lines over gouache, undo and redo twice, no pixel differs.
- **Pencil**: the pressure gets a noise about 6 units long, new for each line. Measured in Chrome, ten lines with no pressure: 90 to 93% black over three quarters of the width, 72% with the soft edge. To tune: `bump` and `wave` in `Tip.res`.
- **Oil is out of the code.** 17 of 17 pictures of ink with no pencil are the same to the pixel.
- **The start of a phone**: a phone that keeps its own rows, palette or paper does not change. The defaults show only where nothing was chosen.
- **The eraser with no wells**: a drag up opens the board, and a drag down makes it smaller or closes it.
- **The picker of the locked board**: the dot is 44 px above the finger, nearer than on a ring, since the board lies at the bottom. Over an empty place, it keeps the last color.
- **The mix on the board**: the front of the brush covered the neighbor before the center could take it. The brush now takes 6% of the paint ahead at each step of 2 px. To tune: `picks` in `Board.res`. This replaces "a full brush takes none".
- **Redo above undo**: a hold no longer repeats undo. After a lift beside it, redo stays for a tap.
- **Lines into pixels on the phone** (Anna, 2026-12-26): a hold on the wet button shows the option above it, as redo above undo. A slide there and a lift, or a tap, turns all the lines into pixels and starts wet paper. Refused: the hold that did it at once, which nothing showed.
- **The ring near the bottom of a phone**: it keeps 86 units under it, 46 for the finger under its dot and 40 for its way on the square. A color whose hue points up then starts off its hue. To tune: `ringBelow` in `Tray.res`.
- **The link from a button to its options** (Anna, 2026-12-26): a ring, a line and a lane of one color, 30% of the contrast color for the ink and 15% for the color. The line of the color goes under the ink lane. Refused: over it, through the options; a lane that grows up around its button. The screens: `.maia/drawings/options-link.png` and `link-over-under.png`.
- **A mixing brush that goes out on bare paper**: over paint, it held 12% of its load, and its line had a fifth to a half of its width at once. It now holds 35%: 24 px wide, with the refill, the line keeps its width for about 80 px and ends at about 200; it ended at about 80. The smudge goes twice as far. The mix over paint does not change. Only wet paper, not the board. To tune: `wetCap` in `Tune.res`.
- **The mix over the paint** (Anna, 2026-12-26): a touch of an empty brush laid 20% at its center and nothing at its edge, whatever the opacity. At 100% it now lays 50%, with a fuller edge, and takes more of the paint. At 50% and under, nothing changes, and it gets drier between the two. Measured in Chrome, a brush 40 px wide from red into yellow: at 100%, the line still shows orange 115 px farther; it was gone before. A full brush starts to mix as before. Only wet paper, not the board. To tune: `wetLays` and `wetTakes` in `Tune.res`.
- **The wide Teacher line** is 10: 6 times 1.75 is 10.5, and the steps there are 8, 10 and 12.
- **The numbers of the dial** (Anna, 2026-12-26): with "zoom" off, the width steps and shows with the opacity, in 11 px over the preview, "4 · 50%"; the eraser shows its width alone. With "zoom" on, the width stays free and its number does not show, since it says nothing about the line on the paper: only the opacity shows. An opacity of 100% does not show. A step takes 7 px, not 9, so 28 px double the width; the free width has the same speed, not 80 px. The center of the drag keeps the opacity of the press: its start slid at 100%, so a small move back gave 99%. It no longer slides. Refused: steps with "zoom" on. To tune both speeds: `widthStep` in `Tray.res`.
- **The region of the preview** (Anna, 2026-12-26): the tray becomes its bar, × in place of the color and ✓ in place of the ink. It stays docked or draggable, and a hidden tray shows for that time. Refused: dots on the edges, which distract; a bar of its own. The screens: `.maia/drawings/preview-region.png`.
- **The two forms of the region tray** (Anna, 2026-12-26): a drag in the center moves the region. A has no text: close, fill and whole are buttons of the tray. B, asked by Anna, puts the text in the ink lane and close, fill and whole in the color lane. Settled: B, less confusing. The zone stays in its place in the window while two fingers pan or zoom the paper. A square option takes the smaller of the two sides.
- **How the region is built** (2026-12-26): a host calls `Saving.region(pad)`. The rules are in `Zone.res`, the bar in `ZoneView.res`. In the chat it replaces the three small previews. Undo takes back one gesture, with the place of the paper. The square stays on until a second tap.
- **The icon of the pressure** (Anna, 2026-12-26): B, a waved line that gets thicker, in place of the wedge, too clean for complex shapes. Refused: A, one swell; C, a loop; D, thick down and thin up. The screens: `.maia/drawings/pressure-icon.png`.
- **The board has no lock** (Anna, 2026-12-26): with the paint options open, a stroke paints everywhere on the board. With them closed, or with the options of a well in their place, a touch on paint only takes its color, and a touch that starts on an empty place still paints until the lift. A tap on paint takes its color in the two cases. This replaces the lock of 2026-12-24.
