# Brushes: record, compare, build

**Intention.** Good brushes to paint on wet paper: one default, and others that are only data. Each brush is checked on the same recorded strokes. The vector pen writes; it does not change.

## 1. Record
- On the phone page (`pen/phone.html`), + starts a case on a blank page and ■ keeps it in `pen/cases/`. "cases" opens the list: a name, replay, delete (two taps).
- A case keeps the points, the pressure, the time, the tilt of the phone and the pad's settings at the start. It keeps no well and no board: the repository is public.
- Each touch also keeps what the pen holds: a color, a width or an opacity changed in the tray comes back. Undo in the tray is not kept.
- The replay plays the rests and the tilt too, at fixed frames, so each replay gives the same drawing: `Case.plays`.
- A case starts 200 ms before the first touch: the wait and the hover of the pen are not kept (`Case.trimmed`).
- `pen/replay.html?case=case-7` shows one case; `&end` draws it at once.
- There were 6 cases before, all drawn with the pen.
- You record: slow line, fast line, tight curve, zigzag, self-crossing, dots, light to hard pressure, scribble fill. Pen and finger.

## 2. Compare
- The page `pen/brushes.html` (`Brushes.res`): one row for each case, one column for each brush.
- Each cell shows four results: pressure on or off, opacity 100% or 40%. The ground is bare or painted.
- The page can play a case at real speed, zoom in, and show two brushes one over the other.
- A new brush is one entry in `ways`. One pad draws all the cells in turn, since a browser gives few WebGL contexts.
- "over it" shows the difference of two brushes: black where they are the same.
- A click on the cell shows the drawing, zoomable, pannable, in full screen.

### Validation :

1. There must be a way to have sharp brushes (blurry is ok for finger shading, but not for drawing details).
2. A brush must have design choices and respect them : draw (allows clean details), experimental/wash (can take ink from forward and bring it back), other ?
3. A brush can have a drying effect (physical interaction between the wet paint and pixels around) : depends on GPU capacity (one more texture at most)
4. Once a brush feels promising, we tune it by giving it clear objectives, eventually with drawing to show the target.

## 3. Ways to make a brush
- **A. Swept shape** (our pen today). Sharp and cheap, one opacity for the whole stroke. It has no texture.
- **B. Stamps** (Procreate, Krita). A tip repeats along the path. It gives texture and soft edges, but wide spacing shows beads.
- **C. Soft edge by formula** (Ciallo, SIGGRAPH 2024). An airbrush with no beads. It has no texture.
- **D. Stamps that hold one color** (MyPaint, Krita "dulling"). The brush picks up paint and mixes. Our wet brush is near this.
- **E. Stamps that move the paint** (Krita "smearing", your lanes). The richest mix, but it needs small steps, so it costs more.
- **F. Bristles and fluid** (Wetbrush). Refused: it ran on a TITAN X desktop card.
- **Anna's course, 2026-12-23**: brushes that paint and mix colors, like acrylic or ink, and one try with drying and physics. The wet brush of today is the baseline. The vector pen and Draw are hidden (`brushes.html?draw`).
- The choice before it, now on hold:
  - **Draw**, the default: B with a hard tip, for clean details. It picks up little paint or none.
  - **Wash**: E, the lanes. It takes paint at its front and brings it back behind.
  - **Shade**, the third brush, after Wash (Anna): C, soft edges for the finger.
  - D is the wet brush of today. It stays on the page to compare.

::: comment
Anna: we write with the vector pen. The 'wet paper' is for painting.
:::

## Technical decisions
- A brush is a record: tip, hardness, spacing, flow, opacity, pressure curves, pickup, drying. The paint keeps the points and the brush id, so undo lays it again.
- Sharp: a cell of wet paper is one pad unit today, so 2 or 3 pixels of the screen, and an edge cannot be sharper. Draw needs cells as fine as the screen. The compare page shows both sizes, with the memory and the time of each.
- Drying: one more texture at most, the wetness of each cell. Wet cells exchange paint with their neighbors until they are dry. It is an option of a brush, tried after Draw and Wash.
- Spacing is a share of the radius, so a thin line and a wide line look the same.
- Flow builds up in one stroke. Opacity is the limit of the stroke, so a self-crossing keeps one tone (Anna).
- The flow of a stamp is corrected for the overlap, as in MyPaint: `1 - (1 - a)^(1/n)`.
- Colors mix in Oklab, as today. Mixbox is refused: its license is non-commercial.

