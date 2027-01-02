# The ink smudge feels stuck

**Intention.** For the person, there is one paper. The ink brush and its smudge dissolve a part of the older paint at each pass, as water does, so old paint moves less easily than fresh ink, but it always moves. Two things are locked, always: the lines of the pencil, which are dry, and the vector lines.

## Cause

Paint lies in one of two layers, and the smudge of ink sees only the first:

- **Fresh ink** (`Tip.engine`): the ink lines since the last move to the paper.
- **The paper** (`pad.paper`): all older paint, of each brush.

Before, these acts moved all the fresh ink into the paper, with no change on the screen: another brush or the vector lines, a tap on a well that keeps one of them, a smudge with the finger, a save or a load, and lines that become pixels. A change of color, the toggle to the smudge, a pan and the eraser do not.

To reproduce: draw in ink, tap a well that keeps the vector lines, then a well that keeps ink, and smudge the first line. It does not move, and a new line does.

## Decisions (Anna, 2027-01-02)

- The ink smudge is nice: it does not change. Refused: the smudge of gouache in its place.
- The fresh layer and the paper become one for the person. Some locked paint is not so bad, but a rule that is hard to understand feels like a bug.
- Anna's proposal: ink "takes some of the pigments into the 'fresh' layer at each passing of the brush and then only the fresh layer is used. Taking ink (lifting) does not take all of what is under it, just a certain percent".

Refused by Claude: a whole tile of the paper that goes into the fresh ink at the first touch. All the old paint then moves as fresh ink, and the change shows nowhere. Refused too: ink that goes to the paper only when another brush paints. It is a small change, but the hidden rule stays.

## Built

- Each pass of the ink tip moves a share of the density of the paper into the fresh ink (`Tip.lifted`, 15%: Anna, 2027-01-02, "15% is good"), then the ink rule runs as before. The rule is in `liftFragment`, and `olds` in `TipGpu.res` holds the old paint under the tip.
- The share counts for one pass, whatever the speed of the pen.
- The paint of the paper keeps its amount and loses only its color, so a lift alone shows on no page. Refused: an amount that goes too, which made lifted paint dark on a dark page.
- Fresh ink over older paint now multiplies it on the screen, as one paint does. Before, it covered it a little.
- A step of undo that lost its copies of the paper lifts again (`Dissolved`).
- `node check/lift.mjs <folder>` checks the colors, undo and the speed in Chrome. Four lifts alone of 50% move a color by 7 of 255 at most.
- The smudge loses no ink (Anna: "it erases to white... (I lose ink)"). Two causes, in fresh ink too. Each lift of the pen cleaned the tip with its ink: now the brush keeps it for the next smudge (`landFragment`), which starts with no more than the paper under it gives. So the lift changes nothing on the paper (Anna, 2027-01-02: "Release changes the ink!"). Refused: to lay it under the tip, which drew a circle, and to give it back where the smudge took it, which changed that place at the lift. And the textures cut each small change downward, 12% of the ink in a wide fast scribble: now the rounding goes up or down by chance, and 1.5% goes.
- The ink dries from the mix menu: a sun over a drop, at the right of the lines to pixels (`DryInk`). It shows only with fresh ink, the pen keeps its brush, and undo makes the ink fresh again.
- The eraser respects its opacity (Anna: "it feels like 100% always") and lifts nothing. With ink, it takes the fresh ink, drawn and lifted, and 100% shows what was dry. The vector lines stay. With gouache, it takes all (Anna, 2027-01-02).
- A change of brush does not dry the ink (Anna, 2027-01-02: "I would prefer not now that we have the 'dry ink' icon"). The ink dries at the first line of another brush that paints, so gouache can cover the ink and mix with it (Anna, 2027-01-02). Refused: ink that stays fresh, with gouache under it.

![The dry icon in the mix menu](.maia/drawings/dry-icon.png)

![On a dark page: gouache, then a lift alone at the left and a smudge at the right. Under it, on a light page, the smudge of old ink and of old gouache](.maia/drawings/ink-lift.png)

