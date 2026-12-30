# Vector lines mix, and become pixels on each pad

Anna, 2026-12-30: "where is the pixelise button?", then "can we enable mixing for vector strokes?"

## Intention

- Each vector line and each fill keeps its own mixing mode. It can change later, since the line stays a line.
- A tap on the mix button opens the ten modes. The mode goes to the selected lines, or to the next line when none is selected.
- A hold on the mix button shows "Lines to pixels" above it. It turns the selected lines into pixels, or all the lines when none is selected.
- The two gestures work on each pad. Today the pixels need `Pad.make(~finger=true)`, which the site `pen` and lea do not set.
- While the pen paints and no line is selected, a hold opens the modes, as today.
- Refused: the pixels sign in place of the mix button while lines are selected. It leaves no way to change the mode of these lines.

## Scenarios

```gherkin
Scenario: A new line takes the mode of the pen
  Given the pen draws vector lines in the mode "multiply"
  When the pen draws a yellow line over a blue line
  Then the color where they cross is the product of the two colors
  And the yellow line keeps its color on the bare paper

Scenario: The mode of the selected lines changes
  Given a yellow line in the mode "over", drawn over a blue line
  And the yellow line is selected
  When the pen taps the mix button and chooses "difference"
  Then the yellow line has the mode "difference"
  And the yellow line is still selected
  And the blue line keeps the mode "over"

Scenario: Undo gives the mode back
  Given a selected line went from the mode "over" to "multiply"
  When the pen taps the tool "undo"
  Then the line has the mode "over"

Scenario: The mix button shows the mode of the selected lines
  Given the pen has the mode "over"
  And a line in the mode "multiply" is selected
  Then the mix button shows "×"

Scenario: A line does not mix with itself
  Given the pen draws vector lines in the mode "multiply"
  When the pen draws a line that crosses itself
  Then the crossing has the same color as the rest of the line

Scenario: The file keeps the modes
  Given a drawing with a line in the mode "multiply"
  When another pad loads the file of the drawing
  Then the line has the mode "multiply"

Scenario: On a pad with no finger option, the selected lines become pixels
  Given a pad with no finger option, with two lines
  And one line is selected
  When the pen holds the mix button and chooses "Lines to pixels"
  Then the selected line is paint
  And the other line is still a line

Scenario: On a pad with no finger option, all the lines become pixels
  Given a pad with no finger option, with two lines and no selection
  And the pen draws vector lines
  When the pen holds the mix button and chooses "Lines to pixels"
  Then the two lines are paint

Scenario: The pixels of a line that mixes look the same
  Given a line in the mode "multiply" over a blue line
  When the pen turns all the lines into pixels
  Then the color where they cross stays the same
```

## Technical approach

- `Pad.stroke` takes one optional field, `mix`. A stroke with no `mix` is "over", so the old drawings do not change.
- `Tray.pixels` keeps `Never` and `OnHold`: `OnTap` goes. `Pad.pixelsBy` and `Pad.chosenLines` no longer read `pad.fingerHost`.
- `Painter.drawsInk` draws all the "over" lines in one pass, as today. A line that mixes stops the pass: the painter copies what is under the box of the line, then draws the line with `Mix.glsl`. A drawing with no such line costs the same as today.
- Lines that mix and do not meet share one copy, whatever lines come between them (`Ribbons.stages`). So the cost follows the number of overlaps, not the number of lines. A copy takes only the boxes of its lines, up to 64 of them. Refused: one copy for each line that follows a line that covers, 51 ms for a frame of 1000 short lines where half mix, and 18 ms now.
- While the view is still, the finished lines stay in a picture on the GPU, and only the live line is drawn again. A pan or a zoom draws all the visible lines again: this is the worst case to measure.
- The live line needs the same copy at each frame. To measure on the iPad and on a phone, with 1, 20 and 200 lines that mix.
- A line mixes with the paper, the paint and the lines under it, in the order of the drawing. The fills stay behind all the lines, as today.
- With `glaze`, the ink lies in a layer of its own: a line there mixes only with the ink.
- The file adds no byte to a stroke. Each stroke already holds an index in the table of brushes, so an entry of the table is now a brush, an opacity and a mode. A new part gives the mode of each entry, and it is there only when a line mixes. An older pen skips it and shows these lines as "over". Refused: a mode in each stroke.
- The picture that the painter gives for the pixels has the paint under the lines, so a line keeps its look. A line that becomes pixels alone goes under the vector lines that stay, as before.
- The paint and the ink are drawn on a clear ground, then laid on the paper: a line does not mix with the paper, as paint. With a shader effect, that paint then lies over what the effect draws under the ink.
- With no vector line on the pad, a hold on the mix button opens the modes.
- `node check/mix.mjs` in `pen/` compares the painter with `Mix.lays` in Chrome and times the frames. On a Mac, a frame of a pan over 200 long lines takes 8 ms when none mixes, 14 ms when 20 mix and 60 ms when all mix. The line in hand takes 4 ms in each case.

## Export

- SVG and PDF have their own blend modes for multiply, lighten, darken, difference and hue. SVG also has add. Their results are near ours, but not equal: they do not mix in linear light.
- Subtract, pigment and grain have none, nor has add in PDF. Proposed: these lines are "over" in the file. The preview and the PNG are always exact.

## Plan

- [x] Agree on the intention and the scenarios
- [x] The pixels on each pad: a hold, for the selected lines or for all
- [x] The mode of a stroke: the next line, the selected lines, undo, the mix button
- [x] The painter draws a line that mixes, finished and live
- [x] Anna tries it on the iPad: it works, but a complicated drawing with modes other than "=" is sluggish (2026-12-30)
- [x] The mode "=" is as fast as before: 8 ms for a frame of 1000 lines, before and after
- [x] Fewer and smaller copies for the other modes
- [ ] Anna tries the speed again on the iPad
- [x] The pixels of a line that mixes
- [x] The file, SVG and PDF
- [x] Tests, the docs and lea
