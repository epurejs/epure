// Stage 4: a canvas 2D painter. It renders a drawing and decides nothing:
// the host draws each tile and gives the shape and color of each stroke.

type context

@send external context: (Dom.element, @as("2d") _) => context = "getContext"
@set external setFillStyle: (context, string) => unit = "fillStyle"
@set external setStrokeStyle: (context, string) => unit = "strokeStyle"
@set external setLineWidth: (context, float) => unit = "lineWidth"
@set external setLineCap: (context, string) => unit = "lineCap"
@set external setLineJoin: (context, string) => unit = "lineJoin"
@set external setGlobalAlpha: (context, float) => unit = "globalAlpha"
@set external setFont: (context, string) => unit = "font"
@send
external setTransform: (context, float, float, float, float, float, float) => unit = "setTransform"
@send external setLineDash: (context, array<float>) => unit = "setLineDash"
@send external fillRect: (context, float, float, float, float) => unit = "fillRect"
@send external strokeRect: (context, float, float, float, float) => unit = "strokeRect"
@send external fillText: (context, string, float, float) => unit = "fillText"
@send external beginPath: context => unit = "beginPath"
@send external moveTo: (context, float, float) => unit = "moveTo"
@send external lineTo: (context, float, float) => unit = "lineTo"
@send external stroke: context => unit = "stroke"
@send external fill: context => unit = "fill"
@send external arc: (context, float, float, float, float, float) => unit = "arc"

let paper = "#fbfaf7"

/** A line through plane points. */
let line = (ctx, points: array<Surface.point>, ~color, ~width) => {
  setStrokeStyle(ctx, color)
  setLineWidth(ctx, width)
  setLineCap(ctx, "round")
  setLineJoin(ctx, "round")
  beginPath(ctx)
  points->Array.forEachWithIndex((p, index) =>
    index == 0 ? moveTo(ctx, p.x, p.y) : lineTo(ctx, p.x, p.y)
  )
  stroke(ctx)
}

/** Points the camera: the view in plane units fills the canvas, with `scale`
 pixels for one unit. */
let look = (ctx, ~view: Surface.rect, ~scale) =>
  setTransform(ctx, scale, 0., 0., scale, -.view.x *. scale, -.view.y *. scale)

/** Renders the drawing. An orphan is faded. */
let paint = (
  ctx,
  drawing: Surface.drawing,
  ~view: Surface.rect,
  ~scale,
  ~tile: (context, string, float, float) => unit,
  ~ink: string => option<(array<Surface.point>, string)>,
) => {
  look(ctx, ~view, ~scale)
  drawing->Array.forEach(op =>
    switch op {
    | Paper =>
      setFillStyle(ctx, paper)
      fillRect(ctx, view.x, view.y, view.width, view.height)
    | Tile({item, x, y}) => tile(ctx, item, x, y)
    | Ink({stroke, x, y, stretch, orphan}) =>
      switch ink(stroke) {
      | None => ()
      | Some((points, color)) =>
        setGlobalAlpha(ctx, orphan ? 0.3 : 1.)
        let placed = points->Array.map((p): Surface.point => {x: x +. p.x *. stretch, y: y +. p.y})
        line(ctx, placed, ~color, ~width=1.6)
        setGlobalAlpha(ctx, 1.)
      }
    }
  )
}