## The brushes that paint, the first tries
Code: `pen/src/playground/PaintBrush.res`, on the GPU, with 2 cells on a side of a unit (`?cells=1` is faster).

- Anna, 2026-12-23: do not touch the ink that flows. Ink is flat, with no texture, and the brush moves the paint on the paper: a yellow line through a red one takes some red with it, then turns yellow again.
- Anna, 2026-12-23, later: Acrylic looked like glazing, so it is removed. Oil takes its place. Ink and Ink that flows do not change.

**Oil: wet on wet**

- Intention: the brush takes the paint it goes over, carries it and mixes it. A yellow line into red turns red at its sides first, then orange in its middle, then it is red.
- The tip is a row of 64 bristles across the line, on the front half circle of the tip. Paint on the left bristles stays on the left.
- A bristle has three parts, from the tip up, and the belly, the reserve behind them.
- Anna, 2026-12-23: the line lost its color too fast. So the paint that a bristle takes goes to its upper part, and comes down to the tip as the tip lays its own. The tip keeps its color for a while, then loses it gently.
- A bristle holds more paint in the middle of the brush than at its sides, as the chord of a round brush. So the paint of the paper changes the sides sooner.
- At each step, a bristle takes a share of the paint under it (`wets`) and lays as much of its own. Over a full layer the two are equal: only the color changes, and the belly spends nothing.
- The belly gives the upper part only the paint that the bristle lost, in the pure color of the pen. So on bare paper, a dirty tip turns to its color again.
- Under `thin` of the paint of its lowest part, the tip lays a thinner layer. The belly is smaller at the sides, so a brush that runs out gets narrow, then pale.
- A dry tip takes less paint (`takes`), so a clean brush leaves no hole where it lands.
- The paint covers: a cell shows the color of its mix, and the paper only under a thin layer.
- Cost of a step: one draw of 64 × 4 texels, and three strips on the paper. One paper and no copy: half the memory of Ink. The case Over takes 0.2 s.
- The paper takes three passes: the tip fills the bare part of a cell, the cell gives a share of its paint, then it takes as much of the tip's. With two passes, a cell that the edge covers in part lost paint: white dots along a line over paint (Anna).
- The bristles are full floats. With half floats, the error added up along a line and showed as stripes.
- The settings are in `ruleOf`: `wets`, `holds`, `thin`, `takes`, `carries`. `holds` is the length of the mix: at 10, the middle of a yellow line in red stays yellow for about 3 widths, and is red after about 15.
- To tune with Anna: the length of the mix, and the sides that run out before the middle. 40% opacity is not checked.
- `brushes.html?case=over` shows only the cases with this in their title.

**Oil 2: the paint stays in the middle**

- Anna, 2026-12-23: keep Oil as it is, to try it on the surface. Oil 2 is the same brush with other settings.
- Need: over paint, a line lost its color at the same rate across its width, as a regular transparency. The paint must stay longer in the middle, with no blur, and a brush that runs out must end in a long point, less sudden than the wet brush of today.
- The paint of a bristle goes down in a nearly straight slope from the middle to the sides (`round` 1, `slope` 0.8), where Oil has the chord of a round brush, nearly flat. A side bristle holds 0.3 of a middle one (`sides`).
- So over paint the color leaves from the sides to the middle at a constant rate, and on bare paper the line gets narrow at a constant rate, to a point.
- A full brush draws 900 units of line, whatever its width (`reach`), as the wet brush of today. The line has its full width for the first 0.3 of this length.
- Anna, 2026-12-23: a line over paint must end in a point too. So the reach goes down over paint as on bare paper, and a bristle with none left does not touch the paper.
- Anna, 2026-12-23: no paint must not mean white. So a bristle with no paint takes none (`takes` 0), and a clean brush does nothing.
- `thin` is 0.15, so the edge of the point is sharp.
- Fixed for both: a bristle that ran out drew a black line, since an amount went under 0.

**Oil 2 and Ink on the phone page, a first try**

