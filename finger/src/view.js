// The view of the drawing: the place of the page at the top left of the
// screen, and the zoom. A point of the page is at (point - view) * zoom.

export const home = { x: 0, y: 0, zoom: 1 }
const least = 0.2
const most = 10

export const toPage = (view, { x, y }) => ({ x: view.x + x / view.zoom, y: view.y + y / view.zoom })

/** The view after two fingers go from the places `before` to `after`. The page
 * stays under the fingers. */
export const pinch = (view, before, after) => {
  const middle = ([a, b]) => ({ x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 })
  const apart = ([a, b]) => Math.max(1, Math.hypot(a.x - b.x, a.y - b.y))
  const zoom = Math.max(least, Math.min(most, (view.zoom * apart(after)) / apart(before)))
  const under = toPage(view, middle(before))
  const now = middle(after)
  return { x: under.x - now.x / zoom, y: under.y - now.y / zoom, zoom }
}

/** The view of a page of a fixed size. A page smaller than the screen is in its
 * middle, with the desk around it. A larger one fills the screen. */
export const within = (view, page, screen) => {
  const { zoom } = view
  const along = (at, start, length, shown) =>
    length <= shown ? start - (shown - length) / 2 : Math.max(start, Math.min(start + length - shown, at))
  return {
    x: along(view.x, page.x, page.width, screen.width / zoom),
    y: along(view.y, page.y, page.height, screen.height / zoom),
    zoom,
  }
}

/** The part of the page that the image shows: the first screen, or all the
 * ink when some of it is out of that screen. With a `page` of wet paper, it is
 * that page, and the ink out of it. */
export const frameOf = (strokes, screen, page) => {
  const base = page ?? { x: 0, y: 0, ...screen }
  const [right, bottom] = [base.x + base.width, base.y + base.height]
  const box = page
    ? { left: base.x, top: base.y, right, bottom }
    : { left: Infinity, top: Infinity, right: -Infinity, bottom: -Infinity }
  for (const { erase, points } of strokes) {
    if (erase) continue
    for (const { x, y, w } of points) {
      box.left = Math.min(box.left, x - w / 2)
      box.top = Math.min(box.top, y - w / 2)
      box.right = Math.max(box.right, x + w / 2)
      box.bottom = Math.max(box.bottom, y + w / 2)
    }
  }
  if (box.left >= base.x && box.top >= base.y && box.right <= right && box.bottom <= bottom) return base
  const margin = 0.05 * Math.max(box.right - box.left, box.bottom - box.top)
  return {
    x: box.left - margin,
    y: box.top - margin,
    width: box.right - box.left + 2 * margin,
    height: box.bottom - box.top + 2 * margin,
  }
}
