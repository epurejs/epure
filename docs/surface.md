---
title: Surface
description: Ink that follows its content. How the surface cuts, locates and draws the ink.
---
# Surface

`@epure/surface` is the rendering and placement engine. It holds the plane (camera, zoom, tiles, GPU, frame loop, snapshot), places the content of its hosts, and keeps the ink on that content. The pen makes the strokes: gestures, palettes, brushes. A surface can hold a game and a text of the editor side by side, with ink on both.

The package has the placement (the ink tiles), and the tables that the GPU draws. The painter is still in the pen (`Painter`, `Ribbons`). The croquis is a class diagram under the real pen: `pnpm dev` serves it (`pen/src/playground/Diagram.res`).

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

## One API for all brushes

Every brush uses the same acts of `Surface` (Anna, 2026-12-25). The vector pen, gouache, oil, ink and the pencil differ only in their rule.

| Act | What it does |
| --- | --- |
| `brush.begins(start)` | a line starts, with the look of the tray |
| `brush.goes(points, ~lifted)` | the line goes on: the brush lays the points that are new |
| `Surface.write` | the lift of the vector pen: the stroke goes into the ink tiles |
| `Surface.ends` | the lift of a brush that paints, or of the eraser: the patch of what changed |
| `Surface.wipes` | the eraser, in every layer of paint |
| `Surface.takesBack` | a second finger comes: the line goes |
| `Surface.swap` | undo and redo: puts a patch back, and answers the patch that undoes that |

A **patch** holds the ink tiles and the paint of each layer that the act changed. A **layer** of paint gives three acts to the surface: `wipes`, `ends` and `clears` (`Paint.res`). The surface does not know how the layer keeps its paint. The pen gives two layers, `wet` and `brush`, and the vector lines lie over them. The scenarios are in `surface/src/design/Paint.feature`.

::: rejected
**A layer that paints its lines again**

Ink, oil and the pencil had a canvas of their own. Undo and a pan painted all their lines again: 7 s for 400 lines of ink. A layer keeps its paint, and a patch keeps what a line changed.
:::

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

Ink that is written together stays together. The code is `Tiles.res`. The scenarios are in `surface/src/design/Tiles.feature`, and those of the pen in `pen/src/design/Follow.feature`.

::: settled
**The rules of the ink tiles** 2026-12-07

- One tile has one anchor. It starts small, and each pen stroke that joins it makes it larger.
- An item defines a follow zone (`zone`). For a class of a diagram, it is its box.
- The follow tile is the follow zone and a margin of 12 around it. The hand does not always start inside the box. In a row, the follow tiles touch: their border is the middle of the gap. The host gives only its boxes.
- **One pen stroke has one mode.** A mark follows the stops with all its length. Ink of a made tile only moves. No pen stroke is half of each.
- A mark is a pen stroke with at most 30 % outside the follow tiles, or a line with an end in one. A large thin pen stroke over, under or around the items of a row is a mark too, also when it touches none of them.
- **A mark goes with one row,** never half above and half below. The content flows from left to right, then down. The row that holds the most of the mark wins, or else the closest one. Between two rows, it is the row above, unless the row below is less than half as far.
- A mark is cut only between two items of its row.
- All other ink goes into a made tile.
- A tile has a margin, the room for the next word: one and a half letters on each side, and half of that above and below. Large writing has a large margin.
- A pen stroke in a tile or in its margin joins it at any time. A sign in a box stays in the box. A pen stroke near a tile (48 units), outside its margin, joins it within 2 s.
- A pen stroke that joins a tile and goes through another one makes them one tile. It follows the item of the latest connection. Ink in a follow zone wins over a sign, and a sign wins over an item that was only the closest.
- A tile follows the item of the last mark near it, within 2 s. If the mark is in two items, the closest wins. With no mark, the tile follows the item closest to its first pen stroke.
- A tile with ink in a follow zone touches that item, and is locked to it: it moves both ways. If it touches two items, the latest wins.
- A tile in the margin that touches no item follows its item only up and down.
- Notes can overlap when there is no room around them. People learn where to write.
- An item can show more than its follow zone, such as a picture over it: its `body`. The body tells how close the item is, and cuts nothing. Text just over the picture goes with that item.
- A selection that moved sticks to the item that it followed. Between two items, it changes at two thirds of the way, not in the middle.
- A selection that moved gets the mode of new ink at its new place. A mark dragged to the empty paper becomes a made tile. Refused: a moved mark stays a mark two times as far. A scribble dragged out of a box still stretched.
- A selection that moved is written again at its new place, when the finger lifts. A tile that loses its line goes back to the item that it followed before.
:::

