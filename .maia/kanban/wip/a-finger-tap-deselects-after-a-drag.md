# A finger tap deselects after a drag

## Plan

- [x] Agree on the fixture with Anna
- [x] Change the scenarios of `Gestures.feature` and `Tray.feature` (line 173)
- [x] Bind them in `GesturesSteps.res`
- [x] Change `Taps` in `pen/src/domain/Pad.res` (line 2010)
- [x] Run the pen tests, then build lea (not done)

## Fixture

- Corrected by Anna on 2026-12-20: the first fixture took a move for a drag. After a loop, a tap shows the palette. After a move or a resize, a tap only clears the selection: who moved the ink does not want a new color.
- Else, with the palette hidden, a tap shows it and keeps the selection.
- With the palette shown, a tap hides it and clears the selection.
- After a scroll, a move or a resize, a tap clears the selection, and the palette stays as it is.

## Technical

- Today `Taps` toggles the tray, and clears the selection only when it hides the tray.
- `Pad` has one flag, `tapClears`: a scroll, a move or a resize sets it; a loop or a tap clears it.
- Settled by Anna: a tap with no selection and the palette shown hides it. Refused: keep it.
- Not built: lea is not on this machine (`~/git/lea` is missing).
