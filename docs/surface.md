---
title: Surface
description: Ink that follows its content. How the surface cuts, locates and draws the ink.
---
# Surface

`@epure/surface` is the rendering and placement engine. It holds the plane (camera, zoom, tiles, GPU, frame loop, snapshot), places the content of its hosts, and keeps the ink on that content. The pen makes the strokes: gestures, palettes, brushes. A surface can hold a game and a text of the editor side by side, with ink on both.

Today the package has the placement: three pure verbs, and one value for the host, its strokes. It also has the first rendering modules from the pen (see "Moved from the pen"). The painter is still in the pen (`Painter`, `Ribbons`). The croquis in `surface/` tries the ink tiles (see "Ink tiles"). `pnpm dev` serves it.

This page shows how the ink follows its content.

## How it works

### Items and stops

A host gives a **layout**: a list of **items**. An item has a stable id, a box, a version, and a **map** of **stops**. A stop is a key and an `x` in the item. For a row of a table, each cell is a stop, keyed by the cell's id. The two edges of an item, `start` and `end`, are always stops.

### The lift cuts the gesture

At the lift, the item edges cut the gesture: one **stroke** for each passage through an item. All strokes of one gesture keep the gesture id. A part in a margin goes to the nearest item.

Each stroke keeps an **anchor**: its item, its two edges and its center. An edge is the key of the stop at or before it, and a share of the room to the next stop.

![A wave across three boxes, cut in three strokes, one color for each.](./surface/boxes-start.png)

### The ink follows its item

A new layout gives each stroke a new **location**: an offset, and a stretch in `x`. The stroke moves with its item, to a new place or a new line.

![Box a grows: its stroke stretches with it. Box c goes to the next line, and its stroke goes with it.](./surface/boxes-grow.png)

### The ink follows the stops

The two stops around an edge move it. A wider cell pushes the cells after it, and the ink on them moves.

A stroke stretches only when it is wider than **15 %** of its item. A narrower stroke keeps its width, at its center edge. A line across three cells stretches. A ring on a word keeps its size and stays on its word.

### A deleted stop

The ink does not jump when its stop goes. An edge holds on two stops: its stop and the next one. When one of them is deleted, or a stop comes between them:

1. In the layout **before** the change, the edge gets the kept stop at or before it, and a share of the room to the next kept stop.
2. The new layout moves the edge with these stops.

### New lines

A narrower region sends items to new lines. A stroke from a cut stays on its edge: the two parts of a line across two boxes each follow their box.

### Free ink

A gesture farther from all content than the height of the nearest item is **free**. It follows nothing.

## Rules

::: settled
**The rules of the surface** 2026-12-06

- **Stops.** An edge keeps the key of the stop before it, and the share of the room to the next stop. With no map, the stops are the two edges of the item.
- **Keys.** The region kind keeps the keys: from ids of the host, or from a comparison of the old and the new item.
- **Cut.** The item edges cut a gesture at the lift. The gesture id joins its strokes: undo and a loop take them together. The eraser cuts only the stroke it crosses.
- **Far.** A gesture farther from all content than the height of the nearest item is free.
- **Stretch.** A stroke stretches only when it is wider than 15 % of its item, or when it comes from a cut. A narrower stroke stands at its center edge, at its own width. The share is a value of the location, not of the stroke.
- **Change of stops.** A deleted or an added stop gives the edge a new stop in the layout before, then the new layout moves it.
- **Meet.** When the two edges of a stretching stroke meet, it is held at its last width, never mirrored.
- **Orphan.** A stroke whose item is deleted stays at its last location, faded. If the item comes back, the stroke follows it again.
- **Height.** A new height of an item does not move or scale the ink in `y`, for now.
- **File.** The pen file keeps the anchor with the stroke. A reader that does not know the anchor draws the stroke at its last location.
:::

::: rejected
**Refused on the croquis**

- **A stretch by the width of the item.** The cells after a wider cell shift, they do not stretch.
- **The index of the stop.** A stop added before the ink moved the ink to the next stop.
- **The closest stop with a fixed offset.** The ink did not move with the room between two stops.
- **A deleted stop that glues the edge to the next stop.** The ink jumped to the next stop.
- **A deleted stop that keeps the last position, with no stop.** The ink went out of its item.
- **A new stop from the last position in the new layout.** The stops after the deleted one move left, so the ink took a stop that was not around it.
- **A new stop only when the stop of the edge is gone.** A circle on the last stop went to the end of the item.
- **A stretch limit of a half, then a quarter.** A line over a few stops did not stretch.
- **A narrow stroke at the middle of its two edges.** The two edges are in two rooms. When one room changed, a ring on a word left its word.
- **The stretch limit written into the anchor.** A new limit changed the strokes.
:::

