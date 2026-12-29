# Every pen has all the brushes and all the paint modes

## Intention

Anna, 2026-12-29: "We always allow all paint modes and all brushes. We simply limit the amount of paint tiles as a setting. No setting to limit people's creativity."

In morse, a person cannot take ink or the pencil. `ChatView.res` calls `Pad.make` without `~brushes` and `~onBrush`, and the switch between brushes (`takesBrush`) is in `ChatPen.res`, the chat page of epure. So each host gets less than the pen can do, unless it copies this code.

## Fixtures

- A pad made with no option: a long press on the drop opens gouache, ink and the pencil.
- A pad made with no option: a slide to the pencil and a lift, and the pen paints with the pencil.
- A pad made with no option: the tray shows the wet paper and all the mixing modes.
- Ink on the page, then the pencil: the paint of the ink goes into the wet paper first.
- The pencil in hand, then a reload with the kept settings: the pencil is still in hand.
- A pad with `~tiles=32` on a full paper: each brush paints only where the paper is wet.

## Technical decisions

- `Pad.make` loses `~brushes`, `~onBrush` and `~wet`. Refused (Anna, 2026-12-29): `~wet` as an option for a host that saves no paint.
- lea saves a regular pen file, with its paint, as every host does: "no special exception anywhere" (Anna, 2026-12-29).
- `~tiles` stays: it limits the memory, not the brushes.
- `~zoom` stays (Anna, 2026-12-29): a large zoom out hinders the performance of a phone. Refused: a pen with no limit on the zoom out.
- `takesBrush`, with its flatten before a switch, moves from `ChatPen.res` into `Pad.res`.
- The settings of the pad keep the brush and whether it paints. Today `ChatPen.res` keeps them under its own two keys.
- `Pad.wholePaper` gives a file the paint of the brush in hand, with no change to the pad. Refused: a flatten at each save of lea, since ink then stops to mix with its own lines.
- In lea, the paint of a PDF page goes into the slot of its page, moved by whole cells, so no byte changes. The teacher sees the paint in the image of a try, and the PDF of the pages has it.
- lea reads the paint of a file later than its strokes: until then the board is blank and saves nothing.
- Limit: a device keeps unsent ink in the storage of the browser, about 5 MB. A large painting drawn with no connection does not fit there.

## The paint selector (Anna, 2026-12-29: "Yes, as drawn")

Anna asked for one selector for all the paint styles, one for the mixing mode, no toggle for wet paper, and a toggle for vector and fill, or brush and smudge. The options open in a rectangle of 2 columns right above their button, the first ones the closest to it. Refused (Anna, 2026-12-29): arcs around the button, whose first symbols were too far from it. The drawing is `finger/.maia/drawings/paint-selector.png`, made by `paint-selector.mjs`.

- The paint button takes the place of the drop, at the left of the color. A hold opens the styles: vector, fill, pencil, ink, gouache. A slide and a lift choose.
- A tap on the paint button is the toggle: vector and fill, or brush and smudge.
- The symbol shows the state. The tip has the color of the pen. An empty tip over a wave smudges.
- The pencil takes no paint from the paper, so it has no smudge today, and a tap does nothing.
- The mix button takes the place of the wet paper toggle. A hold opens the ten modes with their signs, and a tap too. While the pen draws vector lines, a hold offers to turn them all into pixels, as before, and with lines selected a tap turns these into pixels.
- With vector or fill, the mix button is pale and keeps its mode, since the modes work only on paint.
- The style sets the paper: vector and fill draw lines, the three others paint.

## Plan

- [x] Write the scenarios in `Tray.feature`, and remove those of a host with no brushes
- [x] Build the paint button and the mix button with their rectangles, and remove the wet paper toggle
- [x] Move the switch of the brushes into `Pad.res`, and keep the brush in the settings
- [x] Remove `~brushes`, `~onBrush` and `~wet`, and update the pages of the playground
- [x] Save and show the paint in lea, with the whole pen file
- [x] Check that `~tiles` limits ink and the pencil too
- [x] Update `llms.txt` and `CHANGELOG.md`
- [x] Run the tests, build lea, make a new pack, and tell morse
- [-] Anna tries the paint in lea on the iPad, and the new buttons on the phone: now in "Try the pen and the croquis on the iPad"
