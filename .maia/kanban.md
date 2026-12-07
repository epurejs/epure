## Backlog

### Relink the apps

unicum and lea link `file:../epure/…`.

### Publish #anna

With your word: a repository in the GitHub organisation `epurejs`, the deploys of the sites, the old repositories archived.

### Move the scaffold to radif's new graph

The template of `create-epure` still calls `client.edges`, which radif removed with the old graph (`a0d4f526`). radif uses `let?`: the template enables `LetUnwrap`. Then `pnpm site:test` passes against radif `0.1.0-beta.24` in the local registry. See the done card "One workspace".

## Next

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

### The surface API from the croquis #anna

**Intention.** The host gives its items with its backdrop. The pen asks the surface where each stroke goes. The ink then follows its tiles.

**Built and committed (2026-12-07).** The API, the choices and the measures are on the Surface page, "The API" and "Speed". The scenarios are `Tiles.feature` (surface), `Follow.feature` and `Painting.feature` (pen). The croquis is now a class diagram under the real pen: `pnpm dev`.

**Added after a test by Anna (2026-12-07).** A tile with ink in a follow zone is locked to that item, in the margin too. Anna: "Better".

**To check by Anna.** The croquis on the iPad: the ink, a line between two classes, the loop and the drag, the eraser.

**Open.** The tiles are not in the pen file: see the card "The tiles in the pen file".

## Done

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
