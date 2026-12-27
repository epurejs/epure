## Tray

1. [/] Show a circle with the color preview while choosing a color in ring. Built, Anna tries it.
2. [ ] Changing line height in paper settings does not work

## Mobile

2. [/] With no board, compute the initial ring position so that the hand can move in the ring + lightness square: compute worse case (left, right, down, top, etc) and find a way to make the ring appear so it works with a simple translation of the ring + focus dot from finger position. Built, Anna tries it.
3. [ ] Disable bands on mobile (too slow)

## Plan

- [ ] Anna tries the ring and its circle with the pencil on the iPad
- [ ] Anna tries the fix of the stuck ring on the iPad, with a palm on the page
- [ ] Tray 2: the line height in the paper settings
- [ ] Mobile 3: no bands on mobile

## Decisions (Anna, 2026-12-27)

- One color ring for the pencil and the finger, with no option. It opens right above the selector, with the color of the pen at the selector: the hues turn. The trials and the measures: `making-of/color-picker.md`.
- The center and the outer edge both open the square of lightness.
- Accepted: a center that may confuse, and hues with no fixed place.
- The dot moves as the finger, never faster. In one move, a very light yellow becomes a very dark purple.
- So near an edge of the window, the ring moves as far as it must: with no board on a phone, 62 px at most.
- The color never jumps. When the square moves in from the edge, the dot moves with it.
- The circle of the chosen color shows for the pencil too, at the top left of the ring, then over the square.
- A tap on the page does nothing while a pointer holds the tray.
