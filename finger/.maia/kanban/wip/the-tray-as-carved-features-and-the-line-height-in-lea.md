## Plan

- [ ] Anna agrees with the design below
- [ ] The feature `Paper`, with the port for the host, then lea uses it: the line height changes with the pen and a finger
- [ ] The other options of the tray, one feature at a time

## Why the line height fails in lea

The line height fails for two reasons:

- A tap on the lines sign does nothing: only a drag up or down changes the spacing.
- In lea, the lines on the screen are not the pen's. lea draws its own pages (`Ground.tiles` in lea, laid by `PagesView.Backdrop`), from its own settings `lines` and `margin`. The pen ignores its page under a host's pages (`holdsPdf` in `Pad.res`). So the options pages, page color, guides, spacing and margin change `pad.page`, and nothing shows.

## How the tray is built today

`pad.trays(event)` calls `Tray.step`, which is pure and gives a list of actions. One function, `appliesTray` in `Pad.res`, does them all by writing the fields of the one carved `pad`. The cells, their signs, their help and their effect are in different places of `Tray.res`, `Pad.res` and `TrayView.res`.

## Proposed, not built


- `Tray.step` stays: pointers in, actions out.
- Each group of options is a feature with its own `carve`: `Paper`, `Brush`, `Paint`, `Wells`, `Board`, `Help`. Its state is private, its cells (sign, on, shown) are `derived`, and its actions are the only way to change it.
- `appliesTray` only sends each action to its feature, and the view reads only the cells.
- `Paper` gets its page from a port: the page as a `computed` value, and a function that sets it. The pen has its own by default. lea gives its own page, so there is one truth. lea saves `pad.page` in the .pen file of a try since 2026-12-27, but its pages on the screen still come from its settings `lines` and `margin`: the file must win. An option that a host does not support does not show.
- A tap on the lines sign goes to the next spacing. The drag stays.
- Fixture: in a pad whose host owns the page, a tap on the spacing calls the host, and the lines of the page follow.
