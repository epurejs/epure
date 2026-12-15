## Backlog

### Relink the apps

unicum and lea link `file:../epure/…`.

### Publish #anna

With your word: a repository in the GitHub organisation `epurejs`, the deploys of the sites, the old repositories archived.

### Move the scaffold to radif's new graph

The template of `create-epure` still calls `client.edges`, which radif removed with the old graph (`a0d4f526`). radif uses `let?`: the template enables `LetUnwrap`. Then `pnpm site:test` passes against radif `0.1.0-beta.24` in the local registry. See the done card "One workspace".

## Next

### A game on the surface, in one call #anna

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

### Tools for happy content #anna

**Intention.** A right answer makes the content happy. It takes a bright color, and a soft copy of it jumps out, glows and hops on the page. It is for kids who learn, not for war games (Anna, 2026-12-08).

**Settled by Anna (2026-12-08).**
- The app makes the spirit and its rules. The surface gives only general tools. Refused: a `cheers` call in the surface.
- The content stays in its place, in its new color. Only its copy jumps out.
- In the croquis, the pen stays active: the ink makes obstacles for the moving classes.
- Ink drawn on a moving class goes on that class.

**Built and committed (2026-12-08).** `color` and `glow` in a look, `copy` in a place, `pushes`, `weighs`, `lands`, `inks`, and `writes` for the pen. The rules are on the Surface page, "Games". The scenarios are in `World.feature` and `Game.feature`.

**In the croquis.** "play", then a tap on a class makes it happy. A drag takes a class out. The pencil draws obstacles. A mouse draws beside the classes, and is a finger on them.

**To check by Anna.** On the iPad: the glow, the hops, the pen with a hand on the page, and the speed with eight copies.

### The surface API from the croquis #anna

**Intention.** The host gives its items with its backdrop. The pen asks the surface where each stroke goes. The ink then follows its tiles.

**Built and committed (2026-12-07).** The API, the choices and the measures are on the Surface page, "The API" and "Speed". The scenarios are `Tiles.feature` (surface), `Follow.feature` and `Painting.feature` (pen). The croquis is now a class diagram under the real pen: `pnpm dev`.

**Added after a test by Anna (2026-12-07).** A tile with ink in a follow zone is locked to that item, in the margin too. Anna: "Better".

**To check by Anna.** The croquis on the iPad: the ink, a line between two classes, the loop and the drag, the eraser.

**Open.** The tiles are not in the pen file: see the card "The tiles in the pen file".

### Show what a tile follows #anna

**Intention.** A person sees which item their text follows, with no boxes on the page. During a drag, they see where the text goes before they lift the finger.

**Built and committed (2026-12-07).** `pad.links` is `Never`, `Selected` (the default) or `Always`. The rules are on the Surface page, "The API". The scenarios are in `Tiles.feature` and `Follow.feature`. The croquis has a row "links".

**Measured.** A move of the finger computes the lines again: 1 ms for 40 selected strokes of 2000, and 10 ms for 400.

**To check by Anna.** The lines on the iPad: a loop, a drag, "always".

### Marks stretch, text stays together #anna

**Problem.** A line that starts on a follow tile and goes out was half cut and half fixed. After a new layout, its parts came apart. A word written across the edge of a follow tile is cut.

**Anna's rules (2026-12-07).**
- The host gives only its boxes. The follow tiles of a row touch.
- One movement of the hand has one mode: text that moves, or a mark that is cut and stretches.
- A mark goes with the items of one row: all above or all below.
- The content flows from left to right, then down.
- Where tiles meet, high density means: group the ink, and connect it to the best candidate.

**Built and committed (2026-12-07).** Steps 1 and 2: the follow tiles touch, and one pen stroke has one mode. The rules are on the Surface page, "Ink tiles".

**Next: step 3, the group and its density.** A word inside a box, or across the edge of a follow tile, is still cut letter by letter.

**Measured.** 180 strokes of `pen/cases`: 174 are in a group of 3 or more at one and a half letters, 162 at one letter, 141 at a half. The density of one stroke does not decide. Real marks are not measured.

### The tiles in the pen file

**Problem.** The pen file keeps the ink where it is, but not its tiles. After a load, the ink is free and follows no item. The parts of a cut line also lose their shared depth: a pale line then shows a small dark dot at each cut.

**Change.** The file keeps the tiles, the hold of each stroke and its rank, in a tagged part. A reader that does not know it draws the ink at its last place.

