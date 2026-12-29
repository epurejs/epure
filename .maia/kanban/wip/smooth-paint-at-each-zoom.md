# Bugs and fixes of the drawing

## _FEATURE_ Mixing mode order

Written by Anna. Built: `Mix.shown` holds the order. `<` is hue, `x` is multiply.

| left col | right col |
| --- | --- |
| :: | λ |
| v | v up |
| < | x |
| + | - |
| = | **Δ** |

## *FEATURE* The choice of the brush

Settled (Anna, 2026-12-29), built, and Anna tries it:

- A tap on the paint button stays the toggle: a brush and its smudge, vector lines and their fill (the surface).
- A drag from the button opens the brushes at once, and the lift chooses. A long press opens them too.
- Each brush keeps its place, with the smudge at the bottom right, and at the bottom left for a left hand. The smudge is the brush in use, or gouache after the pencil.
- Refused: the last brush beside the smudge (a place that changes is confusing), and no toggle.

The mix button still opens at a tap or a hold.

Anna is not sure about the pencil: it needs a hard press, above all in tiny drawings. Nothing is asked yet: Anna tries it with a larger brush.

## Decisions (Anna, 2026-12-29)

- The angle is part of the drawing. However the person leaves it, it is saved, the preview shows it, and it opens so. A new angle goes in the file at the next save.
- All inks have the same full pixel resolution, 2x or 3x. "To pixels" means render to pixels: no small image, nothing fancy, and no blend for now.
- A zoom shows square cells. Refused: a view that smooths or sharpens the edges of the cells. It tore mixed paint, and was slow to draw.
- The smallest brush draws a line of one pixel.
- The jitter that is left in a pan is a trade-off: no more work on it here.
- A pinch or a slide on the trackpad moves the drawing, not the page.

## The save and the view, for a host

Anna, 2026-12-29, on the request of morse: "Make sure save and view API is trivial".

- `Saving.save(pad)` gives the file, and `<Viewer bytes />` shows it. The viewer reads the file, shows the preview first and measures its box.
- `fill` covers the box, as morse wants. Without it, the whole frame shows.
- When the box changes its size, the middle and the angle stay, for each host.

### `Pen.save(pad)`

Settled (Anna, 2026-12-29): `Pen.make`, `Pen.save`, `Pen.load`, `Pen.clear`, `<Pen.Draw>` and `<Pen.View>`. The names of the modules stay.

- `Host.res` holds the code. `Pen.res` includes it and lists each module, so no module of the package can read `Pen`. A new module goes in the list: `Entry.test.res` checks it.
- It needs `"namespace-entry": "Pen"` in `rescript.json`. ReScript 12.3.1 reads it, but its documentation does not name it: check it at each new version of ReScript.

## To go on

- The change in `~/git/lea/app/src/server/Paint.res` belongs with this pen: the new tiles have no `crisp`.
- A build of lea compiles the pen with the settings of lea and leaves stale files. After it, run `rescript clean`, then `rescript`, in `pen/`.
- `pen/check/check.mjs` draws the scenes: `gouache-near` is mixed paint at zoom 32. `pen/wet.html?lanes=3&scale=3` compares the GPU with the CPU, as on a phone.
- Safari on the Mac is not tried: its gestures were checked only with events made by a script, in Chrome.
- The memory of large drawings is not measured on a device. A tile takes 2 MB of the GPU on an iPad and 4.5 MB on a phone, so the 64 MB of undo hold about 32 tiles and 14.
- The viewer of the chat still turns a drawing at each tremble of two fingers. The pad does not: see `Gesture.steadied`.

## Plan

- [x] *FEATURE* Put the mixing modes in the order of the table
- [x] *FEATURE* Settle the places of the brushes
- [x] *FEATURE* Open the brushes with a drag from the paint button
- [ ] Anna tries the choice of the brush
- [x] Save the angle with the drawing, in the file, the region and the preview
- [ ] Anna tries a save of a turned drawing
- [ ] Anna tries the pinch and the slide on the Mac, in Safari and in Chrome
- [x] Save and view with one line each, with `fill` and the turn of the phone
- [ ] Morse takes the new pack, with `Pen.save` and `Pen.View` in place of its own code
- [x] Build the simple API on `Pen`
