# Changelog

@epure/pen.

- Unreleased
  - Add the first release: an ink surface for the iPad, the ink on canvas, the gestures, the color rings, and a binary file of curves.
  - Let a well of the tray hold a color, an opacity and a line, each alone. A tap gives the pen only what the well holds, and a dial changes only its own value. A well and the pen cell write an opacity under 100% at the top left.
  - Split what the host saves in two: `Pad.deviceOf` (what the pen holds and the place of the tray) and `Pad.sharedOf` (the wells, the board and the other settings). `Pad.joined` makes them one again, and `Pad.takesDevice` and `Pad.takesShared` give a pad one part, so a late message never changes the pen.
  - Show the board's paint up to its top edge: no line on top.
  - Floating tray: lay the bar on the columns of the wells, with the fill and the drop of wet paper in it, undo and the eraser as small as a well; each option stands under a well.
  - Prefix the looks of a well (`tray__well--empty`, `--dotted`, `--blank`, `--filled`), so a host's `.empty` no longer moves the empty wells.
  - On wet paper, let one stroke cover at most its opacity, so a tap at a low opacity stays as light as its preview.
  - On wet paper, a finger's rest loads only an empty brush; a brush with paint lays it.
  - Close the docked tray under its wells: the handle lies in the last well, and a drag up from it opens the board.
  - Floating tray: larger wells, smaller gaps, lower rows of options with a smaller ring, a larger hand and finger.
  - Make the phone tray the iPad tray, docked and 1.4 times larger, with the handle in the place of the last well, so a finger drags the board and the board reaches the bottom.
  - Show the fill and wet paper only in the bar: no option repeats in the paint options.
  - Draw "Paint in the brush" as a brush with a drop at its tip, and the fill as a wash brush.
  - Show the icons of the bar at 70%, at 100% when the button is on, and at 25% when it can do nothing.
  - In the help mode, a tap on the part whose help shows leaves the help mode.
  - Give wet paper the board's rule: a full brush covers the paint under it, and a brush with less paint mixes into it. A cell holds one layer of paint.
  - On wet paper and on the board, a finger's rest loads an empty brush more slowly (after 330 ms, full 1000 ms later), and empties a brush with paint at the same speed. Correct the help of the paint in the brush.
  - Lay the wells and the options on one grid: one cell size and one pitch; an option that is on has its ring on its edge. Show the trash larger.
  - On wet paper, give a finger's brush the width of the tilt with the gravity, as the preview shows it.
  - On wet paper, show the brush's color in the color and line buttons.
  - With `finger` and wet paper, fix the page at the first screen and show it on dry paper; the switch to wet drops the ink out of it, runs on the GPU, and shows its progress in a ring around the wet option.
  - Let the width grow with no limit on wet paper, and its preview with it; let the view go anywhere on the wet page, the home button bringing the page back.
  - Mix wet paint on the GPU when it can draw into float textures: tiles are textures, the brush stays on the GPU during a stroke, and the cells come back to the CPU only when read. The widest brush takes a seventh of the main thread's time. `wet.html` compares the CPU and the GPU.
  - Take the drop out of the wells: wet paper is the whole page's, from the option wet. A tap on a well leaves the paper as it is, and a saved well's drop reads as none.
  - Lay the docked handle's zone under the cells, so a tap on the paper or the rows no longer opens the board; a closed board keeps a strip for it.
  - Keep the square of lightness and strength whole in the window under a finger: it moves in, the dot stays on its color, and the window's edges reach the square's edges.
  - Keep the finger mode always on with `mobile`, and take the finger switch out of its brush options.
  - Save and sync the rows of wells (`rows`) and the size of the board (`boardSize`), and move the drop, the paper and the eraser's width to the shared part. The board's size reaches the host once, at the end of the drag.
  - Let the ink cover around the pages of a backdrop in glaze mode. It multiplies a light page or screens a dark one only on the pages, so white ink stays white beside a PDF.
  - Let the host declare `pages` in its backdrop: rectangles of any size, each with its theme. A stroke whose middle is on one takes the theme of that page, and the other ink takes the theme of the pad.
