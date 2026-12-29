---
title: A pen cell in the tray
order: 1
wip: a-pen-cell-in-the-tray.md
---

**Problem.** The person does not see what the pen holds. A well has the outline only when the pen holds all that the well holds. After a tap on "red" and then on "brush 8", no well has the outline. A well with a color and a brush shows a diagonal line, and a thin or pale color does not show.

**Change.** The pen cell is the first cell of the tools row, at the bottom left. The tools move one column right, and Settings stays in the last column. The cell shows the pen's color at its opacity in the top half, and its width written in the bottom half. A well with a color and a brush shows the same way. The cell follows the pen at once.

**Limits.**
- With the eraser, the cell shows the ink that the pen gets back. The eraser cell already shows that the eraser is chosen.
- While lines are selected, the cell shows the pen, not the lines.
- A tap on the cell does nothing.
- The pressure and the drop do not show in the cell. Their own cells show them.

**Refused.** A disc under the hovering pencil: the tray is enough for now. A diagonal line in the color: it hid a thin or pale color.

**Fixture.** `pen/src/design/Tray.feature`: "The pen cell shows what the pen holds", and "A color with a brush shows its color over its width".
