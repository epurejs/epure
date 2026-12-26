# Move the finger croquis into the pen

## State

- All the finger features are built in the pen, and the fixed ring. The pen passes 911 of 911 scenarios, the surface 92 of 92, and lea is built.
- Not committed yet: the phone view with the croquis palette (`Dock.res`, `PhoneView.res`, `Phone.feature`, `pen/phone.html`, `pen.css`), the Tray prose of the pen cell, the fixed ring, `pen/croquis/`, and PEN.md.
- To try: the phone https://ma.tail8e99c9.ts.net:8444/phone.html, the iPad https://ma.tail8e99c9.ts.net:8444/play.html.
- The croquis is erased from `finger/` (Anna, 2026-12-26). It stays in git (1867f91), and as a copy in `~/git/epure-finger-croquis-2026-12-20/`. `pnpm dev` in `finger/` now shows the chat of the pen.

## Plan

- [ ] Anna tries the phone page and the iPad
- [ ] Commit the phone view and PEN.md (on Anna's word)
- [ ] Check the back swipe guard by hand on Android
- [x] Erase the croquis in `finger/`; the folder stays, to serve the chat
- [x] Find why the tray does not show in maia's "look": maia's build was stale; a rebuild of maia made it work
- [x] A fixed ring: red always at 3 o'clock; the ring moves, not the hues
- [x] Phone color selection: the ring opens so the selector lies on the current hue, at the drop
- [x] Deploy the croquis, with a switch at the top of the phone page
- [x] The phone view takes the croquis palette one to one, in place of the pen's tray
- [x] The ring stays inside the window when the slide is not enough
- [x] With the finger: a thin dot above the finger selects, and a small drop above the ring, at its top left, shows the color

## Design: the croquis palette for the finger (drawing of 2026-12-21)

- Settled: the finger's palette is the croquis palette, as it is: its bar, buttons, tubes, sheet, board, sizes and look were tuned with care. Refused: the pen's tray for the finger, which is ugly and impractical on a phone.
- So `PhoneView` takes the markup and the CSS of the croquis (`finger/index.html`, `finger/style.css`, the views in `finger/src/`) one to one, in rem with `unitOf`, and only its actions go to the pad. The pen's tray stays for the pencil.
- The frozen croquis is at https://ma.tail8e99c9.ts.net:8444/croquis/, a static build in `pen/croquis/`, with a switch at the top left to the phone page and back. It was built from `finger/` (1867f91) with the pen of b4ebedb, before the move, since the croquis imports `Board`, `Rings` and `Wet` from the pen: `MAIA_BASE=/croquis/ vite build --outDir pen/croquis`. The switch is written into the built `index.html` by hand. So it lives on after `finger/` is erased.

## Built: the croquis palette for the finger (since removed: `phone.html` uses the new mobile tray, see the card "A new pen tray, from the finger tray")

- `PhoneView` has the croquis markup and CSS (scoped under `.scribble .pen-phone`, since lea uses `.phone__*`): the bar (undo, color, line, eraser), the sheet (tubes; gravity, wet, paper, clean, close), the board of 96 by 34 under the drawing, the check, home, the line preview and the press. Each button carries its tray cell's name, so `TrayView.listens` sends its touches to `Pad`. The rem follows `Browser.followsUnit`. With the sheet closed and during a line drag, it matches the croquis to the pixel; the board no longer looks in blocks.
- Kept from the pen over the croquis: 8 tubes (the first row of wells), the 8th empty and dashed; a tap on color opens the ring at the center of the window; a well's ring keeps its six hexagons; the fixed ring with the drop as its selector, 46 ring units above the finger (`Tray.dropLift`), as the croquis drew it.
- Not matched: the crossed gravity button when the phone has no tilt sensor; the line dot does not follow the tilt between taps; the ring sizes do not use the rem unit yet; no landscape.

## Built: a fixed ring

- For everyone. Red (`Rings.red`, pure #ff0000, h 29.23°) is at 3 o'clock, and a larger OKLCH `h` goes counterclockwise. The ring is `{center, base}`; it moves so the base hue lies under the selector, at `Rings.start`. Refused: hues that turn so the base hue lies under the pen.
- The selector is the pen tip, or the drop above the finger on every ring at the finger's scale. A grey starts on red.
- At the window's edge, the selector slides along the base hue's line in the band; if the ring still does not fit, the whole ring is clamped into the window, and the selector starts off the base hue, or in the center (which gives back the base color). A ring that opens with the selector in its center opens the hexagons only after the selector has been on the band. In an extreme corner the selector may lie past the outer edge: the first move opens the square. The color button's ring stays centered in the window.
- The red well (#e5484d, h 23°) sits about 6° below 3 o'clock.
- Settled (2026-12-21), with the finger only: the finger hides the ring, so the ring moves up and the selector is a thin dot above the finger, black, or white on a dark color. The color the dot selects shows as a small round drop above the ring, at its top left, so the person sees exactly the color they will get. With the pencil, the tip is on the ring and hides no color: no dot, no drop, and the ring does not move up.

## Open

- No landscape layout for the phone.
- A hold on the pen cell opens the ring with its six hexagons: the only place for the pen's own drop.
- The line dial keeps the width 0: under 0.0625 a well's line clears, and the pen or a selection shows red and takes 0.0625 at the lift.
- 96, the widest wet brush, is not a step of the page-unit dial.
- Values taken from the croquis code: the load is full at 580 ms (180 + 400), the finger dial stops at 5%, the page has a margin of 5%.

## Settled by Anna

- Finger is an option of `@epure/pen` for mobile. The pen takes the ideas, then `finger/` is erased. The croquis code for strokes, widths, eraser, undo and pinch is not moved: the pen and the surface do it.
- Nothing may break in the pen: its features are stable and in use. Follow the design of the croquis as well as possible.
- One host option `finger` holds all the rules for a finger. The gravity and the back guard (`holdsBack`) stay separate options. Refused: one option for each finger rule.
- The croquis buttons [color] [line] start the second row of the tray, for everyone. The first row stays. Only the layout moves the wells: the last well of that row no longer shows, and nothing migrates. The buttons set the pen and save nothing into a well.
- A tap on the color button opens the ring at once, in the center of the window, with only the eyedropper in its center. The rings of the wells keep their six hexagons.
- The line button: up widens, down thins; right and left set the opacity (10% per 20 px, 5% to 100%). The preview moves with the finger. Its dot shows the width as a line writes at the current zoom; the numbers on the wells stay in page units. The width dial of a well's ring reuses it.
- In page units (the switch "zoom" off), the line dial keeps 36 px per octave in four fixed steps, so a choice falls back to the same few widths, good for writing. In relative mode (the switch on, and the finger), it is continuous at 80 px per octave. Refused: continuous widths for writing.
- The width on the screen at any zoom is the switch "zoom" (`screenWidth`), off at the start, kept by the device. The finger turns it on. Refused: for everyone, bad for writing. The eraser follows the same switch.
- The row of tools: undo, eraser, redo, pressure, paint, an empty cell, picker, settings.
- The zoom goes to 3200% (`Shape.largest` = 32), for the pen and the surface; the `Ribbon` tolerance follows it.
- On the board, only a tap fills the brush and picks a color, for the pencil and the finger, whatever the drop. The lift keeps the load and takes no color, and the brush always runs out. Wet paper keeps the drop.
- A full brush lays pure paint, then mixes more and more until it is empty, on the board and on wet paper. Refused: the rule for the finger only.
- A still finger on a line takes only its color. Refused: the whole look, as the pen's eyedropper takes it.
- The gravity has its own cap of 5 times the width (1/12 down). The pressure keeps 4 times (`Ink.hardest`). Refused: one cap for both.
- With the finger, the switch to wet turns all the ink into pixels with no visible change: a chat drawing is an image, not a pen file. The pen keeps its refusal for the pencil.
- The tubes are the first row of wells, color only.
- The decisions of the croquis itself are in the WIP page of the epure card "A croquis to draw with the finger in a chat".
