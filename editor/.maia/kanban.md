## Backlog

### Editor: three callout scenarios fail in the browser suite #editor

Three scenarios of `callout.yaml` on the host's block fail in `operations.spec.mjs`: the dev page does not declare the block `tikz`.

### Editor: run the Mark and Footnote cards #editor #docs

`src/design/render/Mark.yaml` (15 scenarios) and `Footnote.yaml` (9) were agreed on 2026-11-29. They have no runner.

- Run them as `render.spec.mjs` runs `Heading.yaml` and `Nest.yaml`.
- Draw them as cards on the Operations page.
- Then `Mark.feature`, `Footnote.feature` and their steps go away.

The design, and the list of the other `.feature` files that can move to YAML, are in `editor/SESSION.md` of commit `522ed91`.

### Pen: rotation tracking for calligraphy #pen

Track the rotation of the pen (barrel roll, `PointerEvent.twist`, with the Apple Pencil Pro), so that a nib draws true calligraphy: the width of the line follows the angle between the nib and the direction of the stroke.

- Read `twist` (and `altitudeAngle` / `azimuthAngle`) on each point.
- Keep the angle in the stroke and in the pen file.
- A calligraphy brush draws with it.

## Next

### Surface: extract the plane from the pen #surface #pen

Make `@epure/surface` in `packages/surface`. The pen depends on it. Nothing changes for the person who draws.

- The surface holds the plane: the camera, the zoom, the tiles, the backdrop, the GPU, the frame loop and the snapshot.
- The pen keeps the ink: the brushes, the tray, the gestures and the pen file.
- The surface knows nothing of its content.
- Fixture: the pen's scenarios stay green. New scenarios name the surface's own API.

### Surface: regions and anchors #surface

A region is a rectangle of content that a host engine lays out. The ink follows its content when the layout changes.

**A region kind gives:** its items (a stable id and a box each), a map from item coordinates to the plane and back, a tile for each item and version, and a hit test.

**The anchor rules (accepted on 2026-12-06):**

1. At the lift, the surface finds the items under the left and right edges of the stroke's box.
2. It keeps the anchor: the item ids, the item coordinates of the two edges, and the shape relative to them.
3. With a new layout, each edge goes to the new place of its coordinates. The stroke stretches in `x` between them. In `y` it follows its item and keeps its shape.
4. A margin stroke holds to the nearest item, with its offset.
5. A stroke far from all content is free and never moves.

- **Two lines:** a stroke whose edges land on two lines stays rigid on its first edge. Split later.
- **Deleted content:** the stroke stays in place, faded and free, so an undo brings back its anchor.
- **Fixture:** pure. A layout, the strokes, a new layout, and the place of each stroke.

## Current

## Done

### Editor: a default stylesheet for the operations #editor #docs

Built on 2026-12-15. A host that did not style the parts of the editor got a drag with no feedback (seen in vs/admin).

- `@epure/editor/editor.css`, in `@layer epure.editor`: a host rule in no layer wins over it. Import it once.
- It holds the gutter, the grips, the edit button, the line, the ghost, the carried block, the menus, the box, the pane, the link card, the selection, the image placement and the indent of nested lists. No fonts and no colors of prose.
- The ghost shows three lines at most, as they wrap.
- Two variables: `--editor-accent` and `--editor-surface`.
- In development, an editor with no stylesheet warns once.
- The docs site, the dev page and vs/admin load it.
- Fixtures: `src/design/render/Style.yaml` (20 scenarios, browser) and `src/design/Style.feature` (5 scenarios, the warning).

Known: a host that sets the margins of `ul` loses the indent of nested lists, and indents `[data-depth]` itself. The docs site and vs/admin do.

### Pen: wet paper on the play page #pen

Eddy-wet built it.

- Fixture: `packages/pen/src/design/Wet.feature` (20 scenarios).
- The pen lays paint in cells of one pad unit, in tiles of 256 by 256, drawn under the ink with no smoothing.
- The brush has a load. The drop is empty (no refill, empties at once), half (refill at pen up) or full (never runs out).
- The brush and the live ink wait for the pen's first true pressure.
- The play page allows wet paper, keeps the paint and all its settings in the browser, and shows a version.
- Not now: the paint in the pen file, and a switch that turns strokes into paint.

### Move the refusals of DECISIONS.md into the features #docs

Eddy-decisions does it.

- Each refusal still in force goes into the description of its feature.
- A refusal with no feature goes to its design page in `docs/`.
- DECISIONS.md is removed, with its page on the site.
- AGENTS.md and CONTRIBUTING.md send refusals to the features.

### A selection the pen drags stays under the pen #editor

Eddy builds it.

- Fixture: `packages/editor/src/design/Selection.feature` (6 scenarios).
- While a pointer is down, the view writes no selection to the browser.
- It reads the selection once in each frame, and once at the lift.
- A key or an edit still writes the selection.

### Redo the editor's website #docs

Eddy-site builds it.

- Home: two doors, "Try the editor" and "Try the pen", each a full page. A gallery of screenshots follows.
- Try the editor: the document is kept in the browser, with Open, Save, Clear and an optional sample from the topology course.
- The pen demo is built for the site, so `pen-demo/` stops giving 404.
- The contents have two groups: **Guide** (start, markdown, API, try pages) and **Design** (method, Operations, the editor, Images, Pen, labs, decisions).
- Screenshots come from a script: `docs/scripts/screens.mjs`.

### Pen: play page and page settings

Two Opus workers build in parallel.

- **Eddy-play**: a play page in the docs. Four background colors and an R ring for a custom color. Save downloads the pen file. Export makes an SVG or a PNG.
- **Eddy-pages**: A4 pages from lea (one blank page after the last ink). Pages are on by default for a pen with no PDF. A Page pane in Settings: desk color, page on/off, page color, lines or squares (7 or 8 mm), margin on/off, margin width (10 % or 20 %). All saved in the pen file.

After both finish: connect the play page's background to the pen's desk color.

## Cancelled
