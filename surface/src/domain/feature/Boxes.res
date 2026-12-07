// The region kind `boxes`: it knows nothing of its content. It lays boxes in
// rows and wraps them at the region's width. Its map is the share of the
// width, so it gives no map.

/** A box to lay. Its version is 1 unless given. */
type box = {id: string, width: float, height: float, version?: int}

/** The items of the boxes, in lines that break at the width, with
 `spacing` between two lines. With an `inset`, the follow zone of an item is
 its rect without this room on each side, and above and below. */
let lay = (
  boxes: array<box>,
  ~width: float,
  ~spacing=0.,
  ~inset: option<(float, float)>=?,
): Model.layout => {
  let rects = Rows.lay(boxes->Array.map(box => (box.width, box.height)), ~width, ~spacing)
  boxes->Array.mapWithIndex((box, index): Model.item => {
    id: box.id,
    rect: rects->Array.getUnsafe(index),
    version: box.version->Option.getOr(1),
    zone: ?(
      inset->Option.map(((x, y)): Model.rect => {
        x,
        y,
        width: box.width -. 2. *. x,
        height: box.height -. 2. *. y,
      })
    ),
  })
}
