## Tray

1. [/] Show a circle with the color preview while choosing a color in ring. Built, Anna tries it.
2. [-] Changing line height in paper settings does not work. Moved to the card "The tray as carved features, and the line height in lea".
3. [x] The paper settings are saved in the .pen file. The pen wrote them already; lea now writes and reads them too, for tries, drills and memory sheets.

## Mobile

2. [/] With no board, compute the initial ring position so that the hand can move in the ring + lightness square: compute worse case (left, right, down, top, etc) and find a way to make the ring appear so it works with a simple translation of the ring + focus dot from finger position. Built, Anna tries it.
3. [/] Disable bands on mobile (too slow). Built, Anna tries it.

## Plan

- [ ] Anna tries the ring and its circle with the pencil on the iPad
- [ ] Anna tries the fix of the stuck ring on the iPad, with a palm on the page
- [ ] Anna tries the smudge on the phone

## Decisions (Anna, 2026-12-27)

- One color ring for the pencil and the finger, with no option. It opens right above the selector, with the color of the pen at the selector: the hues turn. The trials and the measures: `making-of/color-picker.md`.
- The center and the outer edge both open the square of lightness.
- Accepted: a center that may confuse, and hues with no fixed place.
- The dot moves as the finger, never faster. In one move, a very light yellow becomes a very dark purple.
- So near an edge of the window, the ring moves as far as it must: with no board on a phone, 62 px at most.
- The color never jumps. When the square moves in from the edge, the dot moves with it.
- The circle of the chosen color shows for the pencil too, at the top left of the ring, then over the square. It is 56 px wide for a finger and 40 px for the pencil; the eyedropper's is 56 px.
- On mobile, the brush that mixes is one lane, not 24 ("bands" read as these lanes): a smudge along lines mixes them.
- A tap on the page does nothing while a pointer holds the tray.
- The paper settings go in the .pen file. In lea, a change of the paper alone saves the file; a blank try keeps the paper of the board; ink with no paper (an older file) opens on the pen's first paper. The ink on a PDF keeps none: the PDF is its paper.
