open EpureVitest

// Steps for View.feature.

given("a pane on the plane", ({step}) => {
  let first: ref<View.t> = ref(({x: 0., y: 0., zoom: 1.}: View.t))
  let view = ref(first.contents)
  step("a view at ({number},{number}), zoom {number} and {number}°", (x, y, zoom, degrees) => {
    first := {x, y, zoom, angle: degrees *. Math.Constants.pi /. 180.}
    view := first.contents
  })
  let near = (a: Shape.spot, b: Shape.spot) => {
    expect(a.x).toBeCloseTo(b.x, ~digits=6)
    expect(a.y).toBeCloseTo(b.y, ~digits=6)
  }
  step("the plane point ({number},{number}) is at ({number},{number}) on the pane", (x, y, sx, sy) =>
    near(View.toScreen(view.contents, {x, y}), {x: sx, y: sy})
  )
  step("the pane point ({number},{number}) is at ({number},{number}) on the plane", (sx, sy, x, y) =>
    near(View.toPad(view.contents, {x: sx, y: sy}), {x, y})
  )
  step("each point of the pane comes back to its place", () =>
    [(0., 0.), (390., 0.), (12.5, 844.), (200., 300.)]->Array.forEach(((x, y)) =>
      near(View.toScreen(view.contents, View.toPad(view.contents, {x, y})), {x, y})
    )
  )
  step("the view goes to zoom {number} and {number}° around ({number},{number})", (zoom, degrees, x, y) =>
    view := View.about(view.contents, ~at={x, y}, ~zoom, ~angle=degrees *. Math.Constants.pi /. 180.)
  )
  step("the plane goes ({number},{number}) on the screen", (x, y) => view := View.moved(view.contents, {x, y}))
  step("the point that was at ({number},{number}) is still there", (x, y) =>
    near(View.toScreen(view.contents, View.toPad(first.contents, {x, y})), {x, y})
  )
  step("the point that was at ({number},{number}) is at ({number},{number})", (x, y, sx, sy) =>
    near(View.toScreen(view.contents, View.toPad(first.contents, {x, y})), {x: sx, y: sy})
  )
  step("a pane of {number} by {number} sees a box {number} wide and {number} high", (width, height, wide: float, high: float) => {
    let {left, top, right, bottom} = View.seen(view.contents, ~width, ~height)
    expect(right -. left).toBeCloseTo(wide, ~digits=2)
    expect(bottom -. top).toBeCloseTo(high, ~digits=2)
  })
  // `pixelOf` of the shader, with the numbers that a program gets.
  step("the shader puts the plane point ({number},{number}) where the module does", (x, y) => {
    let frame = Placed.frameOf(view.contents, ~ratio=1.)
    let (cos, sin) = Placed.turnOf(frame.angle)
    let (dx, dy) = (x -. frame.x, y -. frame.y)
    near(
      {x: (dx +. cos *. dx -. sin *. dy) *. frame.k, y: (dy +. cos *. dy +. sin *. dx) *. frame.k},
      View.toScreen(view.contents, {x, y}),
    )
  })
})
