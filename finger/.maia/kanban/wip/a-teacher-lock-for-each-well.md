## Intention

The lock belongs to a well, not to a palette. In the options of a well of the first row, the teacher toggle locks this well to its Teacher color, which follows the theme and the page: above all the black or white of the first well. The lock holds only the color (Anna, 2026-12-28): the line, the opacity, the pressure and the brush of a locked well stay free. The other wells stay free.

The options of a well fit one line of seven, with **clear** at the far right:

- first row of wells: color, line, opacity, pressure, brush, **teacher**, clear;
- second row of wells: color, line, opacity, pressure, brush, **zoom**, clear.

Zoom is the (+) of the ink options: the line keeps its width on the screen at any zoom. Teacher takes its place in the first row (Anna, 2026-12-28).

The options of a well open above the other rows of options, which stay as they are. A line goes from the well to its options, with a lane behind them, as from the color and the line buttons.

At the right of the paint options stand four options: **ring or hexagons**, **paper**, **lines** (the rows of wells: 2, 1 or none), and the **palette selector**, which shows the number of the palette, 1 to 4. A tap on the selector opens the palette options, a row under the paint options, to choose, copy, reset or empty a palette. A press shows the menu of the four, to change with one slide.

A palette holds all the wells of the two rows, with their locks. The palettes 2, 3 and 4 start empty, or as a copy of the open palette (Anna, 2026-12-28). Each palette has its own board of paint (Anna, 2026-12-28). The paper and the pen are the same for all.

A long press on an option shows no help any more: the question mark is the only way into the help.

## Plan

- [x] Anna answers the note "What the Teacher lock holds": only the color
- [x] Anna answers the note "What the palettes 1 to 4 hold": all the wells, and they start empty or as a copy
- [x] Anna answers the note "The row of the palette options"
- [x] The scenarios of the lock, in `Tray.feature`
- [x] The lock in the well, and its toggle in the well options
- [x] The zoom in the well, and its toggle in the options of the second row
- [x] The palette goes only from the ring to the hexagons
- [x] The wells of a new tray hold the Teacher colors, with no lock
- [x] The palette selector, its menu, its row of options, and the four palettes in the saved tray
- [x] No help at a long press
- [x] The options of a well above the other rows, with the line from the well and the lane
- [x] The help, `PEN.md`, `PEN-ICONS.md`, the changelog, then lea is built
- [x] The board: a narrower brush, the smudge while the paint options are open, one board for each palette with copy and paste
- [x] Undo works on the palettes while their options show
- [x] In lea, black on the page and the theme's color around it
- [ ] Anna tries the smaller brush and the smudge on the board, then the lock, the zoom, the palettes and the options of a well on the iPad

## Technical decisions

