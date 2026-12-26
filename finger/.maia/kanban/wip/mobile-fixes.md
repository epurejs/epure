## Plan

- [/] Paint while 'mixing' on paint feels very 'dry'. I would expect 'empty brush' or 'smudge' to act like this at 50% opacity or less, not at 100%. => **no, I cannot mix colors anymore (the ink gets pushed on the other ink forever). _Not sure how to fix this so that 100% still mixes. Wait until we get opacity indicators and I can tell what to use for 100%._**
- [/] **The brush erases the ink that is there**, in mix or smudge mode. Built: the brush never removes paint, and the smudge only moves it.
  - [ ] Anna tries it on the phone and the iPad
- [/] **Blur into transparent.** At the edge of a painted drawing, the brush mixes with transparent, so the edge gets blurry.
  - [ ] Anna tunes it on the phone and the iPad
  - [x] With 100% opacity, I draw and come back to smudge (no lift) and the edges stay super sharp and nothing happens. Lift, select smudge, it works. So now the near empty or empty brush does not smudge anymore.
  - [x] Brush takes too much ink in smudge mode (first touch spreads all over the place instead of mixing), limit accumulated picked ink to less.
  - [x] A big smudge on vertical lines does not work in lanes (I get a big round blur). _Is this change to gouache possible ? (to work in lanes without breaking everything) ?_
- [/] **The smudge feels like drawing on glass** (Anna, 2026-12-26, for the smudge and the empty brush). Built: the smudge moves the paint from cell to cell, so the outlines get soft.
  - [ ] Anna tries it on the phone and the iPad
- [/] I propose that eraser gets the line/opacity selector (with its own values). Remove the long press on eraser. With opacity, the eraser removes all at 100% and can create blurry edges with 30% or less.
  - [ ] Anna tries it on the phone and the iPad
- [/] **The length of a line follows its width, and its end fades** (Anna, 2026-12-26, for wet paper).
  - [x] Anna chooses the law of the length
  - [x] Scenarios in `Wet.feature`: the length for three widths, the soft end, no point
  - [x] The rules in `Tune.res`, `Wet.res` and `WetGpu.res`, and the same picture on the CPU and the GPU
  - [x] `PEN.md`, the changelog, lea
  - [ ] Anna tries it on the phone and the iPad
- [/] **Each lift of the smudge cleans the brush** (Anna, 2026-12-26: it felt like dirty fingers). Built.
  - [ ] Anna tries it on the phone and the iPad
- [/] **The brush is a little irregular at each touch** (Anna, 2026-12-26), and its shape is new each time.
  - [x] Anna chooses: the brush keeps its shape for the whole line (B)
  - [x] The option "shape": up is flat, down is a circle, left and right turn it
  - [ ] Anna tries it on the phone and the iPad

## Decisions that count

**Only the eraser removes paint** (Anna, 2026-12-26). The smudge moves it. The rules are in `PEN.md`.
- Between red and green, no transparency ever shows. Between red and paper, the total paint stays at least the same, to about 2%. A brush with a tint of 10% adds very little.
- Each lane takes the mean of the paint under it, and the cells go toward it, up or down. So both sides of an edge get soft.
- The lane carries a part of its paint farther (choice B of Anna). To tune: `carries` in `Tune.res`.
- Refused: a cell that never loses paint. It felt like drawing on glass.

**The eraser removes and blurs** (Anna, 2026-12-26). The rules are in `PEN.md`, "The eraser".
- With the eraser on, the line button sets its own width and opacity. A tap on the line button, or a touch on the color, brings the pen back. No hold on the eraser.
- One stroke takes at most its opacity off, and a second stroke takes more. The edge is hard at 100% and soft at 30%. To tune: `softest` and `erases` in `Tune.res`.
- Vector lines, the paint of the brushes on dry paper and the board know no opacity: the eraser takes all. So a soft eraser over paint still cuts the vector lines there.

**The smudge.**
- An almost empty refill brush is the smudge from the first paint it meets until the lift, a little at a load of 72%, wholly at 35%. A brush that meets no paint keeps the point that Anna drew.
- The smudge has 24 lanes across its way, each with its own color. On this Mac, a wide smudge takes the same time on the GPU as a line, and one 8 px wide three times as long. The speed on the phone is not measured. To tune: `lanes` in `Tune.res`.
- A tap of the smudge changes nothing: it has no way.
- The new smudge on ink is good (Anna, 2026-12-26): its trail is grey and fades.
- Refused: a smudge that drags the pixels under it, cell by cell. The smudge works well on ink.

**The dry mix.** Only wet paper, not the board. Tune in `Tune.res`.
- At an opacity of 100%, a touch of an empty brush lays 50% at its center and takes more paint. At 50% and under, it lays 20%, as before: `wetLays` and `wetTakes`.

