# A croquis to draw with the finger in a chat

## Plan

- [x] Agree on the wireframes (`docs/finger/wireframes.svg`)
- [x] Build the croquis on the pen's Board, Rings and Color
- [x] Follow Anna's drawing (`docs/finger/anna-2026-12-20.png`)
- [x] The gravity works on the phone (Anna)
- [-] Try the croquis on the phone: the pen took its place, and is tried there
- [x] Write the fixture for the pen: scenarios of the option for mobile
- [x] Put the option in `@epure/pen`, in ReScript
- [x] Erase the croquis from `finger/` (2026-12-26). The folder keeps its kanban and a dev server that shows the chat of the pen

## Wireframes

1. Chat: a draw button left of the message field.
2. Sheet: canvas, then a bar with color, brush, eraser, undo. Send at the top right.
3. Mix: the color button opens a sheet with tubes and a board. A drag mixes, a tap takes the color.

## Settled by Anna (2026-12-20)

- The gravity replaces the pressure and the speed. The phone with its top up by 50° gives the largest line, and with its top down by 50° the thinnest. Refused: 30°, which Anna drew first. A checkbox turns it on or off.
- The large line of the gravity is 5 times the width. Refused: 2.5 times, too thin. With the top down, the line is a hair: 12 times thinner. Refused: 2.5 times thinner.
- A tap on a tube charges the brush. A stroke on the board adds its paint until the brush is empty. It is then an empty wet brush: it only moves and mixes the paint. Refused: a tap that lays a blob.
- A press on the board charges the brush, the longer the more, until the finger moves. After the first move, nothing charges until the lift. The charge starts after 180 ms and is full 400 ms later. Refused: 250 ms and 1200 ms, too slow. The brush takes the paint under the finger, or the color of the pen on an empty place. A drop above the finger shows its paint and its amount.
- The brush on a wet page is the brush of the board: one brush, one load. A stroke spends it and nothing fills it again at the lift. The circle of the color is as full as the brush, and white when it is empty. Refused: a second ring with the color of the pen, which nobody understands. On the page, a tap paints a dot, and a long press loads the brush with the color under it, or with the color of the pen on a bare place. On the board, a tap picks a color and fills the brush with it. Refused: a tap on the page that picks a color. A tube and the ring fill it too. Refused: a tap that charges a third. Refused: a full brush at each stroke.
- A square in the settings, beside the gravity and the water, is the paper. A tap on it puts the color of the pen on the background, and a long press opens the ring. Undo takes it back, and the eraser shows it.
- A toggle makes the paper wet. A stroke then lays paint with the rules of the pen's `Wet`, and the page has a fixed size: the screen, or all the ink when some is out of it. Two fingers zoom in the page, and out of it: the page is then in the middle of a desk that takes no paint. Refused: a zoom that stops at the whole page. The switch to wet renders all the ink to pixels, and the image does not change at all. Only a brush mixes it, where it passes. Refused: the strokes painted again by a wet brush, which changed the image. It is one step: undo gives the ink back, and the paper is dry. Dry again, the paint stays under the ink.
- The drawing has no top bar. A check alone at the top right ends it and gives the image to the host app. The host decides to send it or to drop it. Until then the drawing stays, and a tap on its small picture opens it again.
- The bar: undo at the left, the color and the line in the center, the eraser at the right.
- The sheet has no words, only signs: the point is a world without words. Refused: names on the buttons and lines of help, which distract.
- The board is 30% less high than the pen's board. Its low rows do not show.
- On dry paper, a finger that stays still 330 ms picks the color that the screen shows under it, and its dot goes. A drop above the finger shows the color. On the bare paper it picks nothing.
- The board stays under the drawing after Done. A tap on it picks a color, and a drag mixes.
- The line button sets the width and the opacity: a drag up is wider and down thinner, a drag right is stronger and left lighter, 10% for each 20 px. The preview and the dot have the color and the opacity of the line. A light stroke is light as a whole: it is drawn on its own canvas and put on the ink at its lift. On wet paper the opacity makes each touch of the brush lighter. A tap on it opens the settings, as a tap on the color does. Refused: a drag left that makes the line thinner. The preview of the line moves with the finger, at its top left. It has the real size of a line drawn now, with the gravity. 80 px double the width, and the width has no limit. Refused: a width from 1 to 40 px. On wet paper the brush is at most 96 units wide, since a wider one froze the phone, and the preview shows that limit. The width is kept at that limit, so a drag changes it at once. Refused: 48 units, too thin. Refused: the slider. Refused: 36 px, as on the pen's dial, too fine for a finger.
- A reload keeps the board: its paint, the tubes, the color, the line and the gravity (`src/memory.js`, in the browser).
- Drawing with the finger is an option of `@epure/pen` for mobile. `finger/` only explores whether it works. The pen then takes the ideas and the code, and `finger/` is erased. Refused: a package of its own.
- The croquis imports the mix from the pen. Refused: a copy in plain JS.

