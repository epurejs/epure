# The first zoom and the mixing brush on a phone

Built and tested. Anna tried the smudge on her phone: no more torn blocks.

## Plan

- [ ] Anna passes the second message to morse. Morse takes the new pack and removes its own first zoom of 2 (`Paper.start`)

## Decisions

- The first zoom is `max(1, 3 × the smallest zoom)`, inside the limits of the host. Refused: 2 times, too little room to zoom out; 4 times, where one cell of wet paint covers 4 px of the screen and looks softer.
- A brush that mixes has 3 lanes on a phone. Refused: 24, too slow, and 1.
- The touches of a brush read a tile and draw into its spare texture, then the two swap. Refused: a copy of the tile and a draw into the tile itself, which gave the torn blocks on the phone. The likely cause is the order in which its GPU draws; this is not proved.

## To go on

- The eraser under 100% still copies a tile, then draws into it. If torn blocks show there, give it the spare too.
- `pen/wet.html?lanes=3` compares the GPU with the CPU. `pen/check/check.mjs` draws the scenes, and `WETGPU=<file>` gives it the built engine of another version as a reference.
