# Bugs and fixes of the drawing

## _FEATURE_ Mixing mode order

Written by Anna. Built: `Mix.shown` holds the order. `<` is hue, `x` is multiply.

| left col | right col |
| --- | --- |
| :: | λ |
| v | v up |
| < | x |
| + | - |
| = | **Δ** |

## *FEATURE* The choice of the brush

Settled (Anna, 2026-12-29), built, and Anna tries it:

- A tap on the paint button stays the toggle: a brush and its smudge, vector lines and their fill (the surface).
- A drag from the button opens the brushes at once, and the lift chooses. A long press opens them too.
- Each brush keeps its place, with the smudge at the bottom right, and at the bottom left for a left hand. The smudge is the brush in use, or gouache after the pencil.
- Refused: the last brush beside the smudge (a place that changes is confusing), and no toggle.

The mix button still opens at a tap or a hold.

Anna is not sure about the pencil: it needs a hard press, above all in tiny drawings. Nothing is asked yet: Anna tries it with a larger brush.

## Decisions (Anna, 2026-12-29)

- The angle is part of the drawing. However the person leaves it, it is saved, the preview shows it, and it opens so. A new angle goes in the file at the next save.
- All inks have the same full pixel resolution, 2x or 3x. "To pixels" means render to pixels: no small image, nothing fancy, and no blend for now.
- A zoom shows square cells. Refused: a view that smooths or sharpens the edges of the cells. It tore mixed paint, and was slow to draw.
- The smallest brush draws a line of one pixel.
- The jitter that is left in a pan is a trade-off: no more work on it here.
- A pinch or a slide on the trackpad moves the drawing, not the page.

## The save and the view, for a host

Anna, 2026-12-29, on the request of morse: "Make sure save and view API is trivial".

- `Saving.save(pad)` gives the file, and `<Viewer bytes />` shows it. The viewer reads the file, shows the preview first and measures its box.
- `fill` covers the box, as morse wants. Without it, the whole frame shows.
- When the box changes its size, the middle and the angle stay, for each host.

### `Pen.save(pad)`

Settled (Anna, 2026-12-29): `Pen.make`, `Pen.save`, `Pen.load`, `Pen.clear`, `<Pen.Draw>` and `<Pen.View>`. The names of the modules stay.

- `Host.res` holds the code. `Pen.res` includes it and lists each module, so no module of the package can read `Pen`. A new module goes in the list: `Entry.test.res` checks it.
- It needs `"namespace-entry": "Pen"` in `rescript.json`. ReScript 12.3.1 reads it, but its documentation does not name it: check it at each new version of ReScript.

## A very wide line with a smooth edge

Anna, 2027-01-01: the lines of a very big width look like a succession of circles, and the edges are bumpy. Agreed: "You can build".

![A vector line 60 wide, with a pressure that changes](.maia/drawings/wide-line-bumps.png)

Measured in Chrome with one line, 60 wide, on each brush: only the vector line shows the bumps. Gouache, ink and the pencil sweep smoothly.

**Cause.**

- The width is read only at the two ends of each curve, and goes straight between them (`Lines.adds`). The fit cuts the curves by the path alone, so a change of pressure inside a long curve is lost, and the edge has a corner at each joint.
- The side of a curve lies square to its path (`Curve.glsl`). Where the width changes, the round end is wider than that side, so a circle shows at each joint.

**Scenarios.**

- A wide line whose pressure goes up and down has an edge with no corner and no circle.
- The line in hand and the finished line have the same edge.
- The eraser, a tap and an export find the same edge as the screen.
- A line with no pressure does not change.

**Technical approach.**

- Cut a curve in two while the width in its middle is far from the straight one, by a tolerance in pixels. Only the drawing has these cuts: the stroke and the file do not change.
- Lean the sides and the round ends by the slope of the width, `(h1 - h0) / length`, so each side touches both circles. The table of curves already holds the three values.
- One rule in `Curve.res` serves the shader, `drawnCovers`, `Carve` and `Export`.

**Built.** `Curve.widened` cuts, `Curve.lean` leans, and `Export.taper` gives the outline of a piece in an SVG and a PDF.

- 1500 written lines go from 28359 curves to 28497, and a frame takes the same time. The pen moves that write them take 1.4 s in place of 0.9 s, for 61500 points.
- The eraser moves no pixel outside its band, in Chrome.

**Trial**, outside the code of the pen: the same stroke, drawn by this rule on a canvas. The edge is smooth. With a tolerance of 0.05 unit, its 19 curves become 113 pieces.

![Before on top, after under it](.maia/drawings/wide-line-before-after.png)

Refused: a lower tolerance of the fit, which adds points to the path and to the file, and keeps the circles.

