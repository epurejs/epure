
## Tray

1. [ ] Show a circle with the color preview while choosing a color in ring.

## Mobile

2. [ ] With no board, compute the initial ring position so that the hand can move in the ring + lightness square: compute worse case (left, right, down, top, etc) and find a way to make the ring appear so it works with a simple translation of the ring + focus dot from finger position.
3. [ ] Disable bands on mobile (too slow)



## Plan

- [x] Anna answers the open note on the ring with no board
- [x] 1. Fixtures in `pen/src/design/Tray.feature`, below
- [x] 2. The circle of the chosen color for the pencil
- [x] 3. The ring of a finger with no board
- [x] 4. Tests of the pen, then build lea
- [x] 5. The option "hues": ring, flat band, turned ring
- [x] 6. The active center and the fixed ring
- [x] 7. Anna tries the forms on the phone
- [x] 8. Keep the turned ring with the active center, and remove the other forms and the option
- [x] 9. `making-of/color-picker.md`, and the choice in the docs of the pen
- [ ] 10. Anna tries the ring with the pencil on the iPad

## Point 1: the circle of the color (settled, Anna, 2026-12-27)

A finger has the circle already, at the top left of the ring. The pencil has none, by an earlier choice ("the tip hides no color"). Settled: the pencil gets the same circle at the same place, on the ring, in the square and in the center. In the code, `fingered` in `Tray.res` gives `chosen` only to a touch, and `fingerDrop` in `Pad.res` holds its color.

Fixture, in place of "With the pencil, the ring shows no dot and no drop":

- With the pencil, the drop shows the selected color, at the top left of the ring, and the ring shows no dot.

## Point 2: the ring with no board (settled, Anna, 2026-12-27, built)

Measured with the code of `fingerRing`, on 390 by 664, 390 by 844 and 375 by 553: with no wells and no board, 70 px lie under the finger on the color button. The ring has a radius of 133 px, its center 32 px, and the square a side of 266 px.

- Today the dot goes down 2.0 times faster than the finger, and to the left 1.6 times faster for a red.
- With the dot as fast as the finger and on its color, a ring with red at 3 o'clock needs up to 200 px under the finger. So the three rules do not hold together: the dot on the color, red at 3 o'clock, the dot as fast as the finger.
- The worst case fits when the dot starts at the bottom of the ring, in the middle of the band: it needs 67 px of the 70.
- The square cannot follow the finger one to one: the way to black is up to 266 px. It keeps its faster dot (`squareWithin`).

The drawing: `.maia/drawings/ring-no-board.png`.

Refused (Anna, 2026-12-27): hues that turn so the color lies at the bottom of the ring. Red stays at 3 o'clock.

Proposed next: the dot starts at the bottom of the ring, off its color, in the middle of the band. It moves as fast as the finger over the whole ring. The color stays the same until the finger moves. The drawing: `.maia/drawings/ring-no-board-2.png`, in place of the first one.

Refused (Anna, 2026-12-27): the start at the bottom of the ring, above. It leaves 3 px under the ring, so a dark purple gets no darker.

Settled (Anna, 2026-12-27): the center of the ring opens no square, for the pencil and the finger. Only the outer edge opens it. This replaces the center that opens the square (2026-12-26).

### The ring and the square together (settled, Anna, 2026-12-27, built)

The dot moves as the finger, always. From every hue, a way out over the outer edge reaches all four edges of the square. Computed for all lightnesses, strengths and hues, with 10 px free at the edges of the window:

- The window needs the diameter of the ring plus the side of the square, on each axis. Today that is 533 px, and a phone gives 370.
- Ring 1.5 times the pen's (radius 111 px) and square 148 px: 370 px. It fits at 390 px of width. At 375 px, both shrink by 4%.
- Place of the center for the finger, with `l` the lightness, `s` the share of the strength, `R` the radius and `q` the side: `x` from `10 + R + s q` to `W - 10 - R - (1 - s) q`, `y` from `10 + R + (1 - l) q` to `H - 10 - R - l q`. The center goes to the place nearest to the one that puts the dot on its color.
- So the dot often starts out of the ring: 25 px for a dark purple (`#3b0a5e`), 71 px for a light green (`#5fd08a`), 118 px at worst. The square then opens only after the dot was on the band.

The drawing: `.maia/drawings/ring-no-board-3.png`.

The worst case (Anna, 2026-12-27): from a very light yellow to a very dark purple. Computed with `#fff9b0` to `#1e0535` on 390 by 664: the dot starts 114 px out of the ring, and 39 px stay under the finger at the dark purple. It fits. The drawing: `.maia/drawings/ring-yellow-to-purple.png`. It becomes a fixture.

The four steps of that case, from the touch on the color button: `.maia/drawings/ring-yellow-to-purple-steps.png`. The way down from yellow to black-purple is 279 px, and 70 px lie under the finger on the button. So the dot cannot start on yellow and also move as the finger: the finger goes up first, to yellow or straight to purple.

Built: `fingerRing` and `ringSpace` in `Tray.res`. The faster dot is gone everywhere, also in finger mode on the iPad, where the ring keeps 1.4 and the dot starts on its color when the window has room. The ring of a finger in pen mode is the ring of a phone, so 1.5 too. One exception: a white, grey or black that leaves the ring on the thin red slice at 3 o'clock keeps its grey, and its square moves in from the edge, so the color changes there.

## The option "hues" (Anna, 2026-12-27, built)

