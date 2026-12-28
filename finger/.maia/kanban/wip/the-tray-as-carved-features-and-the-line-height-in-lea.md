## Plan

- [x] line height : make it a toggle. A tap goes from 8 to 7 to 5 mm, and back. The drag is gone.
- [x] long press does not show help. In pen mode, a finger on an option only moved the tray; now its long press shows the help. A pencil may roll 16 px and keep its hold (6 px before).
- [x] add a (?) icon on the rightmost entry of ink, [?] [hand] for help. Help closed on ink options close
- [ ] Anna tries the three on the iPad
- [/] The paper of the tray in lea: Anna sent it to the lea project, which builds it
- [-] The feature `Paper` with its own `carve`: not needed for the line height
- [-] The other options of the tray, one feature at a time: only when a bug or a new option opens one

## Decisions (2026-12-27)

- No split of the tray into carved features now: it works, and the move risks new bugs for little gain. The design is kept below.
- The line of ink options is full while the pen paints: redo leaves it there. A hold on undo still offers redo.
- In the help mode, the first tap on the line button shows its help, and the second closes the ink options and the help.
- The paper in lea (Anna): lea has a default paper for exercises, which the tray starts with. A new exercise takes the paper of the tray. A save keeps the paper in the .pen file. An exercise opens with the paper of its .pen file.
- In the help mode, a tap on a well shows its help and gives the well to the pen (Anna). An empty well only shows its help.
- The question mark has no circle (Anna).
- The question mark leaves the help mode from any part. It works for a finger in pen mode too: the help changes nothing of the pen.

## The line height on lea's pages

On a try with pages, lea draws the lines from its own settings `lines` and `margin` (`Ground.tiles`, laid by `PagesView.Backdrop`), and the pen ignores its page under a host's pages (`holdsPdf` in `Pad.res`). So the tray's pages, page color, guides, spacing and margin change `pad.page`, which the .pen file keeps, and nothing shows. Read in the code, not tried on the iPad.

The file wins, so in lea: `Ground.tiles` reads the paper of the pad, the settings give only the default paper, and the PDF of the pages reads the paper in the file. The scenario "The guides are on the screen only" and the text of `Ground.feature` in lea then change.

## How the tray is built today

`pad.trays(event)` calls `Tray.step`, which is pure and gives a list of actions. One function, `appliesTray` in `Pad.res`, does them all by writing the fields of the one carved `pad`. The cells, their signs, their help and their effect are in different places of `Tray.res`, `Pad.res` and `TrayView.res`.

## The carved features, if they are needed one day

- `Tray.step` stays: pointers in, actions out.
- Each group of options is a feature with its own `carve`: `Paper`, `Brush`, `Paint`, `Wells`, `Board`, `Help`. Its state is private, its cells (sign, on, shown) are `derived`, and its actions are the only way to change it.
- `appliesTray` only sends each action to its feature, and the view reads only the cells.
- `Paper` gets its page from a port: the page as a `computed` value, and a function that sets it. The pen has its own by default. lea gives its own page, so there is one truth. lea saves `pad.page` in the .pen file of a try since 2026-12-27, but its pages on the screen still come from its settings `lines` and `margin`: the file must win. An option that a host does not support does not show.
- Fixture: in a pad whose host owns the page, a tap on the spacing calls the host, and the lines of the page follow.