## A wide line with pressure still shows circles

Anna, 2027-01-02: "Did we fix the varying pressure that makes blob blob blob shapes ?" (`.maia/sent/pasted-2027-01-02-10-49-26.png`). The fix of 2027-01-01 is in the dev page. It removed the corners of the drawing, not the circles of the pressure. A smoothing along the distance was built, tried and removed (see Refused). The circles stay.

![Now on the left, the trial on the right: a slow pen on top, a faster one under it](.maia/drawings/pressure-along-distance.png)

**Cause**, reproduced with a made pressure, not with Anna's own line. `Ink.felt` smooths the pressure over 120 ms, not over a distance. When the pen is slow and the line is wide, the width changes faster than the pen moves, so whole circles show.

**Refused**, after a trial (Anna, 2027-01-02): "remove this smooth width, it feels like pressure has lag". It smoothed the felt pressure along the distance, in four turns of half the half width of the pen. It read only the points before, so the width followed the hand later, by about the width of the line.

### A saved line loses its smooth pressure

![The line just drawn on the left, the same line after a save and a load on the right](.maia/drawings/pressure-after-save.png)

**Cause**, reproduced with `File.encode` and `File.decode`. The file keeps the raw pressure at the ends of the curves only. With no times, `Ink.felt` does not smooth it again. So a line changes its shape after a save.

**Scenario.** A line with pressure has the same edge after a save and a load.

**Built.** The file has a channel 5: the factors of the width, 8 for each curve, in thousandths (see Storage on the Pen page). A loaded line, and the parts of a cut line, keep them in `stroke.widths` and feel no pressure again. So a new normal pressure no longer changes a loaded line. Channel 1 stays, for an older pen. A line of an old file has no channel 5, and keeps its corners.

## The grain mode with gouache

Anna, 2027-01-01: "why isn't the :: mode working with gouache ?" Agreed: "You can build". Built, with the same pixels as the trial.

![Over on top, grain under it: the vector line, gouache and ink](.maia/drawings/grain-brushes.png)

**Cause**, seen in Chrome on bare paper and on paint. The code is `Wet.dab` and `lays` in `WetGpu.res`.

- On bare paper, the band lays the fresh paint with no grain: `Mix.share` is only in the mix over paint.
- On paint, each touch takes its share again, and the touches that follow one another fill the grain.

**Technical approach.** The share of the cell limits the whole stroke, as the opacity does in `Wet.capped`: the cap is the opacity times the share, on bare paper and on paint. The same rule goes in the GLSL.

![Before on top, after under it](.maia/drawings/grain-before-after.png)

The picture is a trial with the shader changed in memory. The over mode gives the same pixels.

**Known.** The noise of the grain is not the same on the CPU as on the GPU: `mixHash` needs more digits than the GPU has. `pen/wet.html?mix=grain` shows it. So a paper painted with no GPU has other grains. It was so before. The smudge in the grain mode has the same limit.

**Scenarios.** A gouache line in the grain mode shows its grain on bare paper and on paint. A line that crosses itself keeps the same grain.

## Multiply makes the end of a gouache line dark or brown

Anna, 2027-01-01: "Why is the end of the second one brown ? Explain before fixing this bug because it is nice in some places. Do not fix". Then: "I think that this makes the brush more interesting and 'ill behaving' exactly what most digital drawing applications miss. Let's keep it." **Kept**, in the Pen page and in a scenario of `Wet.feature`.

Seen in Chrome with three greens. Alone on bare paper, multiply is the same as over. On paint, two causes, in `Wet.dab` and in `lays` and `picks` of `WetGpu.res`:

- **The brush gets dirty with what it made.** This is Anna's picture (`.maia/sent/pasted-2027-01-01-18-07-51.png`), reproduced: a green line over a red one, then on bare paper. Under a load of 0.95 (`Tune.pure`), each touch takes some of the paint under it into the brush (`picks`). With over, that is the green that the brush just laid, so it stays green. With multiply, it is the dark red that the touch just made. Past the red, bare paper has nothing to multiply, so the line shows the color of the brush: brown.
- On a long crossing, the brush also multiplies that dirty color again, so the crossing gets darker along the way.
- **A thin paint counts as a full one.** `Mix.target` gets the color under the brush, not its amount. Where almost no paint is left, the full multiply still shows. The vector line weighs it by the amount (`Mix.lays`).

## The pen on the websites

- The link to pen.midasum.com is in `README.md` and on the site of the editor and the pen. It is also in `site/docs/`, which is not published: epuremethod.com rests (see `docs/repo.md`).
- Anna, 2027-01-01: "we moved pen into epure because drawing is part of design feedback. Fountain pen = pen, something else = editor". So on the shadow board, the plume is `@epure/pen`. Chosen by Claude: the composing stick (composteur) is `@epure/editor`. Refused: a brush for the pen.