::: technical
**Choices of the experiment, to check on the croquis**

- A line is long (32 units) and nearly straight. It ends at its tip, the point farthest from its start. The head of an arrow goes with the tip, in the same pen stroke or just after it. Refused: the last point as the end. An arrow in one pen stroke ended at its head, outside the box, and connected nothing.
- A line drawn toward a box connects when its tip stops at most 8 units before the follow tile. A line along a box points at nothing.
- A letter that goes into a box is not a line, so it is not split. Any part of it in the box locks its tile to that box. Refused: only when a quarter of it is in the box. A small end in the box was torn from its tile.
- An arrow that stops just before a box locks its tile too. A sign in a box does not: the tile does not touch the box.
- A sign in another box does not take a tile that touches an item.
- A line connects a tile when it ends at the tile (12 units), and closer to the tile than to the box. So a line drawn beside an old word does not take that word.
- A line to some text is one part, on the item that it meets. The text moves with the outer end of the line. Text written later at that end does too. Beside an older text, the line wins: the latest wins. A letter written into the older text stays in it.
- An end that goes a little under the next item (30 % of the stroke at most), and not into it, is not cut off.
- A letter in the gap between two items, outside the margins of 12, is still text. A large pen stroke goes through the gap as a mark.
- Large is 32 units, or 48 for a stroke beside the items. Thin is at most 3 times the diagonal of its box: a word in one pen stroke has more ink.
- When the gap between two items changes, the two parts of a mark can part by that change.
- A locked tile moves with the place where its ink crosses the edge of the box, so the two parts of its line meet. Refused: a connected tile in the margin that keeps its `x`. A wider box tore its line.
- Ink stretches with the follow zone, not with the item around it. The margin does not stretch: ink on the edge of a box stays on that edge, and a cut stays on the edge of the follow tile.
- Where the margins of two boxes overlap, the closest box wins.
- The croquis draws a follow tile dashed. It draws a made tile solid, around all its ink. The dots show where ink joins the tile.
- A word written inside a box is cut, as today: each letter keeps its own place in the box.
:::

::: settled
**The words of the ink tiles** 2026-12-07

| Word | Meaning | The old meaning becomes |
| --- | --- | --- |
| tile | a rectangle of ink with one anchor | **picture**: the drawn part of an item |
| gesture | strokes that are near in time or in space | **pen stroke**: from the touch to the lift |
| follow zone | the part of an item where ink is cut and follows the stops | new word |

The GPU tiles of the pen and of a PDF keep their name in the code. `Lift` and `Locate` still use the old words.
:::

::: settled
**A made tile never stretches** 2026-12-07

It moves with its item, and its text keeps its shape. A mark stretches by the rule "Stretch", also a long line under three boxes.

Refused: the 15 % rule for these tiles. The letters of a word got wider with the box.
:::

::: settled
**What connects a tile** 2026-12-07

- A tile can start free. A later line, arrow or sign from the tile into a follow zone connects it to that item. The line is in the tile of the follow zone, and the text moves with its end.
- **The latest wins.** Marks stand in two follow zones, one above the other, and then text is written between them. The text goes with the last mark: down, up, then text gives up.
:::

