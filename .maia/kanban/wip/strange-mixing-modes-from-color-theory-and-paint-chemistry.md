# Strange mixing modes, from color theory and paint chemistry

Anna, 2027-01-01: "I feel that we are missing a few weird and crazy mixing mode. While experimenting with shaders, I came up with ways to mix channels in surprising ways and it was nice... Any ideas from color theory / paint chemistry ?"

![Eight trials: orange, pink and blue over six colors](.maia/drawings/strange-modes.png)

`.maia/drawings/strange-modes.mjs` draws the trials and holds the exact rule of each.

- **Litmus ⇌** (chemistry): a warm paint is an acid, a cool one is a base. The hue under it turns one way or the other, and its light stays.
- **Fluorescent ∗** (chemistry): the paint takes the blue and green light under it, and gives it back as its own color.
- **Oil film ∿** (physics): the light of the two colors is the thickness of a film, and the interference gives the color.
- **Opponent ⊥** (Hering): the light and the blue to yellow axis stay. The red to green axis comes from the paint.
- **Permute σ** (channels): each channel of the paint says which other channel takes its place. A grey stays grey.
- **Solar ∩** (Sabattier, photography): past full light, a channel folds back to the dark.
- **Contrast ≠** (Chevreul): the color under the paint goes away from the color of the paint.
- **Exclusive or ⊕** (bits): a bit that is the same in the two channels goes out.

Anna, 2027-01-01: "I want to test them all before deciding which ones should stay. Build all 8 for now". Claude would keep Litmus, Oil film, Opponent and Solar, which differ the most.

**All eight stay.** Anna, 2027-01-01: "they are all absolutely genius ! I feel like I'm playing with ink and colors and cameras and photography development all over again."

All eight are in the menu: 19 modes in 7 rows of 3, and "Lines to pixels" in a row above them (see [Bugs and fixes of the drawing](smooth-paint-at-each-zoom.md)). In a low window, the menu takes more columns.

Changed in the build: Litmus gives a grey some of the hue of the paint, since a grey has no hue to turn. Exclusive or keeps four bits of each channel: with eight, the rounding of wet paint turned whole areas to another color. In gouache it draws bands, as contour lines.

## Technical

Each mode is a rule of two colors, the one under the paint and the paint, as the modes 1 to 8. So it needs no second layer. It goes in `Mix.target`, and in GLSL in `Mix.glsl` and `Mix.line`. The new modes go at the end of `Mix.modes`, since a file knows a mode by its place. An older pen shows them as "over". **When a mode goes, keep its place in the list, or the files made since then show other modes.**

## Plan

- [x] Draw trials of the modes
- [x] Build the eight, on the CPU and on the GPU, with the scenarios, the help and the docs
- [x] A page of the docs shows and explains each mode, with a tab "modes" in the cell of the pen
- [x] Anna tries them and chooses those that stay. **all eight**
- [-] Take the others out
