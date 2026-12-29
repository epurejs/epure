open EpureVitest

// Steps for Pen.feature, with no view: the pane of a pad is 1000 by 800. The file was
// saved at 40°.

given("a file with a line, a spot of paint and red paper", ({step}) => {
  let angle = 40. *. Math.Constants.pi /. 180.
  let red = "#aa3322ff"
  let made = Host.make()
  Fixture.draws(made, Fixture.points("210,300 290,340"))
  let paper = Wet.make()
  let (tile, index) = Wet.writable(paper, Dict.make(), 250, 330)
  Wet.sets(tile, index, {l: 0.6, c: 0.1, h: 20.}, 0.5)
  let size = ref((200., 100.))
  let middle: Gesture.spot = {x: 250., y: 330.}
  let fileOf = () => {
    let (w, h) = size.contents
    let frame = Zone.sized(middle, w, h)
    File.encode(
      made.strokes,
      made.settings,
      ~page={...Pages.defaults, on: true, color: red},
      ~paper,
      ~webp=None,
      ~preview={image: Jpeg, width: 2, height: 1, frame, data: Uint8Array.fromLength(4)},
      ~angle,
    )
  }
  let pad = ref(Host.make())
  let loads = async () => {
    pad := Host.make()
    await Host.load(pad.contents, await fileOf())
  }
  step("the preview shows {number} by {number} units", (w, h) => size := (w, h))
  step("a new pad loads the file", loads)
  step("a pad that loaded the file", loads)
  step("the pad has the line, the paint and the red paper", () => {
    let {strokes, page} = pad.contents
    expect((strokes->Array.length, page.on, page.color)).toEqual((1, true, red))
    expect(Wet.at(pad.contents.paper, {x: 250., y: 330.})->Option.isSome).toBe(true)
  })
  step("the pad is turned by {number}°", (degrees: float) =>
    expect(Gesture.View.degrees(pad.contents.view)).toBeCloseTo(degrees, ~digits=2)
  )
  step("the preview's part of the drawing is in the middle of the pad", () => {
    let at = Gesture.View.toScreen(pad.contents.view, middle)
    expect(at.x).toBeCloseTo(500., ~digits=4)
    expect(at.y).toBeCloseTo(400., ~digits=4)
  })
  step("the zoom is the one of a new pad", () => expect(pad.contents.view.zoom).toBe(Host.make().view.zoom))
  step("the zoom is {number}", (zoom: float) => expect(pad.contents.view.zoom).toBeCloseTo(zoom, ~digits=6))
  step("the person takes back a step", () => {
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
    pad.contents.trays(Down(at, Tool(Undo)))
    pad.contents.trays(Up(at))
  })
  let failed = ref(false)
  step("it loads {number} bytes that are no file", async count =>
    try await Host.load(pad.contents, Uint8Array.fromLength(count)) catch {
    | _ => failed := true
    }
  )
  step("it says that it cannot", () => expect(failed.contents).toBe(true))
  step("the host clears the pad", () => Host.clear(pad.contents))
  step("the pad is empty", () => expect(Check.isEmpty(pad.contents)).toBe(true))
  let file = ref(Some(Uint8Array.fromLength(0)))
  step("the host saves a new pad", async () => file := (await Host.save(Host.make())))
  step("there is no file", () => expect(file.contents).toEqual(None))
})