## HTML under the ink

The croquis has a second content, an HTML text: "show html text", or `#text` in the address (`pen/src/playground/Flow.res`). The browser lays the blocks, and each block is an item. "random edit" adds or deletes a phrase, or inserts or removes a block.

::: technical
**Choices of the croquis** 2026-12-16

- The canvas is clear and lies over the HTML, with the glaze. `pad.lays` is not called: the host gives its items with `pad.changes` alone.
- The pad holds the view, and the HTML takes it as a CSS transform. A native scroll moves the text before the canvas hears of it.
- The boxes are read after each render, before the browser paints. The text and its ink move in the same frame.
- Measured in headless Chrome during a fast scroll: the ink and the text stay within 1.5 pixels, and mostly within 0.5. Not measured on the iPad.
- An item is a whole block. When a phrase comes or goes before a ring, the ring stays at its place in the block, and leaves its word.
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

Built on 2026-12-07.

**Intention.** The host gives its items with its backdrop. The pen asks the surface where each stroke goes. The ink then follows its tiles.

::: settled
**Two kinds of tile** 2026-12-07

Each stroke is in one tile.

| Tile | Comes from | Its ink |
| --- | --- | --- |
| follow tile | an item, such as a class | is cut at the edge, and stretches with the shape of the tile |
| made tile | the strokes that a person adds | moves, and never stretches |

A line from one class to another goes with one row, with all its length.

Refused on 2026-12-07: three parts, with the middle in a made tile. One movement of the hand came apart. Refused before: a line that stays whole, turns and stretches between two classes.
:::

::: settled
**Select first, then drag** 2026-12-07

A finger drags as in the pen without items: a loop selects, then a drag moves the selection. A loop takes the parts of a cut line together.
:::

::: settled
**The ink shows what it follows** 2026-12-07

A thin line goes from the item to the text that follows it. It ends with a disc, 24 pixels before the text, or in the middle of a short line. The line and the disc are black at 50 %, and white on a dark theme. The painter draws them in the frame of the ink, so they move with the page. They keep their size on the screen from zoom 1.5 to 3. Outside this range, they scale with the page, so a disc is never huge or tiny beside the content. They are not ink: a snapshot has none. During a drag, it shows the item that the text would follow at the lift. Free ink has no line. A mark has none: it goes with the items that it is on. Refused: boxes around the ink and the items. Refused: a dashed line in the color of the selection. Refused: an SVG over the canvas. It came a frame late when the page moved.
:::

### For the host

```rescript
pad.lays(Some({paper, tiles, kept, items}))
pad.changes({set: [wider, next], removed: ["View"]})
let strokes = Pad.shown(pad)
```

- `items` is the first layout. After that, `changes` gives only the items that changed. A backdrop with the same `items` array, or with none, changes no item.
- `pad.strokes` has the points as they were written. `Pad.shown` has the strokes where they are now: use it for a file or an export. Without items, the two are the same.
- `pad.links` tells when the lines show: `Never`, `Selected` (the default) or `Always`. The host sets it at any time. `pad.lines` has the ends of the lines, for a host with its own view.
- A host can still write `pad.strokes`. The pad then reads the whole list once.

### For the pen

| Function | The pen calls it |
| --- | --- |
| `Surface.lay(ink, change)` | when items change |
| `Surface.write(ink, stroke, ~zoom)` | at the lift: it gives the parts of the stroke |
| `Surface.again(ink, strokes, ~gone, ~zoom)` | when a moved or resized selection is dropped |
| `Surface.preview(ink, strokes, ~gone, ~zoom, read)` | during a drag: `read` finds what the drop would give, and the ink does not change |
| `Surface.split(ink, strokes)` | when the eraser cuts strokes |
| `Surface.remove(ink, ids)` | at a delete |
| `Surface.swap(ink, patch)` | at undo and redo |

Each function answers a patch: what it changed, as it was before. The painter reads it to write its rows, and undo puts it back.

