# A new pen tray, from the finger tray

Anna's drawing: `.maia/sent/2026-12-21-08-29-47.png` ("NEW TRAY PLAN"). Drawings of the design: `.maia/drawings/new-tray-ipad.png`, `.maia/drawings/new-tray-phone.png` (source `.maia/drawings/new-tray.html`). The rules live in `pen/src/design/Tray.feature` and `Board.feature`, and in PEN.md.

## Plan

- [ ] Anna tries the tray on the iPad: https://ma.tail8e99c9.ts.net:8444/play.html (the handle that sizes and closes the board was fixed for Safari without a check there)
- [ ] Anna tries mobile on her phone: https://ma.tail8e99c9.ts.net:8444/phone.html, or https://ma.tail8e99c9.ts.net:8444/play.html?mobile
- [ ] Anna decides the scale of the mobile ring (1.8 now: a red or a cyan may start in the center on a 390 px phone)
- [ ] (sent to lea) Lea's tests need two changes in lea: its `drags` step takes the tray by `Bar`, not `Grip`; its contrast test looks for the selection ring `box-shadow: 0 0 0 1.5px #fff, inset 0 0 0 1.5px #fff;`
- [ ] (for lea, not sent) Lea does not take `onPage`: the paper row of a drawing is lost at a reload
- [ ] On hold: no cap on the width (see below)

## Anna's decisions

- The bar keeps four buttons: undo, color, line, eraser. Everything else goes in the rows under the wells: the paint options (a tap on color), the brush options (a tap on line), the well options (a hold on a well). No text on the tray; a value shows as a sign. The croquis icons, on the iPad too.
- On the iPad the tray is about 0.7 of the croquis sizes; on mobile it takes the croquis sizes and is docked at the bottom (host option `mobile`). The croquis is the reference for the looks. Refused: another design for the finger.
- A tap on a well chooses it. A hold edits it: its toggles change the well only, from the pen's values, and every change on the pen goes into the selected well at once. Refused: a hold that loads the well into the pen.
- A well holds a color, an opacity and a line (with its pressure), each alone. No drop in a well: wet paper is the whole page's, from the option wet, or none.
- A press on color opens the ring at once, with the selector on the current color. Under a finger, a thin dot above the finger selects and a drop at the ring's top left shows the color; the center does nothing. With the pencil, the center opens the square. Under a finger, a square that would cross the window's edge moves in, and the dot stays on its color.
- The three types of palette, cycled by a tap: ring, Teacher, hexagons. Under Teacher, the first five wells are the Teacher colors and the last two of the first row are lines of 1 (to highlight and draw) and 1.75 (to write). The board is no type of palette: its handle opens it in every type.
- The handle lies at the right (left for a left hand); on mobile it is only a pill over the board's top edge, and its zone covers no cell. A drag gives the board its exact size; a tap opens it at its last size or closes it.
- The tray takes the host's theme colors. Refused: a black or white veil that ignores the theme, and settings for the tray's colors.
- In pen mode, a finger acts only on the four buttons of the bar and the handle, and moves the tray from elsewhere (the palm rule). On mobile, the finger mode is always on and the finger switch does not show.
- One eraser, the bar's; a long press sets its width with the line button's dial.
- Saved settings: what stays once the tray is set up syncs (wells, board, palette, hand, rows, board size, drop, paper wet or not, eraser width); what changes all the time stays on the device (the pen's color, width, opacity and pressure, its tool, the gravity, the finger and zoom switches, the tray's place). The paper row (desk, pages, guides, spacing, margin) belongs to the drawing, by `onPage`.

## On hold: no cap on the width

- Anna asked to remove every cap on the width, then said to wait: the widest line on her phone is already too slow to use.
- The caps: the widest brush on wet paper (`Wet.widest`, 96, through `context.widest` in `Tray.lining` and the line button). `Tray.widestShown` (200 px) caps only the preview. The gravity (5 times) and the pressure (4 times) are factors, not caps.

## To know

- The old center of the ring (`Choosing`, `Hexagons`, the ring's `Lining`, `centerAround`, `choices`) is dead code: card "Prune the old ring's center" in the backlog.
- The wells show the first 14 stored wells, 7 a row; the 15th stays stored, with no cell.
