// What the host lays under the ink, on the pen's own canvas: a paper color
// and images placed on the pad, such as the tiles of a PDF. The pen draws
// them in the same frame as the ink, so they follow the finger as the ink
// does.

/** An image the GPU can read: an ImageBitmap, a canvas or a loaded image. */
type image

/** The host's image as one the GPU reads: the host gives only an
 * ImageBitmap, a canvas or a loaded image. */
external image: 'a => image = "%identity"

/** An image and the rectangle it covers, in pad units. The key names the
 * image: the pen sends it to the GPU once for each key. */
type tile = {key: string, image: image, x: float, y: float, width: float, height: float}

/** A rectangle of the pad, of any size, whose theme may differ from the
 * pad's: "light" or "dark". */
type page = {x: float, y: float, width: float, height: float, theme: string}

/** `paper` is a CSS color that fills the canvas: with a backdrop, the
 * canvas is opaque. The tiles are drawn in order, the later ones on top.
 * The GPU keeps the images of the tiles and of the keys in `kept`, and
 * lets the others go.
 * `ground` is drawn before the tiles, and never breaks in a game: the paper
 * of the pages. The pieces of a game fall over it, and behind the tiles.
 * `pages` gives the theme of the ink on parts of the pad, such as a light
 * picture on a dark pad. It draws nothing. Around the pages, and with none,
 * the ink keeps the theme of the pad.
 * `items` is what the ink follows: the parts of the host's content, each with
 * a stable id. The pad reads them when the array is a new one. With none, the
 * items stay as they are. After the first layout, `pad.changes` gives only
 * the items that changed. */
type t = {
  paper: string,
  ground?: array<tile>,
  tiles: array<tile>,
  kept: array<string>,
  pages?: array<page>,
  items?: Model.layout,
}

/** The keys whose images the GPU keeps. */
let keeps = (backdrop: t) => {
  let keys = Set.fromArray(backdrop.kept)
  backdrop.tiles->Array.forEach(tile => keys->Set.add(tile.key))
  backdrop.ground->Option.forEach(tiles => tiles->Array.forEach(tile => keys->Set.add(tile.key)))
  keys
}

/** The page under the middle of the points, the last one where two meet. */
let pageUnder = (backdrop: t, points: array<Shape.point>): option<page> =>
  switch (backdrop.pages, points) {
  | (None | Some([]), _) | (_, []) => None
  | (Some(pages), points) => {
      let box = Shape.bounds(points)
      let atX = (box.left +. box.right) /. 2.
      let atY = (box.top +. box.bottom) /. 2.
      pages->Array.findLast(({x, y, width, height}) =>
        atX >= x && atX <= x +. width && atY >= y && atY <= y +. height
      )
    }
  }
