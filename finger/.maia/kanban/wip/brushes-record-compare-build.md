# Brushes: record, compare, build

**Intention.** Good brushes to paint on wet paper: one default, and others that are only data. The vector pen writes; it does not change. Gouache, oil and ink are on the phone page, and Anna likes them. Next: a brush as Procreate makes them.

## Plan
- [ ] Design the Procreate brush: its tip, its grain and its first settings, with a drawing of the target
- [ ] Build it on the compare page, then in the list of brushes of the phone page
- [ ] Choose the place of the list of brushes: a long press on the drop for now, or menus at the top of the tray
- [ ] Measure ink and oil on a phone with vector lines on the page: the painter then sends their picture again at each change
- [ ] The chosen brushes in the pen itself: oil and ink are only on the phone page
- [ ] Take the trace of the device out of the phone page and of the pad (`onTrace`): it is temporary

## The Procreate brush, what we know
- A tip repeats along the path, as stamps. It gives texture and soft edges, but a wide spacing shows beads.
- Spacing is a share of the radius, so a thin line and a wide line look the same.
- The flow of a stamp is corrected for the overlap, as in MyPaint: `1 - (1 - a)^(1/n)`.
- A brush is a record: tip, hardness, spacing, flow, opacity, pressure curves, pickup.
- The first try of Draw (`DrawBrush.res`, `brushes.html?draw`) has a hard tip with no stamps. With 3 cells on a side of a unit it is sharp, but the paper takes 9 times the memory.
- Sources: [Procreate](https://help.procreate.com/procreate/handbook/brushes/brush-studio-settings), [MyPaint](https://github.com/mypaint/libmypaint), [Krita](https://docs.krita.org/en/reference_manual/brushes/brush_engines/color_smudge_engine.html), [Ciallo](https://research.adobe.com/publication/ciallo-gpu-accelerated-rendering-of-vector-brush-strokes) (soft edges with no stamps)

## What a brush must do (Anna)
1. A brush can be sharp. Blurry is ok for finger shading, not for drawing details.
2. A brush has design choices and respects them: draw (clean details), wash (takes ink from the front and brings it back).
3. Opacity is the limit of one stroke: a line that crosses itself keeps one tone.
4. A gentle touch starts as thin as the line that follows: no blob. A new brush waits for `Ink.settled`.
5. Once a brush feels promising, we tune it on clear objectives.

Refused: Acrylic (it looked like glazing), a stroke laid over the paper at its end (like an overlay), the relief of the bristles, a dry brush and a grain in the ink (they hide what happens), ink added at each pass (a scribble went black), Mixbox (its license is non-commercial), bristles with a fluid (too heavy).

## Limits
- Oil and ink take no paint from the flat picture under them, and their mixing modes see only the lines since the last switch of brush.
- The mixing modes do not work on vector lines.
- Undo past a switch gives the lines back as dry ink.
- Oil has no level, so it cannot smudge.

## To work on it
- Record: on `pen/phone.html`, + starts a case and ■ keeps it in `pen/cases/`. No case is drawn with a finger yet. The repository is public: a case keeps no well and no board.
- Compare: `pen/brushes.html` has a row for each case and a column for each brush. `?case=over` filters the cases, `?mix=multiply` sets a mode. A new brush is one entry in `ways` (`Brushes.res`).
- Code, in `pen/src/playground/`: `PaintBrush.res` holds oil (`Oil2`) and ink, with their settings in `ruleOf`. `PaintLive.res` is their layer on the phone page, and `kindOf` in `Phone.res` gives them their names.

## Fixtures for a new brush
- With pressure off, the width does not change with the pressure.
- A fast line and a slow line on the same path have the same tone and no beads.
- A dot is round, and a sharp corner has no hole.
- For details: the edge fades over 1 pixel of the screen, and two lines 2 pixels apart stay apart.
- The same case gives the same picture each time, and after undo and redo.
