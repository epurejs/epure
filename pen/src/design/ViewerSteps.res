open EpureVitest

// Steps for Viewer.feature: the view after each move of the fingers.

given("a drawing in the viewer", ({step}) => {
  let view: ref<Gesture.view> = ref(Pad.origin)
  let spots = (text: string): array<Gesture.spot> =>
    Fixture.points(text->String.replaceRegExp(/[()]/g, ""))->Array.map((p): Gesture.spot => {x: p.x, y: p.y})
  step("the drawing shows ({number},{number}) at zoom {number}", (x, y, zoom) => {
    let next: Gesture.view = {x, y, zoom}
    // The first time, it sets the view.
    if view.contents == Pad.origin {
      view := next
    }
    expect(view.contents).toEqual(next)
  })
  let goes = (before, after) => view := Viewing.moved(view.contents, spots(before), spots(after))
  step("a finger goes from {string} to {string}", goes)
  step("the fingers go from {string} to {string}", goes)
  step("the drawing is turned by {number}°", (degrees: float) =>
    expect(Gesture.View.degrees(view.contents)).toBeCloseTo(degrees, ~digits=6)
  )
  // The drawing was at (0,0) and zoom 1.
  step("the paper that was at ({number},{number}) is at ({number},{number})", (x, y, sx: float, sy: float) => {
    let at = Gesture.View.toScreen(view.contents, {x, y})
    expect(at.x).toBeCloseTo(sx, ~digits=6)
    expect(at.y).toBeCloseTo(sy, ~digits=6)
  })
  // The speed at the lift.
  let speed: ref<option<Gesture.spot>> = ref(None)
  let flicks = (dx, dy, ms, times, ~more=0., ~late=0., rest) => {
    let slide = ref(Viewing.touches(~t=0.))
    for k in 1 to times {
      let at = (k): Gesture.spot => {x: 100. +. dx *. Int.toFloat(k), y: 100. +. dy *. Int.toFloat(k)}
      slide := Viewing.slides(slide.contents, [at(k - 1)], [at(k)], ~t=ms *. Int.toFloat(k))
    }
    let t = ms *. Int.toFloat(times)
    if late > 0. {
      let last: Gesture.spot = {x: 100. +. dx *. Int.toFloat(times), y: 100. +. dy *. Int.toFloat(times)}
      slide := Viewing.slides(slide.contents, [last], [{...last, x: last.x +. more}], ~t=t +. late)
    }
    speed := slide.contents->Viewing.lifts(~t=t +. late +. rest)->Option.map(Pair.second)
  }
  step("a finger moves {number} px right and {number} px down in each {number} ms, {number} times, and lifts", (dx, dy, ms, times) =>
    flicks(dx, dy, ms, times, 0.)
  )
  step(
    "a finger moves {number} px right and {number} px down in each {number} ms, {number} times, and lifts after a rest of {number} ms",
    (dx, dy, ms, times, rest) => flicks(dx, dy, ms, times, rest),
  )
  step(
    "a finger moves {number} px right and {number} px down in each {number} ms, {number} times, then {number} px right in {number} ms, and lifts",
    (dx, dy, ms, times, more, late) => flicks(dx, dy, ms, times, ~more, ~late, 0.),
  )
  step("the drawing glides about {number} px right and {number} px down", (right: float, down: float) => {
    let start = view.contents
    let rec goes = (view, speed) =>
      switch Viewing.glides(view, speed, ~ms=16.) {
      | (view, Some(speed)) => goes(view, speed)
      | (view, None) => view
      }
    let ends = goes(start, speed.contents->Option.getOrThrow(~message="the drawing does not glide"))
    expect(Math.abs((start.x -. ends.x) *. start.zoom -. right) < 10.).toBe(true)
    expect(Math.abs((start.y -. ends.y) *. start.zoom -. down) < 10.).toBe(true)
  })
  step("the drawing does not glide", () => expect(speed.contents).toEqual(None))
})
