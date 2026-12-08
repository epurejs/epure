---
title: Intention
description: The surface, ink that follows its content, and learning.
---
# Intention

A creative change in how we relate to content, with AI. Not headsets and
avatars: a margin. People learn and create together on an infinite
surface. Creative people should get a "wow" feeling around the new way to create.

Students should want to play with what they learn, in the margins.

## The surface is home

We master the pen's infinite canvas. Everything else comes onto it:
scribbles, ideas, text, drawings, diagrams. A diagram shown in an
exercise is a surface too, so people draw around it and on it.

| Layer | Package | Holds |
| --- | --- | --- |
| plane | `@epure/surface` | camera, zoom, tiles, backdrop, GPU, frame loop, snapshot |
| rendering | `@epure/surface` | the GPU programs, the ink of the strokes included, the R-tree of what meets the view |
| regions | `@epure/surface` | content that a host lays out: items with stable ids, each with a map from its own coordinates to the plane |
| anchors | `@epure/surface` | pure: where a stroke is held, where it goes after a new layout |
| live layer | `@epure/surface` | shapes drawn on each frame, under the content: caret, selection |
| physics | `@epure/physics` | the bodies of a game: what breaks, falls, bounces and wobbles |
| pen | `@epure/pen` | gestures, palettes, colors, brushes, strokes, tray, pen file |
| region kinds | `@epure/editor`, and the hosts | the layout, the tiles, the coordinate map |

::: settled
**The surface is the engine** 2026-12-06

The surface renders and places. The pen makes strokes: it knows the hand, the palettes and the brushes, and it draws nothing itself. A surface can hold a game on the GPU and a text of the editor side by side, with ink on both.
:::

The surface knows nothing of its content. A region kind gives its items
(id and box), its coordinate map, a tile per item and version, and a hit
test. A line of text has the character offset.

## Ink follows its content

The real first job. Boxes get wider and jump to a new line. Text and
markdown blocks are reordered. The ink must follow.

::: settled
**The anchor rules** 2026-12-06
1. At the lift, find the items that the gesture touches.
2. The item edges cut the gesture: one stroke for each item. Pages do not cut.
3. A stroke keeps the item id and its edges on the stops of the item.
4. After a new layout, the stroke follows its stops. It stretches only when it is wider than 15 % of its item.
5. A part of the gesture in a margin goes to the nearest item.
6. A gesture far from all content is one free stroke.

The rules in full, with pictures, are on the [Surface](./surface.html) page.

A box never breaks. A block of text breaks into lines: there, a stroke
across two lines stays rigid on its first edge (split later).
Deleted content leaves the stroke in place, faded: an orphan.
The [Surface](./surface.html) page has the stages, the words and the notation.
:::

Refused: a frozen item width. It breaks at once.

## Learning

`@epure/blocks` lifts unicum's model: exercise, evaluation, feedback,
trial. A storage port (radif for unicum, git files for lea) and a teacher
port (a person in unicum, Claude in lea).

| unicum answer | evaluation | lea mistakes |
| --- | --- | --- |
| I can't do it yet. | 1 | 3 |
| I did part of it. | 2 | 2 |
| I did it, with a few mistakes. | 3 | 1 |
| I did it well. | 4 | 0 |

Docs and API first; views after.

Hosts: lea and unicum.

## Tasks on the kanban

The tasks are cards on the maia kanban, in its columns: backlog, next,
current, done and cancelled. A card holds the text of its task. The docs
hold the pages, not the tasks. Refused (2026-12-06): one file for each
task in `docs/tasks/`, with a status.
