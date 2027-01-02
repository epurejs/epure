# Pen

This page proposes how the pen chooses its color and its width. Each
proposal below is a prototype: try it with the mouse, a finger or the pen.
The inputs are built in `@epure/pen`.

To draw with the pen now, open [pen.midasum.com](https://pen.midasum.com): a simple place to draw
and paint, where the drawings stay on your device.

## Demo

This is `@epure/pen` itself. Its palette is the tray of
[Wells](#wells-w-a-tray-of-tools): on top, undo, the color, the line and the eraser, and under
them, rows of wells. Tap a well to take its color, its opacity or its line, and hold the pen on
a well to open what it keeps. A tap on the color opens the paint options, a hold its ring; a tap
on the line opens the brush options, a drag its width. The question mark shows what each part
does. A hold on the page opens nothing, and the pen draws its dot at the press. The mouse
counts as the pen. A finger drags the tray, and the pen drags it by its handle, under it. A new
pad starts with the tray hidden. A finger tap on the page shows it above and to the right of
the tap, up one row and left one well, and the next one hides it. A left hand mirrors the tray. A reload keeps it hidden or
shown. `?mobile` is a phone: the tray is docked at the bottom and the finger draws. The drawing saves
itself in this browser. The bar shows the size of its file.

The pen can lay pages under the ink, as lea lays the pages of a try. A new pen lays none. A
host asks for pages with `Pad.make(~pages=true)`, as this demo does. The host's wish holds only
while the pen has no page setting of its own: on a new pad, or with a file from an older pen. A
setting from the file or from the Page row always wins. The pages are white A4 pages,
210 by 297, 800 pad units wide, one under the other, 24 units apart. They lie on the desk, the
color under everything: the theme's ground at first. There is always one blank page after the
last page with ink, so a new page comes when you write on the last one. A stroke is on the page
of its middle. Thin grey guides show on the screen only: they are not ink. A host that lays the
images of a PDF takes the place of the pages, and a host that lays only a paper color gives the
desk its color. The host can also set the desk with `pad.setsDesk`. The ink and the tray take
the theme of the color under them, as lea gives a white page the ink of a light page. A color
is dark under a lightness of 0.5. A stroke whose middle is on a page takes the theme of the page
color, and a stroke on the desk the theme of the desk color: on a dark page or desk the ink is
light, and on a white page in a dark theme it is dark, with the light variant of a Teacher color.
The tray is light or dark after the page color with the pages on, and after the desk color with
them off. On the theme's ground, both keep the theme.

The paper of the paint options is the desk. Its options, under the paint options, hold the
pages on or off, the page color, the guides (none, lines or squares), the margin (none, normal at
10 % of the width from each edge, or wide at 20 %) and the spacing of the guides, written in mm:
5, 7, 8, 12 or 16, and 8 at first. Each choice shows, a tap sets it, and the guides follow at once.
Refused: one sign that a tap turns to the next choice (Anna, 2026-12-28), and a drag up or down,
which nobody found. The lines and the squares cover the whole page, from edge to
edge, starting one step from the top and from the left. The margin lines lie over them. A tap on a swatch
gives it the pen's color, so a Teacher color or a well's color reaches it. A hold on a swatch
opens the ring of its own color. The pen keeps its own color. A new desk color from its swatch is
a step of undo, and changes of the desk in a row are one step. The color that the host sets
stays out of the history. The file keeps these settings, so
a reload and a reopened file keep them. A file from an older pen opens with the pages the host
asks for, white, no guides and a normal margin, on the theme's ground.

Wet paper is in the pen: the play page lays paint in cells, one for each pixel of the screen at 100%, under the ink. The
option wet of the paint options makes the whole page wet, and a second tap makes it dry. A well
holds no drop. Refused: a drop in a well, which made the paper wet or dry at each tap on a well:
wet paper is the whole page's, or none.
Not in the pen yet: the rest of Compass and the mixing surface. The first ring
with its lanes, the ring of tools, the ring of settings and Turns left the pen on 2026-11-16.
The sections below keep them as prototypes.

[**Open the demo**](./pen-demo/play.html) on a page of its own, or use it here.

<iframe class="lab-frame" src="./pen-demo/play.html" title="pen demo" loading="lazy"></iframe>

## Play

The play page holds the pen on the whole screen, with a small bar at the top left. The first
four discs set the desk, the background under the pages: white, cream, light grey or dark
slate. With the pages off, a dark desk takes the dark theme, so the text ink turns light. Hold the fifth disc and move the pen
or the mouse: the ring of colors opens under it, as on a well of the tray. The lift sets the
color the ring reached.

The page keeps the last drawing and its page settings in this browser, and opens with them.
Open reads a `.pen` file, which replaces the drawing, its paint and its page settings, and becomes the last one.
Save downloads the drawing as a pen file, `drawing-<date>-<time>.pen`, in the format of
[Storage](#storage), with the pressure, the page settings, the paint and a preview. With the pages on, Export
downloads a PDF: one A4 page for each page with ink, in the page color, with the ink in vector and no guides.
With the pages off, Export downloads a picture of the ink: svg or png. The
picture holds the ink with a margin of 16 pad units, over the background color. The SVG draws
each stroke as a path with its color, its width and its opacity, and one pad unit is one
pixel. The PNG is the pen's own drawing, at two pixels for each pad unit.

The word clear at the end of the bar asks "clear?": yes leaves a blank pad that keeps the desk and the page settings.

[**Open the play page**](./pen-demo/play.html).

## Lanes

Hold one finger still for a third of a second. A ring opens around it, with
no gap. Five colors are glued around the center on the strong side. The
Palette cell is at the upper right, the width is directly right, and More is
just below it. Move into a lane and lift to
choose it. Move through a lane and on, and a deeper level opens from the
point where you entered it. The lift chooses what the finger reached.
Lift in the middle, and nothing changes.

A path of the hand is always the same choice, so the hand learns it, as it
learns a letter. After a few days you choose without looking. The red line
in each prototype is that path: a branch of the tree you drew.

A lane keeps the last color, width and opacity chosen in it. So the pen you
made is one short move away the next time. The first time you choose a lane,
it takes the width and the opacity you have.

All five colors are free. The text color and the accent start with the colors
of the theme. A stroke keeps the color and the width it was drawn with. A new
color or width serves only the strokes after it.

A right hand reaches the left side of a ring best, and the right side
worst. So the first colors take the strong side, with the first one directly
left. The width takes the weak spot, directly right, because it needs no
aim: touch it, then move up or down. A left hand mirrors the rings.

Touch More, and the next ring opens at once, just ahead of the finger. Every ring
after the first is a center hexagon with up to six glued neighbors. More is
always at the lower right, and a ring with no More leaves that place empty. The
tools have the pen at the lower left, paint and the eraser beside it, undo at
the top and redo at the upper right. The More of that ring opens the settings:
the Form switch at the lower left, the Hand switch at the top, the Paper
switch at the upper right and the Theme switch at the bottom. The Paper switch
chooses strokes or wet paper: see
[Wet paper](#wet-paper-paint-on-the-whole-page). The Theme switch changes the background
between light and dark, and the text color follows it. A touch on a switch flips it at once, with no lift. Every ring mirrors
for a left hand. The settings have no More: lift in the middle to leave them.

Paint is a filled stroke. Draw the outline of an area, and the area fills
with the color, behind every line. The outline closes itself. The eraser
cuts the area as it cuts a line.

The width works the same in every proposal. Touch its cell to enter it,
then move up
for a wider line and down for a thinner one. Each 28 px doubles or halves
the width, in four steps, with no widest line. The pen's path shows as a line in the
current color, at the width and the opacity it is choosing, and the lift erases
it. The width shows in black on
white in the top corner away from the hand: top left for a right hand, top
right for a left hand. The color preview stays on that side too.

The eraser has a width of its own, 12 at first. Choose it, then drag: it cuts every line it
crosses and removes the ink under it. While it is on, the line button sets its width and
its opacity: see [The eraser](#the-eraser). The pen keeps its own. A color
brings the pen back. With the switch "zoom", the eraser keeps its width on the screen at any
zoom, as a line does, so a zoom in erases finer.

The pen draws, and a finger draws only on a phone, or with the finger mode until a pen comes: see
[The finger](#the-finger). Circle lines with a finger, from an
empty place: the finger paints an area over the ink, and the lift selects what
it circled and shows the box and the red cross. Start the circle sideways. A
tap selects nothing. With a selection, a tap shows a hidden tray and keeps the
selection, and with the tray shown it hides the tray and clears the selection. The touch of the pen
on the page clears it at once, and draws nothing until the next touch. While
something is selected, any finger drag moves the selection, wherever it starts; tap first to select again.
A touch never selects a line: only a loop selects. The red cross sits just
outside the box, at its bottom right corner for a right hand and its bottom
left corner for a left hand. Tap the red cross with a finger or the pen to
delete the selection. With nothing selected, a finger that
starts mostly up or down from an empty place scrolls the page, and a quick lift lets it glide on.
A touch stops the glide. The prototype below scrolls this page the same way,
with no glide. The mouse works as the pen.

## Scroll or loop

With nothing selected, one finger either scrolls or circles, on ink or
not. It waits before it chooses, because a finger wobbles where it touches.

1. The finger touches. A lift before 6 px is a tap.
2. Past 6 px, the drag is undecided. It records its path, and the page does
   not move.
3. At 20 px from where it touched, the finger chooses, and keeps the choice
   until it lifts. A move mostly up or down scrolls: the scroll starts from
   that point. Any other move circles: the loop takes the recorded path,
   from where the finger touched.

A lift before the choice does nothing. While something is selected, a drag
moves the selection at 6 px and does not wait.

```states One finger
touch undecided scroll
tap move loop

touch -> tap  lift
touch -> undecided  {6 px}
touch -> move  {6 px with a selection}
undecided -> scroll  {20 px up or down}
undecided -> loop  {20 px sideways}
```

## The finger

**On a tablet, the pen draws and the finger smudges** (Anna, 2026-12-30). The switch "finger"
lies in the tray of each pad. It is off until the person turns it on, and the device keeps it. No option of
the host turns it on.

| The finger mode | One finger on the page |
|---|---|
| Off | selects, moves the selection and scrolls |
| On, and no pen came to the device yet | draws |
| On, and the pen paints with gouache, ink or the pencil | smudges the paint, 40 pt wide on the screen at each zoom and with each brush, and as strong as the opacity of the pen says |
| On, and the pen draws vector lines or a fill | selects, moves the selection and scrolls |

The finger smudges as gouache with each brush: the paint of ink goes into the wet paper first. The lines of
the pencil are dry for the brush of the pen, but a smudge takes a part of the lines, spreads
it and leaves 45% of each as a trace, as on graphite. The smudge of the pencil shows the grain of the paper. Ink keeps traces too, at 65%, and gouache takes the full smudge. Refused: lines that stay dry for the finger too, and lines that blur as gouache. The brush of the pen keeps its color, its load and its style, and
undo takes a smudge back. The first 6 px smudge nothing: a tap still shows and hides the tray. With lines
selected, the finger moves them. Two fingers pan and zoom, and a palm does nothing while the pen writes. The
first touch of a pen, on the page or on the tray, tells the pad that the device has one, and the device
remembers it (`penMet`); a mouse is no pen. Refused: a first touch that turns the finger mode off (Anna, 2026-12-25).
Refused: the smudge of ink, which moves only the paint of ink that is not in the paper yet.

**On a phone, the finger draws.** A host gives the option `mobile`, with `Pad.make(~mobile=true)`, as in
a chat. This one option holds every rule for a finger. The gravity and the back
guard are options of their own. The chat page, `pen/chat.html`, turns all three on for a phone, with
wet paper. Refused: one option for each finger rule. These rules hold on a tablet too, while its finger draws:

- **A finger draws**, as the pen does, and two fingers pan and zoom. A finger then never
  scrolls, circles or drags the tray. The pencil still writes.
- **On a computer,** a pinch on the trackpad zooms the drawing around the pointer, and two fingers
  that slide move it. Command and the wheel zoom too. The page of the browser does not zoom.
- **The take-back.** A second finger within 250 ms of the first touch takes the stroke of the
  first back, since it was the start of a pinch. A later second finger ends the stroke, and
  the stroke stays.
- **A still finger picks.** In its first 150 ms, a finger can roll 16 px and still rest. A finger still for 330 ms on dry paper, within 6 px, takes its dot
  back. On a line, the topmost one, it gives the pen only the line's color: the pen keeps its
  width and its opacity. Bare paper gives nothing. The finger then draws nothing until it
  lifts. Refused: the whole look of the line, as the eyedropper takes it.
- **A rest loads the brush.** On wet paper, and on the board where a touch may paint, a finger that rests loads the
  brush, the longer the more, until it moves. A brush under 30%
  of paint fills, and a brush over 70% empties at the same speed. Between, a brush fills on wet paper and stays on the board: it
  starts after 330 ms and takes 1000 ms. On paint, the brush takes that paint; on an empty place, the color of the pen. A drop
  above the finger shows the paint of the brush. A tap of a finger on paint fills the brush with it; on
  bare paper, it lays a dot.
- **The shape of the brush** (Anna, 2026-12-26). The brush of gouache, ink and the pencil is an ellipse, and its outline is a little irregular. The
  outline is new at each touch. It stays the same until the lift, and undo and redo give it again. The option "shape" of the line button sets it: at 0% it is a circle, up to 30% it
  gets irregular, and from there to 100% flat. Left and right turn it. At the start it is at 15%. The option shows the brush with
  one outline for the whole drag, new at each touch. Each touch also turns the brush by 6° at most. It
  shows while one of them paints. To make room, the finger switch lies in the paint options. The rules are in `Nib.res`. The pen turns the brush
  along the line (Anna, 2026-12-26), and the angle of the shape adds to it: by its rotation (`twist`), as the Apple Pencil Pro
  gives it in a Safari that has the flag "Expose Apple Pencil rotation for twist PointerEvent Property" (not on the iPad of Anna, 2026-12-27), else by the direction of its
  tilt. The brush follows in about 30 ms, since the tilt trembles. A pen that stands nearly straight, over 80°, keeps the
  direction before. The finger and the mouse turn nothing. Refused: an outline that changes slowly with the clock; an
  irregular start that becomes a circle.
- **The board's rule on wet paper.** Wet paper paints as the board, at the pen's resolution:
  a full brush covers, a brush under 95% of its load mixes (after 5% of its length, the most after 28%; the board waits for a half,
  120 px), and its edge fades over a rim of
  1.5 px, so it has no steps. A full brush is empty after 1000 × (width / 100)^0.3 px of stroke (Anna,
  2026-12-26); on the board, which is smaller, after 240 px. The smudge goes twice as far.
  On bare paper, the end of a line starts at a fifth of its length: it narrows to 40%, gets soft and fades out. Across the
  line, the paint is `1 - r^p`, with r from 0 at the center to 1 at the edge, and p from 10 to 1. To tune:
  `long`, `power`, `endFrom`, `narrowest`, `sharpest` and `bluntest` in `Tune.res`. Refused: 600 px for each
  width; 10 widths and at least 200 px, too short for a thin line; a hard point; the smudge as the end, with a round front; `1 - r^p` alone, whose center never fades.
  Tried and reverted on 2026-12-23: a brush that kept its load on bare paper, a mix from 60 px,
  and a shade where the edge faded before the center. The next try is a brush that picks paint
  at its front and lays it at its back.
  A finger's tap lays a dot, on the paper and on the board; on the board, a tap
  on paint takes its color. The fill paints its shape on wet paper with
  the brush, by the same rule, as one step of undo. With the pressure, a line waits for the pen
  to move 3 units or to stay 150 ms, and for the pressure to settle, 30 ms after Safari's first value of 0.08. It starts
  at the lightest pressure until then (Anna's case 6, 2026-12-23): the hard first
  ms make no dot. The brush bench, `brush.html` on the dev
  server, tries the rules of the brush on a spiral, at once.
- **Mixing modes.** The page [Mixing modes](./pen-modes.html) shows and explains each. The mix button shows the sign of the mode. A drag from it opens the modes at once, and the
  lift chooses, as on the paint button (Anna, 2026-12-30). A tap and a hold open them too. They lie in
  a rectangle of 3 columns right above it, each a math sign. Each touch mixes the cell toward what the mode
  makes of the paint and of the cell before the stroke. From the row the closest to the button: flat, over
  and difference; multiply, add and hue; darken, lighten and subtract; pigment, grain and litmus; then the other strange modes. The last column has the
  strange ones (Anna, 2026-12-31). Refused: only four modes. Each cell keeps one layer of paint. Refused: the
  modes of the edges, which needed a second layer, too slow live.
- **Eight strange modes** (Anna, 2027-01-01: "a few weird and crazy mixing mode"). All eight stay: "they are all
  absolutely genius". *Litmus*: a warm paint is an acid, a cool one a base, and each turns the hue under it its own way.
  *Fluorescent*: the paint takes the blue light under it and gives it back as its own color. *Oil film*: the light of
  the two colors is the thickness of a film, and its interference gives the color. *Opponent*: only the axis from
  red to green comes from the paint (Hering). *Permute*: the paint puts the channels in other places. *Solar*: past
  the full light, a channel folds back to the dark (Sabattier). *Contrast*: the color under the paint goes away from it
  (Chevreul). *Exclusive or*: the bits that are the same go out, four for each channel. In a low window, the rectangle
  takes more columns. SVG and PDF have none of these modes: the line covers there.
- **Multiply makes the brush dirty.** A gouache brush that used a little of its paint takes some of the paint under it
  at each touch. With multiply, that is the dark paint that the brush just made. So a green line over a red one
  goes on in brown, past the red, on bare paper. With over, the brush takes its own color and stays clean. Kept
  (Anna, 2027-01-01): it "makes the brush more interesting and ill behaving, exactly what most digital drawing
  applications miss". Refused: a brush that keeps its own color when it multiplies. A vector line stays clean.
- **The grain of gouache** limits the whole stroke, as the opacity does (Anna, 2027-01-01), so it shows on bare
  paper and on paint. Refused: a grain in each touch, which the next touches filled.
- **The flat mode** (Anna, 2026-12-31: "50% orange on top of 50% orange on paper and get zero change"). The colors
  mix as with over, but the opacities do not add up: the larger one stays, as with Ecoline. The rule is
  `Mix.amountOf`. A flat vector line takes the place of the picture under it, since it can take color away. Ink
  lays at most what one line lays on bare paper. The pencil still fills the hollows that its first line left, so
  it gets a little darker on itself. SVG and PDF have no such mode: the line covers there, as with over.
- **A vector line keeps its own mode** (Anna, 2026-12-30), and the mode can change later. The mix button
  gives a mode to the selected lines, or to the next line with no selection. The line mixes with the
  paint and the lines under it, not with itself or with the paper: on bare paper it keeps its color.
  The painter draws the paint and the ink apart from the ground, and copies what lies under a line that
  mixes. A copy costs much more than a line, so lines that do not meet share one, whatever lines come
  between them: see `Ribbons.stages`. The line in hand is drawn over a picture of the rest. With no
  line that mixes, a frame takes the same time as before. On a Mac, a frame of a pan over 1000 short lines takes 4 ms when
  none mixes, 18 ms when half of them mix, and 24 ms when all do. Long lines that all cross are the
  slowest: 60 ms for 200. Only the box of the screen that holds ink or paint is drawn apart (Anna, 2026-12-30), so a
  tiny drawing far out is drawn at each frame. With a heavier drawing, a pan, a zoom or a turn moves a
  picture of the drawing: 4 ms, whatever the drawing (Anna, 2026-12-30). It is a little soft in a zoom.
  The drawing is drawn again after 150 ms with no move. A ring around the screen keeps a margin, so no edge
  blinks (Anna, 2026-12-30): a larger picture holds a quarter of the screen more on each side. It is drawn in
  parts, one in each frame, and in a pan the next ring copies what the last one holds. On a Mac, the longest frame
  of a long pan over 200 lines that all cross is 12 ms. A pan faster than the ring can show a bare edge. A drawing
  that lies whole on the screen needs no ring. Refused: a picture that moves by whole pixels, since a small drawing then
  jumped at each step of a slow pan. See `Carried`, and `check/jitter.mjs`. An export to SVG has no subtract, pigment and grain,
  and PDF has no add either: these lines cover there.
- **Lines become pixels only when the person asks** (Anna, 2026-12-24). The switch to a brush converts
  nothing: the vector lines stay above the paint. With vector lines on the pad, a small picture stands above
  the mixing modes, in a row of its own: a stroke that becomes pixels. A slide there and a lift, or a tap, turns the
  selected lines into pixels, or all of them with no selection, whatever the brush (Anna, 2027-01-01). It is an action, so it
  never has the ring of the mode in use. Refused: a hold on the mix button that offered only the pixels, which hid the
  modes. Refused: words on the action, and a button apart from the rectangle. Refused: the squares in place of the mix button while lines are
  selected, which hid the modes of these lines. The pixels lie in the tiles that the ink meets, and each pixel is a
  cell of paint, as gouache lays it: 2 by 2 for a pad unit on an iPad, 3 by 3 on a phone. A zoom
  shows them as squares. Refused (Anna, 2026-12-29): larger cells with a small picture in each. The pen then paints, with its last brush. The change is one moment of undo. Refused: a switch to wet that turned all the ink into
  paint. It takes three frames: a ring turns and fills around the wet option, and the pad
  takes no stroke meanwhile. See [Wet storage](./wet-storage.html).
- **The canvas has no page** (Anna, 2026-12-23): the whole canvas is paper, and the paint goes
  anywhere. The home button gives the first view back. The image that the pad gives is what the
  screen shows, at its pan and its zoom. Refused: one wet page, the first screen fixed at the
  first stroke, on a desk of its own, where the paint stopped.
- **The eraser takes away a tile that it leaves bare.** With the eraser on, a touch on the
  color button turns it off, then opens the ring.
- **A budget of 100 tiles of paint,** 2 MB each on the GPU of an iPad, and of 60 on a phone, 4.5 MB
  each. A line in tiles
  already wet always soaks, for free. The other lines soak while the budget has room, the
  nearest the middle of the screen first; the rest stay ink, and a message says how many for
  four seconds. Refused (Anna, 2026-12-23): a zone that a finger moved, with a check and a cross.
- **The ring is 1.4 times larger,** 1.5 on a mobile pad, since a finger hides what it touches
  and is wider than a tip. A thin dot above the finger is the selector, black or white on a dark color: the ring
  reads the color at the dot, and opens with the dot on the color it had, or nearest to it. A small drop touching
  the ring at its top left shows the chosen color, 56 px wide for a finger and 40 px for the pencil. When the square opens, the drop goes over it. The pencil's ring shows the same
  drop, and no dot, since the tip selects.
- **The width stays on the screen** at any zoom: the switch "zoom" is on.

**The pen of the chat.** `pen/chat.html` is a small chat, to try the pen as a host uses it. Its pen
is a mobile pad on a phone: the mobile tray, docked at the bottom with the board under it, and a finger that draws. It starts
with the seven colors of the croquis in the first row and a blue pen 6 px wide. The gravity is on at first only
on a phone, since an iPad has the pressure (Anna, 2026-12-31). It
keeps its settings in the browser. A check alone at the top right gives the image of the
page to the chat, through `Check.ends`, and a home button under it shows once the view moved:
both stay clear of the tray. Refused: a second
palette for the phone, the croquis's, with its tubes, its sheet and a ring in the middle of the
window at a tap on the color: the phone uses the mobile tray, one tray and one set of gestures.
The croquis stays beside it, under `pen/croquis/`, to compare them.

**The gravity.** The setting "gravity" gives a finger's line the width of the tilt of the
phone. With its top up by 50°, the line is 5 times the width; flat, the width; with its top down
by 50°, a twelfth. Between, the factor is a power of the tilt, and past 50° it stops. The
gravity has its own cap of 5 times, and the pressure keeps 4 times. Each point keeps its factor,
so a file keeps the line. On wet paper, the brush takes the same width. A pencil keeps its pressure. The device keeps the setting, as it has
the sensor, so a host that syncs the settings does not send it.

**The back guard.** The chat page holds the back (`Browser.holdsBack`): a swipe to go back does not leave the
drawing: the view puts a step in the history again after each swipe, and the browser asks
before it leaves the page while a drawing is open. It is off by default, since a library that
pushes steps in the history breaks a host that routes, as lea in its pane. It is checked by
hand on Android.

## Shader effects

The pen animates its ink with shaders. An effect is a list of passes, drawn
in order over the pad. A pass acts on each stroke, on the particles, or on
the whole pad. The host writes the passes in GLSL, and the pen puts them into
its shaders. Nothing runs on the CPU: the shaders read the time and the
strokes, and compute the rest.

There are two kinds of use. A live effect plays while the pen writes, such as
sparks at the pen's tip. Another plays for a moment, such as the field around
the strokes while the teacher checks an exercise in lea. lea defines both,
and its preferences turn each one on.

### Try the effects

Each card paints the same line with one effect. Its shaders are under it.
Write on a card with a finger, the pen or the mouse: the effect takes your
strokes too. **Start again** sets `u_start` to now.

<div class="shaders"></div>

### The passes

- **`Ink`** is the pen's own drawing, as without an effect.
- **`Ribbon`** draws the lines again. `grow` widens the ribbon on each side,
  in CSS pixels, for room around the ink. Its vertex hook moves the ribbon,
  and its fragment hook paints it.
- **`Particles`** draws `count` small quads. Its vertex hook gives each
  particle its place, size, color and life, as a function of its number and
  the time. The physics lives in the hook: a speed, a gravity, a bounce.
- **`Screen`** reads all that the passes before it drew, as a texture, and
  draws the whole pad again: a warp, a blur, a glow.

A pass has its own `start` and its own `blend`: over, add, multiply or
screen. `ScribbleView` takes the passes as `effect`.

```rescript
// While the teacher checks: the field under the ink, then the ink, then a
// light over it. `start` is the time the check began.
let check = (~start): array<Pen.Effect.pass> => [
  Ribbon({grow: 34., start, fragment: field}),
  Ink,
  Ribbon({start, fragment: reading}),
]

<Pen.ScribbleView pad effect={check(~start)} />
```

### The hooks

```glsl
// A ribbon pass: either hook, or both.
void vertex(inout Ink k);
vec4 fragment(Ink k);

// A particles pass: the vertex hook is needed.
Spark spark(int id);
vec4 fragment(Spark s, vec2 uv);

// A screen pass: `below(at)` reads what is drawn, premultiplied.
vec4 fragment(vec2 at);
```

`Ink` tells a fragment, or a vertex, where it lies on its stroke:

| Field | What it holds |
| --- | --- |
| `center` | the point of the stroke's line, in pad units |
| `normal` | the stroke's normal there |
| `at` | the point of the fragment, in pad units |
| `along` | the distance from the stroke's start, in pad units |
| `total` | the stroke's length, in pad units |
| `across` | -1 to 1, from one side of the ribbon to the other |
| `dist` | the distance out of the ink, in CSS pixels: 0 inside it |
| `width` | the ink's half width, in CSS pixels |
| `seed` | the stroke's number |
| `born` | the time the pen wrote this point, in seconds |
| `color` | the stroke's color |

Every hook reads these uniforms and helpers:

| Name | What it gives |
| --- | --- |
| `u_time` | the time now, in seconds, on the clock of the pen's events |
| `u_start` | the time the pass started |
| `u_grow` | the pass's room around the ink, in CSS pixels |
| `u_origin`, `u_zoom` | the view |
| `u_pointer` | the pen's tip while it writes: x, y, and 1 |
| `u_dark` | 1 on a dark page |
| `u_host` | four numbers of the host's, set with `pad.host = (a, b, c, d)`: 0 until then |
| `point(i)`, `u_pointCount` | the points the pen wrote on this page, in order: x, y, time, stroke |
| `pointAt(t)` | the last point written at or before the time `t` |
| `stroke(seed)` | a stroke's length, and the times of its first and last points |
| `screenOf(at)` | a point of the pad on the screen, in CSS pixels |
| `hash`, `noise`, `fbm` | noise |

### How the pen draws them

A ribbon pass draws the same curves as the ink. Its vertex shader reads from
them how far along its stroke a vertex lies, the stroke's number, the time the
pen wrote it and the stroke's normal. Only a stroke the pen writes on this page
keeps its times. A stroke from before has
none, so a live effect does not play on it. Two float textures hold the
strokes and the points written on this page. A particle finds its point by a
binary search on the time.

While an effect has a pass other than `Ink`, the painter draws on each
animation frame. Without one, it draws on change, as before. A screen pass
first copies the canvas to a texture. A pass that does not compile draws
nothing, and the pen logs why.

### Costs

- A redraw on each frame while an effect is on: on the iPad, this uses the
  battery.
- Over a PDF in glaze mode, the layer multiplies: a light aura does not show
  on white paper. lea keeps the PDF's ink without effects.
- A ribbon pass does not draw the paint areas.

## Backdrop

The host can lay images under the ink, on the pen's own canvas: the tiles
of a PDF, for example. The pen draws them in the same frame as the ink. So
the page follows the finger as the ink does, and it stays sharp when the
host gives finer tiles at a large zoom.

```rescript
// lea lays the tiles of a page, coarse ones first, finer ones on top.
pad.lays(Some({
  paper: "#e9e6dd",
  tiles: [{key: "p1/0/0-0", image, x: 0., y: 0., width: 256., height: 256.}],
  kept: ["p1/1/0-0"],
}))
```

- A tile's rectangle is in pad units. Its image is an `ImageBitmap`, a
  canvas or a loaded image.
- The pen sends an image to the GPU once for each key, with its smaller
  levels. It lets go of the images whose keys are neither in `tiles` nor in
  `kept`.
- The paper fills the canvas, so the canvas is opaque.
- In glaze mode, the ink multiplies the pages in the canvas, and the CSS
  blend is off. Black print stays black under a highlight. On a dark theme,
  the ink screens the pages. The pages are the `ground` and the `tiles`, or
  the pad's own pages.
- Around the pages, the ink covers: white ink stays white on the paper. A
  stroke that crosses the edge of a page can change color there. The pen
  draws the ink once, and a mask in the stencil separates the two blends.
  Refused: a brush that covers, since it needs the ink drawn twice and one
  more texture, and the pen file must keep the choice.
- `pad.lays(None)` takes the backdrop away, and its images go.

The playground lays a printed page with `?backdrop`.

### Snapshot

The host can ask a picture of a rectangle of the pad. lea sends one to the
teacher when a student speaks about a part of a page.

```rescript
// The rectangle is in pad units, and the scale is the pixels for one unit.
let picture = await pad.snapshot(~x=100., ~y=50., ~width=300., ~height=200., ~scale=2.)
```

- The picture holds the paper, the backdrop and the ink, blended as on
  screen. It holds no shader effect, no ring and no selection mark.
- The answer is a PNG as base64, with no `data:` prefix. Here it is 600 by
  400 pixels: a size rounds up to whole pixels.
- The answer is nothing when no pad is on screen, when the rectangle is
  empty, or when the GPU refuses the size.
- The pen draws the tiles it has. A coarse tile is drawn enlarged.
- With no backdrop, the ink is on a transparent ground: the page is the
  host's, so the pen cannot draw it.

In the playground, **snapshot** opens a picture of the view.

## Touch listeners of the host

On the iPad, Safari stops every touch of the page, the pencil's and the
fingers', when the page has a listener that Safari must wait for at each
move of a touch. The freeze comes after a rest of the pencil, about once in
ten rests. The hover goes on, the page stays alive, and the touches come
back after a moment with no touch.

So a host that shows the pen follows one rule. It sets no listener that is
not passive for `touchmove`, `gesturestart` or `gesturechange`, on any
element that lies under the pen's surface on the screen. An element that is
not around the surface in the document counts too, when the surface lies
over it.

```js
// Safari waits for this listener at each move: the pencil freezes.
board.addEventListener("touchmove", move, { passive: false })

// Safari does not wait.
board.addEventListener("touchmove", move, { passive: true })
```

To stop Safari's scroll and zoom, the host sets `touch-action: none` in its
CSS. A listener for `touchstart` that is not passive is safe: Safari decides
its gestures at the start of a touch. The pen itself answers only
`touchstart`, `touchend` and `dblclick`.

The pen sees a freeze in the hover of the pencil. Each lost touch shows as a
stop of the hover: a pause of 90 to 600 ms, after which the hover goes on 2
to 100 px away. Five stops in a row, with no contact of the pen between
them, mean that the touches are frozen. The pen then warns once in the
console, with the rule above. `pad.touchesFrozen` is true from the fifth
stop until the next contact of the pen, so a host can show it too. The pen
hears the hover only over its surface, and a mouse never counts.

## Try it

<div class="lanes"></div>

Hold still and touch More twice to reach the settings. The Form switch, at the
lower left, changes the rings between smooth and hexagons, and it flips on
contact. The Palette cell chooses between the lanes, Mix, Board and the palettes of Compass:
see [Palettes](#palettes). The bar shows the settings, and they stay across a
reload. So do the lane, the Compass color and the tool: a reload ends only the
eraser.

The bar has a **full window** button. It puts the stage over the whole
window, and the page behind does not scroll. So a drawing problem shows with
no page that moves under the hand. The same button, or Escape, brings the
page back. This is not the full screen of the browser: its own bars stay.

A swatch and a short line of ink show the color the lift gives, with the
width and the opacity of its lane. They stay in
one place, on the side away from the hand. Lift close to the point where you
entered, and the lane keeps its color. The colors are in OKLCH, and every
color that a selector gives fits the screen.

## Width

The width cell steps through widths from 0.0625, with no upper limit. The
table below stops at 192, and the steps go on after it in the same way. Each
octave holds four equal steps, so a step grows with the width: 0.125 from 0.5,
0.25 from 1, 0.5 from 2, and on. The pen moves 7 px for one step, after 12 px
that change nothing, and 28 px doubles the width. Up is wider and down is
thinner. These steps are for widths in page units: a text keeps a few widths, so a choice
falls back on the same ones. With the switch "zoom", the width has no steps, and 28 px double
it too: see [The center of the ring](#the-center-of-the-ring).

The scale shows every width, the thinnest at the bottom. On the left is the
distance the pen moves up from the thinnest. The distance is drawn at twice its
length, so a label fits beside each step. Each bar is as long as its width, at
100% zoom.

<div class="widths"></div>

## Ring: one band and a square

A color has three values: its hue, its strength and its lightness. The rings
measure the last two by what the eye sees in each hue.

- **Strength** is a share. At 0 the color is grey. At 1 it is the strongest
  color that the screen shows at that hue and that lightness.
- **Lightness** is a tone, from 0 at L 0.12 to 1 at L 0.98. **A strong color keeps
  its kind, and a weak color keeps its lightness.** At full strength, tone 0.5 is
  the lightness where the hue is strongest: about L 0.89 for a yellow and L 0.61
  for a blue, with straight lines to each end. At strength 0, a tone is the same
  lightness in every hue. Between, the two blend by the strength, along a smooth
  step.

So the three values make a full box: every color of the screen has a place in
it, and every place is a color of the screen. Full strength at tone 0.5 is the
most vivid color of each hue, and a strong tint or shade is the same kind of
color in every hue. A weak color keeps its lightness in every hue, as a painter
adds a touch of red and gets a touch of red.

A flat field shows only two values at once. So the pen gives the hue to a
ring, and the lightness and the strength to a square.

**The ring.** The ring is one band of hues around a center. The angle of the
pen around the center gives the hue. The distance from the center changes
nothing, so a move toward the center or away from it keeps the hue. The band
holds every hue once: one degree of direction is one degree of hue. A quarter
turn is 90° of hue, and the opposite hue is behind the center. A new hue keeps
the share of the strongest strength, so a fluorescent yellow gives a
fluorescent color in every hue.

**Always the same ring.** The ring opens right above the pen, or the dot of a
finger, with the color it had under it. The ring keeps its place and the hues turn.

<figure class="shot"><img src="./screens/pen-color.png" width="601" alt="The color ring under a finger on a phone, three times" loading="lazy"><figcaption>The press, a move along the band, and the square.</figcaption></figure>

This is the best color picker that we found (Anna, 2026-12-27). It is:

- **intuitive**: it opens at the same place from the finger at each press, on the
  color of the pen, so the hand learns one move;
- **unobtrusive**: it shows only during the press, and needs no panel and no option;
- **tunable**: small moves of the thumb change the hue, then the lightness and the
  strength;
- **the same in all contexts**: for the pencil and the finger, on the iPad and the
  phone, wherever the tray lies.

We accept two costs. A hue has no fixed place, so yellow is not always at the top.
And the center has two uses, which may confuse: it shows the color before and the
color now, and the way into it opens the square.

We tried on the phone, and refused, a ring with red always at 3 o'clock, a flat
band of hues, the band over the whole bottom of the window, and a ring at one
place of the window. An option to choose between them is refused too. The
pictures and the measures are in the repository, in `making-of/color-picker.md`.

A larger OKLCH angle goes counterclockwise. The center is 36 px wide, and the band
56 px around it. The pen starts halfway between the center and the outer edge; a
grey starts on red. Near an edge of the window, the ring moves only as far as it
must to show whole, and the color it had stays the nearest to the pen. When the pen
starts off the band, the square waits until the pen was on it. No crossing inside
the ring opens another ring.

**The square.** A way out of the band opens a square, over the outer edge or into
the center, and the ring goes away. Up is lighter, and right is stronger. The square is 148 px wide.
It opens with the pen on the lightness and the strength that the pen
reached, so the crossing changes nothing. A move to the side keeps the
lightness. A move up or down keeps the share of the strongest strength. The
values stop at the edges: the top edge gives white, and the bottom edge gives
black. The square keeps the hue that the pen reached on the ring. The lift
gives the color.

Under a finger, the dot moves on the ring and on the square as the finger, and
the square lies whole in the window. When it moves in from the window's edge, the
dot moves with it, so the color never jumps. The pencil's square stays where it
opens.
Refused (2026-12-27): a square that moves in from the edge, with a dot that
moves faster than the finger.

**The center.** The center is cut on its diagonal. The top left half shows
the color before the hold, and the bottom right half shows the selected
color. The way into it opens the square:
see [The center of the ring](#the-center-of-the-ring).

Refused: the forking rings, where each crossing of an edge of the band opened
a new ring: the lightness, then the strength, then the hue again. The square
sets the lightness and the strength in one move. The lanes of
[Try it](#try-it) are an older prototype, and their rings still fork.

**A grey.** A grey has no hue to keep. Away from its own place, the band of a
grey shows a tint of each hue, at a lightness of 0.8 at most, so the ring of a
white is not all white. The square then moves from that tint.

## Reach

Before, the strength was a chroma: an amount of color, the same at every
lightness. But the screen holds the most chroma of a hue at one lightness, and
less on both sides. A yellow is strongest near L 0.87, a blue near L 0.45. So the
order hue, strength, lightness lost colors. The strength ring offered only the
chroma that fitted at the lightness the color had. The lightness ring then kept
that chroma, so it could only lose strength. With Gaps on, the hue ring also
closed every hue that could not hold the strength, and a strong color was
trapped near its own hue.

Three colors near the edge of the screen show it: a magenta `#c633d5`, a green
`#53d769` and a yellow `#fed030`. As a share, their strength is 0.87, 0.81 and
0.98. The yellow fits only between L 0.82 and L 0.88.

`docs/scripts/reach.mjs` measures every number of this section. The first
table gives the share of the sRGB gamut that one smooth gesture reaches: hue,
then strength, then lightness. It counts blocks of 0.04 in Oklab, as the maps
of the rules below do.

| From | Before | Before, Gaps on | Now |
|---|---|---|---|
| Dark text | 81% | 72% | 99% |
| Light text | 27% | 19% | 99% |
| Accent | 81% | 79% | 99% |
| Red | 87% | 65% | 99% |
| Blue | 88% | 67% | 99% |
| Amber | 67% | 46% | 99% |
| Middle grey | 86% | 75% | 99% |
| The yellow `#fed030` | 48% | 22% | 99% |
| The magenta `#c633d5` | 88% | 28% | 99% |

The measure samples each ring in 60 steps, so it misses a few blocks.

The second table gives the color nearest to the magenta, the green and the
yellow that one gesture reaches, as a distance in Oklab. 0.02 is one visible
step. Now, one gesture turns each ring to the color's own value: its hue, then
its strength, then its tone. That path lands on each of the three colors, from
every start of the first table.

| From | Before | Before, Gaps on | Now |
|---|---|---|---|
| Dark text | 0.007, 0.015, 0.055 | 0.007, 0.015, 0.109 | 0.000, 0.000, 0.000 |
| Light text | 0.187, 0.050, 0.031 | 0.213, 0.050, 0.031 | 0.000, 0.000, 0.000 |
| The yellow | 0.133, 0.004, 0.000 | 0.250, 0.004, 0.000 | 0.000, 0.000, 0.000 |
| The magenta | 0.000, 0.006, 0.043 | 0.000, 0.190, 0.168 | 0.000, 0.000, 0.000 |

**The hue ring from the yellow.** Before the tone, the hue ring kept the share
and the lightness, L 0.87. At that lightness, a red, a blue or a magenta has
little chroma, so the ring was pale away from yellow. The table gives the chroma
that the ring from `#fed030` gives, as a part of the strongest chroma of each hue.

| Hue | Share, keeping L 0.87 | Tone, as now |
|---|---|---|
| Red, 27° | 26% | 88% |
| Green, 150° | 97% | 89% |
| Blue, 255° | 30% | 96% |
| Magenta, 330° | 34% | 94% |

**The hue ring from a weak color.** A pale cream `#dfe0c3` has a strength of 0.20
at L 0.90. With the tone alone, its hue ring went to L 0.66 at the red of
`#a5867c`, a dull red-brown, and its lightness spread over 0.41 round the ring. Now
it stays at L 0.89 there, a touch of red, and its lightness spreads over 0.009.

So the Gaps switch is gone: no value is out of range any more.

**The ends of the lightness.** Before, the lightness stayed between 0.25 and
0.95. A grey at L 0.25 is `#222222`, at a contrast of 1.31:1 with pure black. A
grey at L 0.95 is `#eeeeee`, at 1.16:1 with pure white. Both look grey. Now the
lightness goes from 0.12 to 0.98, at tone 0 and tone 1, as in Compass. Those greys are `#060606` and
`#f8f8f8`, at 1.03:1 and 1.06:1: they look black and white. A wider range would
spend the ring on colors that look the same.

**Hexagons.** In hexagons, one gesture reaches a lattice: 12 hues, 30° apart, and
five steps of strength and of tone to each end, from the start. The lattice
reaches 15% to 38% of the gamut before, and 29% to 35% now. The magenta, the green
and the yellow stay up to 0.07 away. The hexagons are a quick choice, not a way
to every color.

Each map shows what one smooth gesture reaches. The maps read as the maps of
the rules below: the top view looks down on the gamut, with grey in the center
and the strength growing outward. The strip under it spreads the hue from left
to right and the lightness from dark to light.

<div class="gestures"></div>

## Compass: muscle memory

Ring starts from the color you have, so the same move gives a different
color each time. The hand cannot learn it. In Compass, each color has one
fixed path, from every color.

Under Compass, the first ring changes. Five colors of the current palette, glued
together, take the strong side around the center. The Palette cell, the width and
More keep their places from the lanes. A left hand mirrors the ring. The center
shows the color you have. Lift in the center to keep it.

Each Teacher color keeps the width and the opacity chosen with it, as a lane
does. A thin orange for corrections and a wide, faint green for a highlight
stay one move apart. The other palettes change their color on every path, so
they share the width you have.

A touch on the Palette cell opens the palette selector, from the lanes or from
Compass. It holds six cells: All colors (P) at the top, Mix (M) at the upper
right, Board (B) at the lower right, Ring (R) at the upper left, Teacher (T) at the lower left and Wells (W) at
the bottom. A left hand mirrors them. Lift
on a cell to choose it, or in the center to keep what you have. Ring brings back
the lanes and their rings. Mix keeps the lanes and changes their rings: see
[Mix](#mix-m-a-painters-palette). Board keeps the lanes and their rings, and
shows a board of paint: see [Board](#board-b-paint-on-the-page). Wells shows a
tray of tools: see [Wells](#wells-w-a-tray-of-tools). All colors and Teacher bring Compass with their
five colors.
The next hold shows the choice. A Teacher stroke remembers its cell, so it changes
with the theme.

The first stroke goes into a color. Lift after it for the plain color. Past 23 px,
seven hexagons open on that hue, glued together. A stroke goes from the center
of a group to a neighbor, and the next group opens on that neighbor. The lift
gives the hexagon under the finger.

Each stroke after the first moves one value of the box. Up is lighter and down
is darker. Upper right is stronger and lower left is weaker. Lower right turns
the hue clockwise and upper left turns it back. The strength moves as a share, so
a stroke up or down keeps a strong color strong. A stroke back is a stroke like the
others: it takes the color shown behind and opens a new group.

**A halving ladder.** Compass moves in the same box as the rings, so a stroke of
hue keeps the strength and the tone. The first stroke after a color moves half
the tone, 0.5; or the whole strength; or 36°, half the angle between two hues of
All colors. Each next stroke moves half as far as the stroke before. So the strokes
cut the box in halves, as a search in a sorted list does, and a path always gives
the same color. From full strength, the first stroke weaker gives the grey of that
tone, and the stronger cell repeats the color. The five colors and one stroke
after them give 28 different colors. So from a vivid color, the first stroke of
All colors gives white, black, grey, the same color and two hues 36° away: each
cell is far, and the next layer moves half as far again.

`docs/scripts/reach.mjs` measures Compass from All colors, before and now. Before,
All colors and the steps came from a search, and the steps were in chroma. The
distances are in Oklab: 0.02 is one visible step.

| Strokes after the color | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Gamut covered, before | 3% | 14% | 55% | 92% | 97% |
| Gamut covered, now | 2% | 7% | 25% | 63% | 92% |
| Magenta, green, yellow, before | 0.037, 0.087, 0.129 | 0.025, 0.037, 0.068 | 0.024, 0.022, 0.026 | 0.020, 0.016, 0.023 | 0.013, 0.011, 0.006 |
| Magenta, green, yellow, now | 0.082, 0.106, 0.021 | 0.075, 0.106, 0.021 | 0.055, 0.085, 0.009 | 0.035, 0.030, 0.006 | 0.013, 0.018, 0.005 |
| Black, middle grey, white, before | 0.188, 0.028, 0.028 | 0.087, 0.006, 0.000 | 0.043, 0.005, 0.000 | | |
| Black, middle grey, white, now | 0.027, 0.107, 0.010 | 0.013, 0.050, 0.000 | 0.007, 0.001, 0.000 | | |

Now the yellow is within one visible step after three strokes, and the green and
the magenta after five. Black is within 0.013 after two strokes, where it was
0.087, and the middle grey within 0.001 after three. The ladder covers less of the gamut in three strokes than the searched
steps did, and almost as much in five. Numbers cannot say how a path feels: this
needs a test on the iPad.

## Steps (N): Compass by notches

Steps has no cell in the ring of the Palette cell now: Wells (W) took its
place. The code of Steps stays, and this section keeps its measures.

All colors reaches far in few strokes, but its cells change size at every stroke,
and the second layer offers white, black, grey and the same color. Steps has the
first ring of All colors and the same strokes, with regular notches. Its cells
keep their size, and a fine color takes more strokes.

Its five colors are the most vivid of five hues, 72° apart: red, yellow, green,
blue and magenta, in the places of All colors. The directions are those of
Compass. Up is lighter and down is darker. Upper right is stronger and lower left
is weaker. Lower right turns the hue clockwise and upper left turns it back.

One stroke moves one value by one notch: a quarter of the tone, a quarter of the
strength, or 18°, a quarter of the angle between two colors of the first ring.
So two strokes up from a vivid color reach white, two strokes down reach black,
four strokes to the lower left reach grey, and four hue strokes reach the next
color of the first ring. **The same way moves the same amount, and a stroke back
moves half:** each time a value turns back, its notch halves from then on. The
other two values keep their notches. A path always gives the same color.

A cell that would not change the color is empty: stronger at full strength,
lighter at white, darker at black, a hue on a grey, a strength on black or white.
A stroke into an empty cell changes nothing and opens no group.

`docs/scripts/reach.mjs` measures Steps. A strength stroke keeps the lightness, so
it moves the tone too: the colors do not fall on a closed grid, but a path still
always gives the same color.

| Strokes after the color | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Gamut covered, Steps | 2% | 9% | 22% | 47% | 72% | 89% | 96% | 98% |
| Gamut covered, All colors | 2% | 7% | 25% | 63% | 92% | | | |

| Strokes until within 0.02 of | Magenta | Green | Yellow | White | Black | Middle grey |
|---|---|---|---|---|---|---|
| Steps | 7 | 5 | 2 | 2 | 4 | 5 |
| All colors | 5 | 5 | 3 | 1 | 2 | 3 |

Steps needs more strokes than All colors for the magenta, 7 against 5, and for
white, black and the middle grey. It needs as many for the green. It reaches the yellow sooner,
because its yellow is near a cell of the first ring.

## Mix (M): a painter's palette

A painter does not choose a hue, a strength and a lightness. A painter has a
blob of paint, and adds some of another paint to it: some blue to a yellow,
some white to a red. Mix works this way. Choose it in the palette selector,
then try it in [Try it](#try-it).

**Blobs and tubes.** The five lanes are five blobs on the palette. A blob
comes from a tube or from a mix. A tube is a fixed color: white, black, and
the five colors of All colors.

**The ring.** Hold still and move into a lane. A ring opens around the
finger, with the blob in its center. Twelve colors are around it, each in one
direction that never changes. White is at the top and black is at the bottom.
The five tubes of color are on the strong side: from the top, red, yellow,
green, blue and magenta, as in All colors. The five blobs are on the weak
side, the text color at the top. A left hand mirrors the ring. Outside the
ring, an arc is a tube and a disc is a blob.

- **The direction is the color you add.** Up adds white, and down adds black.
- **The distance is the amount.** The center is the blob alone. The outer
  edge, 80 px away, is the other color alone. The amount grows as the square
  of the distance: half the way adds a quarter. So a small touch has room.
- **The lift keeps the color under the finger.** The ring shows that color at
  every place. The lane keeps the new blob.
- **A move past the outer edge takes the color whole.** This is a blob from a
  tube. A new ring opens there, around that color, and the next move adds to
  it.

A blob that a lane holds is a color to add in the next ring. So a mix can
go into another mix. The ring also holds the lane's own blob: a move toward
it goes back to the blob as it was. No other move takes paint out. One hold
adds one amount that you choose. For a second amount, lift, and hold again.

**The mix.** The lightness moves in a straight line from one color to the
other. The hue turns the short way round the circle. Each color pulls the hue
by its chroma, so white, black or a grey does not move it. The chroma is the
mean of two mixes. The first one follows the turn of the hue, and keeps the
chroma. The second one goes straight through Oklab, and loses chroma between
two hues that are far apart. Paint does the same: a mix is weaker than its
parts.

| Blob | Added | Result |
|---|---|---|
| Yellow | Half blue | A green at L 0.75, C 0.11, H 179 |
| Yellow | A touch of blue, 6% | A yellow that turns to green: H 106, C 0.17 |
| Red | Half white | A pink at L 0.81, C 0.11, H 27 |
| Red | Half yellow | An orange at L 0.77, C 0.16, H 56 |
| Red | Half blue | A purple at L 0.63, C 0.15, H 327 |
| Red | Half green | A dull yellow at L 0.77, C 0.16, H 87 |
| Grey at L 0.6 | A touch of red, 6% | A grey with some red: C 0.014, H 27 |

Mix has no form in hexagons: the Form switch does not change it.

**Not as paint.** Red and green paint give a brown, darker than both. Mix
gives a dull yellow, as light as the mean of the two. A model of pigments
would be closer to paint, and it is much more code.

## Board (B): paint on the page

Board puts a painter's palette on the page: a small rectangle that holds
paint. Choose it in the palette selector, then try it in [Try it](#try-it).
The board shows while Board is the choice, and hides under another choice.
It starts empty. In the tray, the board is no choice: its handle opens it
under every kind of palette.

- **A finger moves the board.** Drag it from any place on it. The pen and
  the mouse move it by the grip at its top.
- **The board has a place in the window.** It goes anywhere in the window,
  also far from the paper, over the bar or over the text of the page. It
  cannot go out of the window, and a scroll of the page does not move it.
  Its rings show at every place.
- **A finger tap on the paper hides the board.** A second tap shows it
  again, at the same place. This is the same on strokes paper and on wet
  paper. A tap on the board itself does not hide it. The choice of Board in
  the palette selector shows it too. Under Board, a finger tap does not
  select a line of ink: circle the line with a finger. When something is
  selected, the tap clears the selection first.
- **A hold on the board opens the tools.** Hold the pen still on the paint
  of the board. The lanes open with their rings, as under Ring, and More
  leads to the tools. A hold on the paper opens nothing, so the pen can rest
  on the paper. This is the same while the board is hidden: a finger tap
  shows the board again, and the tools open from it.
- **The eraser cleans the board.** Choose the eraser, then drag on the paint
  of the board: the paint in its band goes. A tap removes one spot. The
  eraser has its own width, which the line button sets while it is on. Its opacity
  does nothing here: it takes all the paint. A color brings the pen back.
- **The brush has a load.** It is one brush with the wet paper: a color and
  a load, from full to empty. A tap on a well fills it with the well's color.
  A tap lays one dot. So the board holds as many dots of color as you want.
- **A brush takes the paint ahead of it** before it covers it, 6% at each step
  of 2 px, so a color mixes with its neighbor from the first pixels (Anna,
  2026-12-26). On an empty place, it lays pure paint. Under a half load, it lays
  less and takes more of the paint under it, so it mixes more and more. A full brush is
  empty after 240 px, less than the width of the board, and its paint gets
  narrow at the end. An empty brush lays nothing on an empty place: it only
  moves and mixes the paint. This holds for the pencil and the finger, on
  the board and on wet paper. Refused (Anna,
  2026-12-26): a full brush that covers its neighbor and takes none. Refused:
  600 px, as on wet paper (Anna, 2026-12-24: too long to mix on a small board).
- **Undo works on the board.** A stroke, a dot or a rub is one step, in the
  same history as the page. Undo also gives the brush the paint it held,
  unless you filled it since.
- **The paint options decide what a touch on paint does** (Anna, 2026-12-26).
  - Closed, a touch on paint only takes its color, and the brush is full of
    it. It changes no paint, however far it moves, or with the eraser.
  - Closed, a touch that starts on an empty place paints until the lift, also
    over the paint it meets.
  - Open, the board is a page in miniature: a stroke paints everywhere. A tap
    on paint, with less than 6 px of move, still takes its color.
  - Refused: a lock in the top corner of the board, one more sign over the paint.
  - Refused: a tap that picks and a drag that paints, told apart by the way of
    the touch, from 6 to 24 px. It was hard to know when to draw.
- **A tap on an empty place lays a dot,** of the pen and of a finger. An empty brush that taps
  an empty place fills with the pen's color.
- **The lift keeps the load,** whatever the drop, so the brush runs out.
  Refused: a lift that fills the brush again with the drop "half", since a
  stroke then never ran out.
- **The lift of a stroke takes no color.** Refused: the lift that takes the
  color under the pen, since a drag then changed the pen's color.

These are the rules of the pen's mixing surface. The prototype of Try it
still mixes at once and takes the color at the lift.

**Boxes of brushes.** Under the paint, the board has five boxes. A box holds
a brush: a width and an opacity.

- **A tap selects.** A tap on a full box gives its brush to the pen. A tap
  on an empty box puts the pen's brush in it.
- **A hold changes the brush.** Hold on a box, then move: up or down sets
  the width, and a move to the side sets the opacity. No ring opens. The
  lift puts the brush in the box and gives it to the pen.
- The box of the pen's brush has a dark outline. The width cell of the
  lanes changes the pen only, and the outline goes.

A box shows a line of its brush in the pen's color. A move up or down sets
the width, as on the width cell. Each 9 px to the left, after 12 px, takes
5% of opacity away, down to 5%.

**The pressure.** The sixth box, with a line that grows, is a switch: a tap
turns the pressure off, and a second tap turns it on. It starts on. While it
is on, the pressure of the pen sets the width of the line: see
[the pressure](#wet-paper-paint-on-the-whole-page). This is the same for ink
on strokes paper and for paint on wet paper. While it is off, each line has
the pen's width.

**The brush after a stroke.** The seventh box, with a drop, says what the
brush has after each stroke of paint on wet paper. A tap goes to the next of
three choices:

1. **Keep**, a drop half full. The brush keeps the paint it holds at the
   lift, and takes a full load of it. So a mix that the brush picked up is
   the paint of the next stroke.
2. **Clean**, an empty drop. The brush has no paint. It lays nothing on bare
   paper. It takes the color of the first paint it touches, then it mixes
   the paint that it crosses.
3. **Refill**, a full drop with a plus. The brush takes a full load of the
   color of the last pick. So each stroke starts with the same color. This
   is the first choice.

A pick fills the brush for the next stroke, under each choice. With Keep, a
brush with no paint stays with no paint.

**The Paper switch.** The last box, at the right, is the Paper switch. A
tap changes the paper between strokes and wet: see
[Wet paper](#wet-paper-paint-on-the-whole-page).

**The brush.** The brush is a disc of 10 px around the pen. It touches the
board each 2 px of its way. At each touch it takes 10% of the paint under its
center. Then it lays its paint: whole on an empty cell, and 20% on paint in
its center, less toward its edge. The paint is in cells of 3 px, 80 by 50.
The mix of two paints is the mix of [Mix](#mix-m-a-painters-palette): yellow
and blue give a green.

**Not built.** Undo does not change the board, so it does not bring back
paint that the eraser removed. The board does not scale.

**A reload keeps the try.** The lanes, the pen's color and width, the ink,
and the board with its paint and its place stay in this browser. The reset
button clears them. Undo starts empty after a reload.

## Wet paper: paint on the whole page

In the pen of the Demo, the option wet of the paint options makes the paper wet: see
[The center of the ring](#the-center-of-the-ring). The pen's paint differs
from the prototype below in a few rules:

- **On the GPU.** The mix of the brush into the paint runs in shaders when
  the GPU can draw into float textures: each tile of 256 by 256 pad units is a
  texture with a texel for each cell, and the brush stays on the GPU during a stroke and comes back at
  the lift. A piece of a stroke is a few passes, whatever its number of
  touches: one follows the brush through the touches, one lays them on each
  tile. The cells come back to the CPU only when something reads them: the
  eyedropper, a rest of the finger, the save. The rules stay in `Wet.res`,
  where the scenarios check them; `wet.html` paints the same strokes on the
  CPU and the GPU, compares the cells and times them. Refused: the mix on
  the CPU, which froze a phone under a wide brush. A lost GPU context loses
  the paint that only the GPU held.

- **One brush.** The wet paper and the board share one brush, with its load:
  a stroke on the board spends the load that the paper gets, and the other
  way. The color button shows that load. The paper takes the paint rules of
  [Board](#board-b-paint-on-the-page): a load of 0.95 or more lays pure
  paint and takes none (the board: a half), and under it the brush takes more
  and more of the paint under it. A full brush is empty after 1000 × (width / 100)^0.3 pad units. The
  refill is a toggle (Anna, 2026-12-23): a tap on the paint button. With the smudge, each lift cleans the brush, and the tip of ink too (Anna, 2026-12-26). Refused: a brush that stays dirty.
  Ink and its smudge lift 15% of the older paint at each pass, and move it as fresh ink (Anna, 2027-01-02).
  No mixing mode changes the amount of ink. The mode gives the new ink its color, and it turns only the hue of the
  ink that comes from the paper, so black stays black under many passes. The smudge is the empty brush, with the same rule,
  and the opacity of the pen says how strong it is.
  The lift of the pen changes nothing on the paper. The brush keeps the ink of the smudge for the next smudge: on ink it
  goes on with it, and on bare paper it starts clean. The dry icon of the mix menu, a sun over
  a drop, puts the fresh ink into the paper, where it moves less.
  The lines of the pencil and the vector lines stay. Refused: old paint that ink does not see, which felt like a bug.
  With the refill, each lift fills the brush with the last color set, which the tip of the
  paint button shows. A tap goes from one to the other. A color chosen in the tray, a tap on the
  board and a long press that fills the brush put the refill on. Refused: a lift that empties the
  brush, and a third level with paint that never runs out.
- **The brush is as wide as the width,** with no limit. Refused: a brush
  that stopped at 96 units, which froze the phone while the mix ran on the
  CPU.
- **Undo keeps at most 64 MB of paint.** The newest moments keep the paper
  under them, in whole tiles. Past 64 MB, the oldest moments keep only the
  points of their strokes. The undo of such a moment lays all the paint
  again from the base, with those points: the bare paper, or the paint that
  the host gave back last. Refused: a fixed count of moments, since 200
  moments of whole tiles reach hundreds of MB on any device.
- **The switch to wet keeps the strokes as ink** for the pencil, since a pen
  file keeps strokes and cannot keep paint. The small picture above the mixing modes
  turns all the ink into pixels: see [The finger](#the-finger).

The rest of this section is the prototype of Try it.

The board mixes paint in a small place. Wet paper does it on the whole page
of [Try it](#try-it). The Paper switch chooses **strokes**, as before, or
**wet**. It is the last box of the board, where a tap flips it. It is also
in the settings ring, at the upper right, where it flips on contact. The bar
shows it.

**In the prototype, all the drawing is paint on wet paper.** The switch to wet turns every
stroke of ink and every filled area into paint, so the brush mixes the whole
drawing. One step of undo brings the strokes back. The pen then lays paint,
not strokes. After a switch back to strokes, the paint stays, and new
strokes of ink are sharp above it.

**The brush has a load.** The bar shows the color on the brush and its load.

- **A pick fills the brush.** A lane, a tap on the board, or the lift of a
  stroke on the board gives the brush its color and a full load. In the pen,
  only a tap on paint fills it.
- **A touch lays paint from the load.** On bare paper it lays the color of
  the brush. On paint it mixes the brush into the paint that is there.
- **The brush takes paint.** At each touch it takes some of the paint under
  its center. A full brush takes little. An empty brush takes most, 12% at
  each touch. In the pen, a brush with a load of a half or more takes none; on wet
  paper, of 0.95 or more.
- **The load runs out.** A full brush is empty after 1500 px of strokes. An
  empty brush lays nothing on bare paper. It only mixes the paint that it
  crosses: it is a mixer. A new pick fills it again. On wet paper, the paint that it
  crosses turns it into the smudge.
- **The smudge moves the paint** on wet paper (Anna, 2026-12-26). Each lane holds the mean of
  what lies under it, front to back, bare paper too, and each cell goes toward this mean, up or
  down. So both sides of an edge get soft, and what some cells lose, the others gain:
  the total paint stays, to about 2%, since a lane reads 12 places and not each cell. Between two full
  paints, nothing gets transparent. The lane keeps a part of its paint, 85% after a third of
  a radius, so the trail goes farther out of a drawing; this only adds paint. A slow finger
  gives the same trail as a fast one. To tune: `carries` and `reads` in `Tune.res`. The board does not.
  Refused: a cell that never loses paint, where each shape kept its hard outline under the
  smudge, as on glass. Refused: a brush that pulls paint down to its own amount, which erased
  the ink. Refused: a smudge that drags each cell under it.
- **An almost empty brush is the smudge** (Anna, 2026-12-26), from the first paint that it
  meets until the lift: a little at a load of 72%, wholly at 35%. An earlier pass of the same stroke counts
  as paint; the brush knows it by the paper just in front of it. A brush that meets no paint
  keeps its line, which fades out. Refused: a brush that took a load from the paint and
  laid it as a hard line, so an edge stayed sharp.
- **The smudge has 24 lanes** across its way (Anna, 2026-12-26). Each lane holds its own color
  and amount. So a wide smudge along lines keeps them apart;
  across them, it gives one grey. The lanes turn with the way over half a radius, and a way
  back keeps them on their side. A dot has no way, so a tap of the smudge changes nothing. The
  tray shows the mean color, and the next stroke starts with it. Refused: one color for the
  whole brush, a round blur. Refused: 8 lanes, where a thin line fell between two. To tune:
  `lanes` in `Tune.res`. On a mobile pad, the brush has 3 lanes, since 24 were too slow on
  a phone. Refused: one lane, which mixed all that lay under the brush (Anna, 2026-12-29).
  `wet.html?lanes=3` compares and times it.
- **At 100%, a brush that mixes is wet** on wet paper: it takes the paint and lays it farther
  on. It gets drier with the opacity, down to 50%, where a touch lays 20% at its center and
  nothing at its edge (Anna, 2026-12-26). Refused: a dry brush at each opacity.

**The pressure sets the width of the line.** This holds for the brush on
wet paper and for the ink on strokes paper, while the pressure switch of the
board is on. A pen reports a pressure from 0 to 1, but a hand uses a small
part of that range. The width is a power of the pressure:

width = the pen's width × (pressure / 0.1)^1.7, from 1/16 to 4 times.

| Pressure | Width of the line |
|---|---|
| 0.02 or less | 1/16 of the pen's width |
| 0.03 | 0.13 times |
| 0.05 | 0.31 times |
| 0.07 | 0.55 times |
| 0.1 | the pen's width |
| 0.15 | 2 times |
| 0.2 | 3.2 times |
| 0.226 or more | 4 times |

The normal pressure, 0.1, is Anna's writing hand. On 2026-11-23 her lines
with pressure came out at 0.3 times the width of the lines without it, with
the normal at 0.163. A normal of 0.08 then made them too wide. On the trial
page, the two lines felt the same at 0.1.

The normal pressure is a setting of the pad, and 0.1 is its default. The
trial page of the playground, `pressure.html`, draws with a pen 20 units
wide. A switch turns the pressure on or off for the next lines, so a line
with the pressure lies beside a line without it. A slider sets the normal,
from 0.02 to 0.20. Each move of the slider draws the lines with the
pressure again at once. The normal that makes the two lines as wide is the
writing hand's. The page keeps only the slider's value, in the browser.

The power comes from Anna's [pressure trial](#pressure-trial) of
2026-11-15, with an Apple Pencil in Safari. She drew seven lines, one for
each width, with the marks shown. The last row gives the curve of the trial,
with the normal at 0.163:

| Width asked | 1/16 | 1/8 | 1/4 | 1/2 | 1 | 2 | 4 |
|---|---|---|---|---|---|---|---|
| Pressure of the line | 0.015 | 0.041 | 0.087 | 0.129 | 0.158 | 0.219 | 0.354 |
| Width that the curve gives | 1/16 | 0.10 | 0.34 | 0.67 | 0.95 | 1.65 | 3.7 |

- **A line has seven levels.** Each width took a pressure of its own, in
  order. So the hand controls the width of a line.
- **A dot has about four levels.** In 54 dots, the three smallest sizes took
  the same pressure, near 0.06, and the two largest took the same, near
  0.45. A dot of 12 px took 0.27, where a line of 12 px took 0.16. So the
  curve comes from the lines, and a dot comes out larger than a line.
- **Inside one line, the pressure moves.** The highest tenth of a line was
  1.2 to 2 times its lowest tenth. The slow follow of the brush hides most
  of it.
- **The record is small.** Seven lines are one pass. More lines, with the
  marks hidden, can move the two numbers of the curve.

**The start of a contact is not a measure.** Safari gives the pen one value,
0.08, for the first 12 to 30 ms of each contact. The page waits for the
first value that differs, when it comes in the first 50 ms. The line starts from that pressure, and the points
before it take it. Before this rule, no dot could be smaller than the dot of
0.08.

The brush is never thinner than 1 px. The width follows the pressure along
the stroke, slowly: the brush takes 120 ms to go about two thirds of the way
to a new pressure. So the tremble of the hand does not show in the width. A
mouse and a finger have no pressure: they count as normal. The last line of
the bar shows what the browser reports for the contact: the kind of pointer,
its pressure now, the most of this contact, and the widths of the brush for
both.

A stroke of ink keeps a width for each of its points, as a share of its own
width. So the eraser, a move, a reload and the switch to wet paper keep the
shape of the line. A stroke drawn with the switch off, with a mouse or with
a finger has one width.

The pen's width is the width of the brush at the normal pressure. The opacity is
how much a touch lays: half of the brush's paint in the center at full opacity, less toward
the edge. The mix is the mix of [Mix](#mix-m-a-painters-palette).

One stroke covers at most its opacity over the paint that was there before
it, and moves the color toward its paint by the opacity at most. A tap, or a
finger at rest, is then as light as the preview of the width; a second
stroke adds more.

#### The eraser on a line

The eraser hides the ink of a vector line under its band, and changes no other pixel (Anna, 2026-12-31: "Exact"). The
line keeps its curves, its pressure and its place, and remembers the bands of the eraser, its **cuts**. The GPU draws a
cut as a curve with no color, right before the ink of its line: it writes only the depth, and the depth test then keeps
the ink out of it. So a cut costs one curve, and its edge is as smooth as the edge of a line.

At the lift, a line is split where nothing of it shows any more: where the circle that the pen drew at a place lies
wholly under the cuts. An eraser thinner than the line leaves one line, until the gap is as long as the line is wide.
Refused: a cut across the middle of the line with one width for the whole line, which took too much where the pen pressed
lightly; a filled outline, which lies behind every line; circles that fit in what remains, which rounded fast changes of
the pressure beside the band.

#### The eraser

The eraser takes the paint off its band, and it cuts the ink as before.
Only the eraser removes paint: the brush never does, and the smudge only moves it (Anna, 2026-12-26). It
has an opacity, on wet paper:

- **One stroke takes at most the opacity off,** however often it comes back. A second
  stroke takes more: at 30%, one leaves 70% of the paint, and two leave 49%.
- **Its edge is hard at 100%,** and softer as the opacity goes down. At 30% and under, it
  fades from its center to its edge, so a few strokes along the edge of a drawing blur it.
- **The dry pencil lines** fade by the same share.
- **With ink, the eraser is a smudge that removes,** to lift light. At each pass, in one stroke too, it lifts 15%
  of the older paint and takes fresh ink as the smudge does, with the shape and the pressure of the brush. This ink
  never comes back. Its opacity says how strong it is: at 100%, a pass takes about 40% of the fresh ink. At the
  width and the opacity of the brush, it does about as much: it is 80% as wide as its setting says. The vector lines
  stay. With gouache, it takes all (Anna, 2027-01-02). Refused: a stroke that takes its opacity once, which felt
  like an eraser.
- **A change of brush keeps the ink fresh.** It dries with the dry icon, or at the first line of another
  brush that paints.
- **The vector lines, the paint of the brushes on dry paper and the board** know no opacity:
  the eraser takes all.

To tune: `softest` and `erases` in `Tune.res`.

Undo and redo bring the paint back, for the last 30 steps. A reload keeps
the paint.

**Cells of 2 px or pixels of the screen.** The bar has a switch, "paint:
cells of 2 px" or "paint: screen pixels". With screen pixels, one cell of
paint is one pixel of the screen: half a px on a Retina screen. The paint is
then as sharp as the ink, and a thin line keeps its width. The switch keeps
the paint that is there: each new cell takes the paint under its center.

Screen pixels have costs. On a Retina screen this stage has 16 times more
cells, about 1.6 million.

- A reload loses the paint: it is too large for the storage of the browser.
  The ink, the board and the settings stay.
- Undo keeps the paint of 3 steps, not 30. The switch itself removes the
  paint from the steps of undo.
- A touch of a wide brush changes 16 times more cells. On a computer, one
  move of a brush of width 48 took 1.3 ms, against 0.3 ms with cells of
  2 px. An iPad is slower.

**What wet paper costs.**

- The paint is in cells of 2 px, so a thin line of paint is soft. The cell
  under the pen takes the whole touch, so a thin line is as dark as a wide
  one, and about one cell wider than its width. Ink is sharp at every width.
- No stroke is kept. A finger cannot select, move or delete a line of paint.
- The file is an image. This prototype keeps 4 bytes for each cell: about
  400 kB for this stage, with paint or not.
- Each step of undo keeps a copy of the whole paper.
- `@epure/pen` needs a shader to do this at the size of a page.

## Pressure trial

The pressure of a pen is a number from 0 to 1, but a hand uses a small part
of that range, and not in equal steps. This trial records how a hand presses
for a size, so that the curve from pressure to width can come from measures.

<div class="pressure-trial"></div>

Each lane shows one size, from 1/16 of 12 px to 4 times 12 px. The first
button chooses what you make: **lines** or **dots**. A dot and a line do not
press the same, so the page keeps them apart.

- **Lines.** The head of a lane shows a line of its width. Under the head,
  draw a line down the lane: press as you would to get that width, and keep
  the pressure steady. Draw about five lines in each lane, from the thinnest
  to the widest, then once more in any order.
- **Dots.** The head of a lane shows a dot. Under the head, make dots: press
  as you would to get a dot of that size.

The second button hides or shows the marks:

- **Hidden** is the first state. A line leaves a thin trace and a dot leaves
  a small cross, the same at every pressure. So the hand shows what a size
  feels like, and it does not adapt to the curve of the page.
- **Shown with the curve** draws each mark at the size that the curve of the
  page gives. A line follows the pressure slowly, as the pen does. Use it
  after the first pass, to see if the curve reaches each size. The record
  keeps which state each mark had.
- A finger does nothing here. The mouse makes a mark at pressure 0.5, to try
  the page.

The page keeps each contact: lines or dots, its lane, the kind of pointer,
its tilt at the start, and every sample: its time in milliseconds, its
pressure and its place. It asks the browser for all the samples between two
events. It does not count the value that Safari repeats at the start of a
contact.

- **The pressure of a dot** is its hardest pressure.
- **The pressure of a line** is the median of its pressures, without the
  first 15% and the last 15% of the line, where the pen lands and lifts.

The head of a lane shows the number of its marks and the median of their
pressures. The table gives, for each size, the median, the quarters, the
least and the most, and the median time of a contact.

The record stays in this browser across a reload. **Copy the record** puts
it on the clipboard as JSON, and **download the record** saves it as a file.
Give the JSON to the session that works on the curve. **Remove the last
one** and **clear** act only on what the first button shows, lines or dots.

The normal pressure, at which a line takes the pen's width, is a setting.
Refused: a fixed normal pressure, with a reload for each value, since the
person must see the width change under a slider.

## Wells (W): a tray of tools

The hold on the page that opens the tools is not pleasant enough. The board
shows a better way: a small thing that floats, that a finger moves, and that
a finger tap hides. Wells puts the tools on such a thing, the **tray**, and
the page keeps one use: to draw. "Palette" already means a set of colors, so
the tray takes another word.

Choose **W** in the ring of the Palette cell, at the bottom, then try it in
[Try it](#try-it). Under Wells no ring opens on the page, so the **W** button
of the bar leaves Wells: a click shows a hidden tray, or else goes back to
the palette before. The button also enters Wells.

**The tray is the croquis's.** On top, four buttons only: undo, the color,
the line and the eraser. Under them, rows of wells, seven a row, on the
tray's white: no box and no paper under them. Then the rows of options,
the brush options above the paint options, the help line, and the board of
paint. A handle under the tray opens the board and sizes it. Everything else lies in the options: nothing on top but the four
buttons, and no text on the tray but the help line.

**The tray takes the host's theme.** Its background, under the wells, the
options, the help line and undo and the eraser, is the host's panel color
(`--pen-tray-panel`, from `--pen-palette-bg`, white without it; the
pages' light and dark themes give their own) at 85%, a little transparent.
It takes no 15% of the text color, as the hexagons' tray color does: on a
dark theme that tint looked like a white veil. The signs and the help line take the text color
(`--pen-tray-text`), undo and the eraser at 80% of it; the thin edges, the
dashes of an empty well and the handle take the border color
(`--pen-tray-border`). Every selection, or thing that is on, has a ring of
1.5 px in the contrast color (`--pen-tray-contrast`): a toggle, the
eraser, a selected well, and the color and the line while their row
shows. The line keeps its white face, the board is opaque, and the help
mode keeps its blue. A host such as lea gives its palette colors, so the
tray takes its look. Refused: a black or white veil that ignores the
host's theme, with black or white icons and a black and white ring.
Refused: settings for the tray's colors.

```
   (undo)       ( ● )( · )        (eraser)      the bar
 ╭──────────────────────────────────────────╮
 │  ●    ●    ●    ●    ●    ◌    ◌          │  wells, seven a row
 │  ◌    ⊙    ⊙    ⊙    ⊙    ◌    ◌          │
 │  ═    ⟋    ◕    ○    ▤    ◊    ◇          │  the paint options
 │  ↷    ◣    ▯    ◎    ✋    ⌫    ☝          │  the brush options
 │  Pressure                                 │  the help line
 │  Press harder with the pen to draw a…     │
 ├──────────────────────────────────────────┤
 │              board of paint               │  under the handle
 ╰──────────────────────────────────────────╯
                   (···)                       the handle
```

**Floating or mobile.** On the iPad and the desktop, the tray floats, two
rows of wells, at about 0.7 of the croquis's sizes, since a pen needs no
large touch zones: the color is 38 px, undo, the paint button, the mix button and the eraser 30, the line 48, a
well 30, on a tray as wide as the board, 288 px, padded 8, with 6 between
the rows. The wells and the options lie on one grid: one cell size, the
well's, and one pitch; an option that is on has its ring on its edge. A phone
host passes `Pad.make(~mobile=true)`, and the play page `?mobile`: the tray
is docked at the bottom and never moves. It is the iPad's tray, 1.4 times
larger, so a well is 42 as a tube of the croquis: it takes the width of the
window, and the board reaches the bottom of the
window. It starts with no wells, the ring and wet paper (Anna, 2026-12-26). With
no wells, a drag up on the eraser opens the board, as a drag on the handle. With
wells, the handle takes the place of the last well that shows, with a
pill as wide as the cell. Refused: the pill alone over the top of the
board, which a finger could not drag, and a strip between the panel and
the board. The floating tray never docks: it stops at the edge of the window, keeps its handle in its
strip, and any drag moves it away. Refused (Anna, 2026-12-24): a tray that stuck to the bottom of
the iPad, with its handle in the last well. The paint button and the mix button lie only in the bar: no option repeats. A brush
chosen in the styles always has the refill on. The sizes are px times the size unit, as the croquis's rem, so a phone
that asks for the desktop site keeps the same size on the glass. Docked is
only meaningful on a phone, so the option is named `mobile`. Refused: the
name `docked`.

**Mobile and the finger.** With `mobile`, the finger mode is always on,
and the paint options show no finger switch: a phone has no pen, and two
fingers already pan and zoom. Refused: the switch on a phone, where a tap on
it left a finger that turned no option, and no pen to turn it back. The
switch "zoom" (`screenWidth`) is on at the start, as on the croquis: the
dial of the line is continuous, 28 px for each octave. The device keeps the
person's later choice of the zoom (`zoomChosen`). A finger then draws, and acts on every
part of the tray with the features and the gestures of the iPad: nothing
else changes. A finger hides what it touches, so a ring for a finger is
larger and lies up: 1.5 times the pen's on a mobile pad, with a square of
148 px, and 1.4 in finger mode on the iPad. The lift of the dot and
the small drop grow with it, and the thin dot just above the finger is the
point that selects, with the small drop at the ring's top left showing the
color. The dot moves as the finger, with no faster way.

The ring is the one of the pencil: see
[Ring](#ring-one-band-and-a-square). Under a finger, the ring also leaves room for
the hand: from the center, for each hue, the finger reaches the four edges of the
square, with 10 px free at the edges of the window. So a very light yellow becomes a
very dark purple in one move. With no board on a phone, only 70 px lie under the
color button. There, the ring moves by 15 px for half of the colors, and by 62 px at
most; with room, it never moves. A mean change of color takes 140 px of the finger
there, and 128 px with room. Past the outer edge near the window's edge, the finger
may have no room for the farthest colors; the center always reaches them. Refused: a
dot that always starts on its color and moves faster than the finger near an edge.

Refused: another design for the finger. Refused: the pen mode at the start
of a phone, where a finger only moved a tray that cannot move. The phone
page uses this tray: see [The finger](#the-finger).

Every cell lies where `Tray` puts it: the view gives its place and its size
from the pure layout, so the view, the machine and the scenarios agree.

The tray and the ring have one size unit. It is 1 px, but a phone that asks for the desktop site
lays the page out at 980 px and shrinks it. There the unit is the width of the layout over the
width of the glass, so each thing keeps its size on the glass. The unit is 1 with no touch, and
when it is 1.15 or less.

Refused: the old tray, with the pen cell, a row of tools, a row of
Settings, a page row under it and a grip: it held too much at once.

### The wells

The tray keeps fifteen wells and shows the first fourteen: the fifteenth
has no cell, and nothing migrates. A well holds any of three things: a
color, an opacity and a line. Each thing stands alone. A line is a width
with its options: the pressure, and the drop on wet paper. One rule says
what a well gives: **a well gives what it shows.**

| The well holds | It shows | A tap gives the pen | The pen keeps |
| --- | --- | --- | --- |
| a color | a disc filled with the color | the color | its opacity and its line |
| an opacity | a circle half filled at that opacity | the opacity | its color and its line |
| a line | a black dot on white | the width, the pressure on or off, wet or dry paper | its color and its opacity |
| a color and a line | a dot of the color on white | the color and the line | its opacity |
| nothing | a dashed circle | nothing: the well takes the pen's color | all it holds |

The dot of a line follows the logarithm of the width, from 18% of the well
for the thinnest line of the wells that show to 60% for the widest, so the
sizes read against each other: in the first tray, 1.5 is 18%, 3 is 30%, 8
is 48% and the highlighter's 16 is 60%. The color shows, and a line never
looks like a color alone. Refused: one scale from 0.5 to 32, where the lines
of the first tray had dots of about one size. A color or a line shows at the opacity of the
well. A well for which the eyedropper picks has a ring around it.

Refused: a brush, a width and an opacity in one thing. An opacity set on a
color then gave the well a width too. Refused: the signs in the corners of
the old wells, the opacity written as `35`, the width as `1.25`, the
pressure as a triangle: the well options show them. Refused: a
box or a paper under the wells.

The tray starts with the five colors of the lanes, three lines at 100% and
one highlighter: a wide amber line at 35%, from the ninth well.

A tap on a well with the pressure turns the pen's pressure on, and a tap on
a line with no pressure turns it off. A tap on a well leaves the paper as
it is. A tap on a well with no line keeps the pen's pressure. A saved well
with a drop reads without it, and one with the pressure and no width reads
without the pressure.

### The well options

A tap on a well chooses it: the pen takes what it holds. A hold on a well,
150 ms for the pen, edits it: it opens the well options above the
paint and the brush options, linked to the well by a line and a lane (22% of the contrast color), the well lies in a large circle of that color, with no other ring (Anna,
2026-12-28), and the pen stays as it
is. Refused (Anna, 2026-12-28): the well options in place of the others. The well options change the well only, never the pen. A well has no ring of colors and nothing
else. The options are toggles of what the well keeps: its color, its line,
its opacity, its pressure, its brush with its mixing mode, then at the far right its lock on the
Teacher color (first row) or its zoom (second row), and empty.

- **A toggle that is on**, the well keeps that thing, has the ring;
  off, it has none. Refused: a black background, much too visible.
- **A tap on a toggle that is off** gives the well the pen's value.
- **A tap on a toggle that is on** gives the well the pen's value again when
  it differs, and else takes it away: take again, then drop.
- **While a well is selected**, what the person changes on the pen goes into
  it at once and turns its toggle on: a new color from the ring of the color
  button or the pick, a width or an opacity from the line button, the
  pressure from the brush options. The pen changes too, and the
  well shows it during the move. The toggles then take back what she did not
  want. A new color: hold the well, choose the color with the color button.
  Refused: changes that do not reach the selected well.
- **A well copies another through the pen:** tap the first well, hold the
  second, tap its toggles.
- **The pressure** is on or off: a tap turns it over. It gives a well with
  no line the pen's width. A well keeps no drop: the drop is the pen's, in
  the brush options.
- **The brush** is one of the styles of the paint button, with its mixing mode: gouache, ink, the pencil, the
  vector lines or the fill (Anna, 2026-12-31). The option shows the icon of the brush, and the sign of the mode in
  its corner. A tap on the well gives both to the pen. Refused: the name of the brush in words, and a
  brush that waits while the pen draws vector lines.
- **Teacher** locks a well of the first row on the Teacher color of its place, from 0 to 4: a color that
  follows the theme and the page, above all the black or white of the first well. The lock holds only the
  color. The last two wells of the row lock their line, 1 and 10. A second tap frees the well, which keeps
  what it holds. A new tray has the Teacher colors in its first five wells, unlocked.
- **Zoom** keeps the line of a well of the second row as wide on the screen at any zoom. The well turns the
  switch zoom on, and a line with no zoom turns it off again, but never a zoom that the person chose.
- **Empty** clears the well, and frees it.

The color, the line and the opacity show the well's value while it keeps
one, and the pen's while it does not. A tap on the color closes the well
options and the paint options (Anna, 2026-12-28). A tap on a well closes the well
options, and the paint and the brush options stay as they were.
Refused: a hold that loads the well into the pen, and well options that
change the pen: a well could not take another's values.

Refused: the ring of a well and its hexagons, its width and its opacity:
the pen sets them, and the well takes them. Refused: the eyedropper of a
well: the pen picks, and the well takes the pen's color.

### The bar

- **Undo.** A tap takes the last change back. A hold shows redo above it: a
  slide there and a lift, or a tap, does redo. Refused (Anna, 2026-12-26): a
  hold that repeats undo.
- **The color.** A disc of the pen's color, with a thick edge, as on the
  croquis. While the paint shows, on wet paper or under the Board, it shows
  the brush's color, as a rest loaded it or the paper mixed it, and the line
  button's dot too; it fills up to the load of the brush. With the eraser, it shows the ink that the
  pen gets back, and with a selection, the pen's. While the ring of the pen
  moves, it shows the color the ring reaches. A press opens the ring of the
  pen's color at once, with the pen on its color, as a press on the line
  starts its dial. A tap, a press and a lift with no move past 6 px, closes the
  ring and opens the paint options, or closes them: the ring may blink. The
  button has the ring while they show. Refused: the hold of 150 ms
  before the ring, which made the color feel slow beside the line.
- **The line.** A dot as wide as the pen's line writes now, in its color at
  its opacity. A drag sets the width and the opacity, as under
  [The line button](#the-line-button). A tap opens the brush options, or
  closes them.
- **The eraser.** A tap chooses it, and a second tap brings the pen back. A tap or a change on the color, on the paint button or on a brush brings the pen back too, and the paint button then toggles nothing (Anna, 2026-12-30).
  While it is on, its edge is the solid dark edge of the line button.
  Its circle, as wide as it erases, shows under the pencil or the mouse that hovers over
  the page, and no other tool shows one (Anna, 2026-12-31).
  Refused: a dark fill, much too visible. Undo and the eraser have a light
  background, `#fff6`, so a dark page does not show them much. A
  tap on a well with a color also brings the pen back. While it is on, the
  line button is its dial (Anna, 2026-12-26): a drag sets its width and its opacity, with
  the rules of the pen's dial, and the pen keeps its own. The button and the preview show a
  white round in a black edge. A tap on the line button, or a touch on the color, brings
  the pen back. Refused: a hold on the eraser that turned its width, with no opacity.

**The floating bar.** Floating, the bar takes the seven columns of the
wells (Anna, 2026-12-21): undo over the first, **the paint button** over the
second, the color and the line together in the middle, **the mix button** over
the sixth, and the eraser over the last. The four side buttons are as wide as a well,
30 px. Docked, on a phone, the bar is the same.

**The paint button** (Anna, 2026-12-29). Every pen has all the styles and all the mixing
modes, with no option of the host: no setting limits the creativity of people. A drag from
the button opens the styles at once, in a rectangle of 2 columns right above it. From the
row the closest to it: gouache and the smudge, the pencil and ink, vector lines and their
fill. Each keeps its place, and a left hand has the mirror. A long press opens them too.
The lift chooses; a lift on no
style leaves them open for a tap. The smudge is the brush in use. A tap on the button goes from the vector lines to their fill, or from a brush that
paints to its smudge. The button shows the style: a nib for the vector lines, a pointed brush for ink, a flat one for gouache (Anna, 2026-12-30). The tip has the color of the pen, and an
empty tip over a smear smudges. The smudge of the pencil moves its dry lines (Anna, 2026-12-30); the one of gouache or ink leaves them. The settings keep the brush. A
host limits only the zoom out and the number of wet tiles, for the performance of a phone.
Refused: a toggle for wet paper beside a list of brushes, arcs around the button, whose first
symbols were too far from it, a host that chooses the brushes, a long press alone to open the styles, and
the last brush beside the smudge, since a place that changes is confusing.

### The options

The paint options and the brush options may show at once, the brush options
above. Each button has a link to its options: a ring around it, a line and a lane behind the
options, of one color, 30% of the contrast color for the ink and 15% for the paint (Anna,
2026-12-26). The line of the color goes under the lane of the ink. Refused: over it, through its
options; a lane that grows up around its button. Both rows lie under the wells. Their icons are all of one size, seven a line,
in the thin lines of undo and the eraser. Floating, each stands under the
middle of a well. A row of more than seven goes on
to a second line, and each row starts on a line of its own. A long press on
an option starts the help mode. Refused: one row at a time, which closed the
paint options at a tap on the line.

**The paint options**, from a tap on the color, on one line of seven: the
most used first, on the strong side, then the things set once at the far
end. For a right hand, from the left: **pick** (the eyedropper for the pen,
the pipette of the hexagons; refused: the first sign, which looked like a
crutch), **fill** (the filled area) and **wet** when the host allows wet
paper, both only docked, the **finger**, on a phone the **theme** when the host gives its switch; the empty places; then
**turn the paper**, **ring or hexagons**, **paper**, **rows** and the number of the **palette** at the far right. A left hand mirrors
them. Rows: two rows of wells, then one, then none; mobile, one, none, two.

The paper opens its options under the paint options; a second tap closes
them.

- **The paper options.** The paper's sign is a sheet filled with the paper
  color, or only its outline with none. While its options are open, a disc, a
  line and a darker lane link them to it. The first line: the **color**, a
  disc that a tap gives the pen's color, a tap when it has it already clears
  it, and a hold opens its ring; the **pages**; the theme, when the host gives its switch to a tablet; and
  **no color** at the far right, which gives the first color back and erases
  no ink. The color is the color of the pages while they show, and else of
  the paper. Refused (Anna, 2026-12-28): one color for the paper and one for
  the pages, and a bin to clear, which looks like it erases the
  drawing. Two lines under them show all the choices of the page. The first: no
  **guides**, lines or squares, then no **margin**, a normal one (10% of the
  width from each edge) or a wide one (20%). The second: the **spacing** in
  mm, 5, 7, 8, 12 or 16. The choice in use has the ring. With no guides, the
  spacings are pale, and a tap on one shows the lines. Refused (Anna,
  2026-12-28): one sign for each, that a tap turns to the next choice. Over the images of a PDF there is no page.
- **Turn the paper**, beside the ring or the hexagons (Anna, 2026-12-30: it goes on and off often, and was too far
  in the paper options). The switch, off at first, lets two fingers turn the paper
  while they pinch and pan it. A tremble of the fingers, up to 1.5°, turns nothing. Each angle stays at the lift, and it is part of
  the drawing: the file and the preview keep it (Anna, 2026-12-29). Turned off, the
  paper goes back to 0°. Refused: a small angle that goes to 0° at the lift. The device keeps the switch.
- **The ring or the hexagons**, one sign that a tap turns: what a press on the color
  button opens. The hexagons of the fixed colors open around the press; a slide to a
  hexagon and a lift choose its color, and a finger selects with the dot above it.
- **The palette**, its number in a square. The tray has four palettes, and each holds all the
  wells (Anna, 2026-12-28). The paper and the pen are the same for all, and each palette has
  its own board of paint. A tap on the number
  opens the palette options, and a hold shows the four numbers above it, to change with one slide.
  The options: **1**, **2**, **3**, **4**, an empty palette pale; then **copy**, **reset** and **clear**.
  2, 3 and 4 start empty. Copy waits for a number: the open palette goes there. A number
  in use shows a question mark, and asks for a second tap. Reset gives the wells of a new tray, and clear
  takes all the wells away. These three change the wells, never the board. While the palette options show,
  undo and redo work on the palettes only: the copy, the reset, the clear and the paste. Refused: a second tap on
  reset or clear that took it back, and an arrow for reset, which looked like undo.
  The board then has a veil with **copy** and **paste**, to give its paint to the board of another palette, and takes
  no paint. An undo of a stroke on a board opens the palette of that board.

  A saved board reads as the ring. Refused: a board mode. Refused (Anna, 2026-12-28): the Teacher
  colors as a palette, which locked the whole first row: the lock is now an option of a well. A tray
  saved with it opens with the ring and its first row locked.

Refused: settings for the tray's colors, its fill and its ink as wells:
crazy hard to set, and a distraction; the tray takes the rule of the theme.
Refused: a bare circle for the paper, which did not say "page". Refused: a
paper color that cannot be cleared. Refused: the page as an option of its
own, and its row in place of the paint options: the page settings are the
paper's. Refused: the hexagons of the palettes around the pen.

**The brush options**, from a tap on the line: **redo** (a tap), **pressure**, **gravity**,
**zoom** (the setting `screenWidth`), the **finger**,
a hand that points: the finger mode, the **question mark** (the help), and the **hand** at the far end, since it is
set once (Anna, 2026-12-26). They fit in one line. While the pen paints, the shape and the fill
of the brush take the place of redo: a hold on undo still offers redo. The line button
sets the width and the opacity of the eraser while the eraser is on. Refused: a second eraser in the brush options,
useless beside the one of the bar.

**The finger mode.** On, a finger smudges or draws on the page, see
[The finger](#the-finger), and acts on the tray as the pen. Off, the pen mode: a
finger scrolls and zooms the page, and on the tray it only moves the tray,
from a well, an option, the handle or the bar, and acts on nothing. The
four buttons of the bar are the exception: a finger taps undo and holds it
for redo, taps the color for the paint options and presses it for the
ring of a phone, 1.5 times larger with its dot and drop, dials the line and
taps it for the brush options, and taps the eraser on and off; it taps the
handle to open or close the board, and drags it to size the board. The
device keeps the switch, in the setting `finger`, as what the pen holds. Refused:
the croquis's rules for the finger, the ring in the middle of the window
at a tap on the color, the sheet at a tap on the line and the ring of a
tube at a hold: the phone uses the mobile tray. Refused: a finger that
picks a well or turns an option in pen mode: a palm or the hand that holds
the iPad changed the pen. Only the four buttons of the bar, the handle and
the help answer it.

The rows of wells and the size of the board are saved, and sync with the
rest of the tray. The open row of options and the help mode are not saved.

A host that syncs sends only what stays once the tray is set up: the
wells, the board, the palette, the hand, the rows, the size of the board,
the drop, the paper and the width and the opacity of the eraser. What changes all the time
stays on the device: the pen's color, width, opacity and pressure, its
tool, the gravity, the finger and zoom switches and the place of the tray.
A color on the pen sends nothing; a color in a well goes with the well.
The paper row (desk, pages, guides, spacing, margin) belongs to the
drawing: the host hears it by `onPage`, not with the tray.

### The help mode

The question mark in the brush options starts the help mode. A line under the rows shows
the title of the option and what it does, for someone new: a short title,
then one or two plain sentences that say what a tap, and a hold or a drag
where it has one, does, with no word of the code (no toggle, no drop, no
opacity). For example: "Pressure. Press harder with the pen to draw a wider
line. Tap to turn it on or off." In the help
mode, no toggle shows on or off, and the part chosen has a blue background;
a well and the color keep their color inside a blue edge. A tap on any
part of the tray, a button, a well, an option, the handle or the board,
chooses it and shows its help, and does nothing else: no drag, no dial, no
paint. A well that holds something also goes to the pen (Anna, 2026-12-27). A tap on the part whose help shows, or a long press again, leaves the help mode. The question
mark leaves it from any part. The help closes with
the brush options: in the help mode, the first tap on the line shows its help, and the second closes both
(Anna, 2026-12-27). In pen mode, a finger taps the question mark too, and
its taps then show the help: that changes nothing of the pen. Refused (Anna, 2026-12-28): a long press on an
option for its help. It acts at its lift, as a tap. The paper and the page color
keep their hold for their ring.

### The ring of the pen

A press on the color button opens the ring of the pen at once, for the pen
and, in finger mode, for a finger. Its changes go to the pen, and to no
well. The ring lies right above the pen, with the pen's color under the pen, as
under [Ring](#ring-one-band-and-a-square). Refused: the ring centered on the button
with the pen in its center: it looked nice, but the person did not see where the
color was. A move along the band changes the hue, and the color button shows it at
once. A way out of the band, over the outer edge or into the center, opens the
square of lightness and strength. The ring closes at the lift. The paper and the
page color open the same ring, with the same center.

**The eyedropper.** The pick of the paint options starts it for the pen. The pick is on while it waits.
The next touch of the pen picks:

- **On a well**, the color that the well holds. A well with no color gives
  nothing: the pen and a swatch keep their color. The well picked from keeps
  what it holds.
- **On a line**, the topmost one under the pen, the line's whole look: its
  color, its width, its opacity and its pressure, as a well with the three
  things gives them. A highlighter line gives amber, 16 at 35%.
- **Elsewhere on the page**, the color that the screen shows under the pen:
  the paint of wet paper, the PDF or the page. With no color read, the lift
  changes nothing.
- **On the board**, the paint under the pen. The place at the lift counts.
  An empty place gives nothing.

The pen takes what was picked, and a swatch takes only the color. With a
selection, the selected lines take it. The eyedropper then ends. Its touch
draws nothing on the page: no stroke, no paint, no erase. On the board, it
lays no paint and mixes none. A second tap on the color button ends it with
no change. A touch of the pen on a button or an option ends it and acts as
usual.

While it is on, a disc at the tip of the pen shows the color under it, as a
ring around the point so the pen does not hide it. Over a line, it shows the
line's color. Over the board, it shows the paint. It follows the hover of
the pencil over the page and the board. With no hover, as with a mouse, it
shows from the touch and follows the pen while it touches.

The pad stays pure: it asks the view for the color under a point of the
window. The painter draws the ground, the paint and the ink again for that
one pixel, off screen, as for a snapshot, and lays it over the page's
background with the blend of the glaze when the ink glazes the page. The
canvas itself cannot be read: WebGL clears its buffer after each frame.

### The center of the ring

The way into the center opens the square of lightness and strength, as the outer
edge does (Anna, 2026-12-27). It is the shorter way: with the outer edge alone, a
change of color took 239 px of the finger on a phone with no board, and it takes
140 px now. The hue is the one where the pen enters the center. The ring of the
paper and the page color is the same.

Refused: a center that opens nothing, and a center that gives back the color before
the press.

Refused: hexagons or an eyedropper in the center of the ring: the palette of
fixed colors, the picker, the square hexagon, the width, the opacity and the
options. The eyedropper is the pick of the paint options; the width and the
opacity are the dial of the line button; the pressure and the drop are in the
brush options.

**The width.** The dial of the line button sets it. Up is wider and down is
thinner: four steps double or halve the width, 7 px each, with no widest
line. With the switch "zoom", 28 px double the width too, with no steps, and
right and left set the opacity, 10% for each 20 px past a safe zone of a sixth
of the tray's width on each side, or half of it under 100%, down to 10%, then slowly in half percents to 1%. The
preview of the line shows at the top left of the pen, at its top right for a
left hand. Refused: the steps with the switch, where a width on the
screen at any zoom has no common widths to fall back on.

The line shows above the pen, in the pen's color, and follows the pen, so the
pen never hides it. The line shows at the zoom of the page: what shows is
what the stroke will be on the screen. A width of 3 at zoom 2 shows 6 px
wide, and a thin line shows thin. The width is in pad units, so the same
drawing has the same width on the page at every zoom.

**The switch "zoom".** It is in the brush options: the setting
`screenWidth`, off at the start, kept by the device. With it on, a width stays
on the screen at any zoom: a new stroke takes the width divided by the zoom at
its start, so a zoom in gives finer lines. A width of 3 then shows 3 px wide
at zoom 2. The eraser keeps its width on the screen too. The finger turns it
on. Refused: the switch on for everyone, since a text written at two zooms
then had lines of two widths. Refused: with the switch, an eraser in units of
the page.

The width keeps no limit, on wet paper too, and its preview is a circle as
wide as the line, wider than the window if need be. Refused: a preview that
stopped at 200 px.

**The refused 0.** Every dial goes down to 0. The pen, the selected lines
and the eraser need a line: there a 0 cannot hold, and it shows in red: the
number written, and the line in the box above the pen. The red is
`--pen-refused`, `#e5484d` when the page gives none. The lift at that red 0
gives the lowest value allowed: 0.0625 for a width, 10% for an opacity.
While the pen is at that 0, the selected lines show that lowest value. When
the value reaches an end, the start slides with the pen, so a move back
changes the value at once.

Refused: steps of 5% for the opacity, which made the way from 0% to 100%
too long. Refused: a pen, a selection or an eraser that stopped at 0.0625
and at 10%: the dial stopped and did not say why. Refused: the double tap on
a well, which opened its tools.

### A change with a selection

While lines are selected, a change of color or width goes to the selected
lines. The pen takes the new color too, at the lift, so the color button
shows the color just chosen. The pen keeps its own width and opacity, and
the wells keep what they hold. A tap on a well gives the selected lines the
color, the opacity and the width that it holds. They keep the rest: a width
with no opacity keeps the opacity of each line. A move on the ring, on the
square, on the hexagons, or in the width or the opacity redraws the selected
lines as the pen moves, and the lift keeps the last look as one step of the
history. A cancel of the pen gives the lines back their look.

The tray shows the look of the selected lines. When they share one color,
width and opacity, the width and the opacity start from it. When the
selected lines differ, the change starts from the pen's width or opacity
and goes to all of them. A new width keeps the opacity of each line, and a
new opacity keeps its width. The ring still opens on the pen's color. A
line keeps a width and an opacity: with a selection, a 0 shows in red, and
its lift gives 0.0625 or 10%.

A tap that clears the selection gives the tray back the pen, with its own
width and opacity and the last color chosen.

### The place of the tray

The pen and a finger drag the tray by its bar, from the space around its
buttons, or from the panel around the wells and the options. In pen mode, a
finger drags it from any of its parts. A finger tap on the page hides the
tray, and a second tap shows it above and to the right of the tap, one row
of wells up and one well left of that: the tap lies one well right of the
bottom left corner of the whole tray, its board and its handle with it, and
one row under it, so under the board when it is open, inside the window. A
left hand mirrors it: above and to the left, one well right. Refused: the color button over the
finger, which put the wells far from the tap. Refused: the tap at the place
of the eleventh well, under the hand. A hold on the page opens
nothing. So the pen has nothing to wait for: its dot shows at the press, and
the line goes on from it. A left hand mirrors the tray: undo on the right,
the eraser on the left, the wells from the right.

The tray goes anywhere in the window, also far from the paper, over the
text of the page. It cannot go out of the window, and it stays below the
status bar of the iPad. A scroll of the page does not move it. With
`mobile`, it always shows, docked at the bottom, and nothing drags it.

### The palettes and the board

The setting `picker` names what a press on the color button opens: **R**, the ring, or **H**, the
hexagons. **T**, the Teacher colors in place of the first row, and **B**, the board, are gone: a
saved T locks the wells of the first row, and a saved B opens the board. `palette` and `palettes` hold
the number of the open palette and the wells of the closed ones, `boards` the paint of the closed ones, and they sync with the wells.

Refused: All colors (P), a palette of the palettes. It opened hexagons, and
the wells could not reach their width and opacity. A saved P reads as R.

**The board.** The handle opens it, as B does. A drag on the handle gives
the board its exact size: its edge follows the handle, row by row, up to
its 48 rows, and under 6 rows it closes. A tap opens the board at its last
size, 32 rows at first, or closes it. The tray stays in place. The handle
lies under the floating tray, where a drag down makes the board larger, and
over the top edge of the docked board, where a drag up does. It lies at the
right edge, inside the side of the panel, and at the left edge for a left
hand. Docked, it is only its pill, 44 by 22 px in a zone 48 px high, with no
strip behind it: the board starts right under the tray. Its zone, 48 px high, starts at the bottom of the cells and goes down, so it covers no option: over an open board, the pill lies on the board's edge at the top of the zone; Refused: a zone centered on the edge, which covered the last row of options, so a tap on the paper opened the board. Over a closed board, the tray ends a padding under its cells, and the pill lies on the bottom edge of the last well: a drag up from that well opens the board, and its tap and press stay the well's. Refused: a strip under the cells for the handle, which took the room of the page. Its thin edge, as
the edge of undo and the eraser, is at half its strength. Refused: a handle
in the middle, too visible. Refused: a strip across the window for the
handle. The size is saved and syncs with the tray. It moves and hides with the tray.
Floating, its bottom corners are round. The paint shows up to its edges:
no line on top. Refused: a line on top, which hid the first row.
Its rules are those of [Board](#board-b-paint-on-the-page): with the paint options
open, a stroke paints everywhere. With them closed, a touch on paint takes the color, and a slide
from paint picks a color: a dot shows the place, 44 px above a finger, and a drop the
color (Anna, 2026-12-26). A brush mixes with the paint ahead of it, and more as its load
runs out. The lift of a stroke takes no color. Refused: a tap that cycles fixed sizes, and a
drag that snaps to them. Refused: a drag on the handle that
moved the tray. On the iPad the handle was taken to size the board, and the
drag moved the tray instead: so the board seemed to neither resize nor
close.
Refused: the board above the wells, since the rows of options open between
them and the board would move.

### The line button

The line button shows the pen's line as a dot: its width as it writes at
the zoom of the page, its color and its opacity. A drag from it sets the
width and the opacity at once, each from the start of the drag, and fills
no well:

- **Up widens the line and down thins it,** with no upper limit, down to
  0.0625. In page units, it moves in the steps of [Width](#width): 28 px double
  it, in four steps, so lines fall back on a few widths. With the switch
  "zoom", 28 px double it too, with no steps (Anna, 2026-12-26: 80 px was slow). Refused: continuous widths for
  writing.
- **Right raises the opacity and left lowers it:** 10% for each 20 px down to 10%,
  then slowly in half percents to 1% (Anna, 2027-01-02), past a safe zone of a sixth of the tray's width on each side (a third in all), where a
  drag for the width keeps the opacity (Anna, 2026-12-22: half see-through ink came too
  easily; 30 px was too narrow). The zone is half as wide for a drag that starts under 100%
  (Anna, 2026-12-29). A left hand keeps right
  for more.
- **The numbers** of the dial, the width and the opacity, show small over the preview.
  With the switch "zoom", only the opacity shows, since a width on the screen says nothing about
  the line on the paper. An opacity of 100% does not show (Anna, 2026-12-26).
- **The center** of the drag keeps the opacity of the press, also after a move past 100% or 5%:
  only right of it raises the opacity, and only left of it lowers it (Anna, 2026-12-26).
- **The preview** of the line moves with the pointer, at its top left, as wide
  as a line drawn now. The lift gives the pen the width and the opacity, or
  gives them to the selected lines.
- **A tap** opens the brush options, or closes them.

### Not built

- Undo does not change the wells: what the well options cleared does not
  come back.
- Anna tried the first tray on the iPad and the docked one on a phone;
  these changes came from it. Playwright tried them, with a mouse, pen
  events, and on `?mobile` with touch events only.

### Open

- **Ink.** Water chooses between ink and paint here. A separate ink switch
  could put a line of ink over wet paper.
- **More options.** A row holds seven icons a line; an eighth, as the finger
  with wet paper, opens a second line.

## Palettes

The Palette cell opens a ring of six choices: All colors (P), Mix (M), Board (B), Wells (W), Teacher (T) and Ring (R). Wells took the place of Steps (N), which has no cell now. A palette has
five colors and a symbol. The symbol helps a person who cannot see the color.

All colors starts Compass from the strongest color of five hues: red, magenta,
blue, green and yellow. Its strokes reach the rest of the box: see
[Compass](#compass-muscle-memory). Steps starts from the same kind of five colors
and moves by regular notches: see [Steps](#steps-n-compass-by-notches). The Teacher
palette is fixed.
Counter-clockwise from 12 o'clock, it holds the text color, the theme's accent as
a contrast color, an orange, a purple and a green. The contrast color sits at 10
o'clock, next to the text color. The orange stands for the teacher's red. The text
color changes with the theme, and the other four stay the same. The orange, the
purple and the green stay apart for a reader with protanopia, deuteranopia or
tritanopia. They are lighter than text: on white, their contrast is between 2.7:1
and 3.5:1. An app can give each Teacher color with `--pen-teach-main`,
`--pen-teach-contrast`, `--pen-teach-orange`, `--pen-teach-purple` and
`--pen-teach-green`, and Teacher then draws with them. In a dark theme,
`--pen-paper-main`, `--pen-paper-contrast` and the others give the colors on a light paper. A stroke keeps its stored
colors for a page that gives none. A Teacher stroke remembers its cell, so a
drawing follows the theme of the person who reads it. Under Teacher, the first
ring is the whole choice: a stroke past a color opens no next group.
Refused: one lightness for the three colors, with 4.5:1 on white and on
black, since at one lightness a red and a green look alike to a reader with
deuteranopia. Refused: storing the page's token color in the stroke, which
would stop the stroke following the reader's theme.

<div class="teacher-picker"></div>

**The palettes of art works are gone.** Compass had 36 palettes in six families,
with colors taken from works of art. `docs/scripts/reach.mjs` measures the 34 of
them that were neither Teacher nor All colors, 170 colors in all:

- 152 of the 170 colors had a near twin, under 0.04 in Oklab, in another palette.
- 57 of the colors were greys. The median strength was 0.38 of the strongest
  color, and only 5% of the colors were at 0.9 or more.
- Inside a palette, the hues spanned a median of 55°. So a first ring offered
  few hues.
- Two strokes from any of them came no nearer than 0.047 to the magenta.

So the palettes repeated each other, sat far from the edge of the screen, and
did not lead to the strong colors. The Watercolor family drew at 45% opacity. The
pen has its own opacity now, so that family only repeated it.

## Compass: rules for the six colors

The first stroke chooses from the five colors of the palette. From the second stroke, a rule
makes the six colors from the color in the center of the group.

This section compares eight rules from the five colors of All colors. Halving ladder
is the rule of Compass. Every rule moves the strength as a share.
The page starts on green, where small changes are easiest to see. Choose another
hue with the buttons. Each row is a path of
five strokes. Each group shows the colors that the rule offers, with the chosen
cell outlined. The text under a group gives the lightness, the strength and the
hue of its center. The last hexagon is the color at the end of the path.

Under the paths, each rule has one gamut map for each number of strokes. A map
starts from the five colors of All colors, and it holds every color that a lift can stop on.
The top view looks down on the gamut: the center is grey, and strength grows
outward. A faint cell has only a few of its lightness levels. The strip under it
spreads the hue from left to right and the lightness from dark to light. A
narrow column at its left shows the greys. The pale background is what the rule
does not reach.

The text under a map scores it:

- **Covered** is the share of the sRGB gamut that the rule reaches, in blocks of
  0.04 in Oklab, about two visible steps. The bar shows the same share.
- **Colors** counts the different colors, in cells of 0.02 in Oklab, about one
  visible step.
- **Repeat** is the share of paths that land on a color that another path reached.

A good rule has a long bar, many colors and few repeats in few strokes.

<div class="compass-rules"></div>

## Storage

This section describes how the pen saves a drawing. `@epure/pen` reads and writes this
format. lea does not save it yet.

### Words

| Word | Meaning |
|---|---|
| Stroke | One line, from the moment the pen touches to the moment it lifts |
| Pen point | One position that the pen reports: its place, pressure and time. A stroke has about 52 of them. |
| Fit | The step that replaces the pen points of a stroke with smooth curves |
| Curve | One smooth piece of a stroke: a start, two control points and an end |
| Control point | A point that pulls the curve toward it. The curve does not pass through it. |
| Pad unit | The unit of place in a drawing. It does not change with the zoom. |
| Ink | What gives a stroke its color: a cell, a color or a lane |
| Brush | What turns the pen points into curves, and lays the ink along them |
| Window | The number of pen points that the brush fits into curves at one time. The default is 12. |
| Palette | Five colors with a name, such as Teacher or All colors |
| Place | The position of a color in its palette, from 0 to 4 |
| Cell | One palette and one place, such as "Teacher, place 2". In the rings above, a cell is also a shape that the finger touches. In this section, it always means the palette and the place. |
| Lane | One of the color positions of the first ring, with Ring. A lane keeps the last color, width and opacity chosen in it. |
| Theme | Light or dark, as the person who reads the drawing has chosen |
| Channel | An optional value at each curve end: pressure, time, altitude or azimuth |
| Tagged part | A piece of the file that starts with a tag and its byte length, so an app can skip it |
| Altitude and azimuth | The tilt of the pen: its angle from the page, and its direction around the point |
| Band | A horizontal slice of the drawing, 2,000 pad units high |
| Box | The smallest rectangle around a stroke |
| Ribbon | The triangles that the GPU draws for one stroke |
| Deflate | A standard method of compression, which browsers can read |

### What is kept

The file keeps what the person saw. While the pen writes, the brush turns its points into
curves, one window of points at a time. A curve finishes as soon as the three points after its
window exist, because they give its end tangent. So the part not yet fitted, behind the
pen, is at most 15 points long. A finished curve never changes. When the pen lifts,
the brush makes the last curves from the points that remain. No step fits that stroke
again, so a drawing stays as its author left it. The raw points of the pen exist only while
the stroke is written.

A later improvement of the fit changes new strokes only. Selection and erasing use
points along the saved curves. An older file that holds raw points is fitted once, when
it loads.

### Size

These numbers come from nine tries of a real topology course: 2,115 strokes and 110,548
points of the pen. The longest proof has 490 strokes and 24,479 points.

| Format | Bytes per pen point | All nine tries | Longest proof |
|---|---|---|---|
| JSON objects of raw points, as lea saves today | 67.2 | 7,256 KiB | 1,321 KiB |
| JSON with curves in base64, pressure and time | 3.3 | 354 KiB | 81 KiB |
| This format, pressure and time | 0.94 | 101 KiB | 22.3 KiB |
| This format, time, no pressure | 0.85 | 91 KiB | 20.2 KiB |
| This format, pressure, no time | 0.74 | 80 KiB | 17.6 KiB |
| **This format, no time, no pressure** | **0.65** | **70 KiB** | **15.3 KiB** |

The same longest proof as an image of 2120 by 2900 pixels:

| Image | Size |
|---|---|
| WebP, quality 60 | 100 KiB |
| WebP, lossless | 133 KiB |
| WebP, quality 90 | 150 KiB |
| PNG | 372 KiB |

The format is about ten times smaller than WebP at quality 90, and it stays sharp at any
zoom. A file of 20 MB would hold about 31 million points of the pen, or about 1,270 proofs
as long as this one.

### The file

The file is binary. Every number is a variable-length integer: seven bits in each byte,
and the top bit says that another byte follows. A signed number is stored in zigzag form,
so a small negative number stays small.

| Part | Content |
|---|---|
| Format number | It changes only for a change that an older app cannot skip |
| Tagged parts | The number of parts, then each part: its tag, its byte length and its bytes |
| Bands | Each band alone, compressed with raw deflate |
| Paint | Each layer of each tile of wet paper alone, in the order of the tile table |

| Tag | Part |
|---|---|
| 1 | The table of inks |
| 2 | The table of brushes |
| 3 | The table of widths |
| 4 | The band table. For each band: its number, its lowest point, its stroke count and its byte length |
| 5 | The band boxes. For each band, in the order of the band table: the left, top, right and bottom of its ink, in quarters of a pad unit, rounded outward |
| 6 | The page settings. Flags (pages on: 1, margin on: 2, a desk color: 4), the page color, the desk color when its flag is set, then the guides (none, lines, squares) as a place in that list, the spacing in mm (5, 7 or 8; any other value reads as 8), and the margin width (normal, wide) as a place in that list |
| 7 | The preview, always the first part. Its type (JPEG 0, PNG 1, WebP 2), its width and height in pixels, its frame (left, top, right, bottom, in quarters of a pad unit), then the file of the picture |
| 8 | The tile table. For each tile: its column, its row and its number of layers. For each layer: its kind, its scale, its coding (raw 0, deflate 1, WebP 2) and its byte length |
| 9 | The angle at which the person left the drawing, clockwise, in hundredths of a degree. A straight drawing has no such part |
| 11 | The mixing mode of each entry of the table of brushes, as a place in this list: over, multiply, add, subtract, lighten, darken, difference, pigment, hue, grain, flat, litmus, fluorescent, film, opponent, permute, solar, contrast, xor. A drawing where no line mixes has no such part. A stroke takes no byte more, since it holds the index of its entry |
| 10 | The canvas: its width and its height, in whole pad units, then the color around it when the host gives one. A paper with no end has no such part |

An app skips a part with a tag that it does not know. It can read the band table and
decompress only the bands that it shows. A file from an older pen has no band boxes, no
page settings, no paint and no preview. With no page settings, a file opens with the
defaults.

The format number is 3, and the pen also reads number 2. An older pen refuses number 3.
Refused: the number 2 again, since an older pen would open the file with no paint, and lose
the paint at its next save.

| Field of a stroke | Content |
|---|---|
| Order | The difference from the order number of the stroke before |
| Ink | An index in the table of inks |
| Brush | An index in the table of brushes |
| Width | An index in the table of widths |
| Flags | Straight pieces (1), paint area (2), single dot (4), width that follows the pressure (8), width that follows the gravity (16), cuts of a line (32) |
| Box | Left, top, width and height, in whole pad units |
| Count | The number of curves |
| Length | The number of bytes of the curves and the channels |
| Curve bytes | The number of bytes of the curves |
| Curves | The start point, and then the curves |
| Channels | The number of channels, then each channel: its id, its byte length and its values |

The order number is also the identity of the stroke. It keeps the time order across
bands, because crossing strokes and watercolor depend on that order. A deleted stroke
leaves a gap: the other numbers do not change.

A curve holds two control points and an end point. Each one is the difference from the
point before it. Coordinates are in quarters of a pad unit, so a point moves by 0.125
unit at most. The fit itself allows more than that.

The curves hold only places. Every other value is a channel. A channel has one value at
the start of the stroke and one at each curve end. The first value is whole, and each next
value is the difference from the one before. There is about one curve for each 11 points of
the pen. A stroke with no channel pays one byte, for the number of channels. An app skips a
channel that it does not know, so it still draws the stroke.

| Id | Channel | Unit | When it exists |
|---|---|---|---|
| 1 | Pressure, or the factor of the gravity | Hundredths | The stroke uses pressure or the gravity. With the gravity flag, each value is the factor of the width at that point, also in a file with no pressure. |
| 2 | Time | Milliseconds | The app turns it on, for example when a teacher records their voice while annotating a work |
| 3 | Altitude | Hundredths of a radian | A brush asks for tilt |
| 4 | Azimuth | Hundredths of a radian | A brush asks for tilt |
| 5 | Widths, as factors of the width of the line | Thousandths | The stroke has channel 1 and is not a paint area. The first number is how many values each curve has: 8 with the pressure, 1 with the gravity flag, and 1 for each straight point. Then come the value at the start and those along the line. The line feels no pressure again, so it keeps its edge. An older pen skips it and reads channel 1. |

Each channel costs about two bytes on each stroke, before compression, for its id and its
byte length.

- A **paint area** stores its outline as straight points, then its cuts: two points and
  a width each.
- An **erased part** of a line is a list of cuts, in the same form as those of a paint area. An older pen skips them and shows the whole line. The parts of a split line are strokes of their own: see [The eraser on a line](#the-eraser-on-a-line).

### Inks

| Ink | Content | On another theme |
|---|---|---|
| Cell | A palette name, a place, and the light and dark colors of that place. The fallback is the light color. A Teacher color uses it. | The reader's theme chooses the light or the dark color |
| Color | One color, such as `#272589ff`. Every other palette and the Compass use it. | Stays the same, so a dark color can disappear on a dark page |
| Lane | The number of a lane, from 0 to 4, and its color when the file was saved. The two theme lanes hold a light and a dark color. Ring uses it, while lanes exist. An older file can hold lane 5: its strokes show their saved color. | The two theme lanes follow the reader's theme. The others stay the same. |

A cell uses the name of the palette, because the order of the palettes can change.

The table of inks holds the colors, so the file alone gives the same drawing on any app and
any version. A later change to a palette changes only new strokes.

Each entry starts with one fallback color. Then a tag and a byte length give its kind and
its own data, and a plain color has no more data. An app that does not know a kind draws the
fallback, so a new kind of ink never hides a stroke.

A color is stored in sRGB as `#RRGGBBAA`, in four bytes. The pen makes its colors in OKLCH
and fits them to sRGB, so eight bits for each channel are enough. On a grid of 51,600 colors
of the pen, this moves a color by 0.0043 at most in Oklab, and by 0.001 on average. Two
colors look different from about 0.02. A wide-gamut color is a new kind of entry: it adds its exact color after its fallback.

### Brushes

A brush has two jobs. It turns the pen points into curves, fitted or not, and it lays the
ink along those curves. A brush that does not fit gives straight pieces, and a flag of the
stroke says so. The file stores only curves and straight pieces, for every brush. A brush
never stores data of its own, and a stroke cannot change its brush later.

A stroke stores the index of its brush in the table of brushes. An entry of the table holds
the id and the version of the brush, such as `pen@1` or `watercolor@1`, and its settings,
such as an opacity of 0.45.

The ink is drawn on canvas, so a brush can do more than a plain line: grain, texture or a
wet edge. The curves do not change, and only the brush reads them. Watercolor is a brush
in this format.

- **Version.** A new look for a brush gets a new version. A stroke keeps the version it was
  drawn with, so what the person saw is what stays.
- **Chance.** A brush that uses chance takes its seed from the order number of the stroke.
  So it draws the same stroke the same way each time.
- **An unknown brush.** An app that does not know a brush draws the stroke with `pen@1`. The
  stroke stays visible.

The brush adds about one byte to each stroke, before compression.

### Bands

A band is 2,000 pad units high and holds the strokes that start in it. Its entry in the band
table gives its lowest point, so the app knows when a stroke from a band above reaches the
view. A long note loads only the bands that it shows.

A band's box holds all its ink, with the width: each line is grown by its widest half
width, as the painter's R-tree grows it, and a paint area keeps its outline. A stroke that
goes down into the next band stays in its own band's box. `File.bandsIn(table, view)`
gives the bands whose box meets the view. A band with no box, from an older pen, counts as
meeting every view. `File.encode(…, ~withBoxes=false)` writes a file as an older pen did. The points of a stroke stay in pen
order, so the order by position applies to strokes, not to points.

A move changes only the start point and the box of a stroke, because every other value is
a difference.

### Paint

The paint of wet paper is in tiles of 256 by 256 pad units, with 1, 2 or 3 cells on a side of a
unit: the "scale", from the screen that made the drawing. The paint keeps it on another device. A tile
in the file has up to two layers, and a layer with nothing in it is left out.

| Kind | Layer |
|---|---|
| 1 | The cells with no loss: four half floats for each cell (lightness, chroma, hue, amount) |
| 2 | The cells as a picture, in the colors of the screen, with one cell for a unit |
| 3 | The same, with `scale` cells on a side of a unit |
| 4 | The dry lines of the pencil, over the paint, with a pixel for each cell |

The pictures are RGBA, and their colors are multiplied by their alpha. A reader skips
a kind that it does not know. A file of before 2026-12-29 can hold the kinds 2 and 3 in one tile:
large cells, and a sharper picture of the ink over some of them. It opens with cells of the finer
scale, and an older pen opens the files of now.

- **The loss is 1 by default.** Each byte goes to the nearest step of 3, so it moves by 1 of
  255 at most. A second save changes nothing more. `~loss=0` keeps the paint as it is, and a
  larger loss makes a smaller file.
- **WebP with no loss compresses the layers.** The pen depends on the
  codec, `@jsquash/webp`, so each host can open each file; a page loads it at its first use.
  With `~webp=None`, the pen saves with deflate. The
  decoder must give the exact bytes: a browser's own decoder multiplies the colors by the
  alpha.
- **A tile that did not change keeps its bytes** from the last save.
- `File.tilesIn(table, view)` gives the tiles that meet a view, and `File.readsTile` reads one.

Seven drawings made on an iPad, 2 pixels for a cell:

| Coding | All seven |
|---|---|
| No loss, deflate | 10,968 KiB |
| Loss of 1, deflate | 5,885 KiB |
| **Loss of 1, then WebP with no loss** | **3,733 KiB** |

A WebP with loss is refused. At quality 95 it takes the same place, it blurs the edge between
two strong colors, and each save loses more.

### Preview

The preview is a small picture at the start of the file. `File.previewOf` reads it from the
first bytes, so a chat or a list of files does not read the drawing. It also gives the frame,
the part of the drawing that the preview shows, so an app can open the drawing in the same
frame (`Frame.viewOf`).

`File.angleOf` gives the angle of the drawing, in radians. The preview is a picture at this
angle, and its frame is turned by it around its own middle. The region that the person
chooses at a save lies on the turned drawing (Anna, 2026-12-29). Refused: a drawing that
goes straight at the save.

`Saving.encode(pad)` writes the file of a mounted pad with its paint and its preview. `~look`
sets the preview:

| Field | Default | Meaning |
|---|---|---|
| `width` | 780 | Its width in pixels. The height follows the frame. |
| `format` | `Jpeg({quality: 0.8})` | Or `Png({alpha})`, or `Webp({quality, alpha})` |
| `frame` | `Close` | The part of the drawing that it shows |

| Frame | What it shows |
|---|---|
| `Close` | The place where the most happens |
| `Fill` | The most of the drawing with the least empty paper. Of several small drawings, the busiest |
| `Whole` | All the drawing, less its stray touches |
| `Box(bounds)` | The rectangle that a person or the host chose, in pad units |

The pen chooses the frame on a small map of the drawing, 128 spots on its long side. It tries
frames of five shapes, from 3:4 to 16:9, never narrower than half the width in pixels, so the
preview is not blurred. A stray touch, with less than 1 % of the drawing, does not count.
`~look=None` writes no preview.

`Saving.region(pad)` lets the person choose the frame on the drawing. It answers `Box`, for the
`frame` of the look, or `None` when the person goes back to the drawing.

```rescript
switch await Saving.region(pad) {
| Some(frame) => await Saving.encode(pad, ~look=Some({...Saving.usual, frame}))
| None => // the person draws again
}
```

- The drawing is 50 % dark outside the region, which opens on `Close`. A drag in the middle
  moves it, an edge or a corner resizes it, and a drag in the dark draws a new one.
- Two fingers pan and zoom the paper, and the region keeps its place in the window. At the end,
  the view goes back.
- The tray becomes the bar of the region: × in place of the color, ✓ in place of the line, and
  undo. The lane of the ink holds the text, and the lane of the paint the options: close, fill,
  whole, and square, which takes the smaller side. Docked, it stays docked. Floating, a drag
  moves it. A hidden tray shows for that time.
- Refused (Anna, 2026-12-26): dots on the edges, which distract, and icons with no text.

The host chooses the ground. With `alpha: true`, it is clear, so the preview takes the color
of the chat or the list: the desk color does not come, but the pages and a PDF do. With `false`, and
in a JPEG, it takes the color around the drawing. Ink from the dark theme is light, so it is
hard to see on a white ground.

Safari writes no WebP, so the same codec writes a WebP preview.

### Viewer

A host saves and shows a drawing with one line each:

```rescript
let pad = Pen.make()
<Pen.Draw pad />

let file = await Pen.save(pad)
await Pen.load(pad, file)
Pen.clear(pad)

<Pen.View file fill=true />
```

`Pen.save(pad)` lets the person choose the region of the preview, then gives the whole
file: `None` for an empty drawing, or when the person goes back to it. `Pen.load(pad, file)` opens it to go on with the drawing, with its paint, its
page and its angle. `<Pen.View file />`
shows the drawing of the file, not its picture, in the box of the host. Give it the first
bytes while the rest loads: the preview shows at once, in the place that the drawing takes.
The option `fill` covers the box with the frame of the preview, whose edges can be cut.
When the box changes its size, as when a phone turns, the middle and the angle stay.

A finger moves the drawing, and after a quick one it glides on in all directions, as a page
does. Two fingers zoom it and turn it, and each angle stays. Nothing draws on it. The close
button is the host's. Refused (Anna, 2026-12-29): a host that reads the file, gives the cover and
measures the box.

### Canvas

`Pen.make(~canvas={width: 300., height: 400.})` gives the drawing a canvas: a sheet of this size
in pad units, with its corner at (0,0). A thin limit shows it while the person paints. A margin of 24
units around it stays bare, so its edges are clean. Farther out, the person draws sketches and
experiments. A line crosses the margin and continues on the other side (Anna, 2026-12-29). Refused:
no paint out of the canvas, and a line that stays on the side where it starts. The drawing starts with the whole canvas in view.

At a save, the canvas is the preview, and the pen asks for no region. Its picture is upright, to the
nearest quarter turn of the paper. The file keeps the canvas, so `Pen.load` and `<Pen.View file />`
have it too, and it keeps the sketches. The picture and the viewer show only the canvas: no limit and
no sketch.

`Pen.make(~canvas={width: 1024., height: 768., around: "#d9ccb4ff"})` colors the screen around the
canvas. The canvas has the paper's color, `page.desk`, or `page.color` with the pages on. It fills both with no `around`. The file
keeps the color around, but a picture and the viewer show only the paper. The limit is dark on a
light paper and light on a dark one, in each theme.

With the pages on, the canvas is the one page: it has the color of the page, and its lines go from
edge to edge. A true A4 is 800 by 1131. Refused: the pages in the canvas, with an empty frame of 24 units.

The host proposes the canvas before the drawing starts (Anna, 2026-12-29). Refused: a button in the
paper options, since the choice comes once, before the drawing. A vector line that goes out
keeps its points. `Export.pdf` with `~canvas` gives one page of the size of the canvas, with no sketch.
An export to SVG draws the sketches and the margin too.

### Painting

The cost of a pen move must not grow with the number of strokes, and a pan, a zoom or a
resize must not paint pixels again. So the GPU draws the ink. Each frame draws the strokes
that meet the view again into one canvas the size of the view, over the page the app gives.

**Each finished stroke is a list of cubic curves,** and the vertex shader cuts each curve
into straight pieces. It counts the pieces on the screen with Wang's formula, so each piece
stays within a quarter pixel of the curve. A zoom changes the count and builds nothing
again, and a straight line is one piece. A curve takes 16 pieces at most: when the pen
fits a curve, the CPU splits it in two until it needs 16 pieces or fewer at zoom 32, the
largest zoom (3200%), on a screen of pixel ratio 3. A straight line becomes curves with their controls at the thirds,
and a dot is one curve of no length. A stroke whose points all lie within its width of
the first one, such as a pen tap that trembles by a few tenths of a pixel, is kept in
straight pieces through its points, not fitted: fitted, it was one short curve that turned
sharply, its two half discs faced different ways, its strip was too short to join them, and
the dot lost a wedge or a flat side. A straight piece is round at both ends, so the dot is
whole.

**The ribbon follows the curves** at half the width on each side. A half disc at each end
of each curve makes a round cap at each end of the stroke, and a round outer side at each
sharp turn. A half disc is a polygon, so the edge keeps its 4 samples to a pixel. Its count
of sides follows its radius on the screen, within a quarter pixel too. The half width and
the time the pen wrote the ink go from one end of a curve to the other.

**The sides lean with the width** (Anna, 2027-01-01: a very wide line looked like a
succession of circles). A curve is cut where its half width bends by more than 0.05 unit, and
each side touches the circles at both ends. The cuts are only in the drawing: see
`Curve.widened` and `Curve.lean`. Refused: a finer fit, which adds points to the file.

**A curve takes 4 texels of a float texture:** its four points, the half width and the
time at each end, how far along its stroke it starts, its length and its stroke. A second
texture gives each stroke its color, its depth, its number and its length. The shader reads
them with `texelFetch`. A draw call gives each curve the same count of vertices in one
triangle strip: as many as the most pieces and the most sides that the zoom and the widest
stroke of the call need. A vertex finds its curve, its place on the curve and its side from
its number. A vertex that its curve does not need lies on the curve's end and draws nothing.
When the largest zoom was 8, a curve of a thin line took 18 vertices at zoom 1 on an iPad,
and 44 at zoom 8. The splits at zoom 32 give 1.65 times more curves, on 5 recorded cases,
but each takes fewer pieces at zoom 1, so a frame there draws about 20% fewer pieces.

**All the finished curves lie in one table,** in the order of the strokes. Translucent ink
needs that order to blend right. A new stroke is always on top, so its curves are added at
the end of the table, and only they are sent to the GPU. A delete, an undo, the end of a
move or a new theme builds the table again.

**A frame draws only the ink that meets the view.** An R-tree holds the box of each stroke,
grown by its widest half width, and the box of each paint area. A new stroke adds its box,
and a new buffer builds the tree again. The painter asks the tree when the view, the size
of the canvas or the strokes change, and keeps the answer until the next change. The
strokes it finds are ranges of the table. Two ranges are drawn in one call when they touch,
or when fewer than 64 curves lie between them: the GPU clips a few out of view faster than
it takes one more call. So the cost of a frame follows the ink in view, not the whole
note.

**A pan or a zoom changes a few uniforms,** and a resize changes the size of the one
canvas. No pixels are kept outside the view. The ink that comes into view is drawn from the
table: no part of it is built again.

**The ink is transparent and stays apart from the page.** Its layer takes
`isolation: isolate`, so a PDF or a chart under it keeps its own colors. Each stroke is
laid at its opacity. Watercolor is 45% opaque, so two strokes that cross get deeper.

**The host chooses how the ink meets the page,** with the `mode` of `ScribbleView`. With
`cover`, the default, the ink hides what is under it. With `glaze`, the page shows through:
the whole layer multiplies a light page and screens a dark one, so a color over a PDF's
black print keeps the print black. lea uses `glaze` to highlight a PDF. The mode is the
same for every stroke. Over a backdrop, the ink glazes only the pages, and covers around them.

**Each pixel of a stroke is drawn once,** so watercolor stays even where a stroke crosses
itself. Each stroke has a depth, the newest nearest, and the depth test lets one stroke
write a pixel only once. The canvas has 4 samples to a pixel, and each sample is fully in
or fully out, so the edges are smooth and the test stays exact.

**A paint area** is a mesh of triangles, built on the CPU, and drawn behind every line,
through the stencil. A fan of triangles from
the first point of its outline inverts the stencil: the pixels that an odd number of
triangles cover are inside, even where the outline crosses itself. The eraser's cuts clear
the stencil, and one rectangle lays the area's color where the stencil is set.

**While the pen writes,** the live stroke has two small textures of its own, drawn last.
Each curve the pen freezes is written once. The tail of points behind the pen becomes
straight curves, written again at each move, so a move sends only the tail. A translucent
stroke is light as a whole also while the pen writes: all its curves have one depth, and
the depth test writes each pixel once.

**A hit test** asks the R-tree for the strokes near the point, then measures the distance
from the point to each of their curves. A ribbon covers a point within half the width of
one of its curves. A paint area keeps its triangles for the test.

**A selection that moves** keeps its place in the table. The frame draws the other
strokes, then the moving ones whole, on top, at the finger's offset. When the finger lifts,
the strokes take their new place, and the table is built again.

### What other products do

| Product | What it stores |
|---|---|
| [PencilKit](https://developer.apple.com/documentation/pencilkit/pkstrokepoint-swift.struct.md) | Control points with time, size, opacity, force and tilt, in opaque binary |
| [tldraw](https://tldraw.dev/sdk-features/draw-shape) | One start point and small deltas in base64, about [80% smaller](https://tldraw.dev/releases/v4.3.0) than JSON. A shape ends after 600 points. An [R-tree](https://tldraw.dev/sdk-features/performance) finds the shapes in view. |
| [Excalidraw](https://docs.excalidraw.com/docs/codebase/json-schema) | JSON points and an array of pressures |
| [Rnote](https://github.com/flxzt/rnote) | Gzipped JSON |
| [InkML](https://www.w3.org/TR/InkML) | XML traces, a W3C standard |

[Concepts](https://concepts.tophatch.com/en/media) says that its strokes are vectors. It
does not publish its file format or the design of its engine.

<script type="module" src="./lanes.js"></script>
<script type="module" src="./teacher.js"></script>
<script type="module" src="./shaders.js"></script>