## Ink tiles

Ink that is written together stays together. This is an experiment of 2026-12-07, in `Tiles.res`, beside `Lift` and `Locate`. The croquis is its only host. The scenarios are in `surface/src/design/Tiles.feature`.

::: settled
**The rules of the ink tiles** 2026-12-07

- One tile has one anchor. It starts small, and each pen stroke that joins it makes it larger.
- An item defines a follow zone (`zone`). For a class of a diagram, it is its box.
- A pen stroke mostly inside the follow zones is cut, as today. A pen stroke that goes out by more than 30 % is not cut: it goes into a tile.
- A tile has a margin, the room for the next word: one and a half letters on each side, and half of that above and below. Large writing has a large margin.
- A pen stroke in a tile or in its margin joins it at any time. A sign in a box stays in the box. A pen stroke near a tile (48 units), outside its margin, joins it within 2 s.
- A pen stroke that joins a tile and goes through another one makes them one tile. It follows the item of the latest connection. A line or a sign that connected a tile wins over an item that was only the closest.
- A tile follows the item of the last mark near it, within 2 s. If the mark is in two items, the closest wins. With no mark, the tile follows the item closest to its first pen stroke.
- A tile in the margin follows its item only up and down.
- A drag of a pen stroke takes it out of the ink and writes it again at its new place, at each move. A tile that loses its line goes back to the item that it followed before.
:::

::: technical
**Choices of the experiment, to check on the croquis**

- A line is long (32 units) and nearly straight. It ends at its tip, the point farthest from its start. The head of an arrow goes with the tip, in the same pen stroke or just after it. Refused: the last point as the end. An arrow in one pen stroke ended at its head, outside the box, and connected nothing.
- A line drawn toward a box connects when its tip stops at most 8 units before the box. A line along a box connects nothing.
- A letter that goes into a box is not a line, so it is not split. When a quarter of it is in the box, it connects its tile to that box: the latest wins.
- A line connects a tile when it ends at the tile (12 units), and closer to the tile than to the box. So a line drawn beside an old word does not take that word.
- A tile holds only the outer end of its line. The box around a long line took the ink of its neighbors.
- A connected tile in the margin keeps its `x`, so the two parts of its line can part when the box gets wider.
- A line from one box to another is cut between them, and each end follows its box. The two parts part when the boxes move.
- A word written inside a box is cut, as today: each letter keeps its own place in the box.
:::

::: settled
**The words of the ink tiles** 2026-12-07

| Word | Meaning | The old meaning becomes |
| --- | --- | --- |
| tile | a rectangle of ink with one anchor | **picture**: the drawn part of an item |
| gesture | strokes that are near in time or in space | **pen stroke**: from the touch to the lift |
| follow zone | the part of an item where ink is cut and follows the stops | new word |

The GPU tiles of the pen and of a PDF keep their name in the code. The rest of this page and `Lift`, `Locate` and `Draw` still use the old words, until the tiles take their place.
:::

::: settled
**A tile outside the follow zones never stretches** 2026-12-07

It moves with its item, and its text keeps its shape. Ink that is cut inside a follow zone stretches by the rule "Stretch". A long line outside the zones, under three boxes, keeps its length when the boxes get wider.

Refused: the 15 % rule for these tiles. The letters of a word got wider with the box.
:::

::: settled
**What connects a tile** 2026-12-07

- A tile can start free. A later line, arrow or sign from the tile into a follow zone connects it to that item. The line is in the two tiles: the tile of the follow zone and the free tile.
- **The latest wins.** Marks stand in two follow zones, one above the other, and then text is written between them. The text goes with the last mark: down, up, then text gives up.
:::

## Pages and PDFs

::: settled
**A page is an item** 2026-12-06

- A region kind `pages`: each page is an item, with its page id and its box. A page has no map: its stops are its two edges.
- A stroke keeps its page and its place in the page. When a page gets its true height, the pages below move, and `Surface.locate` moves their ink.
- **No cut.** A gesture goes whole to the page of its middle: the rule of the pen today (`Pages.pageOf`).
- **No stretch.** A page keeps its width.
- The PDF tiles stay the backdrop of the host. In the drawing, they are the tiles of the page items.
- The page slot of lea's file becomes the anchor: a page id and a place in the page. One rule, the middle, in place of two: lea's file uses the start of the stroke today.
- The export to PDF draws the ink of each page at its location.

