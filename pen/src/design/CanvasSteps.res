open EpureVitest

// Steps for Canvas.feature, with the paint on the CPU. The points in parentheses
// are points of the paper. The pane is 1000 by 800, and the canvas 300 by 400.

module View = Gesture.View

given("a pad with a portrait canvas", ({step}) => {
  let (width, height, w, h) = (1000., 800., 300., 400.)
  let canvas: Pad.size = {width: w, height: h}
  let pad = Host.make(~canvas)
  pad.fits({width, height})
  Pad.measures(pad, ~at={x: 0., y: 0.}, {width, height})
  let draws = text => {
    let points =
      Fixture.points(text->String.replaceRegExp(/[()]/g, ""))->Array.map((point): Ink.point => {
        let {x, y} = View.toScreen(pad.view, {x: point.x, y: point.y})
        {...point, x, y}
      })
    Fixture.draws(pad, points)
  }
  let sets = (settings: Ink.settings) => pad.sets({...settings, pressure: false, gravity: false})
  let amount = (x, y) => Wet.at(pad.paper, {x, y})->Option.mapOr(0., Pair.second)
  step("the pen paints with gouache, {number} wide", width =>
    sets({...pad.settings, paper: "wet", drop: "half", width})
  )
  step("the pen fills with gouache", () => sets({...pad.settings, paper: "wet", drop: "half", tool: "paint"}))
  step("the pen smudges, {number} wide", width => {
    sets({...pad.settings, paper: "wet", drop: "empty", width})
    pad.brush = Some({color: None, load: 0.})
  })
  step("the edge of the canvas at the right is full of paint", () => {
    let kept = Dict.make()
    for y in 100 to 299 {
      for x in 200 to 299 {
        let (tile, index) = Wet.writable(pad.paper, kept, x, y)
        Wet.sets(tile, index, {l: 0.6, c: 0.15, h: 30.}, 1.)
      }
    }
  })
  step("the pen draws on the paper through {string}", draws)
  step("the pen drew on the paper through {string}", draws)
  let taps = cell => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
    pad.trays(Down(at, cell))
    pad.trays(Up(at))
  }
  step("the person takes the step back, and gives it again", () => {
    taps(Tool(Undo))
    expect(amount(299., 200.)).toBe(0.)
    taps(Tool(Redo))
  })
  step("there is paint at ({number},{number})", (x, y) => expect(amount(x, y)).toBeGreaterThan(0.5))
  step("the paint at ({number},{number}) is still full", (x, y) => expect(amount(x, y)).toBeGreaterThan(0.98))
  step("no paint lies out of the canvas", () => {
    let out = ref(0)
    pad.paper.tiles->Dict.valuesToArray->Array.forEach(tile => {
      let side = Wet.wideOf(tile.scale)
      for index in 0 to side * side - 1 {
        let unit = (place, cell) => (Int.toFloat(place * side + cell) +. 0.5) /. Int.toFloat(tile.scale)
        let (x, y) = (unit(tile.column, mod(index, side)), unit(tile.row, index / side))
        if (x < 0. || y < 0. || x > w || y > h) && Wet.amountOf(tile, index) > 0. {
          out := out.contents + 1
        }
      }
    })
    expect(out.contents).toBe(0)
  })
  step("the drawing is empty", () => expect(Check.isEmpty(pad)).toBe(true))
  step("the pad has {number} line", count => expect(pad.strokes->Array.length).toBe(count))

  let isWhole = (pad: Pad.t) => {
    let box = View.boxOn(pad.view, {left: 0., top: 0., right: w, bottom: h})
    expect((box.left >= 0., box.top >= 0., box.right <= pad.pane.width, box.bottom <= pad.pane.height)).toEqual((true, true, true, true))
    expect((box.left +. box.right) /. 2.).toBeCloseTo(pad.pane.width /. 2., ~digits=6)
    expect((box.top +. box.bottom) /. 2.).toBeCloseTo(pad.pane.height /. 2., ~digits=6)
  }
  step("the canvas is whole in the pane, and in its middle", () => isWhole(pad))
  let before = ref(pad.view)
  step("the pane takes the size {number} by {number}", (width, height) => {
    before := pad.view
    Pad.measures(pad, ~at={x: 0., y: 0.}, {width, height})
  })
  step("the person moved the paper by ({number},{number})", (x, y) => pad.view = View.moved(pad.view, {x, y}))
  step("the view did not change", () => expect(pad.view).toEqual(before.contents))

  let region: ref<option<Frame.t>> = ref(None)
  step("the host asks for the region of the preview", async () => region := (await Saving.region(pad)))
  step("the region is the whole canvas, and the pad asks nothing", () => {
    expect(region.contents).toEqual(Some(Box({left: 0., top: 0., right: w, bottom: h})))
    expect(pad.region == None).toBe(true)
  })
  step("the region is {number} by {number}, around the middle of the canvas", (wide, high) =>
    expect(region.contents).toEqual(Some(Box(Zone.sized({x: w /. 2., y: h /. 2.}, wide, high))))
  )
  step("the person turned the paper by {number}°", degrees =>
    pad.view = View.about(pad.view, ~at={x: 500., y: 400.}, ~angle=degrees *. Math.Constants.pi /. 180.)
  )
  step("the drawing is saved at {number}°", (degrees: float) =>
    expect(Pad.savedAngle(pad) *. 180. /. Math.Constants.pi).toBeCloseTo(degrees, ~digits=6)
  )
  let next = ref(pad)
  step("a new pad loads the file of the drawing", async () => {
    let file = await File.encode([], pad.settings, ~canvas=?pad.canvas)
    next := Host.make()
    await Host.load(next.contents, file)
  })
  step("the new pad has a canvas of {number} by {number}, whole in its pane", (width, height) => {
    expect(next.contents.canvas).toEqual(Some({width, height}))
    isWhole(next.contents)
  })
  step("the pad loads a file with no canvas", async () => await Host.load(pad, await File.encode([], pad.settings)))
  step("the pad has no canvas", () => expect(pad.canvas).toEqual(None))
})
