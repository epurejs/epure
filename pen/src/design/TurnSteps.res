open EpureVitest

// Steps for Turn.feature. The two fingers turn around (500,400), 100 px from
// it on each side.

module View = Gesture.View

let radians = degrees => degrees *. Math.Constants.pi /. 180.

/** The files of the pen and of its views that read the corner of a view by hand.
 * `TipGpu` names its window of paint `view`. */
let readers: unit => promise<array<string>> = %raw(`async () => {
  const { readdirSync, readFileSync } = await import("node:fs")
  return ["src/domain", "src/view"].flatMap(dir =>
    readdirSync(dir)
      .filter(name => name.endsWith(".res") && name !== "TipGpu.res")
      .filter(name => /\bview\.(x|y)\b|\{x, y(, zoom)?\}(: Gesture\.view)? = (pad\.)?view\b/.test(
        readFileSync(dir + "/" + name, "utf8").replace(/let homeShows[\s\S]*?\n}/, "")))
  )
}`)

given("a pad on a wide screen", ({step}) => {
  let (width, height) = (1000., 800.)
  let host = Fixture.host()
  let pad = Pad.make(~onSettings=json => host.saved = Some(json))
  pad.fits({width, height})
  pad.pane = {width, height}
  let points = text => Fixture.points(text->String.replaceRegExp(/[()]/g, ""))
  let middle: Gesture.spot = {x: 500., y: 400.}
  let before = ref(pad.view)
  let near = (a: Gesture.spot, b: Gesture.spot) => {
    expect(a.x).toBeCloseTo(b.x, ~digits=4)
    expect(a.y).toBeCloseTo(b.y, ~digits=4)
  }
  let finger = (degrees): Gesture.spot => {
    x: middle.x +. 100. *. Math.cos(radians(degrees)),
    y: middle.y +. 100. *. Math.sin(radians(degrees)),
  }
  let ids = (Fixture.finger(), Fixture.finger())
  let at = (id, {x, y}: Gesture.spot) => Fixture.pointer(~id, ~kind=Touch, ~x, ~y)
  let turns = degrees => {
    before := pad.view
    let (a, b) = ids
    pad.takes(Down(at(a, finger(180.))))
    pad.takes(Down(at(b, finger(0.))))
    for k in 1 to 10 {
      let turn = degrees *. Int.toFloat(k) /. 10.
      pad.takes(Move(at(a, finger(180. +. turn))))
      pad.takes(Move(at(b, finger(turn))))
    }
  }
  let lifts = degrees => {
    let (a, b) = ids
    pad.takes(Up(at(a, finger(180. +. degrees))))
    pad.takes(Up(at(b, finger(degrees))))
  }
  step("{string} is on", _ => pad.sets({...pad.settings, rotate: true}))
  step("the person turns {string} off", _ => {
    before := pad.view
    pad.sets({...pad.settings, rotate: false})
  })
  step("the pad was turned by {number}°", degrees => {
    pad.view = View.about(pad.view, ~at={x: 120., y: 90.}, ~zoom=1.5, ~angle=radians(degrees))
    before := pad.view
  })
  step("two fingers turn by {number}°", turns)
  let widest = ref(0.)
  step("two fingers turn by {number}° in steps of {number}°", (degrees: float, size: float) => {
    before := pad.view
    let (a, b) = ids
    pad.takes(Down(at(a, finger(180.))))
    pad.takes(Down(at(b, finger(0.))))
    for k in 1 to Math.round(degrees /. size)->Float.toInt {
      let was = View.degrees(pad.view)
      let turn = Int.toFloat(k) *. size
      pad.takes(Move(at(a, finger(180. +. turn))))
      pad.takes(Move(at(b, finger(turn))))
      widest := Math.max(widest.contents, Math.abs(View.degrees(pad.view) -. was))
    }
  })
  step("no step turned the pad by more than {number}°", (most: float) =>
    expect(widest.contents).toBeLessThan(most)
  )
  step("two fingers turn by {number}° and lift", degrees => {
    turns(degrees)
    lifts(degrees)
  })
  step("the pad is turned by {number}°", (degrees: float) =>
    expect(View.degrees(pad.view)).toBeCloseTo(degrees, ~digits=6)
  )
  step("the paper stayed under the two fingers", () => {
    near(View.toScreen(pad.view, View.toPad(before.contents, finger(0.))), finger(40.))
    near(View.toScreen(pad.view, View.toPad(before.contents, finger(180.))), finger(220.))
  })
  let kept = () => near(View.toScreen(pad.view, View.toPad(before.contents, middle)), middle)
  step("the paper in the middle of the screen stayed in its place", kept)
  step("{string} is in what the device saves, and not in what it shares", name => {
    let holds = (json: JSON.t) =>
      switch json {
      | Object(fields) => fields->Dict.get(name) != None
      | _ => false
      }
    let saved = host.saved->Option.getOrThrow(~message="nothing is saved")
    expect((holds(Pad.deviceOf(saved)), holds(Pad.sharedOf(saved)))).toEqual((true, false))
  })
  let draws = text => Fixture.draws(pad, points(text))
  step("the pen draws {string}", draws)
  step("the pen drew {string}", draws)
  let line = () => Pad.shown(pad)->Array.at(-1)->Option.getOrThrow(~message="no line")
  step("the line shows at {string}", text => {
    let shown = line().raw->Array.map(Gesture.toScreen(pad.view, _))
    points(text)->Array.forEach(({x, y}) => {
      let far = shown->Array.reduce(infinity, (far, spot) => Math.min(far, Math.hypot(spot.x -. x, spot.y -. y)))
      expect(far < 0.01).toBe(true)
    })
  })
  step("the line goes up the paper", () => {
    let raw = line().raw
    let (a, b) = (raw->Array.getUnsafe(0), raw->Array.at(-1)->Option.getOrThrow)
    expect(b.x).toBeCloseTo(a.x, ~digits=4)
    expect(b.y < a.y).toBe(true)
  })
  step("the eraser goes through {string}", text => {
    pad.sets({...pad.settings, tool: "eraser"})
    draws(text)
  })
  step("the pad has {number} lines", count => expect(pad.strokes->Array.length).toBe(count))
  let loops = (x, y) => {
    let around = Array.fromInitializer(~length=25, (k): Ink.point => {
      let turn = radians(Int.toFloat(k) *. 15.)
      {x: x +. 120. *. Math.cos(turn), y: y -. 120. *. Math.sin(turn), p: 1.}
    })
    // A loop starts to the side: a start up or down scrolls.
    let starts: array<Ink.point> = [{x: x +. 40., y, p: 1.}, {x: x +. 80., y, p: 1.}]
    Fixture.traces(pad, [...starts, ...around])
  }
  step("one finger loops around ({number},{number})", loops)
  step("one finger looped around ({number},{number})", loops)
  step("the line is selected", () => expect(pad.selection).toEqual([line().id]))
  step("the person draws with the left hand", () => pad.sets({...pad.settings, hand: "left"}))
  step("the delete cross stands {number} px out of the bottom {string} corner of the turned frame", (gap, side) => {
    let at = pad.crossAt->Option.getOrThrow(~message="no cross")
    let box = pad.selectionBox->Option.getOrThrow(~message="no selection")
    // Read on the paper, where the frame is straight.
    let cross = Gesture.toPad(pad.view, at.x, at.y)
    let gap = gap /. pad.view.zoom
    let x = side == "left" ? box.left -. gap : box.right +. gap
    expect(Math.hypot(cross.x -. x, cross.y -. (box.bottom +. gap)) < 1e-6).toBe(true)
  })
  let drags = (x0, y0, x1, y1) => {
    before := pad.view
    Fixture.traces(
      pad,
      Array.fromInitializer(~length=11, (k): Ink.point => {
        let k = Int.toFloat(k) /. 10.
        {x: x0 +. (x1 -. x0) *. k, y: y0 +. (y1 -. y0) *. k, p: 1.}
      }),
    )
  }
  step("one finger drags from ({number},{number}) to ({number},{number})", drags)
  step("one finger scrolls from ({number},{number}) to ({number},{number})", drags)
  step("the paper went ({number},{number}) on the screen", (dx, dy) =>
    near(View.toScreen(pad.view, View.toPad(before.contents, middle)), {x: middle.x +. dx, y: middle.y +. dy})
  )
  let leaning = ref(0.)
  step("the pencil leans to {number}° on the screen", degrees => {
    let pointer = {...Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=100., ~y=100.), azimuth: radians(degrees)}
    leaning := Gesture.pointOf(pad.view, pointer).azimuth->Option.getOr(0.) *. 180. /. Math.Constants.pi
  })
  step("it leans to {number}° on the paper", (degrees: float) =>
    expect(leaning.contents).toBeCloseTo(degrees, ~digits=6)
  )
  let opensRegion = () =>
    Region.opens(pad, ~frame=_ => {left: 0., top: 0., right: 200., bottom: 100.}, ~ends=_ => ())
  step("the region of the preview opens", opensRegion)
  step("the region of the preview opened", opensRegion)
  let regionFrame = () => Zone.frameOf((pad.region->Option.getOrThrow(~message="no region is open")).zone.now)
  step("its frame is {number} by {number} around the point ({number},{number}) of the paper", (w, h, x: float, y: float) => {
    let {left, top, right, bottom} = regionFrame()
    expect(right -. left).toBeCloseTo(w, ~digits=6)
    expect(bottom -. top).toBeCloseTo(h, ~digits=6)
    near({x: (left +. right) /. 2., y: (top +. bottom) /. 2.}, {x, y})
  })
  // Each point is in the dark: the region that opened lies elsewhere.
  step("one finger draws a region from ({number},{number}) to ({number},{number})", (x0, y0, x1, y1) => {
    let id = Fixture.finger()
    Region.takes(pad, Down(at(id, {x: x0, y: y0})))
    Region.takes(pad, Move(at(id, {x: x1, y: y1})))
    Region.takes(pad, Up(at(id, {x: x1, y: y1})))
  })
  step("the corner of the preview is at ({number},{number}) on the screen", (x, y) =>
    near(View.toScreen(pad.view, Frame.cornerOf(regionFrame(), ~angle=View.angleOf(pad.view))), {x, y})
  )
  let fileOf = (~preview=?, ~angle) => File.encode(pad.strokes, pad.settings, ~preview?, ~angle)
  let opened: ref<option<Pad.t>> = ref(None)
  step("the drawing is saved and opens again", async () => {
    let bytes = await fileOf(~angle=View.angleOf(pad.view))
    let next = Pad.make()
    next.pane = {width, height}
    next.loads(File.decode(bytes), ~angle=File.angleOf(bytes))
    opened := Some(next)
  })
  step("the opened drawing is turned by {number}°", (degrees: float) =>
    expect(View.degrees((opened.contents->Option.getOrThrow).view)).toBeCloseTo(degrees, ~digits=2)
  )
  step("a drawing that was saved at {number}° is open", async degrees => {
    let bytes = await fileOf(~angle=radians(degrees))
    pad.loads(File.decode(bytes), ~angle=File.angleOf(bytes))
  })
  step("the person takes another color", () => pad.sets({...pad.settings, color: "#a03050"}))
  let file = ref(Uint8Array.fromLength(0))
  step("a drawing was saved at {number}° with a preview of {number} by {number} around the point ({number},{number})", async (
    degrees,
    w,
    h,
    x,
    y,
  ) => {
    let preview: File.preview = {
      image: Jpeg,
      width: 2,
      height: 1,
      frame: Zone.sized({x, y}, w, h),
      data: Uint8Array.fromLength(4),
    }
    file := (await fileOf(~preview, ~angle=radians(degrees)))
  })
  let viewer: ref<option<Pad.t>> = ref(None)
  step("the viewer shows it on a screen of {number} by {number}", async (width, height) =>
    viewer := Some(Viewing.shows(await Viewing.drawingOf(file.contents), ~window={width, height}))
  )
  let viewed = () => (viewer.contents->Option.getOrThrow).view
  step("the viewer is turned by {number}° at zoom {number}", (degrees: float, zoom: float) => {
    expect(View.degrees(viewed())).toBeCloseTo(degrees, ~digits=2)
    expect(viewed().zoom).toBeCloseTo(zoom, ~digits=6)
  })
  step("the point ({number},{number}) of the paper is in the middle of the viewer", (x, y) =>
    near(View.toScreen(viewed(), {x, y}), {x: 200., y: 400.})
  )
  step("the region of the preview closes", () => Region.closes(pad, ~keeps=false))
  step("only `View` reads the corner of a view", async () => expect(await readers()).toEqual([]))
})
