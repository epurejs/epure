# The color picker

How the ring of the pen got its form, on 2026-12-27.

The hard case is a finger on a phone, 390 by 664 px, with no board: only 70 px lie under the color button. The dot lies 69 px above the finger, and moves as the finger. The test: go from a very light yellow to a very dark purple in one move.

In each picture: the press, a move to another hue, then the square of lightness and strength.

## What we keep: the turned ring

![The turned ring](color-picker/turned-ring.png)

The ring opens right above the finger, always at the same place, with the color of the pen under the dot. The hues turn, and the ring does not move. The way into the center opens the square, and so does the outer edge.

- It is intuitive: one move to learn, and it starts on the color you have.
- It is unobtrusive: it shows only during the press.
- It is tunable: small moves of the thumb change the color.
- It does not depend on a position: the pencil and the finger, the iPad and the phone have the same ring.

We accept two costs. The center may confuse, since it shows the color and opens the square. And a hue has no fixed place.

Near an edge of the window, the ring moves as far as it must, so the finger reaches every color. With no board, that is 15 px for half of the colors, and 62 px at most. With room, it is 0.

## The trials

### The ring with red at 3 o'clock

![The still ring](color-picker/ring.png)

The hues have a fixed place, so the ring moves for each color, and with little room the dot starts off its color.

### The outer edge alone

![Only the outer edge opens the square](color-picker/outer-edge.png)

This is a drawing, not a screenshot. The center opened nothing. The finger had to leave the ring over its outer edge, so the way was long, and the ring had to lie far from the finger.

### The flat band

![The flat band](color-picker/band.png)

The finger slides to the side for the hue, and down or up out of the band for the square. A turn of the hues is narrow, and hues show twice.

### The band over the whole bottom

![The band over the whole bottom of the window](color-picker/wide-band.png)

Only the way up opens the square. The dot starts on its color. It covers the whole tray, and hues still show twice.

### The fixed ring

![The fixed ring](color-picker/fixed-ring.png)

The ring lies at one place of the window, and a mark shows the current color. The dot lies 168 px above the finger, so the finger never covers the square. But the dot starts off its color, and the way is the longest.

Its first form had a narrow rectangle in place of the square. It was only drawn:

![The fixed ring with a rectangle](color-picker/fixed-ring-rectangle.png)

## The measures

The mean way of the finger for a change of color, in px, over 2000 random colors, one after the other. It is the shortest way, computed with the code of the tray. A real hand makes longer ones.

| | outer edge alone | center alone | both |
| --- | --- | --- | --- |
| Ring, red at 3 o'clock | 241 | 139 | 138 |
| Flat band | 148 | 140 | 141 |
| Band over the whole bottom | 145 | | |
| Turned ring | 239 | 140 | 140 |
| Fixed ring | 253 | 192 | 180 |

The first column is for the first places of the rings, farther from the finger, and for the fixed ring with the rectangle. With room under the finger, the turned ring needs 128 px.

So the center made the difference, not the form: the ring, the band and the turned ring are equal within a few px. The turned ring won because it opens at the same place, on the color of the pen.

The same 12 colors, with the center alone:

![12 colors, center alone](color-picker/distances-center.png)

And with both edges:

![12 colors, both edges](color-picker/distances-both.png)

## What we learned

- The room under the finger is the limit, not the place of the ring: a higher ring gives no more room.
- A dot that moves faster than the finger was refused: it is hard to control.
- The color must never jump. When the square moves in from the window's edge, the dot moves with it.
