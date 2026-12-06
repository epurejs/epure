// The text forms of the surface page: `item`, `stroke` and the drawing.

open Model

let number = v => Float.toString(Math.round(v *. 100.) /. 100.)

/** A share of a room: more digits than a pixel. */
let share = v => Float.toString(Math.round(v *. 1000.) /. 1000.)

/** An edge: `key+share`, or `key-share` before its stop. */
let edge = (edge: edge) =>
  `${edge.stop}${edge.share < 0. ? "-" : "+"}${share(Math.abs(edge.share))}`

let point = (p: point) => `${number(p.x)},${number(p.y)}`

/** One `item id x y width height` line for each item, then
 `map key,x key,x …` if it has a map. */
let layout = (layout: layout) =>
  layout
  ->Array.map(({id, rect, ?map}) => {
    let stops = switch map {
    | Some(stops) => ` map ${stops->Array.map(s => `${s.key},${number(s.x)}`)->Array.join(" ")}`
    | None => ""
    }
    `item ${id} ${number(rect.x)} ${number(rect.y)} ${number(rect.width)} ${number(
        rect.height,
      )}${stops}`
  })
  ->Array.join("\n")

/** `stroke id item left right center c points`, with each edge as `key+share`;
 `stroke id item at edge points` for a held stroke, with `stretch k` when it
 is not 1; or `stroke id free points`. Then `cut` for a stroke from a cut. */
let stroke = (stroke: stroke) => {
  let anchor = switch stroke.anchor {
  | Free => "free"
  | Item({item, left, right, center}) =>
    `${item} ${edge(left)} ${edge(right)} center ${edge(center)}`
  | Held({item, at, stretch}) =>
    `${item} at ${edge(at)}${stretch == 1. ? "" : ` stretch ${share(stretch)}`}`
  }
  let points = stroke.points->Array.map(point)->Array.join(" ")
  `stroke ${stroke.id} ${anchor} ${points}${stroke.cut ? " cut" : ""}`
}

/** One line for each draw operation, in order. */
let drawing = (drawing: drawing) =>
  drawing
  ->Array.map(op =>
    switch op {
    | Paper => "paper"
    | Tile({item, version, x, y}) =>
      `tile ${item} ${Int.toString(version)} ${number(x)} ${number(y)}`
    | Ink({stroke, x, y, stretch, orphan}) =>
      `ink ${stroke} ${number(x)} ${number(y)} ${share(stretch)}${orphan ? " orphan" : ""}`
    }
  )
  ->Array.join("\n")
