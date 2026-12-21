# Changelog

@epure/pen.

- Unreleased
  - Add the first release: an ink surface for the iPad, the ink on canvas, the gestures, the color rings, and a binary file of curves.
  - Let a well of the tray hold a color, an opacity and a line, each alone. A tap gives the pen only what the well holds, and a dial changes only its own value. A well and the pen cell write an opacity under 100% at the top left.
  - Split what the host saves in two: `Pad.deviceOf` (what the pen holds and the place of the tray) and `Pad.sharedOf` (the wells, the board and the other settings). `Pad.joined` makes them one again, and `Pad.takesDevice` and `Pad.takesShared` give a pad one part, so a late message never changes the pen.
  - Take the drop out of the wells: wet paper is the whole page's, from the option wet. A tap on a well leaves the paper as it is, and a saved well's drop reads as none.
  - Lay the docked handle's zone under the cells, so a tap on the paper or the rows no longer opens the board; a closed board keeps a strip for it.
  - Keep the square of lightness and strength whole in the window under a finger: it moves in, the dot stays on its color, and the window's edges reach the square's edges.
  - Keep the finger mode always on with `mobile`, and take the finger switch out of its brush options.
  - Save and sync the rows of wells (`rows`) and the size of the board (`boardSize`), and move the drop, the paper and the eraser's width to the shared part. The board's size reaches the host once, at the end of the drag.
  - Let the ink cover around the pages of a backdrop in glaze mode. It multiplies a light page or screens a dark one only on the pages, so white ink stays white beside a PDF.
  - Let the host declare `pages` in its backdrop: rectangles of any size, each with its theme. A stroke whose middle is on one takes the theme of that page, and the other ink takes the theme of the pad.