### Ink written together stays together #anna

**Problem.** The item edges cut all the ink. After a new layout, half words are all over the page. Text between two rows goes to the wrong item.

**Built and committed (2026-12-07).** The rules are on the Surface page, "Ink tiles". The code is `surface/src/domain/feature/Tiles.res`, with its scenarios in `Tiles.feature`. The croquis is a UML class diagram to write on, with a slider for each value. A finger drags a pen stroke, and the tiles follow at each move. Anna tried the ink and the drag: "It works".

**Next.** The card "The surface API from the croquis" has the two answers (the line between two classes, the drag) and the API.

**Later.**
- The tiles take the place of the cut in `Lift` and `Locate`. A host uses `Lift.held`, `Lift.far`, `Lift.owner`, `Lift.passages` and `Locate.place`: tell its session when they change.
- The ink that is already cut.
- The eraser in a tile.

### Extract the surface from the pen

`@epure/surface` holds the plane: camera, zoom, tiles, backdrop, GPU, frame loop, snapshot. The pen keeps the ink. Nothing changes for the person who draws.

**Done (2026-12-06).** 11 modules moved: `Gl`, `Canvas`, `Backdrop`, `Rtree`, `Curve`, `Effect`, `Ribbon`, `Lines`, `Area`, `Pages`, `Freeze`. New: `Shape`, `Pointer`. See `docs/surface.md`, "Moved from the pen".

**Next step.** The surface ink and state, then `Ribbons`, `Painter`, `Export`, `ScribbleView`. Each choice of the note "The pen modules: surface or pen" waits for Anna. At this step, the 11 alias files of the pen go: the pen and lea name `EpureSurface.<Module>` directly.

### A pen cell in the tray

**Problem.** The person does not see what the pen holds. A well has the outline only when the pen holds all that the well holds. After a tap on "red" and then on "brush 8", no well has the outline. A well with a color and a brush shows a diagonal line, and a thin or pale color does not show.

**Change.** The pen cell is the first cell of the tools row, at the bottom left. The tools move one column right, and Settings stays in the last column. The cell shows the pen's color at its opacity in the top half, and its width written in the bottom half. A well with a color and a brush shows the same way. The cell follows the pen at once.

**Limits.**
- With the eraser, the cell shows the ink that the pen gets back. The eraser cell already shows that the eraser is chosen.
- While lines are selected, the cell shows the pen, not the lines.
- A tap on the cell does nothing.
- The pressure and the drop do not show in the cell. Their own cells show them.

**Refused.** A disc under the hovering pencil: the tray is enough for now. A diagonal line in the color: it hid a thin or pale color.

**Fixture.** `pen/src/design/Tray.feature`: "The pen cell shows what the pen holds", and "A color with a brush shows its color over its width".

### The hexagons of the pen in place of the double tap

Anna's request and drawings (2026-12-06, `editor/.maia/sent/2026-12-06-15-08-27.png` and `2026-12-06-15-15-33.png`).

**Problem.** The double tap on a well is hard to do and Anna hates it. The width, the opacity and the options of a well hide behind it.

**Change.** The double tap goes away. A hold on a well opens the ring, as today, and a tap on the pen cell opens the ring of the pen.
- The ring is one zone. The angle around the center gives the hue. The pen starts halfway between the center and the edge, on the well's hue. No crossing inside the ring opens another ring.
- A crossing of the outer edge opens a square. Up is lighter, right is stronger. The square opens with the pen on the well's lightness and strength.
- The center of the ring is cut on its diagonal: one half shows the color before the hold, the other half shows the selected color. The color before the hold only shows: a lift on it does nothing of its own.
- When the pen enters the center, the well keeps the color it had before the hold: the way the pen went to the center changes nothing. A hexagon opens under the pen, with hexagons glued around it: the palette of fixed colors, the color picker, the width, the opacity and the options of the well (pressure, drop).
- A move into a hexagon selects in place: its own choices open around it, in the one hexagon form.
- In the width and the opacity, the move sets the value. When the value reaches its maximum, a move back lowers it at once: the pen does not go back to the start.
- A width of 0 clears the width of the well. An opacity of 0 clears its color.

**Refused.** The double tap: hard to do, and it hid the width and the opacity.

## Current

### Release minidoc with nested lists #release #minidoc #editor

**Intention.** minidoc gets the nested lists and the `editor.css` fix. Asked by Anna on 2026-12-15.