Today: the pen's pages (`Pages.res`), lea's PDF pages (`PageInk.res`) and lea's try sheet (`PagesView.res`) each place pages in their own way. When a PDF page gets its true height, `PdfBoard.measures` moves the ink below by `dy` and loads the pad again.
:::

## The API

Three verbs, one for each pure stage. The layout is always first. The host keeps one value: its strokes.

```rescript
let layout = Boxes.lay(boxes, ~width=420.)
let strokes = Surface.lift(layout, {id: "g1", points})

// The host changes its content, and lays it out again.
let next = Boxes.lay(edited, ~width=420.)
let strokes = Surface.locate(next, strokes, ~before=layout)
let drawing = Surface.draw(next, strokes, ~view)
```

| Function | Gives |
| --- | --- |
| `Surface.lift(layout, gesture)` | the strokes of the gesture, located |
| `Surface.locate(layout, strokes, ~before)` | the same strokes, each with its new location |
| `Surface.draw(layout, strokes, ~view)` | the draw operations of the view |
| `Surface.box(stroke)` | the box of a located stroke |

- `before` is the layout that the strokes were last located in. Without it, a stroke whose stop is gone stays at its last position.
- A region kind makes a layout: `Boxes.lay`. A host that uses a kind does not see the maps.
- A stroke carries its location, so an orphan needs no other state.

## The notation

`Notation` writes a layout, a stroke and a drawing as text. A fixture compares texts.

```text
item r1 0 0 120 48 map start,0 c1,8 c2,36 c3,64 c4,92 end,120
stroke g6 r1 c2+0 c4+0 center c3+0 0,20 56,20
stroke s/1 a start+0.2 end+0 center start+0.6 0,30 80,30 cut
stroke m free 350,10 380,10
```

`stroke id item left right center c points`: an edge is `key+share`. The points start at the left edge of the stroke in `x`, and at the top of the item in `y`. `cut` marks a stroke from a cut; `s/1` is the first part of gesture `s`.

```text
paper
tile a 2 0 0
tile b 1 200 0
ink s/1 40 0 2
ink m 0 0 1
```

The drawing is in the order of drawing: paper, tiles, then ink, newest last. `tile id version x y` is a tile of an item. `ink id x y stretch` is a stroke. A stroke on deleted content ends with `orphan`.

## Words

| Word | Meaning |
| --- | --- |
| region | content that a host lays out: a diagram, a text |
| item | a part of a region with a stable id: a class, a block of text |
| stop | a key and an `x` in an item: a cell of a row |
| gesture | what the pen writes from the touch to the lift |
| stroke | a gesture, or the part of a gesture in one item |
| anchor | what a stroke keeps of its item: its two edges and its center |
| free | a stroke with no item |
| orphan | a stroke whose item is deleted: it stays in place, faded |
| location | where a stroke is on the plane after a layout |
| drawing | the draw operations of a view, in order |

## In the pen

The pen has the drawing and the render today (`Ribbons.parts` and `Painter`), not the stroke and the location.

::: technical
**The location is a row of the stroke on the GPU**

The curves of a stroke stay in one buffer, in the stroke's own coordinates. The offset and the stretch add 3 floats to the stroke table of `Lines.res`: a new layout sends rows, not curves. The shader stretches the four points of a curve before it finds the side of the ribbon: a stretch after that gives a wrong width on a slanted part.
:::

::: technical
**The CPU needs the location too**

The loop, the eraser, `covers` and the export read the curves in pad units. Each brings its test point into the stroke's own coordinates: minus the offset, then divided by the stretch. The R-tree keeps the located box.
:::

::: technical
**A cut makes true strokes**

A cut inside a curve splits the cubic in two, so the shape does not change and the two strokes share the cut point. The raw points split too, with the pressure and the time of the cut point. A stroke keeps a mark that it comes from a cut: the eraser makes pieces with new ids too.
:::

::: technical
**Two indexes**

At the lift, the region's hit test finds the items that a gesture touches. On each frame, one R-tree of located boxes (`Rtree.res`, moved from the pen) finds the strokes that meet the view. A new layout names the items that moved: only their strokes get a new location and a new box. A free stroke goes into the tree once.
:::

### Moved from the pen