::: technical
**Choices of the build**

- The pen makes one true stroke for each part. The parts share the point of the cut, and the curve keeps its shape.
- With the pressure, a part keeps the width of its line at the cut. Its points lose their times.
- The sizes of the rules are sizes of the hand: they use `size * 1.5 / zoom`.
- A paint area is never cut and never stretches. The paint of wet paper does not move.
- The ink of an item that went shows at 35 %.
:::

## Games

Built on 2026-12-08. The scenarios are `Game.feature` (pen) and `World.feature` (physics). The croquis has a small game: "play".

**Intention.** An app has a surface with content and ink. One call starts a game on them, and the content comes alive.

```rescript
let stop = pad.plays(play => {
  frame: _ => (),
  touch: _ => play.breaks({item: "View"}, ~force=400., ~from={x: 0., y: 0.}, ~seed=1),
}, ~engine=EpurePhysics.Engine.loads)
```

| `play` | What it does |
| --- | --- |
| `items`, `ink`, `backdrop`, `view`, `pane`, `rectOf` | read the content of now |
| `shows` | moves the view to a rectangle, or jumps |
| `looks` | shifts, scales, turns, cracks, fades or colors a place, or makes it glow |
| `breaks` | the place falls apart, into pieces and grains |
| `throws` | the place falls whole, hard or soft |
| `pokes` | the place wobbles as jelly, and comes to rest |
| `grabs`, `drags`, `lets` | a finger takes a body, moves it and lets it go |
| `pushes`, `weighs`, `lands` | a body jumps, floats or rises, and tells that it landed |
| `stands`, `inks`, `walls`, `gravity` | what the bodies bounce on, and how they fall |
| `mends` | the place is whole again |

::: settled
**The rules of a game** 2026-12-08

- The surface has the call, the frame, and the looks of a place. The rules of the game stay in the app.
- A place is an item, or a part of it. With no part, it is the body of the item, or else its follow zone. Ink outside the place stays.
- A game changes only the looks and the view. `stop()` makes all whole again, and gives the view back. A second game stops the first.
- The pencil and the fingers go to the game, and the tray hides. The app has its own button to stop.
- A game can let the pen write, with `writes`: the tray then shows, also when a tap hid it before, and the ink stays after the stop. While the pen writes, the game loses the fingers, since a hand lies on the page. Anna asked for it in the croquis: "we can draw and it creates obstacles for the moving class cards".
- With `inks`, the bodies bounce on the ink. The ink on a place that is hidden does not count. Ink written in an empty place shows there.
- The pen can write on a body that moves. The body stops under the pen, and goes on 1 s after the lift, so a word can follow. The ink goes on the content itself, so it is still there after the game. A stroke that leaves the body stops at its edge. On a place with a `color`, black ink shows in that color during the game, and colored ink keeps its own. The eraser does not erase on a moving body.
- A place with a number in `copy` is a copy: it has its own look and body, and the content stays.
- The surface gives general tools. A spirit, or a happy answer, is made by the app. Refused: a `cheers` call in the surface.
- A place that fell or broke stays hidden until `mends`.
- `lays` and `changes` work during a game. An item that goes loses its look, and its pieces still fall.
- `ground` in the backdrop is what never breaks, such as the paper. What falls is then behind the content. Without a `ground`, the paper breaks too, and what falls is over the content.
- A snapshot shows no game.
:::

::: settled
**The physics** 2026-12-08

`@epure/physics` holds the engine, Rapier, behind a small API (`World.res`). The surface uses only its types. The app gives the engine to the game: `pad.plays(game, ~engine=EpurePhysics.Engine.loads)`, which loads Rapier at the first game: 1.3 MB (gzip). An app with no game never names `Engine`, so its build has no Rapier, and a service worker does not precache it (morse, 2026-12-22). Anna tried Rapier and nape-js on the same game: "rapier is much better : it's fast and stable". Refused: nape-js (150 KB). Refused: pieces computed in a shader, that hit nothing.