## Built (2026-12-20)

- `finger/` is plain JS. `src/pen.js` imports `Board`, `Rings` and `Color` from the built files of `pen/src/domain`. Run `pnpm --filter @epure/pen res:build` after a change in the pen.
- Tests: `finger/test/finger.test.js`, plain vitest. The `.feature` files come in the pen.
- A long press on a tube or on the color button opens the pen's ring, without its hexagons.
- Not in the drawing, chosen in the build: the brush paints 600 px of the board before it is empty, twice the width of the board. Its first half is pure paint, that covers the board. Its second half mixes more and more. Refused: a full brush that mixes at once. And and an arc around the tube shows the rest. The arrow that closes the tubes empties the brush, on dry paper. The tubes open first while the board is empty. The color, the eraser and undo float over the drawing. Without gravity, the line keeps its width.
- The croquis fills the screen and follows its size. The board takes the width of a phone, and at most 21% of the height of a larger screen. On a phone on its side, it is at the right of the drawing. Refused: a column of 430 px.
- Every size is in rem. A phone that asks for the desktop site lays the page out at 980 px, and all was tiny. `src/unit.js` makes the rem larger there, so each thing keeps its size on the glass.
- The line button stays above the tubes while they are open. The tubes had hidden it.
- Two fingers move the drawing and zoom it, from 20% to 1000%. A second finger within 250 ms takes back the stroke that the first began. A line has its width on the screen at any zoom. During a pinch the canvases only move, as pictures, and the page is drawn again at the end; a stroke of points of about the same width is one path. Refused: all the ink drawn again at each move of a pinch, which made the phone struggle. A button shows at the top while the view is not the first one, and a tap on it goes back. The image holds the first screen, or all the ink when some is out of it.
- Undo keeps at most 64 MB, for a phone. The newest strokes of paint keep the paper under them, about 1.3 MB for each tile they touch. Undo of an older one lays all the paint again. The paper before an older switch to wet goes, with the steps before it, so undo stops there. Refused: 20 strokes of paint, whatever their size. The pixels of the ink stay at the sharpness of the screen, beside cells of one unit that the brush mixes. Only the cells that a brush touched show. On wet paper, the eraser wipes the paint too. A full brush is empty after 1500 units of the page, as in the pen, and its mix follows the board (`src/paint.js`). The paint is in `src/wetPaper.js`.
- The check is at the top right, far from the thumb, so nobody ends by accident. Refused: the row at the bottom, full and beside undo. The tubes close with an arrow down, so there is one check only. `src/chat.js` plays the host.
- A swipe to go back does not leave the drawing (`src/back.js`). The page cannot stop the gesture of Android, so it puts a step in the history again after each swipe. While there is a drawing, the browser also asks before it leaves the page. A native host can exclude the edges from the gesture.
- The gravity needs https, and Safari asks the person for it at the tap on the draw button.
- Checked in Chromium with touch events and made-up tilts, at widths of 320, 375, 390 and 430 px. Not checked in Safari on the iPhone.

## What the pen does not have yet

- The width by the gravity (`src/tilt.js`, `src/width.js`).
- A brush that a tube charges and a stroke empties (`src/paint.js`). The brush of `Board.smear` is never empty.
- A finger that draws: in the pen, a finger drags the page and the tray.
- A ring for a finger: 1.4 times larger, always in the window, with a drop above the finger that shows the color (`src/ring.js`, `src/ringView.js`).
- Hues for a white. `Rings.around` keeps its lightness of 1, so all the ring is white. The croquis uses 0.8.