On 2026-12-06, eleven modules moved from `@epure/pen` to `@epure/surface`. Their code did not change. Only the names of the modules that they read changed. Their compiled JS is the same, except for the imports.

| Module | Pen, before | Surface, now |
| --- | --- | --- |
| `Gl` | `src/view/Gl.res` | `src/render/Gl.res` |
| `Canvas` | `src/view/Canvas.res` | `src/render/Canvas.res` |
| `Backdrop` | `src/domain/Backdrop.res` | `src/render/Backdrop.res` |
| `Rtree` | `src/domain/Rtree.res` | `src/render/Rtree.res` |
| `Curve` and its GLSL | `src/domain/Curve.res` | `src/render/Curve.res` |
| `Effect` | `src/domain/Effect.res` | `src/render/Effect.res` |
| `Ribbon` | `src/domain/Ribbon.res` | `src/render/Ribbon.res` |
| `Lines` | `src/domain/Lines.res` | `src/render/Lines.res` |
| `Area` | `src/domain/Area.res` | `src/render/Area.res` |
| `Pages` | `src/domain/Pages.res` | `src/domain/plane/Pages.res` |
| `Freeze` | `src/domain/Freeze.res` | `src/domain/plane/Freeze.res` |

Two new modules hold what these modules read from the pen:

- `Shape` (`src/domain/plane/Shape.res`): the types `spot`, `point`, `cut`, `bounds`, `cubic` and `line`; `bounds`, `bezier`, `spread`, `empty` and `lineBox`; the zoom limits `smallest` and `largest`; `channel`, one byte of a color.
- `Pointer` (`src/domain/plane/Pointer.res`): the types `kind`, `pointer` and `event`, and `touches`.

**The aliases in the pen.** Each moved module keeps a file with its name in the pen: `include EpureSurface.<Module>`. So `Pen.Gl`, `Pen.Ribbon` and the others stay, for lea and for the pen's own modules. `Ink`, `Gesture` and `Color` keep their names. They re-export the types with the same fields and constructors (`type point = EpureSurface.Shape.point = {…}`), and the values (`let bezier = EpureSurface.Shape.bezier`). The aliases are a bridge: they kept the move small, with no change in `Painter`, `Ribbons`, `Pad` or lea. Settled 2026-12-06: the alias files go at the next step of the move, when `Painter`, `Ribbons` and `Export` move. Then the pen and lea name `EpureSurface.<Module>` directly.

**What stays in the pen.** `Painter`, `Ribbons`, `Pad`, `ScribbleView`, `Export`, `Wet`, `Look`, `File`, the state machine of `Gesture` and the fit of `Ink`. They wait for a decision. `design/Shaders.test.res` stays in the pen, because it also reads `Painter.lineVertex`. It reads `Curve` and `Effect` through the aliases.

**The build.**

- The surface writes `.mjs`, as the pen does. ReScript compiles a dependency with the suffix of the root package. It does not write the JS again when the source did not change. With two suffixes, the pen got a missing or an old JS file of the surface.
- The pen has `@epure/surface` in its `dependencies` and in `rescript.json`.
- lea has `@epure/surface` too (`link:../../epure/surface`). A lea module that reads a type of the surface through the pen (`Pen.Backdrop.tile`) needs the surface on its own path. Without it, the compiler stops with `Not_found`.
- The 2D helper of the croquis is now `Canvas2d`. The name `Canvas` is the pen's.
- `@epure/surface` is private. Publish it before the next release of the pen.

## Open

::: open
**A small part over an edge: cut it, or keep it whole?**

A circle around a word can cross the edge of its box by a little. The cut gives two strokes, and they part when the boxes go to two lines. Pages do not cut: a gesture goes whole to the page of its middle (see "A page is an item").
Proposal: a gesture with less than a quarter of its length outside one item stays whole, on that item.
:::

::: open
**What does a move of a selection do to the anchor?**

A finger moves and resizes a selection.
Proposal: the end of the move is a lift. The moved strokes get a new anchor, and the item edges cut them again.
:::

::: open
**Words shared with the pen**

`piece` is the pen's word for a part of a cut; the pen says `pad` where this page says `plane`.
Proposal: part of a cut → piece, plane → pad.
:::

::: note
**To check on the croquis**

- Ink in the upper half of the room between two lines: does it go to the line above?
- Ink in the middle of a wide room between two lines: is it free?
- A stroke from one line into the next: do its two parts still meet after a new width?
:::
