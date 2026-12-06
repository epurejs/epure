// The one face of the surface for a host: its types and its three stages.
// The stages are pure; the host keeps one value, its array of strokes.

include Model

/** Stage 1. At the lift, the item edges cut the gesture: one stroke for each
 passage through an item. A part in a margin goes to the nearest item. A
 gesture far from all content is one free stroke. The strokes come back
 located in this layout. */
let lift: (layout, gesture) => array<stroke> = Lift.lift

/** Stage 2. After a new layout: the same strokes, each with
 its new location. `before` is the layout that the strokes were last
 located in. An edge whose stop is gone takes the kept stop before its
 place in that layout, and a share of the room to the next kept stop: the
 removal does not move it, the new layout does. A stroke always moves with
 its item. It stretches only when it is wider than 15 % of its item. A
 stroke whose item is gone keeps its
 location and becomes an orphan; if the item comes back it is anchored
 again. */
let locate: (layout, array<stroke>, ~before: layout=?) => array<stroke> = Locate.locate

/** Stage 3. Paper, the tiles of the items that meet the view, then the ink
 in the order of the strokes. */
let draw: (layout, array<stroke>, ~view: rect) => drawing = Draw.draw

/** The box of a located stroke on the plane. */
let box: stroke => rect = Locate.box
