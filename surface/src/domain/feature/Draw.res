// Stage 3: the strokes and a view give a drawing.

open Model

/** Paper, the tiles of the items that meet the view, then the ink in the
 order of the strokes. A linear scan: an R-tree of `Locate.box` can replace
 it without a change of signature. */
let draw = (layout: layout, strokes: array<stroke>, ~view: rect): drawing => {
  let ops = [Paper]
  layout->Array.forEach(({id, rect, version}) =>
    if Geometry.meets(rect, view) {
      ops->Array.push(Tile({item: id, version, x: rect.x, y: rect.y}))
    }
  )
  strokes->Array.forEach(stroke =>
    if Geometry.meets(Locate.box(stroke), view) {
      let {x, y, stretch, orphan} = stroke.location
      ops->Array.push(Ink({stroke: stroke.id, x, y, stretch, orphan}))
    }
  )
  ops
}