- The eraser of ink is "smudge + ink remover" (Anna, 2027-01-02): the tip and the passes of the smudge, but the ink that goes into the tip is gone. It lifts old paint and takes fresh ink at each pass, in one stroke too. Its opacity says how strong it is. Refused: a third tool beside the eraser, and a band that took its opacity once for a stroke, which "feels like an eraser".
- At one width and one opacity, the brush, the smudge and the eraser do about as much. Anna's values are in `Tip.res`: `smudgeForce` 0.3, `eraserForce` 0.5 on fresh ink, and `eraserWide` 0.8. On dry ink, the eraser lifts 15% at a pass, as before.

![The eraser of ink at 5%, 15%, 40% and 100%: on fresh ink, and under it on dry ink](.maia/drawings/ink-eraser.png)

**Known.**

- On a dark page, old paint gets paler where the ink smudges it, as it does on a light page: its white body stays.
- When the pressure changes, the ink in the tip grows or shrinks with it: a small part can still go or come.
- White gouache does not move: it has no color to lift.
- With no wet paper on the GPU, ink lifts nothing, as before.

## The rule of the ink (Anna, 2027-01-02)

The smudge is the empty brush, and nothing acts differently from it. The ink brush lifts ink from the paper to the fresh layer, then acts on the fresh layer with the mode, and keeps an invariant. Gouache never dries: all of it moves. The pencil does not change for now. Refused: a smudge that ignores the mode, as a regular smudge "would be boring".

- The amount of ink holds in each mode. The tip reads the paper as it is now, with the ink that the line lifted. Before, it read the paper before the line, so lifted ink went nowhere and black turned white.
- Flat never cuts ink that is there, and the ink that it refuses stays in the tip.
- New ink takes the full color of the mode. Ink from the paper keeps its density, and the mode turns only its hue. Without this, lighten, add, hue and six more turned black pale, since each touch colors the same ink again. Between the full and the empty brush, the share follows the level.
- Oil film and fluorescent still give black a dark color.

## Scenarios

- With ink, the smudge moves an ink line drawn before a change of brush.
- With ink, the smudge moves an ink line of a drawing that was saved and loaded.
- With ink, the smudge moves gouache.
- One pass over old paint leaves a part of it in place, and a second pass takes more.
- A slow pass and a fast one lift the same.
- A line of ink over old yellow ink takes some yellow.
- A vector line and a pencil line do not change under the smudge.
- One undo gives back the paint as it was before the smudge.
- Paint that the smudge does not touch keeps its look.

## Plan

- [x] Anna agrees to build the lift
- [x] Test that a lift alone does not change the look
- [x] Build it, with its undo and its scenarios
- [x] Anna tunes the share of the lift: 15%
- [x] The smudge keeps the ink
- [x] Dry the ink from the mix menu
- [x] No dot at the end of a smudge
- [x] The eraser respects its opacity on fresh ink
- [x] No circle at the lift of a short smudge
- [x] The eraser of ink takes only fresh ink
- [x] A change of brush keeps the ink fresh
- [x] Anna decides: the first line of gouache or pencil dries the ink
- [x] The lifted ink stays in each mixing mode, with a check for each
- [x] The page stays when the device takes the GPU away
- [x] Undo paints no lift again: past the budget of undo, each undo painted them all, 3 s on a Mac. This probably took the GPU away on the iPad. Very large smudges keep 6 steps of undo in place of 12
- [x] The iPad hung at the first lift of a brush with ink, then lost the GPU. The fade of the tip probably ran a loop as long as a texture that was not there. Without it (`fadeFragment`, fixed limits for the loops of the lift), 44 lifts on the iPad took 55 ms at most (Anna, 2027-01-02: "It works")
- [x] The opacity goes down to 1%
- [x] The eraser of ink lifts light
- [ ] Anna tries the hatching with the eraser of ink
- [ ] Build lea again when Anna says so (2027-01-02: "Don't rebuild lea yet"): its build of 17:15 still has the fault of the iPad
- [ ] Take the log of the acts out of `vite.phone.mjs`
- [ ] Anna tries undo after many smudges on the iPad. `pen/trace.log` has the errors of the page (`LOG`), from `vite.phone.mjs`
- [ ] Anna tries the smudge in the modes
- [ ] Anna tries the smudge on black and the dry icon
- [x] Remove the slider "ink lift %" of the diagram page
- [x] The smudge follows the opacity of the pen
- [x] The lift changes no ink
- [x] Anna tunes the smudge, the eraser and the brush: smudge force 30%, eraser width 80%, eraser force 50% on fresh ink. The sliders are gone
- [ ] Time it on an iPad: a wide line over old paint
