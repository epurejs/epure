---
title: A well holds a color, an opacity and a line, each alone
tags: anna
order: 3
---

Anna's request (2026-12-13): "Today, setting opacity sets width but we want the 3 things to be independant and a well can have any of these settings: color, opacity, line (pressure, wet)."

**Status.** Built and committed on 2026-12-15. lea is built with it. The rules are in `pen/src/design/Tray.feature`, and on the Pen page, "The wells".

**To check by Anna.** The wells with the pencil on the iPad: the three dials, the options, and the picker of a well on a well with no color.

**Found at the build.**
- With an opacity, the color is smaller and lower, so the number has its place. A well with no opacity looks as before.
- Selected lines that differ keep their own opacity under a new width, and their own width under a new opacity.
- A saved well with a pressure or a drop and no width loses it at the next load. If that was the only drop, the pen opens dry.
- The pen and the swatches of the page row take nothing from a well with no color.

**Settled by Anna (2026-12-15).**
- A line always has a width. The pressure and the drop are its options, and a width of 0 clears all three.
- The picker of a well, then a touch on a well with no color, clears the color of the well. The pen keeps its color.
- A well writes its opacity at the top left, only under 100% (changed after the build). The white dot goes. An opacity alone shows its percent in the middle, `35%`. A color shows its square at that opacity, and a line its grey line, with `35` small at the top left. The pen cell writes it too. With no opacity, no number.

**Problem.** The opacity belongs to the brush of a well: a width and an opacity. An opacity set on a color well gives the well the pen's width too. A tap on a width with no opacity gives the pen 100%. An opacity of 0 clears the color of the well.

**Intention.** A well holds any of three things: a color, an opacity, a line. Each thing stands alone. A line is a width with its options: the pressure, and the drop on wet paper. A tap gives the pen the things that the well holds. The pen keeps the other things.

| The well holds | A tap gives the pen | The pen keeps |
| --- | --- | --- |
| a color | the color | its opacity and its line |
| an opacity | the opacity | its color and its line |
| a line | the width, the pressure on or off, wet or dry paper | its color and its opacity |

A well with two or three things gives them all.

**The rules.**
- A dial changes one thing. The width gives the well no opacity. The opacity gives the well no width.
- A dial starts from the value that the well holds. Without one, it starts from the pen's value.
- A width of 0 clears the line of the well: its width, its pressure and its drop.
- An opacity of 0 clears the opacity of the well. The color stays.
- Selected lines take the things that the well holds. They keep the rest: a width with no opacity keeps the opacity of the lines.
- The eyedropper on a line gives the color, the opacity and the line, as today.
- The pen cell holds the three things, always.
- The first tray stays: five colors, three wells with a line and 100%, and the highlighter with the three things.

**Technical decisions.**
- `Ink.well` keeps its flat shape: `{color?, opacity?, width?, pressure?, drop?}`. The saved JSON and the hosts do not change. lea uses `Pad.readTray`, `Pad.saving` and `Tray.first()` only.
- `Tray.readWell` keeps an opacity with no width. Saved trays read as before: each well with a width that the pen saved holds its opacity.
- `Tray.action`: `Brushes(index, width, opacity)` becomes `Widths(index, width)` and `Opacities(index, opacity)`. `ClearsWidth` becomes `ClearsLine`. `ClearsColor` at the opacity 0 becomes `ClearsOpacity`.
- `Tray.reach`: `Width(width, opacity)` becomes `Wide(width)` and `Clear(opacity)`. `Pad.restyled` takes `~color`, `~width` and `~opacity`, each an option.
- `Pad.loads`: the pen's opacity is the well's own, or else the pen's. Today it is 100% for a width with no opacity.
- `Tray.isEmpty` counts the opacity. `Tray.marksOf` reads the opacity without the width. `Tray.picture` gets the well with an opacity alone.
- The word "brush" goes from the tray's text: it meant a width and an opacity. The wells "brush 1.5", "brush 3" and "brush 8" keep their names in the scenarios.

**Fixtures.** `pen/src/design/Tray.feature`.

New:
- An opacity set on a color well gives it no width.
- An opacity set on an empty well gives it only the opacity.
- The opacity of a well with none starts from the pen's opacity.
- A width set on a color well gives it no opacity.
- A tap on a color with an opacity gives the two and keeps the pen's width.
- A tap on an opacity alone keeps the pen's color and width.
- A tap on a width with no opacity keeps the pen's opacity.
- A tap on a width with no opacity keeps the opacity of the selected line.
- A tap on a color with an opacity gives the two to the selected line.
- A saved well with an opacity and no width keeps its opacity.
- The picker of a well, then a touch on a well with no color, clears the color of the well. The pen keeps its color.
- A well with an opacity alone shows "35%" in the middle.
- A well with a line or a color and an opacity of 100% writes nothing at the top left.

Changed:
- "The width of a color well starts from the pen's brush": the well then holds the width 3 and no opacity.
- "An opacity of 0 clears the color of the well" becomes "An opacity of 0 clears the opacity of the well". The well keeps its color and its width.
- "A width of 0 clears the width of the well": the pressure and the drop go too.
- "A well can hold only the pressure" and "A tap on a well with only the pressure turns the pen's pressure on" go. In their place: pressure set on a well with no line gives it the pen's width, and a saved well with the pressure and no width reads with no pressure.
- The head of the feature: the first paragraphs, the paragraph of the dials, and the white dot of the opacity, which goes.

The scenarios of the highlighter and of the three wells with a line stay as they are: those wells hold an opacity.

**Steps.**
1. The scenarios and their steps in `Tray.feature` and `TraySteps.res`. They fail.
2. `Tray.res`: the rules of a well, the actions, the dials, the reach, the picture and the signs.
3. `Pad.res`: the tap, the selected lines, the eyedropper, the actions.
4. `TrayView.res` and `pen.css`: the well with an opacity.
5. The docs: the Pen page ("The wells"), `pen/CHANGELOG.md`, `pen/llms.txt`.
6. `pnpm test` in the pen. Then the build of lea, and its settings scenarios.
