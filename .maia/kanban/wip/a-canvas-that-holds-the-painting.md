# A canvas that holds the painting

Anna, 2026-12-29: "Add an option to have a canvas (used a region when saving preview). The canvas is shown as a thin limit while painting. No painting goes out of the canvas."

## Decisions

- The app gives the canvas, before the drawing starts: `Pen.make(~canvas={width: 300., height: 400.})`. The pen has no button for it (Anna).
- The choice of the canvas and the defaults of the tray live in pen.midasum.com, the project `pen` (Anna). So the chat of the playground has no choice.
- At a save, the pen asks for no region: the canvas is the preview. The file keeps it.
- The canvas turns with the paper. It is saved straight, or on its side after a large turn, to the nearest quarter turn (Anna, 2026-12-29). Refused: the canvas saved at its free angle, with four empty corners. A drawing with no canvas keeps its free angle.
- The drawing starts with the whole canvas in view, at the first zoom of the pen at most.
- A smudge that crosses the margin reads the nearest cell of the canvas there, so it brings no bare paper from the margin.
- Refused: a button in the paper options with the region tool. The choice comes once, and paint could then lie outside.

## To go on

- `Canvas.feature` holds the scenarios. `node check/canvas.mjs <folder>` in `pen/` looks at the pixels of each brush in Chrome, at 0° and at 30°.
- The painter lays the color around first, then clears the margin after the ink (`Painter.fillsAround`, `Painter.baresMargin`). `pad.sketches` is false in the viewer: it shows only the paper around the canvas.
- `Export.pdf(~canvas=?pad.canvas)` gives one page of the size of the canvas, with no sketch. A line that crosses the margin is cut at the edge. An export to SVG draws the sketches and the margin too.
- A brush spends its paint in the margin too.

## Two colors, and lines that fill the canvas

The project `pen` asked for it on 2026-12-29 (`.maia/inbox/from-pen-2026-12-29-20-25-52.md`, with the wireframe that it says Anna accepted). Anna accepted the color around on 2026-12-29. She accepted the lines that fill the canvas on the same day.

- The canvas takes one new optional field: `~canvas={width: 1024., height: 768., around: "#d9ccb4ff"}`. The color in the canvas stays `page.desk`, or `page.color` with the pages on. With no `around`, the color in the canvas fills both, as today.
- `Painter.fillsAround` lays `around` on the screen. A picture holds only the canvas, so `around` is never in it. `<Pen.View>` does not take it: the paper fills its box.
- The file keeps `around` after the size, in part 10. A part 10 with no color reads as today.
- The limit is dark on a light paper and light on a dark paper. It follows the color in the canvas, not the theme.
- With a canvas and the pages on, the canvas is the one page: its color and its lines go from edge to edge, with no gap of 24. A true A4 is then 800 by 1131.

### Scenarios

```gherkin
Scenario: The host gives a color around the canvas
  Given a canvas with the paper "#f8f0dfff" and "#d9ccb4ff" around it
  Then the color in the canvas is "#f8f0dfff"
  And the color around the canvas is "#d9ccb4ff"

Scenario: With no color around, the paper fills both
  Given a canvas with the paper "#f8f0dfff"
  Then the color around the canvas is "#f8f0dfff"

Scenario: The person changes the paper, and the color around stays
  Given a canvas with the paper "#f8f0dfff" and "#d9ccb4ff" around it
  When the pen gives the desk swatch the color "#ffffffff"
  Then the color around the canvas is "#d9ccb4ff"

Scenario: The file gives the two colors back
  Given a canvas with the paper "#f8f0dfff" and "#d9ccb4ff" around it
  When another pad loads the file of the drawing
  Then its canvas has the same two colors

Scenario: The limit shows on a light paper in a dark theme
  Given the theme is dark
  And a canvas with the paper "#fdfaf0ff"
  Then the limit is dark

Scenario: The lines fill the canvas
  Given a canvas of 800 by 1131, with the pages on and lines
  Then the one page is the whole canvas
  And each line goes from one edge of the canvas to the other
```

## Sketches around the canvas

Anna, 2026-12-29: "When a canvas is set, we should have a 'safe' margin where nothing is drawn, but further, we can draw (for sketches and experiments)." This replaces the rule that no paint goes out of the canvas.

- Settled: nothing is drawn in a margin around the canvas. Farther out, the person draws.
- Settled (Anna, 2026-12-29): a line crosses the margin and continues on the other side. Only the margin stays bare. Refused: a line that stays on the side where it starts.
- The margin is 24 pad units wide, so it zooms with the drawing.
- The file keeps the sketches. The preview, `Pad.shoot` and `<Pen.View>` show only the canvas.
- A sketch takes the theme of the color around the canvas.
- Technical: `Wet.isBare` leaves out the cells of the margin, on the CPU and in the shader (`u_margin`).

### Scenarios

```gherkin
Scenario: A sketch lies around the canvas
  When the pen draws on the paper through "(400,100) (500,100)"
  Then there is paint at (450,100)

Scenario: A line crosses the margin
  When the pen draws on the paper through "(200,100) (500,100)"
  Then there is paint at (299,100)
  And there is paint at (330,100)
  And no paint lies in the margin

Scenario: The preview leaves the sketches out
  Given the pen drew on the paper through "(400,100) (500,100)"
  When the person saves the drawing
  Then the preview shows only the canvas
  And the file gives the sketch back
```

## Plan

- [x] Settle that the host gives the canvas
- [x] The scenarios
- [x] The clip of the lines, on a turned paper too
- [x] The paint, the soak and the smudge
- [x] The limit, and the first view
- [x] The file, the save, the preview and the viewer
- [x] Tests, lea and the pack
- [ ] Anna tries a canvas in pen.midasum.com
- [x] Agree on the color around the canvas
- [x] The scenarios of the two colors
- [x] The color around, on the screen and in the file
- [x] The limit that follows the paper
- [x] Agree on the lines that fill the canvas
- [x] The lines from edge to edge, with their scenario
- [x] Agree on the side of a line
- [x] The scenarios of the sketches
- [x] The margin and the sketches: the paint, the soak, the smudge, the vector lines
- [x] The sketches in the file, and out of the preview
- [x] Tests, the docs and lea
- [ ] The commit, then its number and the names to the project `pen`
