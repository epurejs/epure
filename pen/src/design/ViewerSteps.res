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
  // A drawing in a box, turned by 30°.
  let angle = Math.Constants.pi /. 6.
  let frame: Ink.bounds = {left: 100., top: 300., right: 300., bottom: 400.}
  let drawing: Viewing.drawing = {
    strokes: [],
    page: None,
    paper: Wet.make(),
    preview: Some({image: Jpeg, width: 2, height: 1, frame, data: Uint8Array.fromLength(4)}),
    angle,
    canvas: None,
  }
  let box: ref<Case.screen> = ref(({width: 1., height: 1.}: Case.screen))
  let filled = ref(false)
  let middle = (): Gesture.spot => {x: box.contents.width /. 2., y: box.contents.height /. 2.}
  let held: ref<Gesture.spot> = ref(({x: 0., y: 0.}: Gesture.spot))
  let opensIn = (width, height, ~fill) => {
    box := {width, height}
    filled := fill
    view := Viewing.shows(drawing, ~window=box.contents, ~fill).view
  }
  step("a drawing with a preview of {number} by {number} opens in a box of {number} by {number}", (_, _, w, h) => opensIn(w, h, ~fill=false))
  step("a drawing with a preview of {number} by {number} opens in a box of {number} by {number}, and fills it", (_, _, w, h) => opensIn(w, h, ~fill=true))
  step("a drawing with a preview of {number} by {number} opened in a box of {number} by {number}, and fills it", (_, _, w, h) => opensIn(w, h, ~fill=true))
  step("the person moved it by ({number},{number}) and zoomed it {number} times", (dx, dy, times) => {
    let {x, y} = middle()
    view := Viewing.moved(view.contents, [{x, y}], [{x: x +. dx, y: y +. dy}])
    view := Viewing.moved(view.contents, [{x: x -. 50., y}, {x: x +. 50., y}], [{x: x -. 50. *. times, y}, {x: x +. 50. *. times, y}])
  })
  step("the box takes the size {number} by {number}", (width, height) => {
    held := Gesture.View.toPad(view.contents, middle())
    let before = box.contents
    box := {width, height}
    view := Viewing.resized(view.contents, Some(frame), ~before, ~after=box.contents, ~fill=filled.contents)
  })
  let inMiddle = (point: Gesture.spot) => {
    let at = Gesture.View.toScreen(view.contents, point)
    expect(at.x).toBeCloseTo(middle().x, ~digits=6)
    expect(at.y).toBeCloseTo(middle().y, ~digits=6)
  }
  step("its zoom is {number}", (zoom: float) => expect(view.contents.zoom).toBeCloseTo(zoom, ~digits=6))
  step("its angle is still {number}°", (degrees: float) =>
    expect(Gesture.View.degrees(view.contents)).toBeCloseTo(degrees, ~digits=6)
  )
  step("the middle of its frame is in the middle of the box", () => inMiddle({x: 200., y: 350.}))
  step("the same point is in the middle of the box", () => inMiddle(held.contents))
  step("the first half of a file is not whole, and the file is", async () => {
    let pad = Pad.make()
    Fixture.draws(pad, Fixture.points("10,10 90,40 200,80"))
    let paper = Wet.make()
    let (tile, index) = Wet.writable(paper, Dict.make(), 30, 40)
    Wet.sets(tile, index, {l: 0.6, c: 0.1, h: 20.}, 0.5)
    let bytes = await File.encode(pad.strokes, pad.settings, ~paper, ~webp=None)
    let count = bytes->File.byteCount
    expect([count / 2, count - 1, count]->Array.map(size => File.isWhole(bytes->File.sliceBytes(0, size)))).toEqual([false, false, true])
  })
  step("the drawing does not glide", () => expect(speed.contents).toEqual(None))
})
