open EpureVitest

// Steps for Carve.feature. The ink is a grid of places: inside a circle of a path, or not.

given("a line and an eraser", ({step}) => {
  let before: ref<Carve.path> = ref([])
  let bands: ref<array<Carve.band>> = ref([])
  let numbers = text => text->String.split(" ")->Array.filterMap(word => Float.fromString(word))
  let spot = (x, y): Carve.spot => {x, y, r: 0.}
  let parts = () => Carve.parts(before.contents, bands.contents)
  let shown = () => parts()->Option.getOr([before.contents])
  let touches = () => bands.contents->Array.some(band => Carve.touches(before.contents, band))
  // How deep a place lies in the ink of a path: under 0, out of it.
  let deep = (path: Carve.path, x, y) =>
    Carve.ways(path)->Array.reduce(-.infinity, (most, (p, q)) => {
      let count = q.bend == None ? 1 : 40
      Array.fromInitializer(~length=count, k => (
        Carve.onWay(p, q, q.bend, Int.toFloat(k) /. Int.toFloat(count)),
        Carve.onWay(p, q, q.bend, Int.toFloat(k + 1) /. Int.toFloat(count)),
      ))->Array.reduce(most, (most, (a, b)) => {
        let on = Carve.between(a, b, Carve.placeOn(x, y, a, b))
        Math.max(most, on.r -. Math.hypot(x -. on.x, y -. on.y))
      })
    })
  step("the line goes through {string} with the radii {string}", (text, radii) => {
    let radii = numbers(radii)
    before :=
      Fixture.points(text)->Array.mapWithIndex(({x, y}, index): Carve.spot => {x, y, r: radii->Array.getUnsafe(index)})
  })
  // A cubic from one place to another, with its two controls.
  step("the line is a curve through {string} with the radii {string}", (text, radii) => {
    let radii = numbers(radii)
    switch Fixture.points(text) {
    | [a, c1, c2, b] =>
      before := [
        {x: a.x, y: a.y, r: radii->Array.getUnsafe(0)},
        {x: b.x, y: b.y, r: radii->Array.getUnsafe(1), bend: {ax: c1.x, ay: c1.y, bx: c2.x, by: c2.y}},
      ]
    | _ => JsError.throwWithMessage("a curve has four places")
    }
  })
  // Each curve that stays is a part of the first one: its places, its widths and its middle.
  step("the curves that stay lie on the first curve, with its widths", () => {
    let (a, b) = (before.contents->Array.getUnsafe(0), before.contents->Array.getUnsafe(1))
    let bent = ref(0)
    shown()->Array.forEach(path =>
      path->Array.forEachWithIndex((q, index) =>
        if q.bend != None {
          bent := bent.contents + 1
          let p = path->Array.getUnsafe(index - 1)
          [0., 0.3, 0.5, 0.8, 1.]->Array.forEach(k => {
            let one = Carve.onWay(p, q, q.bend, k)
            let nearest = Array.fromInitializer(~length=20001, n => Carve.onWay(a, b, b.bend, Int.toFloat(n) /. 20000.))
            ->Array.reduce((infinity, a), ((least, best), on) => {
              let gap = Carve.far(on, one)
              gap < least ? (gap, on) : (least, best)
            })
            let (gap, on) = nearest
            expect(gap).toBeLessThan(0.01)
            expect(Math.abs(on.r -. one.r)).toBeLessThan(0.001)
          })
        }
      )
    )
    expect(bent.contents).toBe(2)
  })
  step("the eraser of radius {number} goes from ({number},{number}) to ({number},{number})", (radius, x0, y0, x1, y1) =>
    bands := [{from: spot(x0, y0), to: spot(x1, y1), radius}]
  )
  step("the eraser of radius {number} rubs from ({number},{number}) to ({number},{number}), up and down each {number} units", (
    radius,
    x0: float,
    y0,
    x1,
    y1,
    each,
  ) =>
    bands :=
      Array.fromInitializer(~length=Math.floor((x1 -. x0) /. each)->Float.toInt + 1, k => {
        let x = x0 +. Int.toFloat(k) *. each
        ({from: spot(x, y0), to: spot(x, y1), radius}: Carve.band)
      })
  )
  step("the line has {number} part(s)", (count: int) => expect(shown()->Array.length).toBe(count))
  step("the line holds together", () => expect(parts()).toEqual(None))
  step("the eraser touches the ink", () => expect(touches()).toBe(true))
  step("the eraser touches no ink", () => expect(touches()).toBe(false))
  step("a part goes through ({number},{number}) and ends at ({number},{number})", (x, y, u, v) =>
    expect(
      shown()->Array.some(path => {
        let ends = [path->Array.get(0), path->Array.at(-1)]
        path->Array.some(one => one.x == x && one.y == y) &&
          ends->Array.some(end => end->Option.mapOr(false, one => one.x == u && one.y == v))
      }),
    ).toBe(true)
  )
  step("the ink that shows is the same", () => {
    let paths = shown()
    let wrong = ref(0)
    for row in -30 to 30 {
      for column in -30 to 260 {
        let (x, y) = (Int.toFloat(column), Int.toFloat(row))
        let hidden = bands.contents->Array.some(({from, to, radius}) => Carve.away(x, y, from, to) < radius)
        if !hidden {
          let was = deep(before.contents, x, y)
          let is = paths->Array.reduce(-.infinity, (most, path) => Math.max(most, deep(path, x, y)))
          // Nearer the edge than this, the steps of this measure count.
          if Math.abs(was) > 0.02 && (was > 0.) != (is > 0.) {
            wrong := wrong.contents + 1
          }
        }
      }
    }
    expect(wrong.contents).toBe(0)
  })
})