**The length and the end of a line** (proposed, 2026-12-26). The drawing: `.maia/drawings/line-length-and-fade.png`, from a copy of the brush code on the CPU.
- Intention: a wide brush holds more paint, so it draws a longer line. The end of the line gets soft and fades, as when Anna goes back and forward.
- Why the back and forward does it: the brush meets its own paint, so it becomes the smudge. On bare paper it never did, and kept a hard point.
- The end: a brush under a load of 72% becomes the smudge on bare paper too, wholly at 35%. This replaces the hard point that Anna drew on 2026-12-24.
- The length: each touch spends its load by its own radius, so the pressure counts. A line 40 units wide keeps its 600 units. Law A: 600 × √(width / 40). Law B: 15 × the width.
- The mix on paint starts at a load of 95%, so its distance follows the width too. The smudge still goes twice as far. The board does not change.
- Anna, 2026-12-26: the shape of the blur is good, it starts a third earlier, and the length is perhaps 10 widths. So the end fades from a load of 81%, wholly at 57%, on bare paper only: the mix on paint keeps its 72% and 35%. The drawing: `.maia/drawings/line-ten-widths.png`. Open: a least length of 200 units for a thin line.
- Refused (Anna, 2026-12-26): the smudge as the end of a line on bare paper: its shape is weird, with a round front and a step in the width. In its place, a profile across the line: `1 - r^p`, with `r` from 0 at the center to 1 at the current width. The width shrinks with the distance, and `p` goes down from 10 at 2 widths. Each touch keeps the most of its paint and the paint there, so no touch adds up.
- Settled (Anna, 2026-12-26): end 3 of `.maia/drawings/line-end-profile.png`. From 2 to 10 widths, `p` goes from 10 to 1 on a log scale, the width shrinks to 40% in a straight line, and the whole profile fades to 0 (smoothstep). This replaces the loads of 81% and 57%. Refused: `1 - r^p` alone, whose center never fades: a bright thread with `p` to 0.1, a soft point with `p` to 1.
- Settled (Anna, 2026-12-26): 10 widths, and 200 units at least. Built.
- The mix on paint shares the load: it starts at 5% of the length, so after 13 units at a width of 1.2 and 38 at 40.
- A slow line spent up to one unit for each small move. It now spends its real way.

**The irregular brush** (built, 2026-12-26). The drawing: `.maia/drawings/irregular-start.png`.
- The radius is 1 plus the waves 2 to 5 around the circle, up to 13% and weaker for each higher wave. A smooth noise of the clock gives each wave, with a new value every 8 s.
- The time of the touch must stay with the stroke, so undo, redo and the GPU give the same shape again.
- The irregularity follows the flatness: none at 0, whole from 5%, the default. The clock also turns the brush, by 6 degrees at most (Anna: a little).
- The rules are in `Nib.res`. `Wet.stroke` takes a nib for each piece, so the rotation of the pen can later change the angle along a line.
- The row of the iPad was full, so the finger switch goes to the paint options (Anna, 2026-12-26), and the gravity stays.
- Changed (Anna, 2026-12-26): the outline is new at each touch. Refused: the slow change with the clock, 8 s for a new shape.
- Settled, p = 0.3 (Anna, 2026-12-26), built: the length is 1000 × (width / 100)^p, with no least length, since a thin line is too short at 200 units. The drawing: `.maia/drawings/line-length-power.png`, with p at 0.5, 0.3 and 0.2. All keep 1000 units at a width of 100.
- Ink and the pencil have the shape too (Anna, 2026-12-26), with the same rules in `Nib.res`. A round tip draws the same pixels as before. A flat tip of ink takes its reserve in a shorter way, else its line was pale.
- The smudge of ink kept the paint of its tip after the lift, and laid it in the next line. The lift now cleans it.
- The option "shape" has one value (Anna, 2026-12-26): 0% is a circle, up to 30% the brush gets irregular, and from 30% to 100% flat. The default is 15%, which looks as before. The most irregular is twice that. The option shows the real outline, with one chance for the whole drag, taken at the touch. The setting is now `brushForm`, so a saved `brushFlat` counts no more.

**The rotation of the pen** (built, choice C of Anna, 2026-12-27: the rotation when Safari gives it, else the tilt).
- Only the Apple Pencil Pro measures it. The web has `PointerEvent.twist`, but in Safari it is always 0 unless the feature flag "Expose Apple Pencil rotation for twist PointerEvent Property" is on: `ExposeRollAngleAsTwistEnabled`, off by default in WebKit, [bug 296943](https://bugs.webkit.org/show_bug.cgi?id=296943).
- The pen already gets the direction of the tilt, `azimuthAngle`, with each Apple Pencil that has tilt.
- `Nib.turnOf` chooses, `Nib.turns` follows the pen smoothly. The first rotation that is not 0 says that Safari gives it.
- The flag is not in the Feature Flags of the iPad of Anna (2026-12-27), so Safari cannot give the rotation there. The tilt turns the brush. The rotation starts by itself when Safari gives it.