Anna proposed a toggle in the paint options for the hues when space is limited: 1, the current ring; 2, the hue as a band, where the way up and out opens the lightness; 3, a ring whose hues turn. It is the setting `ringMode` ("ring", "band", "turned"), kept on the device, "ring" at the start.

Choices made in the build:

- "Limited" means that the dot of a finger cannot start on its color. With room, each form is the ring. The pencil always has the ring.
- The flat band starts with the dot on its color. A whole turn is 222 px wide. The band shows a third of a turn on each side of the start, so the hues near the edge show twice; there, a side of the square may lie out of the window.
- The turned ring cannot have the dot on its color with no board: the way down to black needs the room. It lies over the dot, with its color nearest to the dot.
- On the flat band, the circle of the color moves over the square, else it covers the square.

Settled (Anna, 2026-12-27, built): on each form, for the pencil and the finger, the circle moves over the square when the square opens.

### The way of the finger for random colors (Anna asked, 2026-12-27)

Computed on 390 by 664 with no board. Each color starts from the one before it, with a new press on the color button. The way has two parts: from the button to the hue, then in the square. It is the shortest way, with no error of the hand and no way back to the button. These are means of 2000 random colors, spread evenly over hue, lightness and strength, in px of the finger.

| | outer edge only | outer edge and center | center only | 95% are under, center only |
| --- | --- | --- | --- | --- |
| Ring | 241 | 206 | 139 | 220 |
| Flat band | 148 | 147 | 141 | 235 |
| Turned ring | 239 | 206 | 140 | 218 |
| Fixed ring | 253 | 220 | 192 | 261 |

- The first table here was wrong (327, 283 and 326 px): the script made the window too small, so the square moved.
- "Center only": the outer edge opens nothing, and outside the ring the angle still gives the hue. The ring then needs less room, so it lies nearer to the dot. The way to a hue goes round the center.
- The flat band has no center: its bottom edge opens the square, as the inner edge of a ring laid flat.
- With the lift of 69 px, the finger can cover a part of the square, on the ring, the flat band and the turned ring. On the fixed ring, with a lift of 168 px, it never does.
- The fixed ring with the center only has its center at 195, 311 and a square of 148 px. With the dot on the current color, the finger would leave the window for 26% of the colors.

The drawings: `.maia/drawings/ring-center-forms.png` (light yellow to dark purple) and `.maia/drawings/ring-center-distances.png` (12 other random colors).

Not good yet (Anna, 2026-12-27): none of the forms.

Built first (2026-12-27): the center only, on the four forms, for each finger. The built code gives the same means: 139, 140, 140 and 192 px.

Then (Anna, 2026-12-27, built): the center and the outer edge both open the square under a finger. The pencil keeps the outer edge only. The ring keeps its place near the dot, which counts on the center only.

| Both edges, ring near the dot | mean | 95% are under | the dot shifts, outer edge | out of reach, outer edge only |
| --- | --- | --- | --- | --- |
| Ring | 138 | 220 | 60% | 22% |
| Flat band | 141 | 235 | 10% | 0% |
| Turned ring | 140 | 220 | 59% | 14% |
| Fixed ring | 180 | 261 | 42% | 6% |

- The flat band, tried over the whole bottom of the window (Anna, 2026-12-27, built, in place of the band before): the dot starts on its color, only the way up opens the square, and a turn of the hues stays 222 px, so some hues show twice. Its mean is 145 px, and 95% are under 232. The row above is the band before.
- Settled (Anna, 2026-12-27, built): the color never jumps. When the square moves in from the window's edge, the dot moves with it, and only the way from the finger to the dot changes. At most, it shifts by 84 px.
- By the center, each color is in reach. By the outer edge, the finger may have no room left for a far color.
- Refused: a square that moves in under a dot that stays, since the color then changes.

The drawing: `.maia/drawings/ring-both-distances.png`.

### Fourth form: the fixed ring (Anna, 2026-12-27, built)

Anna asks for a ring that is always at the same place, in the middle of the width, with hues that do not turn, and a focus dot at half the radius on the current color. The finger never lies on the lightness rectangle.

- The dot cannot start on the current color: for 43% of 2000 random colors, the finger then leaves the window (margin 10 px). From a light yellow to a dark purple, it lies 198 px under the window. A higher ring does not help, since the dot moves as the finger: only the room under the finger counts.
- Proposed: a mark at half the radius shows the current color. The dot starts under the ring, and all 2000 colors are in reach. With the active center, it lies 168 px above the finger.
- Sizes with the outer edge, before the active center, on 390 by 664: the ring has a radius of 111 px and its center at 195, 255. The rectangle is 74 px wide and 134 px high, so it fits on each side of the ring. The middle of the finger stays 20 px or more under it.
- The mean way is 253 px: 206 to the hue, 46 in the rectangle. 95% are under 363. This is the longest of the four, with a smaller rectangle.

The drawing: `.maia/drawings/ring-fixed.png`.

## The end of the trials (settled, Anna, 2026-12-27, built)

We keep the turned ring with the active center, and remove the option "hues", the setting `ringMode` and the other forms. It opens at the same place from the finger at each press, small moves of the thumb tune the color, and nothing depends on a position. Accepted: a center that may confuse, and hues with no fixed place.

- The pencil has the same ring: its hues turn, and its center opens the square. This replaces "red stays at 3 o'clock" and "only the outer edge opens it", above.
- Near an edge of the window, the ring still moves as far as it must. For a finger with no board: 15 px for half of the colors, 62 px at most. With room: 0.
- The pictures and the measures: `making-of/color-picker.md`.