**Settled by Anna (2026-12-15).**
- minidoc loads the `editor.css` of `@epure/editor`. Refused: a copy of its rules in minidoc's own `editor.css`.
- The `editor.css` of epure forces the indent of a nested list, with `!important`. A template's margin on its lists made each step flat. A host sets the indent with `--editor-step`, `1.6em` by default. (Her answer came through the minidoc session.)
- text 0.2.0, editor 0.2.0, live 0.2.1 (its peers change), cli 0.2.2. blocks stays at 0.2.0. Refused: patches of text and editor, since cli 0.2.1 accepts them and its nested lists go flat.

**Status.**
- epure: the versions, the changelogs and the forced indent are committed. The scenarios are in `editor/src/design/render/Style.yaml`. The unit tests and the style tests of the editor pass.
- minidoc: the minidoc session (`minidoc-9a`) builds the sheet, live and cli. Its `pnpm check` is awaited.

**Order.** The minidoc session is ready. Then Anna asks for the commits. Then text, editor, live, cli go to npm.

**Before the publication.**
- npm is not logged in on this machine.
- `~/git/minidoc` has uncommitted work (`CONTRIBUTING.md`, `SESSION.md` removed), and its publish script needs a clean tree.

**Found, not for this release.**
- 3 browser tests of the editor fail, in "Callout": the dev page does not declare the key `tikz` of the fixture. The tests of the model pass.
- The deploy of minidoc's docs fails: the CI does not find `@epure/text` and `@epure/editor`, which the workspace links to `../epure`.

## Done

### A well holds a color, an opacity and a line, each alone #anna

Anna's request (2026-12-13): "Today, setting opacity sets width but we want the 3 things to be independant and a well can have any of these settings: color, opacity, line (pressure, wet)."

**Status.** Built and committed on 2026-12-15. lea is built with it. The rules are in `pen/src/design/Tray.feature`, and on the Pen page, "The wells".

**To check by Anna.** The wells with the pencil on the iPad: the three dials, the options, and the picker of a well on a well with no color.

**Found at the build.**
- With an opacity, the color is smaller and lower, so the number has its place. A well with no opacity looks as before.
- Selected lines that differ keep their own opacity under a new width, and their own width under a new opacity.
- A saved well with a pressure or a drop and no width loses it at the next load. If that was the only drop, the pen opens dry.
- The pen and the swatches of the page row take nothing from a well with no color.

**Settled by Anna (2026-12-15).**
- A line always has a width. The pressure and the drop are its options, and a width of 0 clears all three.
- The picker of a well, then a touch on a well with no color, clears the color of the well. The pen keeps its color.
- A well writes its opacity at the top left, only under 100% (changed after the build). The white dot goes. An opacity alone shows its percent in the middle, `35%`. A color shows its square at that opacity, and a line its grey line, with `35` small at the top left. The pen cell writes it too. With no opacity, no number.

**Problem.** The opacity belongs to the brush of a well: a width and an opacity. An opacity set on a color well gives the well the pen's width too. A tap on a width with no opacity gives the pen 100%. An opacity of 0 clears the color of the well.

**Intention.** A well holds any of three things: a color, an opacity, a line. Each thing stands alone. A line is a width with its options: the pressure, and the drop on wet paper. A tap gives the pen the things that the well holds. The pen keeps the other things.

| The well holds | A tap gives the pen | The pen keeps |
| --- | --- | --- |
| a color | the color | its opacity and its line |
| an opacity | the opacity | its color and its line |
| a line | the width, the pressure on or off, wet or dry paper | its color and its opacity |

A well with two or three things gives them all.

**The rules.**
- A dial changes one thing. The width gives the well no opacity. The opacity gives the well no width.
- A dial starts from the value that the well holds. Without one, it starts from the pen's value.
- A width of 0 clears the line of the well: its width, its pressure and its drop.
- An opacity of 0 clears the opacity of the well. The color stays.
- Selected lines take the things that the well holds. They keep the rest: a width with no opacity keeps the opacity of the lines.
- The eyedropper on a line gives the color, the opacity and the line, as today.
- The pen cell holds the three things, always.
- The first tray stays: five colors, three wells with a line and 100%, and the highlighter with the three things.

