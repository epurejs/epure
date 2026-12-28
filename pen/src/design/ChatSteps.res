open EpureVitest

// Steps for Chat.feature: a chat with a server in memory, which keeps the
// pen file and the raw sample of each drawing, as the dev server does. No
// view draws the pad here: the previews hold no picture, only their frame.

let ipad = (1376., 900.)
let iphone: Case.screen = {width: 390., height: 844.}

given("an empty chat", ({step}) => {
  let pad = Pad.make(~wet=true)
  let (width, height) = ipad
  pad.fits({width, height})
  pad.pane = {width, height}
  let server: array<(Chat.message, Sample.blob, File.bytes)> = []
  let answers = ref(true)
  let region: ref<option<Frame.t>> = ref(Some(Frame.Box({left: 100., top: 50., right: 500., bottom: 350.})))
  let preview = (frame: Frame.t): File.preview => {
    image: Jpeg,
    width: 780,
    height: 585,
    frame: switch frame {
    | Box(box) => box
    | _ => JsError.throwWithMessage("the chat gave no region")
    },
    data: Uint8Array.fromArray([1, 2, 3]),
  }
  let make = () =>
    Chat.make({
      lists: async () => server->Array.map(((message, _, _)) => message),
      keeps: async (~name, ~image as _, sample, pen) => {
        if !answers.contents {
          JsError.throwWithMessage("no server")
        }
        let id = `sample-${(server->Array.length + 1)->Int.toString}`
        let message: Chat.message = {id, name, bytes: 0.}
        server->Array.push((message, await Sample.write(sample), pen))
        message
      },
      opens: async id =>
        {
          let (_, _, pen) = server->Array.find(((one, _, _)) => one.id == id)->Option.getOrThrow
          await Chat.drawingOf(pen)
        },
      samples: async () => Sample.of_(pad),
      region: async () => region.contents,
      pens: async frame => {
        await Fixture.readiesWebp()
        await File.encode(pad.strokes, pad.settings, ~page=pad.page, ~paper=pad.paper, ~preview=preview(frame))
      },
      clears: () => pad.clears(),
    })
  let chat = make()
  let draws = () => {
    let at = (x, y) => Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)
    pad.takes(Down(at(100., 100.)))
    pad.takes(Move(at(150., 130.)))
    pad.takes(Up(at(200., 100.)))
  }
  let checks = () => chat.ends(Check.isEmpty(pad) ? None : Some("cGljdHVyZQ=="))
  let hasLine = () => expect(pad.strokes->Array.length).toBe(1)

  step("the server does not answer", () => answers := false)
  step("I tap [+]", () => chat.draws())
  step("I tap [+] and draw a line", () => {
    chat.draws()
    draws()
    hasLine()
  })
  step("I tap the check", checks)
  step("I send the drawing with the name {string}", async (name: string) => await chat.sends(name))
  let boxOf = (text): Ink.bounds =>
    switch Fixture.points(text->String.replaceRegExp(/[()]/g, "")) {
    | [a, b] => {left: a.x, top: a.y, right: b.x, bottom: b.y}
    | _ => JsError.throwWithMessage("a region has two corners")
    }
  step("I go back from the region of the preview", async () => {
    region := None
    await checks()
  })
  step("I tap the check and take the region {string}", async (text: string) => {
    region := Some(Frame.Box(boxOf(text)))
    await checks()
  })
  step("its preview has the region {string}", (text: string) => {
    let (_, _, pen) = server->Array.at(-1)->Option.getOrThrow
    expect((File.previewOf(pen)->Option.getOrThrow).frame).toEqual(boxOf(text))
  })
  step("the chat still shows the pen", () => expect(chat.stage.value).toEqual(Chat.Drawing))
  step("I drop the drawing", () => chat.drops())
  step("I tap the picture of the drawing", () => chat.goesOn())
  let names = () => chat.messages.value->Array.map(message => message.name)
  step("the chat shows one drawing, {string}", (name: string) => expect(names()).toEqual([name]))
  step("the chat shows no drawing", () => expect(names()).toEqual([]))
  let keeps = (count: int) => expect(server->Array.length).toBe(count)
  step("the server keeps {number} sample", keeps)
  step("the server keeps {number} samples", keeps)
  step("the pen has a blank page", () => expect(Check.isEmpty(pad)).toBe(true))
  step("the pen still has the line", hasLine)
  step("the chat asks for no name", () => expect(chat.stage.value).toEqual(Chat.Talking))
  step("the chat says why", () => expect(chat.failed.value).toBe("no server"))

  let sent: ref<option<Sample.t>> = ref(None)
  let opened: ref<option<Chat.drawing>> = ref(None)
  step("a drawing {string} with a line, paint and a picture of ink, sent from the iPad", async (name: string) => {
    chat.draws()
    draws()
    let kept = Dict.make()
    let (tile, index) = Wet.writable(pad.paper, kept, 300, 40)
    Wet.sets(tile, index, {l: 0.61, c: 0.123, h: 211.7}, 0.37)
    let pixels = Uint8Array.fromLength(2 * 2 * 3 * 3 * 4)
    for k in 0 to pixels->TypedArray.length - 1 {
      // No color goes over its alpha.
      let alpha = mod((k / 4 + 1) * 71, 256)
      pixels->Wet.setByte(k, mod(k, 4) == 3 ? alpha : mod(k * 37, alpha + 1))
    }
    Wet.soaks(pad.paper, kept, {x: -1, y: -1, columns: 2, rows: 2, scale: 3, pixels})
    Wet.soaks(pad.paper, kept, {x: 300, y: 40, columns: 2, rows: 2, scale: 3, pixels, lays: Dry})
    await checks()
    // The send clears the pad: the test keeps the tiles.
    let sample = Sample.of_(pad)
    sent := Some({...sample, tiles: sample.tiles->Array.map(Wet.copy)})
    await chat.sends(name)
    keeps(1)
  })
  step("I open the chat on the iPhone and tap {string}", async (name: string) => {
    let other = make()
    await other.reads()
    await other.looks(other.messages.value->Array.find(message => message.name == name)->Option.getOrThrow)
    switch other.stage.value {
    | Looking(_, drawing) => opened := Some(drawing)
    | _ => JsError.throwWithMessage("the drawing is not open")
    }
  })
  let both = () => (sent.contents->Option.getOrThrow, opened.contents->Option.getOrThrow)
  step("the drawing has the same line", () => {
    let (before, after) = both()
    let shown = Chat.shows(after, ~window=iphone)
    expect(shown.strokes->Array.length).toBe(1)
    let ends = (strokes: array<Pad.stroke>) =>
      strokes->Array.map(stroke =>
        stroke.line->Option.map(File.onQuarters)->Option.map(Ink.lineBox)
      )
    expect(ends(after.strokes)).toEqual(ends(before.header.strokes))
  })
  step("no byte of its paint moved by more than {number}", (loss: int) => {
    let (before, after) = both()
    let tiles = after.paper.tiles->Dict.valuesToArray
    expect(tiles->Array.length > 0).toBe(true)
    expect(Fixture.farthest(before.tiles, tiles) <= loss).toBe(true)
  })
  step("each cell and each pixel of its raw sample is the same", async () => {
    let before = sent.contents->Option.getOrThrow
    let (_, raw, _) = server->Array.at(-1)->Option.getOrThrow
    let after = await Sample.read(raw)
    expect(after.tiles->Array.length).toBe(5)
    let same: (array<Wet.tile>, array<Wet.tile>) => bool = %raw(`(a, b) => a.every((one, k) =>
      one.column === b[k].column && one.row === b[k].row
      && Buffer.compare(Buffer.from(one.cells.buffer), Buffer.from(b[k].cells.buffer)) === 0
      && ["crisp", "dry"].every(name => one[name]?.scale === b[k][name]?.scale
        && (!one[name] || Buffer.compare(one[name].pixels, b[k][name].pixels) === 0)))`)
    expect(same(before.tiles, after.tiles)).toBe(true)
  })
  step("the frame of the preview fills the iPhone's screen, in the middle", () => {
    let (_, after) = both()
    let {frame} = after.preview->Option.getOrThrow
    let {view} = Chat.shows(after, ~window=iphone)
    // The frame is wider than the screen is: its width decides.
    expect(view.zoom).toBeCloseTo(iphone.width /. (frame.right -. frame.left), ~digits=5)
    expect(view.x).toBeCloseTo(frame.left, ~digits=5)
    expect(view.y +. iphone.height /. 2. /. view.zoom).toBeCloseTo((frame.top +. frame.bottom) /. 2., ~digits=5)
  })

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
  let goes = (before, after) => view := Chat.moved(view.contents, spots(before), spots(after))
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
    let slide = ref(Chat.touches(~t=0.))
    for k in 1 to times {
      let at = (k): Gesture.spot => {x: 100. +. dx *. Int.toFloat(k), y: 100. +. dy *. Int.toFloat(k)}
      slide := Chat.slides(slide.contents, [at(k - 1)], [at(k)], ~t=ms *. Int.toFloat(k))
    }
    let t = ms *. Int.toFloat(times)
    if late > 0. {
      let last: Gesture.spot = {x: 100. +. dx *. Int.toFloat(times), y: 100. +. dy *. Int.toFloat(times)}
      slide := Chat.slides(slide.contents, [last], [{...last, x: last.x +. more}], ~t=t +. late)
    }
    speed := slide.contents->Chat.lifts(~t=t +. late +. rest)->Option.map(Pair.second)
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
      switch Chat.glides(view, speed, ~ms=16.) {
      | (view, Some(speed)) => goes(view, speed)
      | (view, None) => view
      }
    let ends = goes(start, speed.contents->Option.getOrThrow(~message="the drawing does not glide"))
    expect(Math.abs((start.x -. ends.x) *. start.zoom -. right) < 10.).toBe(true)
    expect(Math.abs((start.y -. ends.y) *. start.zoom -. down) < 10.).toBe(true)
  })
  step("the drawing does not glide", () => expect(speed.contents).toEqual(None))
  // An engine that only counts the tiles it takes.
  let counted: (unit => unit) => Wet.engine = %raw(`(writes) => ({ makes: () => ({ held: {} }), writes })`)
  let sent = ref(0)
  let shown = ref(0)
  step("the drawing shows for {number} frames", frames => {
    let (_, after) = both()
    let pad = Chat.shows(after, ~window=iphone)
    let engine = counted(() => sent := sent.contents + 1)
    let tiles = pad.paper.tiles->Dict.valuesToArray
    shown := tiles->Array.length
    for _ in 1 to frames {
      pad.paper.tiles->Dict.valuesToArray->Array.forEach(tile => Wet.gpuOf(engine, tile)->ignore)
    }
  })
  step("each of its tiles went to the GPU once", () => {
    expect(shown.contents > 0).toBe(true)
    expect(sent.contents).toBe(shown.contents)
  })
})