A soft body is a grid of triangles of an elastic material, as rubber. The picture bends with the triangles. Refused: soft springs, since the box sank into the floor. Refused: the air of 8 units that Rapier puts around a soft body, since the box did not fit its card. The grains are only drawn: they hit nothing.
:::

::: technical
**Choices of the build**

- The stencil hides a place in the content: no extra copy of the screen. One bit of it marks the holes.
- The picture of a place is taken once, with its ink. A break reads a small level of it, and leaves out the pieces that show nothing. This read waits for the GPU.
- At most 400 pieces at once: the oldest go first.
- The glow is the shape of the place in its color, blurred in a texture of a quarter of the screen. On a dark page, it adds light. On a light page, added light does not show, so it is a pale halo over the paper.
- A color takes the place of black and gray. White stays white, and ink with a color of its own keeps it.
- A line of ink is a chain of thin sticks, at least 2 units wide.
- The engine warms up in another world before the game starts.
- Four breaks of 40 pieces at once on a Mac: 16.7 ms for a frame, 18.6 ms at most.
- Rapier cuts no hard body: `RapierWorld.res` cuts the pieces of a break.
- With the glaze, the picture has the ink straight on the content.
- `@epure/physics` is private. Publish it with the surface, before the next release of the pen.
:::

## Speed

::: settled
**Each act touches only its own ink** 2026-12-07

| Act | Reads | Writes |
| --- | --- | --- |
| a lift | the items and the tiles near the stroke | its curves, one row for each part, one tile |
| an item moves | this item, and the tiles that follow it | one row for each tile |
| an item gets wider | the same, and the strokes in its follow tile | also one row for each of these strokes |
| the end of a drag | the items and the tiles near the selection | the selection |
| one move of the eraser | the strokes near the eraser | the new pieces |
| undo | the strokes of that step | the same strokes |
| a new color or width of the pen | nothing | nothing |

Refused: all the tables built again after each change but a new stroke on top.
:::

Measured in node on a Mac, without the GPU, with 20,000 strokes:

| Act | Before | Now |
| --- | --- | --- |
| one stroke and its lift | 0.5 ms | 0.1 ms |
| one move of the eraser | 80 ms | 0.07 ms |
| undo of an erase | 77 ms | 0.3 ms |
| the tiles, one letter | 5 ms | 0.01 ms |
| the tiles, one class gets wider | 6 ms | 0.03 ms |

- **`Pile`** (pen) holds the strokes by rank. The pieces of a stroke keep its rank. A change replaces the strokes of one rank.
- **`Log`** holds the last changes. The painter and the index read only those.
- **`Index`** has two levels: the tiles, then the strokes of a tile. A tile that moves changes one box.
- **`Lines`** has a row for each tile. The shader adds it to the curves. The GPU gets only the spans that changed.
- A stroke that went leaves a hole in the table, and the next curves that fit take it. A frame draws in the order of the strokes.

**What still reads all the ink.** A new theme gives each stroke its color. A list that the host writes is read once. The shader effects still build their own tables from all the strokes. The list that the pad gives to its host is copied at each act: 0.01 ms.

**Not built yet.** The tiles in the pen file: after a load, the ink is free. An item that scales its ink. The ink that is already cut.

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
| follow tile | the tile of an item, with a margin around its follow zone: it cuts and stretches its ink |
| made tile | a tile made of strokes: it moves |

## In the pen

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
- `@epure/surface` is private. Publish it before the next release of the pen.

## Open

::: open
**A small part over an edge: cut it, or keep it whole?**

A circle around a word can cross the edge of its box by a little. The cut gives two strokes, and they part when the boxes go to two lines. Pages do not cut: a gesture goes whole to the page of its middle (see "A page is an item").
Proposal: a gesture with less than a quarter of its length outside one item stays whole, on that item.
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
