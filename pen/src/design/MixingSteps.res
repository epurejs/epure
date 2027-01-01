open EpureVitest

// Steps for Mixing.feature. The view is at the top left corner with zoom 1, so screen
// points and pad points are the same.

let points = (text: string) => Fixture.points(text->String.replaceRegExp(/[()]/g, ""))

given("a pad with no finger option", ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let other = ref(pad)
  let asked: ref<option<option<array<string>>>> = ref(None)
  pad.rasters = Some(
    (~x, ~y, ~columns, ~rows, ~only, ~alone as _, ~fresh as _) => {
      asked := Some(only)
      let scale = pad.paper.scale.contents
      Some({Wet.x, y, columns, rows, scale, pixels: Uint8Array.fromLength(columns * rows * scale * scale * 4)})
    },
  )
  let place = (): Tray.spot => {
    let {x, y} = Pad.trayPlace(pad)
    {x, y}
  }
  let taps = cell => {
    let {x, y} = place()
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x, y}
    pad.trays(Down(at, cell))
    pad.trays(Up(at))
  }
  let draws = text => Fixture.draws(pad, points(text))
  step("the pen has the color {string} and the width {number}", (color, width) =>
    pad.sets({...pad.settings, color: `${color}ff`, width})
  )
  step("the pen has the color {string} and the opacity {number}", (color, opacity) =>
    pad.sets({...pad.settings, color: `${color}ff`, opacity})
  )
  step("the pen has the mode {string}", mix => pad.sets({...pad.settings, mix}))
  step("the pen draws through {string}", draws)
  step("the pen drew through {string}", draws)
  step("the pen drew {number} lines more", (count: int) =>
    for index in 1 to count {
      let y = Int.toFloat(100 + 30 * index)->Float.toString
      draws(`(10,${y}) (90,${y})`)
    }
  )
  step("the eraser goes through {string}", text => {
    pad.sets({...pad.settings, tool: "eraser", eraser: 40.})
    draws(text)
    pad.sets({...pad.settings, tool: "ink"})
  })
  let last = () => pad.strokes->Array.at(-1)->Option.getOrThrow
  step("the last line is selected", () => pad.selection = [last().id])
  step("all the lines are selected", () => pad.selection = pad.strokes->Array.map(({id}) => id))
  step("the last line is still selected", () => expect(pad.selection).toEqual([last().id]))
  let chooses = mode => {
    taps(Extra(Blend))
    taps(Mixer(Mix.indexOf(mode)))
  }
  step("the pen taps the mix button and chooses {string}", chooses)
  step("the pen tapped the mix button and chose {string}", chooses)
  step("the pen taps undo", () => taps(Tool(Undo)))
  step("the pen holds the mix button and chooses the pixels", () => Fixture.turnsToPixels(pad))
  step("the pen drags out of the mix button", () => {
    let {x, y} = place()
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x, y}
    pad.trays(Down(at, Extra(Blend)))
    pad.trays(Move({...at, x: x -. 20.}))
  })
  step("the pen holds the mix button", () => {
    let {x, y} = place()
    pad.trays(Down({id: Fixture.pen, kind: Pen, x, y}, Extra(Blend)))
    pad.trays(Held(Fixture.pen))
  })
  step("the pen still draws vector lines", () => expect(Pad.painting(pad)).toBe(false))
  step("the modes are open", () => expect(Tray.mixingOf(pad.tray) != None).toBe(true))
  let modes = (pad: Pad.t) =>
    pad.strokes->Array.map(stroke => (Mix.modes->Array.getUnsafe(Pad.modeOf(stroke))).name)->Array.join(" ")
  step("the modes of the lines are {string}", names => expect(modes(pad)).toBe(names))
  step("the modes of the lines of that pad are {string}", names => expect(modes(other.contents)).toBe(names))
  step("the pen keeps the mode {string}", name => expect(pad.settings.mix).toBe(name))
  step("the mix button shows {string}", sign => expect(Mix.modeOf(Pad.mixShown(pad)).sign).toBe(sign))
  step("the pad has {number} line(s)", (count: int) => expect(pad.strokes->Array.length).toBe(count))
  step("the painter gave the pixels of {number} line", (count: int) =>
    expect(asked.contents->Option.flatMap(only => only)->Option.map(Array.length)).toEqual(Some(count))
  )
  step("the painter gave the pixels of all the lines", () => expect(asked.contents).toEqual(Some(None)))
  step("another pad loads the file of the drawing", async () => {
    let file = await File.encode(pad.strokes, pad.settings)
    let opened = Fixture.pad(Fixture.host())
    opened.loads(File.decode(file))
    other := opened
  })
  step("the file is at most {number} bytes longer than with all the lines in {string}", async (most: int, mix) => {
    let size = async strokes => (await File.encode(strokes, pad.settings))->File.byteCount
    let mixed = await size(pad.strokes)
    let plain = await size(pad.strokes->Array.map(stroke => Pad.mixed(stroke, mix)))
    expect(mixed - plain <= most).toBe(true)
  })
  // The lines at a point, by hand: each lies once over those before it.
  let colorAt = (x, y) =>
    pad.strokes->Array.reduce((Color.ofHex("#000000"), 0.), (under, stroke) => {
      let ribbons = Ribbons.make()
      Ribbons.syncs(ribbons, pad, ~looks=(stroke, ~depth) =>
        Look.make(stroke, ~theme="light", ~tokens=Ink.noTokens, ~settings=pad.settings, ~depth)
      )
      let entry = ribbons.entries->Map.get(stroke)->Option.getOrThrow
      switch Lines.covering(ribbons.lines, (entry.first, entry.count), {x, y}) {
      | None => under
      | Some(_) =>
        Mix.lays(
          Pad.modeOf(stroke),
          ~under,
          ~paint=Color.ofHex(Look.colorOf(stroke, ~theme="light", ~tokens=Ink.noTokens)),
          ~opacity=Look.opacityOf(stroke, ~theme="light"),
        )
      }
    })
  step("the ink at ({number},{number}) covers {number}%", (x, y, share: float) =>
    expect(100. *. Pair.second(colorAt(x, y))).toBeCloseTo(share, ~digits=0)
  )
  step("the color at ({number},{number}) is {string}", (x, y, color) =>
    expect(Color.hex(Pair.first(colorAt(x, y)))).toBe(`${color}ff`)
  )
  step("the color at ({number},{number}) is the {string} of {string} over {string}", (x, y, mode, paint, under) => {
    let made = Mix.target(Mix.indexOf(mode), ~under=Color.ofHex(under), ~paint=Color.ofHex(paint))
    expect(Color.hex(Pair.first(colorAt(x, y)))).toBe(Color.hex(made))
  })
  step("the modes make these colors:", (rows: array<array<string>>) =>
    rows
    ->Array.slice(~start=1, ~end=Array.length(rows))
    ->Array.forEach(row =>
      switch row->Array.map(String.trim) {
      | [mode, paint, under, color] => {
          expect((mode, Mix.known(mode))).toEqual((mode, true))
          let made = Mix.target(Mix.indexOf(mode), ~under=Color.ofHex(under), ~paint=Color.ofHex(paint))
          expect((mode, Color.hex(made))).toEqual((mode, `${color}ff`))
        }
      | _ => expect("a row").toBe("of four cells")
      }
    )
  )
  // The painter keeps its ribbons from one frame to the next.
  let ribbons = Ribbons.make()
  step("the runs are {string}", text => {
    Ribbons.syncs(ribbons, pad, ~looks=(stroke, ~depth) =>
      Look.make(stroke, ~theme="light", ~tokens=Ink.noTokens, ~settings=pad.settings, ~depth)
    )
    let runs = Ribbons.runs(ribbons, pad.strokes, ~boxOf=Pad.widthBox(pad, _))->Array.map(run =>
      switch run {
      | Plain(_) => "over"
      | Mixed({lines}) => `${lines->Array.length->Int.toString} mixed`
      }
    )
    expect(runs->Array.join(", ")).toBe(text)
  })
})
