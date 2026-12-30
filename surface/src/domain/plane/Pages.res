// The pages under the ink, and the desk under everything, as lea lays the
// pages of a try. A pen that holds no PDF lays white A4 pages, one under the
// other, on the desk. The pages all have the same size, so the page of a
// stroke comes from its height on the pad: the file holds only the strokes,
// and a page is a band of the pad.

/** The page settings, saved with the pen file. `desk` is a color as
 * "#rrggbbaa", or "" for the theme's ground. `guides` is "none", "lines" or
 * "squares", `spacing` is the distance of the guides in mm, and `marginWidth` is
 * "normal" or "wide". */
type t = {
  desk: string,
  on: bool,
  color: string,
  guides: string,
  spacing: float,
  margin: bool,
  marginWidth: string,
}

let white = "#ffffffff"

/** The defaults: no pages, white, no guides, a normal margin, on the
 * theme's ground. A host may ask for pages. */
let defaults = {
  desk: "",
  on: false,
  color: white,
  guides: "none",
  spacing: 8.,
  margin: true,
  marginWidth: "normal",
}

let guideKinds = ["none", "lines", "squares"]
/** The distances of the guides, in mm, the narrowest first: 16 is 8 with an
 * empty line (Anna, 2026-12-28). */
let spacings = [5., 7., 8., 12., 16.]
let marginWidths = ["normal", "wide"]

/** A page is 210 by 297, 800 pad units wide. */
let width = 800.
let height = width *. 297. /. 210.
let gap = 24.
let left = gap
let top = gap

/** Pad units for one millimetre of the page. */
let mm =
  width /. 210.

/** The top of a page, from 1. */
let topOf = page => top +. Int.toFloat(page - 1) *. (height +. gap)

/** The page of a height of the pad: a height in a gap, above the first page
 * or under the last, goes to the nearest page. */
let pageAt = y =>
  Math.Int.max(1, Math.floor((y -. top +. gap /. 2.) /. (height +. gap))->Float.toInt + 1)

/** The page of a stroke: the page of the middle of its points. */
let pageOf = (points: array<Shape.point>) =>
  switch points {
  | [] => 1
  | points => {
      let box = Shape.bounds(points)
      pageAt((box.top +. box.bottom) /. 2.)
    }
  }

/** The middle of the points is on a page, not in a gap or beside the
 * pages: the pages always reach the page of a stroke. */
let onPage = (points: array<Shape.point>) =>
  switch points {
  | [] => false
  | points => {
      let box = Shape.bounds(points)
      let x = (box.left +. box.right) /. 2.
      let y = (box.top +. box.bottom) /. 2.
      let top = topOf(pageAt(y))
      x >= left && x <= left +. width && y >= top && y <= top +. height
    }
  }

/** The pages laid: the last page with ink, and always one blank page after
 * it. */
let count = (strokes: array<array<Shape.point>>) =>
  strokes->Array.reduce(0, (last, points) => Math.Int.max(last, pageOf(points))) + 1

// The guides, on the screen only.

/** The share of the width between the margin line and the edge. */
let marginOf = (page: t) =>
  switch (page.margin, page.marginWidth) {
  | (false, _) => 0.
  | (true, "wide") => 0.2
  | _ => 0.1
  }

/** The distance between two lines, in mm, or none with no guides. */
let stepOf = (page: t) =>
  switch page.guides {
  | "lines" | "squares" => Some(page.spacing)
  | _ => None
  }

/** The places one step from an edge and every step after it, short of the
 * other edge, in pad units: the guides cover the whole page. */
let ticks = (size, step) => {
  let count = Math.ceil(size /. step)->Float.toInt - 1
  Array.fromInitializer(~length=Math.Int.max(0, count), index => Int.toFloat(index + 1) *. step *. mm)
}

/** A rectangle of one color on the pad. */
type rect = {color: string, x: float, y: float, width: float, height: float}

/** The guides: thin and grey. */
let marginColor = "#d4d4d4ff"
let lineColor = "#e6e6e6ff"
let thin = 1.2

/** The rectangles of a sheet at a place: the sheet, its lines and columns from edge
 * to edge, then its margin lines over them. */
let rectsIn = (page: t, ~left, ~y, ~width, ~height): array<rect> => {
  // A size in mm, with no rest of the division: a line on the edge does not show.
  let inMm = size => Math.round(size /. mm *. 1000.) /. 1000.
  let rows = stepOf(page)->Option.mapOr([], step => ticks(inMm(height), step))
  let columns = page.guides == "squares" ? stepOf(page)->Option.mapOr([], step => ticks(inMm(width), step)) : []
  let inset = marginOf(page) *. width
  [
    [{color: page.color, x: left, y, width, height}],
    rows->Array.map(at => {
      color: lineColor,
      x: left,
      y: y +. at -. thin /. 2.,
      width,
      height: thin,
    }),
    columns->Array.map(at => {
      color: lineColor,
      x: left +. at -. thin /. 2.,
      y,
      width: thin,
      height,
    }),
    inset > 0.
      ? [left +. inset, left +. width -. inset]->Array.map(x => {
          color: marginColor,
          x: x -. thin /. 2.,
          y,
          width: thin,
          height,
        })
      : [],
  ]->Array.flat
}

/** The rectangles of a page, from 1. */
let rectsOf = (page: t, number: int) => rectsIn(page, ~left, ~y=topOf(number), ~width, ~height)

/** What lies under the ink: the desk, and the rectangles of the pages that
 * meet the view, given in pad units. */
type ground = {desk: string, rects: array<rect>}

let groundOf = (page: t, ~pages: int, ~view: Shape.bounds): ground => {
  let first = Math.Int.max(1, pageAt(view.top) - 1)
  let last = Math.Int.min(pages, pageAt(view.bottom) + 1)
  let rects = []
  if page.on && view.right >= left && view.left <= left +. width {
    for number in first to last {
      rectsOf(page, number)->Array.forEach(rect => rects->Array.push(rect))
    }
  }
  {desk: page.desk, rects}
}

/** With a canvas, the canvas is the one page: its lines go from edge to edge (Anna,
 * 2026-12-29). Refused: the pages in the canvas, with an empty frame of a gap around
 * them. */
let groundOn = (page: t, ~width, ~height): ground => {
  desk: page.desk,
  rects: page.on ? rectsIn(page, ~left=0., ~y=0., ~width, ~height) : [],
}