## Lines to pixels in the menu of the modes

Anna, 2027-01-01: "Can we find another way to access pixelise ? (long press to show the mix menu opens pixelise and it is not intuitive)".

- A hold on the mix button opens the modes, as a tap and a drag do, and as a hold on the paint button opens the brushes.
- "Lines to pixels" stands in the menu, as an icon with no words: "the ui has no text outside the help", "I want something sober" (Anna, 2027-01-01). The help keeps the name. A mode is a sign and the operation is a small picture, with shades. The mode in use has a ring. The operation never has one.
- The icon is a stroke (thin, wide, thin) that becomes 6 × 6 pixels. Each pixel has the shade of what the stroke covers.

![The real menu, with the icon in 2 columns and in 1](.maia/drawings/lines-to-pixels-inside.png)

In 2 columns, the icon shows the stroke, an arrow and the pixels, and the menu needs one more row. In 1 column, the lower half of one stroke is smooth and its upper half is in pixels, and it takes one place. Anna, 2027-01-01: "1 column, but put it above". So the icon has a row of its own above the modes, the farthest from the button, and the empty place beside the grain is for a new mode. `.maia/drawings/lines-to-pixels.py` writes the two icons.

Refused: a button apart from the menu, pixels with no shades, one wave that becomes pixels, and 10 × 10 pixels.

- It shows only when there are vector lines. It turns the selected lines into pixels, or all of them, as one step of undo, as now.
- The option above the button (`PixelsOffer`) goes away. Undo keeps its own (`RedoOffer`).

Other way: in the menu of the paint button, beside the vector lines. It fits the meaning, since lines become paint, but that menu then mixes brushes with an action.

**Scenarios.** A hold on the mix button opens the modes. With lines on the pad, the menu shows "Lines to pixels", and a tap on it turns the lines into paint and closes the menu. The mode stays the same. With no line, its row is not there. With lines selected, only these lines change.

## To go on

- The change in `~/git/lea/app/src/server/Paint.res` belongs with this pen: the new tiles have no `crisp`.
- A build of lea compiles the pen with the settings of lea and leaves stale files. After it, run `rescript clean`, then `rescript`, in `pen/`.
- `pen/check/check.mjs` draws the scenes: `gouache-near` is mixed paint at zoom 32. `pen/wet.html?lanes=3&scale=3` compares the GPU with the CPU, as on a phone.
- Safari on the Mac is not tried: its gestures were checked only with events made by a script, in Chrome.
- The memory of large drawings is not measured on a device. A tile takes 2 MB of the GPU on an iPad and 4.5 MB on a phone, so the 64 MB of undo hold about 32 tiles and 14.
- The viewer of the chat still turns a drawing at each tremble of two fingers. The pad does not: see `Gesture.steadied`.

## Plan

- [x] *FEATURE* Put the mixing modes in the order of the table
- [x] *FEATURE* Settle the places of the brushes
- [x] *FEATURE* Open the brushes with a drag from the paint button
- [ ] Anna tries the choice of the brush
- [x] Save the angle with the drawing, in the file, the region and the preview
- [ ] Anna tries a save of a turned drawing
- [ ] Anna tries the pinch and the slide on the Mac, in Safari and in Chrome
- [x] Save and view with one line each, with `fill` and the turn of the phone
- [ ] Morse takes the new pack, with `Pen.save` and `Pen.View` in place of its own code
- [x] Build the simple API on `Pen`
- [x] Anna agrees on the smooth edge of a very wide line
- [x] Bind the scenarios of the smooth edge
- [x] Cut the curves where the width bends, for the line in hand and the finished line
- [x] Lean the sides and the round ends by the slope of the width
- [x] The eraser, the tap and the export follow the same edge
- [x] Compare the picture of the wide line before and after, and time the frames of many lines
- [x] Anna agrees on the grain of gouache
- [x] The grain limits the whole stroke of gouache, on the CPU and on the GPU, with its scenarios
- [x] Anna tries the wide line and the grain of gouache. **works !**
- [x] Anna chooses an icon of 6 × 6 pixels, in the menu, with no words
- [x] Anna chooses 1 column for the icon, above the modes
- [x] Build "Lines to pixels" in the menu, with its scenarios
- [x] Anna tries "Lines to pixels" above the modes
- [x] Anna agrees on a pressure that is smooth along the distance
- [x] Anna agrees on a saved line that keeps its edge
- [-] Smooth the pressure of a vector line along the distance: it feels like a lag
- [x] Keep the widths of a line in the file, with its scenarios
- [ ] Anna tries a save of a wide line with pressure
