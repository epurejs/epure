---
title: "Surface: regions and anchors"
tags: surface
order: 3
---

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
