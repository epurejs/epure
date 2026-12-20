# Move the finger croquis into the pen

## State (2026-12-20, night)

- Groups A, B and C are built in `pen/`, not committed: 781 of 812 scenarios pass. The 31 that fail are the scenarios of groups D and E (Board 5, Gestures 10, Page 4, Tray 2, Wet 9, and `Phone.feature`), with no steps yet.
- Each group runs in a sub-agent with the brief `brief-for-the-groups.md`, beside this page, and the list of its features.
- Next: group D, with a first `pen/phone.html` where the finger draws, so Anna can try it on the phone (pen dev server, https://ma.tail8e99c9.ts.net:8444/phone.html). Group E then gives it the phone view.
- The croquis `finger/` is frozen as the reference: its files are read-only, and a copy is in `~/git/epure-finger-croquis-2026-12-20/`. Its decisions are in the epure card "A croquis to draw with the finger in a chat". Do not rewrite it.

## Plan

- [x] Create the card, with the features to move
- [x] Analyse what moves, how, and what changes in the pen (sub-agent)
- [x] Anna decides the open questions
- [x] Write the scenarios in the pen's `.feature` files: 94 new, in Board, Wet, Ink, Tray, Page, Gestures, Painting and the new Phone
- [x] Bind and build, group A: the ring, the size unit, the width on the screen at any zoom, the paper color in undo
- [x] Group B: the brush with a load, one brush, the wet brush at 96, the pen cell shows the load
- [x] Group C: the undo budget of 64 MB, the gravity
- [x] Group D: the option `finger`: a finger draws, the take-back, the still finger, the rests, the switch to wet, the fixed page
- [ ] Group E: the phone view, the line button, the tubes, `holdsBack`, `pen/phone.html`
- [ ] Build lea, and try the phone page (Anna)
- [ ] Change PEN.md where it repeats a rule that changed: lines 137, 778-785, 856-873, 1238-1241, 1376; the width "at the zoom of the page" near 133 and 1542; in the Storage table, flag bit 16 for the gravity, and channel 1 that also holds its factor; the zoom 8 of the splits near 1712 and 1729 becomes 32; the switch "zoom"
- [ ] Build in the pen, one feature at a time
- [ ] Erase `finger/`, and its line in `pnpm-workspace.yaml`

## Built, group C

- Undo keeps the patches of the newest moments up to 64 MB (`Pad.paintBudget`). An older moment keeps what it laid: `Brushed` (the points, the brush, the settings and the zoom at the start) or `Wiped`. Undo of such a moment lays all the paint again from the base (the bare paper, or the paint the host gave). Redo lays only its own points. 62 undos take 0.3 s, 62 redos 0.2 s.
- Bug fixed in `Wet.writable`: `Dict.has` in place of `Dict.get`, so a tile that a stroke created is not copied again at its second write.
- The gravity: `Ink` `byTilt`, `swayed` (50 ms), `uphill` 5, `downhill` 1/12. `pad.tilts(beta)` takes the tilt from the view: the pointer type lives in `surface/`, so the tilt does not ride on each Touch pointer. Only a stroke started by a finger takes the factor; a pencil keeps its pressure. Each point keeps its factor as its `p`, and a file marks it with flag bit 16.
- `Browser.tilts` listens to `deviceorientation`; `asksTilt` asks for the permission once, when a finger lifts.
- The brush on wet paper ignores the gravity.
- A stub of the finger option: `Pad.make(~finger)` and `Gesture.step(~finger)`, where one finger draws like the pen. Group D builds on it.

## Built, group D

- `Gesture`: a state `Drawing`; `TakesBack` (a second finger before 250 ms), `Picks`, `Loads`, `rests`. After a rest on wet paper, a move past 6 px starts the line again.
- `Wet`: each tile can hold `crisp`, a picture at the sharpness of the screen (`ceil(zoom × ratio)`, from 1 to 8). A brush that touches a cell clears its pixels. `dab` and `stroke` take `~within`: no paint outside the page.
- `Pad`: `wetPage`, `rasters`, `image(~scale)`, `framed`, `pageBox`; the switch to wet is one moment (`Soaked`), and the 64 MB replay knows it. With `finger`, the drop starts empty and `screenWidth` is on.
- A still finger on a line takes the line's color; on paint, `samples ~exact`. The first screen is the pane at (0,0), zoom 1; the page grows when a later switch finds ink out of it. Paint saved as text loses its crisp picture: it reloads as cells of one pad unit.
- Changed for every pad: a tap on a well with the empty drop empties the brush, even when the drop was already empty, as `Wet.feature` says.
- Two Wet scenarios expected a mix where a full brush covers: they now expect the pure paint, as the croquis does.
- Left to group E: the view kept inside the page, and a color of the desk around it.
- The page to try: `pen/phone.html` (`Phone.res`), with `finger`, wet paper allowed, the gravity on, and the pen's tray.

## Built, the two buttons

- The second row is [pen cell = color] [line], then wells 8 to 13: `Tray.lineColumn`, `Tray.wellColumn`. Well 14 stays stored with no cell (`Tray.shown = 14`).
- A tap on the pen cell opens the pen's ring at once, centered (`Tray.centered`, state `Ringing`); a touch off it closes it with no change. A hold still opens the ring at the pen. The eyedropper of the pen now starts from the picker of the pen's ring, no longer from a tap on the pen cell.
- The pen cell shows a circle of the pen's color, as on the croquis, filled up to the load while the paint shows. It no longer shows the width and the opacity: the line button shows them.
- The line button: `Tray.fingerDial`, `fingerOpacity`, state `Dialing`, action `Dials(width, opacity)` through `takesWell`, so it sets the pen or the selected lines, live. A lift with no move opens the settings row. `Pad.lineDot` and `Pad.dialShown` show the width at the current zoom. A left hand keeps "right raises the opacity". The opacity rounds to whole percents; the preview stops at 200 px.
- The well's width dial is the line button's (`fingerDials`, state `Dialing` with the well). It keeps the width 0: under 0.0625 a well's line clears, and the pen or a selection shows red and takes 0.0625 at the lift. The eraser's dial and the selection resize keep the old steps.
- The tool `PressureTool` flips the setting "pressure"; `Tray.columnOf` gives the new order.
- A tap on the pen cell opens a ring with only the eyedropper in its center; a hold on it opens the ring with its six hexagons, the only place for the pen's own drop.
- To change in `Phone.feature` (group E): "The bar holds undo, color, line, eraser", and "A tap on the color opens the sheet": a tap on the color opens the ring.

## Features

- [ ] Width by the tilt of the phone: 5x up, 1/12 down, at ±50°, a cap of its own (option: gravity)
- [ ] A finger draws; two fingers pan and zoom; a second finger in 250 ms takes the stroke back (option: finger)
- [ ] Line button: drag up/down sets the width, right/left the opacity; preview at the finger; tap opens settings (option: finger)
- [ ] Wet brush at most 96 units wide; the width itself keeps no upper limit (pen)
- [ ] A translucent stroke is light as a whole, also while it is drawn (pen)
- [ ] Board brush with a load: pure paint first, then a mix, then an empty wet brush (pen)
- [ ] One brush for the board and the wet paper; the pen cell shows its load (pen)
- [ ] Wet paper takes the board's paint rules; a long press of the finger loads the brush (option: finger)
- [ ] Switch to wet with no visible change: all the ink becomes pixels (option: finger)
- [ ] A wet page of a fixed size on a desk; the paint stops at its edges (option: finger)
- [ ] Undo keeps at most 64 MB of paint; older steps lay the paint again from their points (pen)
- [ ] The person's change of the paper color is a step of undo (pen)
- [ ] A still finger (330 ms) on dry paper picks the color under it (option: finger)
- [ ] Ring: hues for a white, and it always stays in the window (pen)
- [ ] Ring for a finger: 1.4 times larger, with a drop above the finger (option: finger)
- [ ] Phone layout: board under the drawing, settings sheet, bar, a check that gives the image (option: finger)
- [ ] Tubes: a row of wells, color only, with an arc for the load (option: finger)
- [ ] One size unit that corrects a phone in "desktop site" mode (pen)
- [ ] Back swipe guard and a question before the page leaves (option: holdsBack)
- [ ] A reload keeps the gravity, plus what the settings keep already (pen)
- [ ] Line width on the screen at any zoom, for everyone (pen)

## Details

### 1. Width by the tilt (option: gravity)

Croquis: `tilt.js` (sensor, permission), `width.js` `byTilt`, `smooth` (50 ms). Pen: `Ink.pressed` (from 1/16 to 4x, `power` 1.7), `Ink.felt` (120 ms), and a width kept for each point in the file. Decision: an option. Only a phone has the sensor, and a pencil has its pressure. `gravity: bool` goes in `Ink.settings` and in `Pad.deviceFields`. `Browser.res` reads `deviceorientation` and gives the beta with each Touch pointer. `Ink` turns it into a factor and keeps it as the width of the point, so a file keeps the line. New scenarios in `Ink.feature`: "50° up draws 5 times the width", "50° down draws a twelfth", "flat keeps the width", "the gravity keeps its widths through a file". The gravity has its own cap of 5, and the pressure keeps `Ink.hardest` = 4 (settled). A pencil keeps its pressure.

### 2. A finger draws (option: finger)

Croquis: `sheet.js` pointerdown/move, `interrupt` (250 ms), `fingers` map. Pen: `Gesture.res`. There one finger taps, scrolls or loops, two fingers pinch (`Pinching`, `pinched`), and the pen writes. PEN.md says: "The pen draws, and a finger never draws." Gestures has "Scenario: One finger never draws". Decision: an option `~finger=true` of `Pad.make`, the host's config. `Gesture.moves` gets a state `Drawing({finger, since})`. A second Touch before 250 ms gives `TakesBack` then `Pinching`. Later it gives `Ends` then `Pinching`. With the option, a finger does not scroll, loop or drag a tray. A pencil still writes. New scenarios in `Gestures.feature` with "Given a pad where the finger draws". The default scenarios stay.

### 3. Line button (option: finger)

Croquis: `main.js` (`$('line')` handlers, `showLine`), `width.js` `dial`, `dialOpacity`. Pen: the width and opacity hexagons of a ring, 36 px per octave in four steps, 10% per 9 px (`Tray.widthAfter`, `opacityAfter`). Settled in the card: "Refused: 36 px, as on the pen's dial, too fine for a finger." Decision: an option. The pencil keeps its dial. Write a pure `Tray.fingerDial` (80 px per octave, smooth, 20 px per 10%) and a button in the phone view. The preview has the real width now, gravity counted. New `Phone.feature`: "80 px up doubles the width", "20 px right adds 10%", "a drag left keeps the width", "a tap opens the settings". Tray refuses "a brush, a width and an opacity in one" for a well only. This button sets the pen.

### 4. Width without a limit, 96 on wet paper (pen)

Croquis: `width.js` (0.05 to 10000), `sheet.js` `widestWet`, `widest`, `clips`. Pen: already no widest step (`Tray.stepOf`: "with no widest one"), and the setting is read up to infinity. Its thinnest is 0.0625: keep it. New for everyone: `Wet.widest = 96.`. A wider brush froze the phone, and an iPad does the same work for each cell. On wet paper the dial and the preview stop at 96. The pen's rule "the start slides with the pen" already gives a change at once on the way back. Scenario in `Wet.feature`: "A brush 200 wide lays paint 96 wide". Risk: a wide wet brush on the iPad gets narrower.

### 5. A stroke light as a whole (pen)

Croquis: `sheet.js` `render` with `scratch`, and the `live` canvas with its CSS opacity. Pen: `Painter` writes each pixel of a finished stroke once, with the depth test. `Painting.feature` refuses "a smooth edge in the shader, which leaves a light line where a translucent stroke crosses itself". On wet paper, the opacity is already the strength of a touch. Decision: nothing to move. Add one scenario if it is missing: "A translucent live stroke is no darker where it crosses itself". The croquis code is thrown away.

### 6. A board brush with a load (pen)

Croquis: `paint.js` (`reach` 600, `cover`, `dab`, `smear`, `wet` 0.12), `board.js`, `brush.js`. Pen: `Board.dab` and `smear` carry a color, never empty. `Pad` keeps `brush: ref<option<Color.t>>`. Decision: the pen. It is one model of paint, and Anna refused "a full brush that mixes at once". `Board.smear` takes and gives a `Wet.brush` with a load. The pen's drop sets the refill: half (the default) fills at the pen up, so the iPad keeps a full brush. Empty never fills, which is the croquis. Port the rules of `paint.js` to `Board.res`. Scenarios in `Board.feature`: "a full brush covers with its pure color", "empty after 600 px", "an empty brush lays nothing on an empty place", "with the drop half, the pen up fills it". The press that charges is in 8.

### 7. One brush, its load shown (pen)

Croquis: `brush.js` `makeBrush`, shared by `board.js` and `sheet.js`. `main.js` `paintDot` fills the color circle up to the load. Pen: `Wet.brush` on the paper, and a separate color ref for the board. Decision: the pen. Two brushes with different loads are a bug once both have a load. `Pad` keeps one `Wet.brush`. The pen cell shows the load as a level in its color half, only while the paint shows (Board or wet). The phone's color circle reads the same value. Scenarios: "a stroke on the board spends the brush of the wet paper" (`Wet.feature`), and "the pen cell shows half a load" (`Tray.feature`). Risk: the Tray refusals on the signs of the pen cell. A level is a new sign, so check it with Anna on the iPad.

### 8. Wet paper with the finger (option: finger)

Croquis: `sheet.js` `rests`, `endsRest`, `begins(tap)`, `brush.js` `startPress` (180 ms, then full 400 ms later), `paint.js` `load`. `wetPaper.js` `dab` (`cover`, strength 0.35 to 0.7). Pen: a tap already lays paint, and the drop "empty" already never fills. `Wet.dab` takes a share that falls with the load, and its strength is fixed. Decision: an option for the long press. Tray says "A hold of the pen on the page opens nothing." The finger option also sets the drop to empty. The pen takes the paint rules for everyone, with 6. The press runs on the view's timer ("The view's timer tells the tray that a press is held"). Scenarios: "a press of 400 ms loads a full brush", "on bare paper it loads the pen color".

### 9. Switch to wet with no visible change (option: finger)

Croquis: `sheet.js` `soak`, `wetPaper.js` `crisp`, `cellsOf`, mask. Settled: with `finger`, the switch turns all the ink into pixels with no visible change, since a phone drawing is an image and not a pen file. The pen keeps "Refused: a switch to wet that turns every stroke into paint" for the pencil, while a pen file cannot keep paint. In the pen: `Pad` renders the ink of the page into the `Wet` tiles at the sharpness of the screen with `shoots`, and a brush mixes only the cells it touches. One undo moment gives the strokes back. Scenarios in `Wet.feature` with "Given a pad where the finger draws": "the switch to wet changes no pixel", "undo of the switch gives the strokes back".

### 10. A wet page of a fixed size (option: finger)

Croquis: `view.js` `within`, `frameOf`, `sheet.js` `settlePage`, the `desk` color, the clip in `dab`. Pen: an infinite paper. The host can declare pages, and the desk lies around them (`Page.feature`). The zoom goes from 10% to 800% (`Shape.smallest`, `largest`). Decision: an option, since only an image for a chat needs a frame. With `finger`, the pad declares one page: the first screen, or all the ink when some is out of it. Wet paint stops at the page edges, and the desk takes none. The check gives `shoots` of that page. Keep the pen's zoom limits. Scenarios in `Page.feature`: "the paint stops at the edge of the page", "the image is the page". Page refuses "pages by default". Here the host asks for one.

### 11. A 64 MB budget for undo (pen)

Croquis: `sheet.js` `trim`, `replay`, `budget`, `weightOf`. Pen: `Pad.remembers` keeps 200 moments, each with a `Wet.patch` of whole tiles (about 1.3 MB each). That can reach hundreds of MB on any device. Decision: the pen. `Pad.paintBudget = 64e6`. Past it, the oldest moments lose their patch but keep their raw points, which are small. Undo of such a moment lays all the paint again from the base (the bare paper or the last `soaks`), using those points. Scenarios in `Wet.feature`: "undo keeps the patches of 64 MB at most", "undo of an old stroke of paint gives the same paper". Risk: a replay is slow on a large page. It is rare, so measure it.

### 12. The paper color (pen)

Croquis: `sheet.js` `setBackground` (a step of undo, merged in a row), and the `paper` square in `main.js`. Pen: the desk color (`Pages.desk`, `Tray.deskSwatch` in the page row, `setsDesk`). Decision: the pen. When the person changes the desk with a swatch, it becomes a step of undo, and changes in a row are one step. The host's `setsDesk` stays out of the history. The phone sheet shows the desk swatch: a tap gives the pen color, a hold opens the ring. Page refuses "a new color picker for the page settings". This reuses the ring. Scenario in `Page.feature`: "undo takes back a new desk color".

### 13. A still finger picks the color (option: finger)

Croquis: `sheet.js` `picks`, `colorAt` (getImageData), `hold` 330. Pen: the eyedropper, started from a tap on the pen cell, reads `pad.samples` and gives a line its whole look. `Rings.hold` is already 330. Tray says "A hold of the pen on the page opens nothing", so this is an option. With `finger`, a finger still for 330 ms on dry paper takes its dot back, reads `samples ~exact`, and gives the pen that color. It draws nothing until the lift. Bare paper gives nothing. Reuse the eyedropper's `picks` with the pen as its target. Scenarios in `Gestures.feature`: "a still finger on a line takes its color and draws nothing", "on bare paper it picks nothing".

### 14. The ring: white hues, inside the window (pen)

Croquis: `ring.js` `turned` (lightness 0.8 for a white), and `openRing` with its center clamped, so the finger starts in the band from a corner. Pen: `Rings.around` sets the lightness to `max(l, 0.55)`, so a white stays white. The ring "goes down from the pen, or up when the window has no room below", and may still leave the window at a side. Decision: the pen. Both are bugs for a pencil too. In `Rings.around`, clamp a grey's lightness to at most 0.8. Clamp the ring's center as `openRing` does. Scenarios in `Tray.feature`: "the ring of a white well shows hues", "a ring in a corner stays in the window, with the pen in the band".

### 15. A ring for a finger (option: finger)

Croquis: `ring.js` `zoom` 1.4 (each place is divided before `Rings` reads it), and `ringView.js` with the drop above the finger. Pen: `RingsView.res` and `Rings` in px for a pencil tip. Decision: an option, since a finger hides what it touches and is wider than a tip. `RingsView` gets a `scale`: 1.4 with `finger`. Pointer places are divided by it, as the croquis does, so `Rings` stays the same. A drop above the finger shows the color, and the same drop serves 8 and 13. Scenario: "with the finger, the ring is 1.4 times larger".

### 16. The phone layout (option: finger)

Croquis: `index.html`, `style.css`, `main.js`, `board.js` (`rows` at 70%), `chat.js`. Pen: `TrayView`, which floats, and the board above the wells. Board says "A finger on the board drags the tray". Decision: an option. Add a new `PhoneView.res`, used instead of `TrayView` with `finger`. The board stays under the drawing with 34 of its 48 rows. The bar is undo | color + line | eraser. The sheet holds the tubes, gravity, wet, paper, clean and close. A check at the top right calls the host's `onDone(png)`, and a home button shows once the view moved. Signs only, from `view/icons`. A finger paints the board. New `Phone.feature`, and `pen/phone.html` takes the place of `chat.js` as the host to try.

### 17. Tubes (option: finger)

Croquis: `main.js` tubes (7 colors, saved). A tap rinses then charges, a hold opens the ring, and an arc shows the load. The tubes open first on an empty board, and the close arrow empties the brush on dry paper. Pen: 15 wells with a color, an opacity and a line. Decision: an option of the phone view, on the pen's wells. The tubes are the first row of wells, and only their color counts. So the shared settings keep them, and "Refused: names on the buttons" holds. A tap is a well tap with the drop "empty", which charges full. Scenarios in `Phone.feature`: "a tap on a tube fills the brush", "an arc shows the load".

### 18. One size unit (pen)

Croquis: `unit.js` `unitOf`, `followScreen`. Everything is in rem. Pen: px in `Tray.res`, `Rings.res` and `pen.css`. Decision: the pen. A phone in desktop mode shrinks the tray of any host. It changes nothing elsewhere, since the unit is 1 unless touch and the ratio is above 1.15. Move `unitOf` into `Browser.res`. Set `--pen-unit` on the root of the pen, and divide pointer places by the unit before the tray and the ring read them, as in 15. Test the pure `unitOf` with two scenarios: "the same size on the glass in desktop mode", "no change on a computer".

### 19. Back swipe guard (option: holdsBack)

Croquis: `back.js` (`pushState` again after each swipe, `beforeunload`). Pen: nothing. Decision: an option, off by default. A library that pushes history steps breaks a host that routes, such as lea in its pane. `Browser.holdsBack(~keeps)` and `freesBack()` are called by the phone view while a drawing is open, and only when the host asks. It cannot be tested in node. Check it by hand on Android.

### 20. A reload keeps the settings (pen)

Croquis: `memory.js` (board, tubes, color, line, opacity, gravity, wet). Pen: `onSettings` already gives the board, the wells, the color, the width, the opacity and `paper` ("wet"). The host keeps them, split into a device part and a shared part. Decision: the pen, with one new field. `gravity` goes in `Pad.deviceFields`, since a sensor belongs to the device. The wet paint itself is the host's (`paint`, `soaks`), as on the play page. Scenario in `Ink.feature`: "a reload keeps the gravity". `memory.js` is thrown away.

### 21. Width on the screen at any zoom (pen)

Croquis: `pointAt` stores `w = widthNow() / view.zoom`, so a zoom gives finer lines at the same width on the screen. Pen: a width is in pad units, and "a width of 3 at zoom 2 is 6 px wide". Settled: for everyone, the finger and the pencil. `Pad` divides the width of a new stroke by the zoom at its start, and the dial and the preview show the width on the screen. Scenario in `Ink.feature`: "a line at zoom 2 is half as wide on the pad"; the scenario of a width of 3 at zoom 2 changes.

## Order of work

Each step has its scenarios in a `.feature` and its `*Steps.res`, and ends with `pnpm --filter @epure/pen test` green and a build of lea.

1. Rings: hues for a white, and the ring inside the window (`Tray.feature`).
2. Wet: the brush is at most 96 units wide (`Wet.feature`).
3. Board: a brush with a load, pure first, and the drop's refill rules (`Board.feature`).
4. One brush in `Pad`, and `Wet.dab` with the rules of the board (`Wet.feature`).
5. The pen cell shows the load (`Tray.feature`).
6. The undo budget of 64 MB, and the replay from points (`Wet.feature`).
7. The desk color as a step of undo (`Page.feature`).
8. `unitOf` and `--pen-unit` (pure tests, then a look on a phone).
9. The `gravity` setting: the factor in `Ink`, the sensor in `Browser`, the device field (`Ink.feature`).
10. `~finger` in `Gesture`: a finger draws, the take-back at 250 ms, the pinch (`Gestures.feature`).
11. Finger holds: picking on dry paper, charging on wet paper and the board (`Gestures`, `Wet`, `Board`).
12. The width on the screen at any zoom, for everyone (`Ink.feature`).
13. The finger dial `Tray.fingerDial` (`Phone.feature`, pure).
14. `PhoneView`: bar, sheet, tubes, board under the drawing, check, home, ring at 1.4 (`Phone.feature`), and `pen/phone.html` as the host.
15. The fixed wet page for the finger: the paint stops at its edges, and the image is the page (`Page.feature`).
16. With `finger`, the switch to wet turns the ink into pixels with no change (`Wet.feature`).
17. `holdsBack`, checked by hand on Android.
18. Anna tries `phone.html` on her phone. Then erase `finger/` and its line in `pnpm-workspace.yaml`.

## Thrown away

The pen or the surface already does these, so their croquis code goes:

- `sheet.js` `segment`, `runs`, `dot`, `render`: Canvas 2D ink → `Painter` (GPU curves, `Ribbons`).
- `sheet.js` `live` and `scratch` canvases for the opacity → the depth test of `Painter`.
- `sheet.js` `strokes`, `undo`, `isEmpty`, `clear` → `Pad` history, `Pile`, `Surface.swap`.
- The eraser with `destination-out` → the pen's eraser cut (`Surface.split`), and `Wet.wipe` for the paint.
- `view.js` `pinch`, `toPage`, `home`, and the CSS transform of the canvases during a pinch → `Gesture.pinched` and the GPU frame, which rebuilds nothing at a zoom. This is why the iPad does much better.
- `sheet.js` `redrawSoon` → the pen's frame loop.
- `wetPaper.js` `crisp`, `cellsOf`, `paints`, the mask and the smoothing canvases → `Wet` tiles drawn by `Painter` as textures. Its `dab` rules are ported in 4, not its code.
- `sheet.js` `colorAt` (getImageData) → `pad.samples`.
- `sheet.js` `image` and `view.js` `frameOf` rendering → `Pad.shoots` (the snapshot). Only the choice of the rectangle is ported.
- `board.js` canvas and events → `TrayView` `Paint`, `Board.at`, `Board.rub`, `encode` and `decode`.
- `brush.js` `startPress` (its own rAF timer) → the view's timer that tells the tray a press is held.
- `ringView.js` → `RingsView` with a scale. `ring.js` `openRing` and `moveRing` → `Rings`, plus the clamp of 14.
- `memory.js` → `onSettings` JSON, with the device and shared parts.
- The eraser at 3 times the line → the pen's eraser width setting.
- `pen.js` (the bridge to the built `.mjs`), `chat.js` (→ `pen/phone.html`), `index.html`, `style.css` (→ `PhoneView`, `pen.css`), and `test/finger.test.js` (→ the scenarios).

To port into ReScript, as ideas and small pure functions: `paint.js` (`cover`, `soak`, `load`, the load in `dab`), `width.js` (`byTilt`, `dial`, `dialOpacity`), `tilt.js`, `unit.js`, `back.js`, `ring.js` `turned` and its clamp.

## Open

- The first row of the tray holds three lines, but the tubes are colors only.
- 96 is not a step of the pen's dial.
- Values taken from the croquis code: the load is full at 580 ms (180 + 400), the finger dial stops at 5%, the page has a margin of 5%.

## Settled by Anna (2026-12-20)
- In page units (the switch "zoom" off), the line button and the well's width dial keep the previous dial: 36 px per octave in four fixed steps, so a choice falls back to the same few widths, good for writing. In relative mode (the switch on, and the finger), the dial is continuous at 80 px per octave. Refused: continuous widths for writing.
- The ring of the color button holds only the eyedropper in its center. The rings of the wells keep their six hexagons.
- The row of tools becomes: undo, eraser, redo, pressure, paint, an empty cell, picker, settings. The pressure is a switch of the setting "pressure".
- The width dial of a well's ring reuses the line button, with the same preview.
- The zoom goes to 3200% (`Shape.largest` = 32), for the pen and the surface. The cut tolerance of `Ribbon` follows it (0.25 px at zoom 32). Measured on the 5 recorded cases: 1.65 times more split curves (2701 to 4456 for 57 strokes), always; but at zoom 1 each curve takes fewer pieces, so a frame draws about 20% fewer pieces.
- The croquis buttons [color] [line] start the second row of the tray, for everyone, with no option: setting a width is annoying today. The first row stays. The pen cell becomes [color], then [line], then the wells of that row, one place to the right. Only the layout moves them: the stored wells keep their places, and the last well of that row no longer shows. The buttons set the pen's color, width and opacity, and save nothing into a well. The line button: a drag up widens, down thins (80 px per octave, no steps), right and left set the opacity (10% per 20 px, 5% to 100%). The preview moves with the finger, at its top left. The dot of the line button and its preview show the width as a line writes at the current zoom; the numbers on the wells stay in page units. A tap on the color button opens the ring at once, in the center of the window, on the pen's color. This replaces the line button of a bar (Details 3 and 16), and the open question of the dial of a selection at zoom 2.
- On the board, only a tap fills the brush, whatever the drop: the lift keeps the load, and the brush always runs out. My analysis had kept the pen's refill at each lift with the drop "half", which the croquis never had. Wet paper keeps the drop.
- The width on the screen at any zoom is a switch, "zoom", in the settings row: setting `screenWidth`, off at the start, kept by the device. With it on, writing changed width with the zoom. The phone turns it on.
- The tubes are the first row of wells: it holds colors at the start (text, accent, red, blue, amber), so the question of the lines in it was wrong.
- Finish the move into the pen alone. Nothing may break in the pen: its features are stable and in use. Follow the design of the croquis as well as possible.
- The eraser keeps its width on the screen at any zoom, as a line does. Refused: an eraser in units of the page.
- A full brush lays pure paint, then mixes more and more until it is empty, for the pencil and the finger, on the board and on wet paper. With the drop "half", the pencil's brush fills again at each lift. Refused: the rule for the finger only.
- One host option `finger` holds all the rules for a finger. The gravity and the back guard stay separate options. Refused: one option for each finger rule.
- A still finger on a line takes only its color. Refused: the whole look, as the pen's eyedropper takes it.
- On the board, only a tap picks a color, for the pencil and the finger, as in the croquis. The lift of a stroke takes no color: a drag only mixes. Refused: the pen's lift that takes the color under the pen.
- The gravity has its own cap: 5 times the width. The pressure keeps 4 times (`Ink.hardest`). Refused: one cap for both.
- A line keeps its width on the screen at any zoom, for the finger and the pencil: a zoom in gives finer lines. Refused: widths in units of the page, and an option for the finger only.
- On a phone, the switch to wet turns all the ink into pixels, with no visible change, as in the croquis: a small drawing for a chat is an image, not a pen file. This is the finger option. The pen keeps its refusal while a pen file cannot keep paint. Refused: a brush that only soaks the ink where it passes, for the phone.

- Finger is an option of `@epure/pen` for mobile. The pen takes the ideas and the code, then `finger/` is erased.
- Some features change the pen for everyone. The others are options.
- The croquis re-made the strokes, the widths, the eraser, undo, the pinch and the zoom in Canvas 2D, outside `@epure/surface`. That code is not moved: the pen and the surface do it.
- The decisions of the croquis are in the WIP page of the epure card "A croquis to draw with the finger in a chat".
