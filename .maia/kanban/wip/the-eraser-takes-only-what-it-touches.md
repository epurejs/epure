# The eraser takes only what it touches

Anna, 2026-12-30: "tap or change color or tap or change brush should switch back to draw (on brush it should not toggle: it acts as coming back to brush)", and "brush radius is erasing with pressure in bad ways. I would make the lines outlines and really only erase the parts that the eraser touches".

## Intention

- With the eraser on, a tap or a change on the color, on the paint button or on a brush brings the pen back. A tap on the paint button does not turn the smudge on, or the fill: it only comes back.
- On a vector line, the eraser takes away exactly the ink under its band, as on wet paper. A line with pressure loses no more where it is thin, and no less where it is wide. The eraser can take a part of the width of a line.

## Technical approach

- A line keeps its curves and gets `cuts`, the bands of the eraser. `Ribbons` puts each cut before the ink of its line, as a curve with no color: it writes the depth, so the ink stays out. No pass is added.
- At the lift, `Carve.parts` splits a line only where a whole circle of the pen is hidden. So a cut thinner than the line leaves one line that you select whole.
- Known limit: two parts of one line share one depth. If you move a part over the erased place of its other part, the cut hides it there too.
- Refused: a smoothing, as a second choice of the eraser by a long press. Built and tried, "not useful" (Anna, 2026-12-31). Circles that fit in what remains (the first two trials). A filled outline. Cuts in the fragment shader, which has no smooth edge.

## Plan

- [x] `Carve` and its scenarios
- [x] The eraser of the pad
- [x] The tray brings the pen back
- [x] The icon of redo above undo: it had no size of its own, and filled its round
- [x] Tests and the docs
- [x] The freeze of her first trial: a thin eraser, slow inside a line 40 wide with pressure, took more than 8 s on the Mac and stopped the iPad for 33 s. The path grew at each move, and the search for rings read it all for each pair of places. Now 0.3 to 0.5 s in all. The eraser cut only once it went a fifth of its width: refused, it moved in steps. It now cuts once for each frame, and its circle follows each event
- [x] Anna tries it on the iPad
- [x] lea, built with the new eraser
- [x] The circle of the eraser under the hover of the pencil and of the mouse, for no other tool
- [x] A line keeps its shape where the eraser did not touch it (Anna, 2026-12-31). The cause: the whole line became straight pieces with new widths, and up to 3700 pixels changed far from the cut. The curves now stay, and one is split where the eraser starts to touch it: 0 pixels change there. The edge of the cut itself is exact to about one pixel
- [x] Exact: 0 pixels change beside the band, with fast pressure, half opacity and the mode multiply. 6 ms for the longest move
- [-] The smoothing, by a long press on the eraser: built, then removed
- [x] Anna tries the exact eraser on the iPad: "Eraser is fixed"
- [x] Commit
