# A host declares pages with their own theme

Asked by maia's Claude on 2026-12-19, for Anna. Shape settled by Anna the same day.

## Decisions

- `pages` in the backdrop: `{x, y, width, height, theme}`, any size, theme `"light"` or `"dark"`. It draws nothing.
- The middle of a stroke decides, as on the pen's own pages. Where two pages meet, the last one wins.
- Around the pages, the ink takes the theme of the pad. The pen does not read `paper`: the host gives the pad the theme of its paper.
- With no `pages`, nothing changes. lea stays as it is.
- Refused: the theme from the tiles. lea loads the tiles of a PDF as the view moves, so the ink would change color with them.
- Limit: `#glaze` keeps one blend for all pages, the one of the pad's theme. maia does not use the glaze.

## Plan

- [x] Scenarios in `pen/src/design/Page.feature`
- [x] `Backdrop.pages`, `Backdrop.pageUnder`, `Pad.inkTheme`, `Pad.inkKey`
- [x] `pen/llms.txt` and the changelog
- [x] Build lea
- [x] maia declares the page of its shot. The check by Anna is in "Try the pen and the croquis on the iPad"
