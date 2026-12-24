# Turn selected lines into pixels

**Intention.** We render to pixels only what we choose. A vector line stays a vector line until Anna selects it and asks for pixels.

## Design (Anna, 2026-12-24)
- The wet button changes the pen between vector lines and paint, and converts nothing. The vector lines stay above the paint.
- While lines are selected, the button shows the squares of a line, and a tap turns these lines into pixels.
- After the change to pixels, the pen paints, with its last brush.
- On a phone, the finger always draws and selects nothing. So a hold on the button turns all the lines into pixels, while the pen draws vector lines. When the pen paints, the hold opens the mixing modes.
- The lines of oil and ink still soak at a switch of brush: they are paint already.

## How it works
- A stroke that oil or ink painted keeps the name of the brush (`hosted`). The layer paints these alone, and the painter draws the others.
- With vector lines above, the painter draws the picture of the layer under them, sent again at each change. Its speed on a phone is not measured.
- The pixels take the lines of oil and ink with them, so the order on the screen stays.

## Plan
- [x] Build it, with the scenarios in `Wet.feature` and `Page.feature`
- [x] Check in a browser: a phone with ink, an iPad with oil
- [x] Anna tried it: it works