- Intention (Anna, 2026-12-23): choose the brush in the paint options of the tray, wet, oil 2 or ink, and paint with it on `phone.html`.
- The tray: a host can give brushes of its own (`Pad.make(~onBrush)`). Then the paint options show one more cell, with the name of the brush (`pad.hostBrush`). A tap tells the host, which goes to the next brush. With no host brush, the tray does not change.
- The phone page keeps the brush in the browser. With oil 2 or ink, the pad draws dry ink, and a layer over the paper paints the same lines with the brush (`PaintLive.res`). So undo, redo, the eraser and a new page work: the layer paints all the lines again when the list changes in another way than by its end.
- While a line is drawn, the layer paints only its new points. The last piece of the smooth line waits for the next point.
- The layer covers the screen at its start, and grows to hold the lines and the screen when the view moves.
- A live line lands once it moved 0.3 of its radius, so the tip knows its way. A tap shows at the lift.
- A tap on wet paper in the bar goes back to the wet brush.
- The paper choice is also in the full screen of `brushes.html`.
- Limits of the try: each line starts with a full brush, the layer hides the pages and their guides, and a switch back to wet shows the lines as dry ink.

**The drop, the board and the switch of brushes**

- Anna, 2026-12-23: the drop is a toggle, refill or smudge. Refill shows a drop full of the refill color, and fills the brush at each lift. Smudge is the empty drop: the brush keeps what it has. Paint without end goes.
- The saved values stay: "half" is refill, "empty" is smudge. A saved "full" reads as "half".
- In smudge, a color chosen in the tray puts the refill on. A tap on the board does too, and a long press that fills the brush from the painting.
- A long press that fills from paint gives the pen that color too (my choice): else the next refill gives another color than the one she lifted.
- The lift of a long press keeps the level. A finger rolls as it lifts and drew a small line, whose lift filled the brush: a touch that rested does not refill.
- On the board, the pen or a finger paints only 1.2 widths of the brush from its touch: 24 px on a board of 288, about 34 px on the phone. Most touches pick a color, and only a clear move mixes or lays paint (Anna; 6 px, then 16 px for a finger, still laid paint).
- The wet paper toggle shows the drop on wet paper and a pen on dry paper.

**The switch of brushes on the phone page**

- Intention (Anna): a switch between wet, oil 2 and ink paints nothing again. The drawing stays as a flat picture, and the next lines go over it.
- The pad has one flat picture: the paint of its wet paper. At a switch away from oil 2 or ink, the lines of the layer soak into it as their picture, as the switch to wet soaks ink. The layer then starts empty.
- For this, a host that paints the lines gives its picture to the pad (`pad.hostLayer`): the painter draws none of the ink, and a soak, a snapshot and the eyedropper take the picture in its place. `pad.flattens` soaks the lines and leaves the paper as it is.
- The layer is clear where it has no paint, so the paint of the pad, the pages and the guides show under it. Ink is exact on white paper only: a canvas cannot multiply what is under it.
- Limits: oil 2 and ink take no paint from the flat picture, they go over it. Undo past a switch gives the lines back as dry ink.

**The drop with ink on the phone page**

- Intention (Anna): ink has the drop too. With refill, each line starts full. With smudge, the brush gets empty along its lines, keeps the paint it took, and a long press fills or empties it.
- The host says that its brush has a level (`levels` of `pad.hostLayer`): the bar then shows the drop and the level, and a still finger loads the brush, as on wet paper.
- The layer gives each line the load of the pad's brush at its start. In smudge, the tip keeps its paint from the line before, and the layer gives the pad the level at the end of each line.
- Oil 2 has no level: a dry bristle does nothing (Anna), so it cannot smudge. Each line starts full.
- State, 2026-12-23: built. The pen tests pass (1060). In a desktop browser: oil 2, ink, wet and oil 2 again, one line each, and no line changes at a switch; with ink, the smudge carries paint, and a long press fills or empties the brush and keeps its level at the lift. Not tested: a real phone, the tap on the board with a real finger, undo past a switch, zoom.
- Limit: the level of ink shows its reserve only, not the paint that the tip took from the paper.
- Limit of the first try, gone: the layer no longer hides the pages and the guides.

Fixtures of Oil, on the case Over:

- A yellow line into red: red sides first, a yellow middle that turns orange, then red.
- Out of the red, on bare paper: the line carries red, then orange, then it is yellow again.
- Red under the left half of the tip only: only the left half of the line gets red.
- A clean brush lays nothing on bare paper. Over paint, it takes paint and lays it farther on.

**Ink: the exchange**

