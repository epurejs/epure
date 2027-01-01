# More brushes: the inker, the airbrush, calligraphy

This card comes from the old board of `editor/` and from the board of `finger/`, on 2026-12-29.

The done card "Every pen has all the brushes and all the paint modes" gives the brushes to each host, with the paint button.

## Irregular vector shapes and dots

Anna, 2026-12-29: "I want irregular vector shapes and dots."

- Today a vector line has a round tip, and its width follows only the pressure and the gravity. A dot is a perfect disc. The option "shape" of the brush options shows only while the pen paints.
- This replaces "The vector pen writes; it does not change" below.
- `Nib.res` holds the rules of the irregular outline for gouache, ink and the pencil: one new outline at each touch, the same after undo and redo.
- Not designed yet: how the outline of a vector line and of a dot is drawn at each zoom, and what the pen file keeps.

## Plan

- [ ] Irregular vector shapes and dots: the scenarios and the design
- [ ] Tune the pencil with Anna's hand: the grain at a light pressure, the softness of the edge
- [ ] The inker and the airbrush: new settings of the same engine
- [ ] Measure ink on a phone with vector lines on the page: the painter then sends their picture again at each change
- [ ] Calligraphy

## Calligraphy

Track the rotation of the pen (barrel roll, `PointerEvent.twist`, with the Apple Pencil Pro), so that a nib draws true calligraphy: the width of the line follows the angle between the nib and the direction of the stroke.

- Read `twist` (and `altitudeAngle` / `azimuthAngle`) on each point.
- Keep the angle in the stroke and in the pen file.
- A calligraphy brush draws with it.

Built since: on wet paper, the pen turns the brush by its rotation, or by the direction of its tilt (`Nib.turnOf`).

## The page of the brushes, from `finger/`

**Intention.** Good brushes to paint on wet paper: one default, and others that are only data. The vector pen writes; it does not change. Gouache, oil and ink are on the phone page, and Anna likes them. Next: a brush as Procreate makes them.