**Technical decisions.**
- `Ink.well` keeps its flat shape: `{color?, opacity?, width?, pressure?, drop?}`. The saved JSON and the hosts do not change. lea uses `Pad.readTray`, `Pad.saving` and `Tray.first()` only.
- `Tray.readWell` keeps an opacity with no width. Saved trays read as before: each well with a width that the pen saved holds its opacity.
- `Tray.action`: `Brushes(index, width, opacity)` becomes `Widths(index, width)` and `Opacities(index, opacity)`. `ClearsWidth` becomes `ClearsLine`. `ClearsColor` at the opacity 0 becomes `ClearsOpacity`.
- `Tray.reach`: `Width(width, opacity)` becomes `Wide(width)` and `Clear(opacity)`. `Pad.restyled` takes `~color`, `~width` and `~opacity`, each an option.
- `Pad.loads`: the pen's opacity is the well's own, or else the pen's. Today it is 100% for a width with no opacity.
- `Tray.isEmpty` counts the opacity. `Tray.marksOf` reads the opacity without the width. `Tray.picture` gets the well with an opacity alone.
- The word "brush" goes from the tray's text: it meant a width and an opacity. The wells "brush 1.5", "brush 3" and "brush 8" keep their names in the scenarios.

**Fixtures.** `pen/src/design/Tray.feature`.

New:
- An opacity set on a color well gives it no width.
- An opacity set on an empty well gives it only the opacity.
- The opacity of a well with none starts from the pen's opacity.
- A width set on a color well gives it no opacity.
- A tap on a color with an opacity gives the two and keeps the pen's width.
- A tap on an opacity alone keeps the pen's color and width.
- A tap on a width with no opacity keeps the pen's opacity.
- A tap on a width with no opacity keeps the opacity of the selected line.
- A tap on a color with an opacity gives the two to the selected line.
- A saved well with an opacity and no width keeps its opacity.
- The picker of a well, then a touch on a well with no color, clears the color of the well. The pen keeps its color.
- A well with an opacity alone shows "35%" in the middle.
- A well with a line or a color and an opacity of 100% writes nothing at the top left.

Changed:
- "The width of a color well starts from the pen's brush": the well then holds the width 3 and no opacity.
- "An opacity of 0 clears the color of the well" becomes "An opacity of 0 clears the opacity of the well". The well keeps its color and its width.
- "A width of 0 clears the width of the well": the pressure and the drop go too.
- "A well can hold only the pressure" and "A tap on a well with only the pressure turns the pen's pressure on" go. In their place: pressure set on a well with no line gives it the pen's width, and a saved well with the pressure and no width reads with no pressure.
- The head of the feature: the first paragraphs, the paragraph of the dials, and the white dot of the opacity, which goes.

The scenarios of the highlighter and of the three wells with a line stay as they are: those wells hold an opacity.

**Steps.**
1. The scenarios and their steps in `Tray.feature` and `TraySteps.res`. They fail.
2. `Tray.res`: the rules of a well, the actions, the dials, the reach, the picture and the signs.
3. `Pad.res`: the tap, the selected lines, the eyedropper, the actions.
4. `TrayView.res` and `pen.css`: the well with an opacity.
5. The docs: the Pen page ("The wells"), `pen/CHANGELOG.md`, `pen/llms.txt`.
6. `pnpm test` in the pen. Then the build of lea, and its settings scenarios.

### Show the blocks that changed since an earlier text #anna #editor #minidoc

**Built and committed (2026-12-15).** It is in epure (`text/`, `editor/`) and in `~/git/minidoc`. The rules are in `editor/src/design/Changed.feature`, and the minidoc part on its page "minidoc live".

**What it does.** A host gives an earlier text: `since` of `MarkdownField` and `Markdown`, or `state.since` for a section. Each block that the earlier text does not hold has the class `editor__changed`. In `minidoc live`, the earlier text is the last commit.

**Settled by Anna (2026-12-15).**
- The rules: a moved or a deleted block has no mark, and the marks follow the typing.
- The default look is a green bar at the right of the block. `--editor-changed` sets its color, `#2da44e66` by default. Refused: the tint on every block, "way too invasive" (tried on 2026-12-15).
- A row of a table has its bar at the right edge of the table. This replaces the tint on a row: "all green is not okay". Refused: a dot in the changed cell, a colored line under the row, a bar in the margin. The drawing is `editor/.maia/drawings/2026-12-15-changed-table.png`. Built in `editor.css` and committed. It goes in the release of the editor 0.2.0.
- minidoc shows the marks only while the page is edited. The pen hides them.
- A drawing that reads a file is marked when that file changed. The mark is on the whole drawing.