- The tip is a disc that holds paint at each of its places, and it travels with the hand. At each step, each place exchanges a share of its paint with the cell under it: what one gives, the other takes.
- The reserve fills only the room left in the tip. So the red that the tip took goes out little by little, and the line is yellow again after about two widths.
- A clean brush has no reserve: it takes the paint, carries it, and lays it farther on.
- Each cell takes one whole exchange in a pass, whatever its place across the line, so a line is flat.
- The paper gives its paint less easily than the tip (`takes`). At 1, a clean brush left a pale hole where it landed.
- Ink lets the light through: a second layer is darker, and the line gets pale slowly.
- The settings are in `ruleOf`: `mixes`, `full`, `fills`, `reach`, `takes`.

**Ink that flows and dries**

- Its tip is a half circle of 128 bristles. Wet cells exchange water and ink with the cells around, 60 times each second, and are dry after 4.5 s. A clean brush lays water only, which wets the old paint again.

**The colors** mix as densities (the log of the light), so yellow and blue give green. The wet brush of today mixes in Oklab.

A stroke starts with the paint that the case recorded: full, dirty or clean.

Tried and refused: a stroke laid over the paper at its end (Anna: like an overlay), the relief of the bristles, a dry brush and a grain (Anna: they hide what happens), ink added at each pass (a scribble went black).

## Draw, the first try
- Code: `pen/src/playground/DrawBrush.res`, two columns on `brushes.html`: 1 cell or 3 cells on a side of a unit.
- The tip runs along the line with no gap, so no beads. A stroke covers a mask that keeps the largest cover, so a crossing has one tone. The paint then goes over the paper once.
- With 1 cell the edge has steps, as the wet brush of today. With 3 cells it is sharp, and the paper takes 9 times the memory: a wet tile goes from 0.5 MB to 4.7 MB.
- It takes no paint from the paper.
- To tune: with 3 cells, the edge shows the small shakes of the hand. The vector pen smooths them.

## Fixtures
- Draw: the edge fades over 1 pixel of the screen, and two lines 2 pixels apart stay apart.
- Wash: a line that leaves blue paint goes on blue on bare paper, then fades.
- At 40% opacity, a line that crosses itself has one tone at the crossing.
- With pressure off, the width does not change with the pressure.
- A fast line and a slow line on the same path have the same tone and no beads.
- A dot is round, and a sharp corner has no hole.
- The same case gives the same picture each time, and after undo and redo.

## Plan
- [x] Recorder: names, list, replay, delete
- [x] Anna records the cases on the phone page: 6 cases, all with the pen
- [x] Compare page: the vector pen as the reference, the wet brush of today, and a full screen with zoom and pan
- [x] Draw on the page, with cells of one unit and cells as fine as the screen
- [x] The drop with three levels in the pen: empty, half, full
- [x] Acrylic, Ink, and Ink that flows and dries on the page
- [x] Acrylic and Ink again, flat, with a brush that moves the paint
- [x] Anna tries them: Acrylic looks like glazing, the wet brush of today ends its mix too fast
- [x] Oil in place of Acrylic: bristles with a tip and a belly
- [x] Oil 2: the paint stays in the middle, and the line ends in a long point
- [x] Oil 2: a dry bristle does nothing, and a line over paint ends in a point
- [x] The brush in the paint options of the tray, and oil 2 and ink on the phone page
- [x] The drop as a toggle, refill or smudge, and the color, the board and the long press that put the refill on
- [x] A switch of brushes keeps the drawing as a flat picture
- [x] The drop and the level with ink on the phone page
- [ ] Anna tries the brushes on the phone page
- [ ] Tune each promising brush on clear objectives, with a drawing of the target
- [ ] The chosen brushes on the GPU, in the pen and in the tray

Sources: [Ciallo](https://research.adobe.com/publication/ciallo-gpu-accelerated-rendering-of-vector-brush-strokes), [its tutorial](https://shenciao.github.io/brush-rendering-tutorial/) (I read this, not the paper), [Procreate](https://help.procreate.com/procreate/handbook/brushes/brush-studio-settings), [MyPaint](https://github.com/mypaint/libmypaint), [Krita](https://docs.krita.org/en/reference_manual/brushes/brush_engines/color_smudge_engine.html), [Wetbrush](https://wanghmin.github.io/publication/chen-2015-wgb), [Mixbox](https://scrtwpns.com/mixbox)
