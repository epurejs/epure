# A new pen tray, from the finger tray

Anna's drawing: `.maia/sent/2026-12-21-08-29-47.png` ("NEW TRAY PLAN"). Drawings of the design: `.maia/drawings/new-tray-ipad.png`, `.maia/drawings/new-tray-phone.png` (source `.maia/drawings/new-tray.html`). The rules live in `pen/src/design/Tray.feature` and `Board.feature`, and in PEN.md.

## Plan

- [ ] Anna tries the tray on the iPad: https://ma.tail8e99c9.ts.net:8444/play.html (the handle that sizes and closes the board was fixed for Safari without a check there)
- [ ] Anna tries mobile on her phone: https://ma.tail8e99c9.ts.net:8444/phone.html, or https://ma.tail8e99c9.ts.net:8444/play.html?mobile
- [ ] Anna decides the scale of the mobile ring (1.8 now: a red or a cyan may start in the center on a 390 px phone)
- [ ] (sent to lea) Lea's tests need two changes in lea: its `drags` step takes the tray by `Bar`, not `Grip`; its contrast test looks for the selection ring `box-shadow: 0 0 0 1.5px #fff, inset 0 0 0 1.5px #fff;`
- [ ] (for lea, not sent) Lea does not take `onPage`: the paper row of a drawing is lost at a reload
- [x] The floating bar on the wells' columns (Anna's drawings of 2026-12-21, 21:56 and 22:42): undo, the fill (Tool Paint: draw around a shape, the pen fills it), the color and the line, the drop (dry or wet, Anna chose it over the pressure), the eraser; the side buttons 30 px; the options under the wells
- [x] Mobile, tray closed: no gap under the row of wells; the handle sits in the last well: a drag up opens the board, a tap or a press is the well's (Anna's drawing, `.maia/sent/2026-12-21-16-43-37.png`)
- [x] Floating tray (drawing `.maia/sent/2026-12-21-16-51-09.png`): wells 30, padding 8, 6 between rows, options 24 with a ring 3 px out, hand and finger larger
- [x] One grid for the wells and the options (Anna's drawings, `.maia/sent/2026-12-22-10-24-32.png` and `10-28-34.png`): see "The grid" below
- [x] The trash of the well options a little bigger
- [x] Phone: the board could not be dragged. The phone tray is now the iPad tray, docked: 1.4 times larger, the fill and the drop in the bar, the handle's strip under the board
- [x] Phone: the handle takes the place of the last well (right, or bottom right with two rows), with a pill as wide as the cell; the board reaches the bottom; a drag up makes it larger
- [x] The fill and wet paper show only in the bar, docked too: no option repeats
- [x] Icons: "Paint in the brush" keeps the drop, empty, half or full (wet paper has a large drop with the sign of its mixing mode); the fill is a wash brush (G of the page "Pen icons" in the editor docs; refused: a bucket, a filled shape with a pencil)
- [x] The bar: an icon at 70%, at 100% when its button is on, at 25% when it can do nothing
- [x] Help mode: a tap on the part whose help shows leaves the help mode
- [ ] Anna tries the phone tray and its handle on her phone (Safari)
- [x] iPad (Anna, 2026-12-22, `.maia/sent/pasted-2026-12-22-20-41-24.png`): the floating tray stopped above the bottom, by its handle's strip. At the bottom of the window, it reaches it now: the handle takes the last well, as docked, and a drag up opens the board. Then (Anna): it still stopped where the round corners start, at the safe area: the floating tray now ignores the bottom inset. The gap was in phone.html (the docked tray) on the iPad: Safari gives a safe area of 25 px at the bottom, which the screen shows; the docked tray ignores it too now
- [x] The three dashed circles: maia's `app.css` gives `.empty` a margin; the looks of a well now carry the prefix `tray__well--`

## Anna's decisions

- The bar keeps four buttons: undo, color, line, eraser. Everything else goes in the rows under the wells: the paint options (a tap on color), the brush options (a tap on line), the well options (a hold on a well). No text on the tray; a value shows as a sign. The croquis icons, on the iPad too.
- On the iPad the tray is about 0.7 of the croquis sizes; on mobile it is the same tray, 1.4 times larger, docked at the bottom (host option `mobile`; Anna, 2026-12-22). The croquis is the reference for the looks. Refused: another design for the finger.
- A tap on a well chooses it. A hold edits it: its toggles change the well only, from the pen's values, and every change on the pen goes into the selected well at once. Refused: a hold that loads the well into the pen.
- A well holds a color, an opacity and a line (with its pressure), each alone. No drop in a well: wet paper is the whole page's, from the option wet, or none.
- A press on color opens the ring at once, with the selector on the current color. Under a finger, a thin dot above the finger selects and a drop at the ring's top left shows the color; the center does nothing. With the pencil, the center opens the square. Under a finger, a square that would cross the window's edge moves in, and the dot stays on its color.
- The three types of palette, cycled by a tap: ring, Teacher, hexagons. Under Teacher, the first five wells are the Teacher colors and the last two of the first row are lines of 1 (to highlight and draw) and 1.75 (to write). The board is no type of palette: its handle opens it in every type.
- The handle lies at the right (left for a left hand); it has its strip under the floating tray. On mobile it takes the place of the last well that shows, which does not show, with a larger pill; with no row of wells, its strip lies between the panel and the board (Anna, 2026-12-22). Refused: the pill alone over the board's top edge, which a finger could not drag, and a strip between the panel and the board under the wells. On mobile, a drag up makes the board larger. No option repeats: the fill and wet paper lie only in the bar. A drag gives the board its exact size; a tap opens it at its last size or closes it.
- The tray takes the host's theme colors. Refused: a black or white veil that ignores the theme, and settings for the tray's colors.
- In pen mode, a finger acts only on the four buttons of the bar and the handle, and moves the tray from elsewhere (the palm rule). On mobile, the finger mode is always on and the finger switch does not show.
- One eraser, the bar's; a long press sets its width with the line button's dial.
- Saved settings: what stays once the tray is set up syncs (wells, board, palette, hand, rows, board size, drop, paper wet or not, eraser width); what changes all the time stays on the device (the pen's color, width, opacity and pressure, its tool, the gravity, the finger and zoom switches, the tray's place). The paper row (desk, pages, guides, spacing, margin) belongs to the drawing, by `onPage`.

## The grid

Every entry under the bar, a well or an option, is a cell of one grid: seven columns, one size (the well's: 30 floating, 42 docked), one pitch. `Tray.cellMiddle` places every cell; one `Cell` component in `TrayView.res` draws a well and an option, with its look, state and face as arguments. A selected well has its ring 3 px out; an option that is on has its ring on its edge, as large as a well (Anna's drawing, 10-28-34). The trash takes more of its box, as the hand and the finger.