### The Procreate brush, what we know
- A tip repeats along the path, as stamps. It gives texture and soft edges, but a wide spacing shows beads.
- Spacing is a share of the radius, so a thin line and a wide line look the same.
- The flow of a stamp is corrected for the overlap, as in MyPaint: `1 - (1 - a)^(1/n)`.
- A brush is a record: tip, hardness, spacing, flow, opacity, pressure curves, pickup.
- The first try of Draw (`DrawBrush.res`, now only in git: `79b8bcf`) has a hard tip with no stamps. With 3 cells on a side of a unit it is sharp, but the paper takes 9 times the memory.
- Sources: [Procreate](https://help.procreate.com/procreate/handbook/brushes/brush-studio-settings), [MyPaint](https://github.com/mypaint/libmypaint), [Krita](https://docs.krita.org/en/reference_manual/brushes/brush_engines/color_smudge_engine.html), [Ciallo](https://research.adobe.com/publication/ciallo-gpu-accelerated-rendering-of-vector-brush-strokes) (soft edges with no stamps)

### The design of the Procreate brush
The target is `finger/.maia/drawings/procreate-brush.png` (its source is the `.html` beside it). It shows three brushes with one engine. Anna chose the pencil first (2026-12-24). It is `Pencil` in `Tip.res`, with its settings in `ruleOf`.

- **One engine, on the base of Draw.** A stroke first covers a mask, where a cell keeps its largest cover. Then the paint goes over the paper once, at the opacity. So a line that crosses itself keeps one tone.
- **A round tip has no stamps.** It sweeps the line with no gap, and its hardness is the fade from the center to the edge. So it needs no spacing, no correction for the overlap, and it has no beads. A tip with a picture needs stamps: later.
- **Two textures** (Anna, 2026-12-24). The grain of the paper stays in place under all the lines. The chance of the pen is new for each line, and comes from its first point, so the same line is always the same. A light pressure leaves the hollows bare, and a hard one still keeps some of them.
- **The tip presses less at its side**, so the two textures break the edge. A clean edge looked like paint.
- **No pickup in the first version.** Ink and oil move the paint; this brush draws over it.
- **The pencil is dry on wet paper** (Anna, 2026-12-24: gouache took its color as if it was paint). Each tile keeps the pencil lines in a picture of their own, over the paint. No brush takes their color. Gouache covers them by the share it lays, so half an opacity hides half. Ink and oil cover them when they soak. The mixing modes that read what is under them, as multiply, leave the lines on top. `pad.hostDry` says it, and the rule is in `Wet.hides` and in the shader of `WetGpu.res`.
- A tile with paint and pencil lines can hold two pictures, so it takes about twice the memory, and the budget of tiles counts it twice.
- **The record**: `hardness`, `grain`, `loose` (the chance of the pen), `thin` (the width at no pressure, as a share), `fade` (the flow that no pressure takes away). The width, the color and the opacity stay those of the pen.
- With no pressure (a finger, or the pressure off), the width is that of the pen and the flow is that of a middle pressure, 1.8 times the normal (Anna, 2026-12-24: not 100%). 
- **The pressure changes the width over the whole range of the hand** (Anna, 2026-12-24). A middle pressure gives the width of the pen, a light one 0.4 times it, a hard one twice it.
- **The flow follows the real pressure of Anna's hand** (2026-12-24: the grain was a bit too big, and a light touch looked like a middle one). In the cases, light is about 0.07, most of a line 0.19 and hard 0.32, for a normal of 0.1. The full flow is now at 3.2 times the normal; it was at 1.5. A light flow is also paler, the hollows stay bare, and the grain is finer: 0.45 and 1.2 units (0.35 and 0.95 were a little too small, Anna, 2026-12-24).
- **One cell for each pixel of the screen**, measured: at 3 pixels for a unit, two lines 2 pixels apart stay apart with 3 cells and touch with 2. A phone takes about 50 MB, an iPad about 66 MB. A paper longer than 4096 pixels gets fewer cells.
- It is fast: 400 lines take 20 ms with 2 cells and 78 ms with 3, on the Mac.

| Brush | hardness | grain | loose | thin | fade |
| --- | --- | --- | --- | --- | --- |
| Pencil | 0.5 | 1 | 0.4 | 0.15 | 0.9 |
| Inker | 1 | 0 | 0 | 0.1 | 0 |
| Airbrush | 0 | 0 | 0 | 0.8 | 0.75 |

### The lock of the board (Anna, 2026-12-24)
- Closed (at each start): a touch on paint only takes its color. A touch that starts on an empty place paints until the lift, also over paint, and the lock shows open meanwhile.
- Open: the board is a page in miniature. A stroke paints everywhere, and a tap on paint (under 6 px of move) still takes its color.
- The lock is black in a thin white halo. Refused: a disc around it.
- Chosen by Claude, to confirm by use: the closed lock also stops the eraser, except in a stroke that starts on an empty place. A slow finger on locked paint takes the color, and does not load or empty the brush. The lock is not saved. A finger's tap now lays a dot.
- Refused: a pick told from a stroke by the way of the touch.

### What a brush must do (Anna)
1. A brush can be sharp. Blurry is ok for finger shading, not for drawing details.
2. A brush has design choices and respects them: draw (clean details), wash (takes ink from the front and brings it back).
3. Opacity is the limit of one stroke: a line that crosses itself keeps one tone.
4. A gentle touch starts as thin as the line that follows: no blob. A new brush waits for `Ink.settled`.
5. Once a brush feels promising, we tune it on clear objectives.

Refused: Acrylic (it looked like glazing), a stroke laid over the paper at its end (like an overlay), the relief of the bristles, a dry brush and a grain in the ink (they hide what happens), ink added at each pass (a scribble went black), Mixbox (its license is non-commercial), bristles with a fluid (too heavy).

### Limits
- Oil and ink take no paint from the flat picture under them, and their mixing modes see only the lines since the last switch of brush.
- The mixing modes do not work on vector lines.
- A finger or a pen at rest takes no color from a pencil line on wet paper.
- Undo past a switch gives the lines back as dry ink.
- Oil has no level, so it cannot smudge.

### To work on it
- Record: on `pen/phone.html`, + starts a case and ■ keeps it in `pen/cases/`. No case is drawn with a finger yet. The repository is public: a case keeps no well and no board.
- Compare: `pen/brushes.html` has a row for each case and a column for each brush. `?case=over` filters the cases, `?mix=multiply` sets a mode, `?ink=1` fills the brush as in the app (a quarter by default). A new brush is one entry in `ways` (`Brushes.res`).
- Code: `pen/src/domain/Tip.res` holds oil, ink and the pencil, with their settings in `ruleOf`. `pen/src/view/TipGpu.res` paints them, and `kindOf` in `Phone.res` gives them their names.

### Fixtures for a new brush
- With pressure off, the width does not change with the pressure.
- A fast line and a slow line on the same path have the same tone and no beads.
- A dot is round, and a sharp corner has no hole.
- For details: the edge fades over 1 pixel of the screen, and two lines 2 pixels apart stay apart.
- The same case gives the same picture each time, and after undo and redo.
