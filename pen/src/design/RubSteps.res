open EpureVitest

// Steps for Rub.feature. The line goes from (50,100) to (350,100), and the pen presses hard at
// each 40 units.

given("a pad with a bumpy line, drawn with the pressure", ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let time = ref(0.)
  let draws = (points: array<(float, float, float)>) => {
    let pointer = ((x, y, pressure)): Gesture.pointer => {
      time := time.contents +. 8.
      {...Fixture.pointer(~id=1, ~kind=Pen, ~x, ~y, ~pressure), t: time.contents}
    }
    points->Array.forEachWithIndex((point, index) => pad.takes(index == 0 ? Down(pointer(point)) : Move(pointer(point))))
    points->Array.at(-1)->Option.forEach(((x, y, _)) => pad.takes(Up(pointer((x, y, 0.)))))
  }
  let along = (x0, x1, y) =>
    Array.fromInitializer(~length=61, k => (x0 +. (x1 -. x0) *. Int.toFloat(k) /. 60., y, 0.3))
  pad.sets({...pad.settings, tool: "ink", paper: "strokes", brushOn: false, pressure: true, gravity: false, width: 8.})
  let normal = pad.settings.normal
  draws(
    Array.fromInitializer(~length=151, k => {
      let x = 50. +. 2. *. Int.toFloat(k)
      (x, 100. +. 6. *. Math.sin(x /. 30.), mod(k, 20) < 5 ? 2. *. normal : 0.7 *. normal)
    }),
  )
  let line = () => pad.strokes->Array.get(0)->Option.getOrThrow
  let first = line()
  let rubs = (width, points) => {
    pad.sets({...pad.settings, tool: "eraser", eraser: width})
    draws(points)
  }
  let cutsOf = (stroke: Pad.stroke) => stroke.cuts->Option.getOr([])
  let other = ref(None)
  let was: ref<array<Ink.cut>> = ref([])

  step("the eraser goes along the top edge of the line", () => {
    rubs(6., along(60., 340., 90.))
    was := cutsOf(line())
  })
  step("a wide eraser goes across the line", () =>
    rubs(40., Array.fromInitializer(~length=30, k => (200., 60. +. 3. *. Int.toFloat(k), 0.3)))
  )
  step("a wide eraser goes along the line", () => rubs(60., along(40., 360., 100.)))
  step("the pad has {number} line(s)", (count: int) => expect(pad.strokes->Array.length).toBe(count))
  step("the line has its first points, curves and pressure", () => {
    let {raw, ?line, ?pressure} = line()
    expect((raw, line, pressure)).toEqual((first.raw, first.line, first.pressure))
  })
  step("the line has cuts", () => expect(cutsOf(line()) != []).toBe(true))
  step("the line has no cuts", () => expect(cutsOf(line())).toEqual([]))
  step("the line has less than {number} cuts", (most: float) =>
    expect(Int.toFloat(cutsOf(line())->Array.length)).toBeLessThan(most)
  )
  step("the person undoes", () => Fixture.undo(pad))
  step("the pdf clips the line", () =>
    expect(
      Export.pdf(pad.strokes, ~settings=pad.settings, ~themeOf=stroke => Pad.inkTheme(pad, stroke), ~page=pad.page)
      ->Option.mapOr(false, text => text->String.includes(" W* n")),
    ).toBe(true)
  )
  step("another pad loads the file", async () =>
    other := File.decode(await File.encode(pad.strokes, pad.settings))->Array.get(0)
  )
  step("its line has as many cuts, at the same places", () => {
    let cuts = other.contents->Option.mapOr([], cutsOf)
    expect(cuts->Array.length).toBe(was.contents->Array.length)
    cuts->Array.forEachWithIndex((cut, index) => {
      let one = was.contents->Array.getUnsafe(index)
      // The file keeps quarters of a unit.
      expect(Ink.distance(cut.a, one.a)).toBeLessThan(0.2)
      expect(Ink.distance(cut.b, one.b)).toBeLessThan(0.2)
      expect(cut.width).toBe(one.width)
    })
  })
  step("the selected line moves by ({number},{number})", (x, y) => {
    let moved = Pad.movedTo(line(), {x, y, stretch: 1.})
    other := Some(moved)
  })
  step("its cuts moved by ({number},{number})", (x, y) =>
    expect(other.contents->Option.mapOr([], cutsOf)).toEqual(
      was.contents->Array.map((cut): Ink.cut => {
        ...cut,
        a: {...cut.a, x: cut.a.x +. x, y: cut.a.y +. y},
        b: {...cut.b, x: cut.b.x +. x, y: cut.b.y +. y},
      }),
    )
  )
  step("no line is where the eraser went", () => {
    expect(Pad.strokeAt(pad, {x: 200., y: 102.})).toEqual(None)
    expect(Pad.strokeAt(pad, {x: 100., y: 100.}) != None).toBe(true)
  })
  step("the svg masks the line", () =>
    expect(
      Export.svg(pad.strokes, ~settings=pad.settings, ~theme="light", ~background="#ffffffff")->Option.mapOr(
        false,
        text => text->String.includes("<mask") && text->String.includes("mask=\"url(#cuts-0)\""),
      ),
    ).toBe(true)
  )
})
