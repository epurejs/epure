// The host example of the surface, as it runs. The croquis shows its text.

let text = {
  let layout = Boxes.lay(
    [{id: "a", width: 100., height: 40.}, {id: "b", width: 200., height: 40.}],
    ~width=300.,
  )
  let strokes = Surface.lift(layout, {id: "s", points: [{x: 20., y: 30.}, {x: 180., y: 30.}]})
  let layout = Boxes.lay(
    [{id: "a", width: 200., height: 40., version: 2}, {id: "b", width: 200., height: 40.}],
    ~width=300.,
  )
  let strokes = Surface.locate(layout, strokes)
  let view: Surface.rect = {x: 0., y: 0., width: 300., height: 80.}
  [
    ...strokes->Array.map(Notation.stroke),
    Notation.drawing(Surface.draw(layout, strokes, ~view)),
  ]->Array.join("\n")
}
