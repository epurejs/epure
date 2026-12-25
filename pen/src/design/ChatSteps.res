open EpureVitest

// Steps for Chat.feature: a chat with a server in memory, which keeps the
// packed bytes of each sample, as the dev server does.

let ipad = (1376., 900.)
let iphone: Case.screen = {width: 390., height: 844.}

given("an empty chat", ({step}) => {
  let pad = Pad.make(~wet=true)
  let (width, height) = ipad
  pad.fits({width, height})
  pad.pane = {width, height}
  let server: array<(Chat.message, Sample.blob)> = []
  let answers = ref(true)
  let make = () =>
    Chat.make({
      lists: async () => server->Array.map(Pair.first),
      keeps: async (~name, ~image, sample) => {
        if !answers.contents {
          JsError.throwWithMessage("no server")
        }
        let id = `sample-${(server->Array.length + 1)->Int.toString}`
        let message: Chat.message = {id, name, image, bytes: 0.}
        server->Array.push((message, await Sample.write(sample)))
        message
      },
      opens: async id =>
        await Sample.read(server->Array.find(((one, _)) => one.id == id)->Option.getOrThrow->Pair.second),
      samples: async () => Sample.of_(pad),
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
  let opened: ref<option<Sample.t>> = ref(None)
  step("a drawing {string} with a line, paint and a picture of ink, sent from the iPad", async (name: string) => {
    chat.draws()
    draws()
    let kept = Dict.make()
    let (tile, index) = Wet.writable(pad.paper, kept, 300, 40)
    Wet.sets(tile, index, {l: 0.61, c: 0.123, h: 211.7}, 0.37)
    let pixels = Uint8Array.fromLength(2 * 2 * 3 * 3 * 4)
    for k in 0 to pixels->TypedArray.length - 1 {
      pixels->Wet.setByte(k, mod(k * 37, 256))
    }
    Wet.soaks(pad.paper, kept, {x: -1, y: -1, columns: 2, rows: 2, scale: 3, pixels})
    Wet.soaks(pad.paper, kept, {x: 300, y: 40, columns: 2, rows: 2, scale: 3, pixels, lays: Dry})
    pad.view = {x: -40., y: 25., zoom: 1.5}
    checks()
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
    | Looking(_, sample) => opened := Some(sample)
    | _ => JsError.throwWithMessage("the drawing is not open")
    }
  })
  let both = () => (sent.contents->Option.getOrThrow, opened.contents->Option.getOrThrow)
  let plain = strokes => JSON.stringifyAny(strokes)
  step("the drawing has the same line", () => {
    let (before, after) = both()
    let shown = Sample.shows(after, ~window=iphone)
    expect(shown.strokes->Array.length).toBe(1)
    expect(plain(after.header.strokes)).toEqual(plain(before.header.strokes))
  })
  step("each cell and each pixel of its tiles is the same", () => {
    let (before, after) = both()
    expect(after.tiles->Array.length).toBe(5)
    let same: (array<Wet.tile>, array<Wet.tile>) => bool = %raw(`(a, b) => a.every((one, k) =>
      one.column === b[k].column && one.row === b[k].row
      && Buffer.compare(Buffer.from(one.cells.buffer), Buffer.from(b[k].cells.buffer)) === 0
      && ["crisp", "dry"].every(name => one[name]?.scale === b[k][name]?.scale
        && (!one[name] || Buffer.compare(one[name].pixels, b[k][name].pixels) === 0)))`)
    expect(same(before.tiles, after.tiles)).toBe(true)
  })
  step("the middle of the iPad's screen is in the middle of the iPhone's", () => {
    let (_, after) = both()
    let middle = (view: Gesture.view, width, height) => (
      Math.round(view.x +. width /. 2. /. view.zoom),
      Math.round(view.y +. height /. 2. /. view.zoom),
    )
    let shown = Sample.shows(after, ~window=iphone)
    expect(middle(shown.view, iphone.width, iphone.height)).toEqual(middle(after.header.view, width, height))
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
})
