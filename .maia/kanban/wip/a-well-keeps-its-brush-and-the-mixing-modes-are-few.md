# A well keeps its brush, and the mixing modes are few

Anna, 2026-12-31: "make sure it shows the vector icon (it does not take it today)"; "we need to remove some mixing modes that I don't find any use for (the < v and other variants: I don't get them)"; "we need a flat mixing mode for ink or vector with transparency: a way to put 50% orange on top of 50% orange on paper and get zero change... This is how ecoline or some other illustrator colors work"; "Agreed for 'saves brush and mix mode'".

## Intention

- In the well options, one option keeps the brush and its mixing mode. It shows the icon of the brush, with the sign of the mode in its corner. A well keeps the vector lines as a brush too: a tap on it brings them back.
- All the mixing modes stay, "like mysterious treasures" (Anna, 2026-12-31). The menu gets a third column, for the strange ones, and the flat mode lies in the row at the bottom. Refused: only four modes.
- A flat mode: the same color at the same opacity on itself changes nothing.

## Technical approach

- Flat: the color is the one of the mode over. The opacity is the larger of the two, and they do not add up. It takes place 10 of `Mix.modes`, since the file keeps a mode by its place.
- `Mix.shown` gives the order of the menu, in three columns.
- A flat line can take color away from what is under it. So it replaces the picture under it, where the other modes lie over it: another blend state, and no more passes.

## Plan

- [x] The option shows the icon of the brush, and a well keeps the vector lines
- [x] Anna chooses the layout: "yes, you can build"
- [x] The flat mode, for vector lines, gouache and ink: no change on itself, by the pixels in Chrome. The pencil fills its hollows, so it gets a little darker
- [x] The menu in three columns
- [x] Docs and tests
- [x] Anna tries it: "Flat with ink is amazing"
