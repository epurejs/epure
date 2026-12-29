## Intention

The guides, the margin and the distance of the lines are choices that show, not toggles that go to the next value. Anna wants one row for all, or two (2026-12-28). The distances are written in mm, since a number is easier to remember than a picture of lines. One or two larger distances join 5, 7 and 8, in place of the empty line that Anna leaves today.

Refused (Anna, 2026-12-28): a tap that goes to the next guides, distance or margin.

## Plan

- [x] Anna answers the note "The larger squares"
- [x] The scenarios in `Tray.feature` and `Page.feature`
- [x] The distances in `Pages.res`, and the two rows in `Tray.res`, `Pad.res` and `TrayView.res`
- [x] The help, `PEN.md`, `PEN-ICONS.md`, the changelog, then lea is built
- [-] Anna tries the rows on the iPad: now in "Try the pen and the croquis on the iPad"

## Technical decisions

Anna said yes to the drawing (2026-12-28). It is `finger/.maia/drawings/paper-rows-6.png`, made by `paper-rows.mjs`.

- The paper options keep the paper color, its clearing, the pages and the page color. The guides, the spacing and the margin leave them.
- Two rows show under the paper options, as long as these are open and the host lays no backdrop. The first: no guides, lines, squares, an empty place, then no margin, normal, wide. The second: 5, 7, 8, 12, 16, then the word "mm". They are lines of the paper options, not rows of their own.
- The icons of the margin show only the top and the left side of the page, so normal and wide are easy to tell apart (Anna, 2026-12-28). The margin line reaches the top of the page. With no margin, the corner is alone.
- The icons of the guides have no page around them. The lines and the squares look as wide, so they do not look like a small and a large choice: the squares are 16 wide and the lines 14, since a closed shape looks smaller. The squares are closed: they end on their lines (Anna, 2026-12-28). With no guides, a bar. Refused: short lines, which looked like text; three lines each way in a page, which looked like a grey zone; a #.
- One row of seven cannot hold them: there are eleven choices. With no cell for "none", it holds two guides, two margins and three distances.
- `Pages.spacings` is 5, 7, 8, 12 and 16. 16 mm is 8 mm with one empty line. 8 mm stays the first distance. `Pages.nextSpacing` goes away.
- With no guides, the distances are pale. A tap on one still sets it, and turns the lines on.
- The pen file keeps its format: it saves the distance in whole mm. An older pen reads 12 or 16 as 8 mm.
- lea reads its distances from `Pages.spacings` (`Paper.res`), so it needs only a build.

## Fixtures

- The paper options open: the two rows show under them. "none" is on for the guides, "normal" for the margin.
- A tap on squares: the guides are squares, and squares is on. A tap on squares again changes nothing.
- A tap on 12: the guides are 12 mm apart, and 12 is on.
- There are no guides. A tap on 16: the page has lines, 16 mm apart.
- A tap on wide, then on the "none" of the margin: the margin goes from wide to none.
- The paper options close: the two rows close too.
- The host lays a backdrop: the two rows do not show.
- In pen mode, a finger tap on a choice changes nothing. In finger mode and on mobile, it sets it.
- A file with 16 mm opens with 16 mm. A file with 6 mm opens with 8 mm.

## State

2026-12-29: the two rows are built, tested in the pen and in lea, and committed in `8797bc2`, which also holds later work on the tray. No one has looked at them on a screen yet. On a phone 664 px high, with the board open, the tray takes 460 px. Next: Anna tries the rows on the iPad, then the card is done.