- A well gets a field `teacher?: bool`, saved and synced with the well. `Pad.fixed` reads this field, and no longer the picker.
- A well gets a field `screenWidth?: bool`, an option of its line: the well turns the zoom of the pen on. A line with no zoom takes back only the zoom that a well gave (`zoomWell` in the settings), never the one that the person chose: else each tap on a line turned off the zoom of a phone. A well with no line that takes the zoom gets the pen's width. While the options of a second-row well are open, a change of the zoom in the ink options goes into the well.
- The Teacher item of a well comes from its place: `teacher:0` (black or white) to `teacher:4` for the first five, and the lines 1 and 10 for the last two, as under the Teacher palette today.
- A new tray holds `teacher:0` to `teacher:4` in its first five wells: colors that follow the theme, and that the person can change. A saved tray keeps its wells.
- In lea, the ink on a white page is always black, and the ink around it follows the theme (Anna, 2026-12-28). lea no longer forces the light theme on the pad with pages. In a dark theme, the pen reads the colors of a light paper from `--pen-paper-main` and `--pen-paper-contrast`.
- A saved tray with the Teacher palette (`picker: "T"`) opens with the ring and with its first seven wells locked: nothing changes on the screen.
- A hold on a locked well opens its options, where the toggle unlocks it. Before, it opened the paint options, which held the palette.
- A tap on the toggle that is on unlocks the well, which keeps its color. Clear empties the well and unlocks it.
- The rows, from the top: the wells, the options of the well, the brush options, the paint options, the paper options.
- While the options of a well show, a tap on the color closes them and the paint options (Anna, 2026-12-28). A tap on the line button only opens or closes the brush options. A tap on a well closes the options of the well.
- The line from a well goes under the other wells, as the lines from the buttons do, and starts at a large circle around the well, the only mark of the well (Anna, 2026-12-28: no thin ring with a white gap). The lines from the color and the line buttons go under the lane of the well.
- On a phone, the tray becomes one row higher while the options of a well show with the other rows.
- The paint options, from the left for a right hand: pick, the theme if the host gives it, the finger (not on a phone), then at the right ring or hexagons, paper, lines, palette. With the theme they are seven, one line. A left hand mirrors them.
- The palette options, one line of seven, proposed: **1**, **2**, **3**, **4**, then **copy**, **reset** and **empty** at the far right. The open palette has the ring of a toggle that is on; an empty palette is pale.
- A tap on a number opens that palette. Copy waits for a number: the wells of the open palette go there, and that palette opens. A second tap on copy stops it. Reset gives the open palette the wells of a new tray. Empty takes all its wells away.
- While the palette options show, the undo of the bar takes back a copy, a reset, a clear and a paste, and redo gives them again (Anna, 2026-12-28). It forgets them when the options close. Refused: a second tap on reset or clear, and an arrow as the sign of reset. Copy onto a palette in use still asks for a second tap.
- Copy, reset and clear in the row change the wells only. The copy and the paste on the board change its paint only. The board takes no paint while they show.
- The brush of the board has a radius of 6 px, not 10. The drop is in the bar while the paint options are open over an open board. The end of the paint options, or of the board, turns off the smudge that was turned on there.
- An undo of a stroke on a board opens the palette of that board.
- The palette options and the paper options open one at a time, under the paint options (`subRow`).
- The menu opens at a hold of 330 ms on the selector, above it. A slide to a number and a lift choose it. It works as the list of the brushes (`Brushing` in `Tray.res`).
- The help mode stays as it is: a tap on a part shows its help, and the question mark, a second tap on the part, or a long press leaves it. In pen mode, a finger taps the question mark too.
- The palettes are saved with the shared part of the tray (`Pad.sharedOf`). `wells` stays the open palette, so an older host or a tray saved before reads as today, as the palette 1.
- The settings hold `palette` and `palettes`, the wells of the closed palettes. lea passes the settings whole (`PenKeep.known`), so it keeps and syncs the palettes with no change.

## Fixtures

- The well 3 holds a green. A hold, then a tap on teacher: the well shows `teacher:2`, and its toggle is on.
- That well is locked, and its options are open. A new color on the pen does not change the well.
- That well is locked. A second tap on teacher: the well keeps `teacher:2`, and a new color on the pen goes into it.
- The well 1 is locked. The page goes from light to dark: the well goes from black to white.
- The well 9, of the second row: its options hold no teacher toggle.
- A tap on the palette goes from the ring to the hexagons, and a second one back to the ring.
- A saved tray with `picker: "T"` opens with the ring and seven locked wells.
- The brush options and the paint options are open. A hold on the well 3: its options show above both, and both stay open.
- A line joins the well 3 to its options, which have a lane behind them. A well of the second row has the same.
- The options of a well are open. A tap on the line button closes the brush options, and the options of the well stay.
- The well 1 is locked and holds a line of 8: a tap gives the pen the Teacher color and the width 8.
- The paint options hold "pick, finger", then "ring, paper, lines, palette 1" at the right.
- A press on the selector, a slide to 3 and a lift: the selector shows 3, and the wells are those of the palette 3.
- A tap on the selector, then a tap on 1: the wells of the palette 1 come back as they were.
- A first tap on 2: all its wells are empty.
- The palette 1 is open. A tap on copy, then on 2: the palette 2 opens with the wells and the locks of the palette 1.
- The palette 3 is not empty. A tap on copy, then on 3, changes nothing; a second tap on 3 copies.
- A tap on clear, then on undo: the wells are back.
- A change of a well in the palette 3 leaves the palette 1 as it is.
- A reload opens the palette that was open, with its wells.
- A long press on "gravity" shows no help, and acts at the lift, as a tap.
- The well 9 holds a line of 8. A tap on zoom in its options, then a tap on the well: the pen has the width 8, and its zoom is on.
- The well 9 turned the zoom on. A tap on the well 10, a line with no zoom, turns it off. The person turned the zoom on: the same tap keeps it.
- The options of the well 3 hold no zoom, and the options of the well 9 hold no teacher.