**Changed at the build.**
- The blocks compare by their content, not by their ids: `Since` in `text/`. It needs no match of ids, and a block that moved has no mark.
- The number of an item does not count: a new first item does not mark the items under it.
- A file that git ignores has no mark, since it is never committed.
- minidoc does not load the `editor.css` of the editor. It has its own copy of the rule.

**For a release.** minidoc needs the next `@epure/text` and `@epure/editor`: publish them first, then raise the two versions in `packages/core/package.json`.

### Nested lists and a heading of level four #anna #editor

**Built (2026-12-15).** The editor edits nested lists and tasks in place, and it knows `####` titles. The decisions are in `editor/SESSION.md` of commit `522ed91`, and the rules on the Operations page, "Nested items".

**Settled by Anna (2026-12-15).** h4 has no key. The display keeps Cmd+Alt+4.

**Fixed on the way.** An item or a title that became a paragraph lost its blank line in the file. The file then read it as text of its neighbour.

**For a host.** Each step of a list draws as a list of its own, with `data-depth`. The host's CSS indents it: maia needs these rules.

**Later.** A drag of an item takes the items under it along.

### Make a link, and keep the caret in a shadow root #anna #editor

**Built (2026-12-15).** The decisions are in `editor/SESSION.md` of commit `522ed91`.

- The caret stays in a shadow root. `caret.spec.mjs` types letter by letter in a section, in a block editor, and in a block editor inside a shadow root.
- Three ways to make a link: Cmd+K on a selection, an address pasted over a selection, and a typed `[compactness](/compactness)`.

**To check by Anna.** Cmd+K in maia, and the caret in a card of maia: not tested there.

### Regions and anchors

A region is content that a host lays out. A stroke holds to the items under its two edges, and follows them to a new layout. Pure fixtures first. The stages and the drawing are on the Surface page (`docs/surface.md`).

### Projects

Answer the proposal on the Repository page (`docs/repo.md`).

### Clean

Move the CV, the reviews, `PLAN.md`, `TODO.md`, `making-of/` and `epure.code-workspace` to `~/git/anna/epure-notes/`. Move `vitest/` to `~/git/vitest`: it stays its own repository.

### Freeze

In editor and epuremethod.com, commit all the open work, `.maia/` too. The stashes stay behind. Tag the last commit `before-epure`.

### Join

`git init` in `~/git/epure`. Rewrite a fresh clone of each project with `git filter-repo --to-subdirectory-filter <folder>`, its tags prefixed with the folder. Merge each with `--allow-unrelated-histories`.

| Project | Folder | Branch |
| --- | --- | --- |
| editor | `editor/` | `main`, without `packages/radif` |
| epuremethod.com | `site/` | `main` |

`@radif/editor` stays out: its history stays in the editor repository, and it goes to radif later.

Check: each folder has the commit count of its project, and `git log --follow` finds the history of a file.

### One workspace

One root `package.json`, one `pnpm-workspace.yaml` (pnpm 11.18), one lockfile. Links between packages become `workspace:*`. Every test passes.

Done: the root scripts take the place of the project roots (`editor:dev`, `site:dev-publish`…). pnpm 11 asks for `allowBuilds`: esbuild yes, fsevents no. Paths to `maia`, `radif` and `old-minidoc` get one more `../`.

`create-epure` and `@epure/dev` install `@radif/*` betas: they need radif's local registry (`bin/registry.sh` in radif, port 4873). pnpm 11 reads `pnpm_config_registry`, not `npm_config_registry`.

With the registry, `create-epure` passes (23 tests). `@epure/dev` fails 6 of 24, as before the move: its open work asks for the routes under `/_/`, and the registry holds radif `0.1.0-beta.23`, which is older. A new radif beta must go to the local registry.

2026-12-06: `site:dev-publish --no-editor` published radif `0.1.0-beta.24` to the local registry, then stopped: `create-epure` fails 4 of 23 with it. radif now uses `let?`, and the template does not enable `LetUnwrap`. With it, the template still calls `client.edges`, which radif removed with the old graph (`a0d4f526`). The site's open work had started this move; "Move the scaffold to radif's new graph" finishes it.

`pnpm test` leaves out `create-epure` and `@epure/dev`. `pnpm site:test` runs them against the local registry, and stops when the registry does not answer.

Open: `site:dev-publish` builds `@radif/editor` from `../editor`, which no longer holds it.

## Cancelled
