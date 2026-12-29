---
title: A game on the surface, in one call
tags: anna
order: -7
wip: a-game-on-the-surface-in-one-call.md
---

**Intention.** An app has a surface with content and ink. One call starts a game on them: `let stop = pad.plays(game)`. The content comes alive: it shakes, cracks, falls apart into pieces, and bounces around.

**Status (2026-12-08).** Built and committed. The API and the rules are on the Surface page, "Games". The croquis has a small game: "play". A drag takes a class out under the finger, and a tap on its place brings it back. The card "Tools for happy content" has the rest.

**To check by Anna.** The game on the iPad: the speed with four breaks at once, and how soft a class is.

**The split.** The surface has the call, the frame, and the looks of a place. The rules of the game stay in the app.

```rescript
type place = {item: string, part?: rect} // part: from the item's corner, as `zone`
type look = {crack?: float, fade?: float, shift?: point, scale?: float, turn?: float}

type play = {
  items: unit => array<item>,
  ink: string => array<stroke>, // the strokes that follow an item
  backdrop: unit => option<Backdrop.t>,
  view: unit => view,
  pane: unit => size,
  rectOf: place => option<rect>,
  shows: (rect, ~over: float) => unit, // moves the view, in seconds; 0 jumps
  looks: (place, look) => unit,
  breaks: (place, ~force: float, ~from: point, ~seed: int, ~pieces: int=?, ~life: float=?) => unit,
  throws: (place, ~push: point, ~spin: float, ~soft: float=?, ~life: float=?) => unit, // falls whole, with its ink; soft from 0 to 1
  pokes: (place, ~push: point, ~from: point) => unit, // wobbles as jelly, and comes to rest at its place
  grabs: (int, point, ~reach: float=?) => option<place>, // a finger takes a body
  drags: (int, point) => unit,
  lets: int => unit,
  stands: (place, bool) => unit, // the pieces bounce on it
  walls: option<rect> => unit, // the pieces stay in it
  gravity: point => unit,
  mends: place => unit, // whole again
}

type turn = {frame: float => unit, touch?: Pointer.event => unit, stops?: unit => unit}
type game = play => turn
```

**Technical decisions.**
- The types and the GPU programs go in `@epure/surface`. The call is on the pad while the painter is in the pen, as for `lays` and `effect`.
- `frame` runs before each draw, with the time in seconds on the clock of `performance.now()`.
- A game changes only the look and the view. It never writes the strokes or the items. `stop()` removes the looks and gives the view back. A second game stops the first.
- The surface takes a picture of a place, with its ink, on the GPU. It hides the place with a mask, and draws the picture with its look. A break is the last look.
- `Backdrop.t` gets `ground?: array<tile>`: what never breaks, such as the paper. The grains fall between the ground and the content. Without it, the paper breaks too.
- The pieces are bodies of a 2D physics engine. They fall, turn, hit each other, and bounce on the walls and on the places that stand. After their `life`, they fade. The fine grains are only drawn: they hit nothing.
- A soft place is a soft body of Rapier. The picture bends with it, with its ink.
- The stencil hides a place, with no extra copy of the screen. The grains and the pieces are behind the content when the host gives its `ground`, else over it.
- A place with no `part` is what the item shows: its body, or else its zone.
- The engine: `@dimforge/rapier2d-simd-compat` (Apache 2.0). The same seed gives the same pieces.
- A piece with no content in it is left out. Else the pieces bounce on nothing that shows.
- At most 400 pieces at once: the oldest go first.
- `lays` and `changes` work during a game. When an item goes, its looks go, and its grains fall to their end.
- A snapshot shows no game.

**Fixtures.** `pen/src/design/Game.feature`, on the class diagram:
- A game gets the items, and the ink that follows each item.
- The view that a game sets in `frame` is the view of that same frame.
- A class that breaks is hidden, with its ink. `stop()` shows it again, and gives the view back.
- A cracked class that mends is whole.
- A place moves with its item.
- An item added during a game can break. An item that goes loses its looks.
- A second game stops the first.
- The same seed gives the same pieces. The pieces stay in the walls. A piece bounces on a class that stands.
- A class that is thrown falls whole, with its ink. A soft one gets flatter when it hits the floor, then gets its shape back.
- A class that is poked wobbles, then is whole at its place.
- During a game, the pencil writes nothing, a finger does not move the page, and the palette is hidden. The game gets the touches. After `stop()`, the palette is as before.

**Steps.**
1. The call, the frame, the view and `stop`, with the scenarios.
2. The ground, the mask and the picture of a place, with `shift`, `scale`, `turn` and `fade`.
3. `@epure/physics` with the engine: the break, the throw, the walls, the places that stand. The croquis gets a small game: a tap breaks a class, a drag throws it.
4. The soft places: the throw and the poke.
5. The crack and the grains.
6. Measure on the iPad: four breaks at once.

**Settled by Anna (2026-12-08).** A 2D physics engine, from the start: "Then we can have funny animations with stuff falling apart or bouncing around." Refused: pieces computed in the shader, that hit nothing.

**Settled by Anna (2026-12-08).** `@epure/physics` is a package of its own, with the engine behind our own small API. `@epure/surface` always depends on it. The browser loads it at the first game: an app without a game never loads it. Refused: an optional dependency, since each app must then install it. Refused: always loaded, since the main file of lea (365 KB) would get 40 % larger.

**Settled by Anna (2026-12-08).** The engine is nape-js, "for the small size and features. the soft bodies are really cute." Refused: Rapier (1.3 MB, and we write the destruction).

**Measured** in node on an Apple M4, not on the iPad: one step with 400 pieces, the mean and the 95th percentile.

| Engine | Mean | 95th | Size (gzip) | Cuts a body |
| --- | --- | --- | --- | --- |
| nape-js 3.43.5 | 1.3 ms | 3.8 ms | 150 KB | yes |
| Rapier 0.21.0, SIMD | 0.5 ms | 0.7 ms | 1.3 MB | not found |
| planck 1.5.1 | 2.7 ms | 4.1 ms | 48 KB | not found |

In nape-js, a cut into 30 pieces takes 1 to 2 ms, and into 100 pieces 3 to 4 ms. The slowest step was 17 ms, and 68 ms in a test with classes cut in the same place. The build must warm the engine up before the first break. Ten soft bodies take 0.5 ms for each step.

**Settled by Anna (2026-12-08), after a test of the two engines.** Rapier: "much better : it's fast and stable, very cool." This replaces nape-js. Rapier 0.21 has soft bodies of its own, which the first table did not know. It is 1.3 MB (gzip) at the first game. The reasons are on the Surface page, "Games".

**Settled by Anna (2026-12-08).** During a game, the pencil and the fingers go to the game (`touch`). The pencil writes nothing, the fingers do not move the page, and the palette hides. The app has its own button to stop. Refused: a pencil that writes during a game. A stroke can start just when the view jumps.
