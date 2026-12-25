# To fix

## General

- [x] change to paint mode : should disable 'fill' tool.
- [x] pen exists => start in pen mode (not finger). _can we detect pen (iPad vs mobile) ?_
- [x] some touches on the tray icons do not work (I need multiple long press on the drop icon for example to select ink or gouache). _Can you review the code to check if something could go wrong ?_
- [x] I tried to do pencil, then gouache, then vector, but the pencil ends up on top of gouache. _Explore the bug and fix._

## Gouache

- [x] strokes don't feel sharp, they have steps. _what is the cause ? The steps are not the real pixel squares_.


# Causes and decisions (2026-12-25)

- **Fill**: the change to paint turns the fill off. The brush options still give it on wet paper.
- **Pen mode**: a page cannot ask if a tablet has a pencil. So the first touch of a pencil, not of a mouse, turns the pen mode on, and the device keeps it. The finger switch gives the finger back. A phone keeps the finger.
- **Touches on the tray**: a finger that slid more than 6 px lost the tap and the hold. The buttons now allow 16 px, as the wells. In pen mode, a finger on the drop only moved the tray: now it acts. Not tried on a device.
- **Pencil over gouache, part 1**: the soft edge of the brush covered the bare paper but not the pencil on it, so dark streaks stayed. Now the pencil is covered as the paper is.
- **Pencil over gouache, part 2**: in the mixing modes from Multiply to Hue, gouache left the whole pencil line on top, by a rule of 2026-12-24. Now it covers the pencil in all modes, as oil and ink do (Anna, 2026-12-25).
- **Steps of gouache**: one cell of gouache is one pad unit, so 3 x 3 screen pixels on the phone and 2 x 2 on the iPad. The view now smooths the edge between cells to about one pixel (Anna, 2026-12-25). Refused: cells of half a unit, 4 times the memory. Steps still show where gouache goes over soaked oil, ink or vector pixels: those cells show a picture. Not measured: the speed on the phone.

# Features to discuss

## All brushes

- "auto-pressure": pressure ignored but added on lift (I guess only ok for vector but to be discussed). This allows strokes that feel pointy without having to draw the points with pressure. _to be discussed_.
