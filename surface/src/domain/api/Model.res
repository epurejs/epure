// The types of the surface. `Surface` includes them: a host writes
// `Surface.stroke`, never `Model.stroke`.

/** A point on the plane. */
type point = {x: float, y: float}

/** A box on the plane: its corner and its size. */
type rect = {x: float, y: float, width: float, height: float}

/** A stop of an item's map: a key that never changes while the thing it
 names lives, at `x` from the item's left edge. A table row's stops are its
 start, each cell by its id, and its end. */
type stop = {key: string, x: float}

/** A part of a region with a stable id. The version changes when its tile
 changes. The map lists its stops in order of `x`. With no map, an item has
 two stops, `start` and `end`, its two edges. The zone is the follow zone,
 from the item's corner: for a class of a diagram, its box. With none, it
 is the whole item. Only `Tiles` reads it. */
type item = {id: string, rect: rect, version: int, map?: array<stop>, zone?: rect}

/** What a host lays out: every item on the surface. Item ids are unique. */
type layout = array<item>

/** What the pen writes from the touch to the lift, in plane coordinates. */
type gesture = {id: string, points: array<point>}

/** An edge of a stroke in its item: the key of the stop at or before it,
 and the share of the room from that stop to the next. `last` is where the
 edge was at the last layout, from the item's left edge: when the stop is
 gone, the edge stays there, inside the item, and takes a new stop. */
type edge = {stop: string, share: float, last: float}

/** What a stroke keeps of its item. `Item`: its left and right edges, and
 its center. A wide stroke stretches between its left and right edges; a
 narrow one stands at its center, at its own width. `Held`: the stroke is held at its center, keeps its
 width at `stretch`, and moves; a stroke whose two edges meet is held from
 then on. A narrow stroke keeps `Item`: its location holds it, not its
 anchor. */
type anchor =
  | Free
  | Item({item: string, left: edge, right: edge, center: edge})
  | Held({item: string, at: edge, stretch: float})

/** Where a stroke is on the plane: a point `p` of the stroke is at
 (x + p.x * stretch, y + p.y). An orphan is faded. */
type location = {x: float, y: float, stretch: float, orphan: bool}

/** A gesture, or the part of a gesture in one item. A free stroke has plane
 points. An anchored stroke has `x` from its left edge and `y` from the
 item's top, as at the lift. `cut` marks a stroke that an item edge cut out
 of a longer gesture. */
type stroke = {
  id: string,
  gesture: string,
  anchor: anchor,
  cut: bool,
  points: array<point>,
  location: location,
}

/** One draw operation, in plane coordinates. */
type op =
  | Paper
  | Tile({item: string, version: int, x: float, y: float})
  | Ink({stroke: string, x: float, y: float, stretch: float, orphan: bool})

/** The draw operations of a view, in the order of drawing. */
type drawing = array<op>
