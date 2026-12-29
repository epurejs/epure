open EpureVitest

// Steps for File.feature. WebP is the real codec, as the chat uses it.

// One patch for all: a new one copies the whole tile for each cell.
let kept = Dict.make()
let cell = (paper, x, y, color: Color.t, amount) => {
  let (tile, index) = Wet.writable(paper, kept, x, y)
  Wet.sets(tile, index, color, amount)
}

let fetched: string => promise<(string, File.bytes)> = %raw(`async url => {
  const blob = await (await fetch(url)).blob()
  return [blob.type, new Uint8Array(await blob.arrayBuffer())]
}`)

given("a drawing from an iPad, with a stroke, paint, lines turned into pixels and pencil lines", ({step}) => {
  let pad = Pad.make(~scale=2)
  pad.fits({width: 1000., height: 800.})
  let at = (x, y) => Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y)
  pad.takes(Down(at(100., 100.)))
  pad.takes(Move(at(150., 130.)))
  pad.takes(Up(at(200., 100.)))

  // The paint: strong colors, a dark gradient, and thin amounts.
  let paper = pad.paper
  for y in 0 to 39 {
    for x in 0 to 79 {
      let color: Color.t = {
        l: 0.1 +. Int.toFloat(y) /. 50.,
        c: Int.toFloat(mod(x, 9)) *. 0.03,
        h: Int.toFloat(x * 9 / 2),
      }
      cell(paper, 120 + x, 120 + y, color, Int.toFloat(1 + mod(x * 7 + y, 100)) /. 100.)
    }
  }
  // Each pixel holds no more color than alpha, as the painter gives them.
  let picture = (columns, rows, scale) => {
    let pixels = Uint8Array.fromLength(columns * rows * scale * scale * 4)
    for pixel in 0 to columns * rows * scale * scale - 1 {
      let alpha = mod(pixel * 53, 256)
      pixels->Wet.setByte(4 * pixel + 3, alpha)
      for k in 0 to 2 {
        pixels->Wet.setByte(4 * pixel + k, mod(pixel * (29 + k * 14), alpha + 1))
      }
    }
    pixels
  }
  Wet.soaks(paper, Dict.make(), {x: 600, y: 40, columns: 20, rows: 10, scale: 2, pixels: picture(20, 10, 2)})
  Wet.soaks(paper, Dict.make(), {x: 70, y: 70, columns: 12, rows: 12, scale: 2, pixels: picture(12, 12, 2), lays: Dry})
  let before = paper.tiles->Dict.valuesToArray->Array.map(Wet.copy)

  let file = ref(Uint8Array.fromLength(0))
  let opened = ref(Wet.make())
  let coded = ref(0)
  let webp = async (bytes, side) => {
    coded := coded.contents + 1
    await Webp.encode(bytes, side)
  }
  let preview: File.preview = {
    image: Jpeg,
    width: 780,
    height: 585,
    frame: {left: -20.25, top: 10., right: 380.5, bottom: 310.75},
    data: Uint8Array.fromArray(Array.fromInitializer(~length=3000, index => mod(index * 7, 256))),
  }
  let saves = async (~from=paper, ~loss=1, ~preview=?) => {
    await Fixture.readiesWebp()
    coded := 0
    file := (await File.encode(pad.strokes, pad.settings, ~paper=from, ~loss, ~webp=Some(webp), ~preview?))
  }
  let opens = async () => opened := (await File.paperOf(file.contents))
  let after = () => opened.contents.tiles->Dict.valuesToArray
  let tileCount = () => File.table(file.contents).tiles->Array.length

  step("a drawing with a stroke, and tiles with no paint", () => {
    Wet.clears(paper)
    paper.tiles->Dict.set("0,0", Wet.tileMade(0, 0, ~scale=2))
    let blank = Wet.tileMade(1, 0, ~scale=2)
    blank.dry = Some({pixels: Uint8Array.fromLength(Wet.countOf(2))})
    paper.tiles->Dict.set("1,0", blank)
  })
  step("I save it with a loss of {number}", async loss => await saves(~loss))
  step("I save it with a loss of {number} and open the file", async loss => {
    await saves(~loss)
    await opens()
  })
  step("I save it with no WebP and open the file", async () => {
    file := (await File.encode(pad.strokes, pad.settings, ~paper, ~webp=None))
    opened := (await File.paperOf(file.contents))
  })
  step("I save it with no option", async () => {
    await Fixture.readiesWebp()
    file := (await File.encode(pad.strokes, pad.settings, ~paper))
  })
  step("the paint is in WebP", () => {
    let layers = File.table(file.contents).tiles->Array.flatMap(tile => tile.layers)
    // Two values in one byte are no picture.
    let pictures = layers->Array.filter(layer => layer.kind != File.kindCode(Halves))
    expect(pictures->Array.length > 0).toBe(true)
    expect(pictures->Array.every(layer => layer.coding == 2)).toBe(true)
  })
  step("no byte of the pencil lines moved", () =>
    expect(Fixture.farthest(before, after(), ~kinds=[Dry])).toBe(0)
  )
  step("no byte of the paint moved by more than {number}", (loss: int) =>
    expect(Fixture.farthest(before, after()) <= loss).toBe(true)
  )
  step("the cells are the same to the precision of the GPU", () => {
    let tile = opened.contents.tiles->Dict.getUnsafe("0,0")
    let first = paper.tiles->Dict.getUnsafe("0,0")
    let far = ref(0.)
    for index in 0 to Wet.countOf(2) - 1 {
      let was = first.cells->Wet.float(index)
      far := Math.max(far.contents, Math.abs(tile.cells->Wet.float(index) -. was) /. Math.max(1e-4, was))
    }
    // A half float keeps 11 bits.
    expect(far.contents <= 1. /. 2048.).toBe(true)
  })
  step("the file gives the stroke", () => expect(File.decode(file.contents)->Array.length).toBe(1))

  step("I save again what I opened", async () => {
    let first = file.contents
    await saves(~from=opened.contents)
    expect(coded.contents > 0).toBe(true)
    opened := (await File.paperOf(first))
  })
  step("the two files have the same paint", async () => {
    let first = after()
    await opens()
    expect(Fixture.farthest(first, after())).toBe(0)
  })
  step("a line turned into pixels keeps the color of each pixel", () => {
    let was = Wet.at(paper, {x: 605.25, y: 44.75})->Option.getOrThrow
    let now = Wet.at(opened.contents, {x: 605.25, y: 44.75})->Option.getOrThrow
    expect(Pair.second(now)).toBeCloseTo(Pair.second(was), ~digits=1)
    expect(Pair.first(now).l).toBeCloseTo(Pair.first(was).l, ~digits=1)
  })
  // A tile of a pen before 2026-12-29: a cell for a unit, and a picture of 2 by 2
  // pixels in the cells that no brush touched.
  let old = ref(Wet.tileMade(0, 0))
  step("a tile with one cell for a unit, and a small picture in some of them", () => {
    let cells = Uint8Array.fromLength(Wet.countOf(1))
    let crisp = Uint8Array.fromLength(Wet.countOf(2))
    // The unit (3, 5) is grey. The unit (4, 5) has one black pixel, its last.
    [128, 128, 128, 255]->Array.forEachWithIndex((value, k) => cells->Wet.setByte(4 * (5 * 256 + 3) + k, value))
    crisp->Wet.setByte(4 * (11 * 512 + 9) + 3, 255)
    old := Layers.tileOf(~column=0, ~row=0, [{kind: Cells, scale: 1, bytes: cells}, {kind: Crisp, scale: 2, bytes: crisp}])
  })
  step("it has {number} by {number} cells for a unit", (scale: int, _: int) => expect(old.contents.scale).toBe(scale))
  step("each pixel of the picture is a cell, and each old cell is {number} cells", (count: int) => {
    let paper = Wet.make(~scale=2)
    paper.tiles->Dict.set("0,0", old.contents)
    let painted = (x, y) =>
      [(0, 0), (1, 0), (0, 1), (1, 1)]->Array.filter(((dx, dy)) => Wet.amountAt(paper, 2 * x + dx, 2 * y + dy) > 0.)
    expect(painted(3, 5)->Array.length).toBe(count)
    expect(painted(4, 5)).toEqual([(1, 1)])
  })

  step("I save it twice", async () => {
    await saves()
    await saves()
  })
  step("I paint one more cell and save it", async () => {
    cell(paper, 1000, 700, {l: 0.5, c: 0.1, h: 20.}, 1.)
    await saves()
  })
  step("the second save compresses {number} layers", (count: int) => expect(coded.contents).toBe(count))
  step("the last save compresses {number} layer", (count: int) => expect(coded.contents).toBe(count))
  step("the file has {number} tiles", (count: int) => expect(tileCount()).toBe(count))

  step("I save it with a preview {number} pixels wide", async (width: int) =>
    await saves(~preview={...preview, width})
  )
  step("the first bytes of the file give the preview, with its size and its frame", () =>
    expect(File.previewOf(file.contents->File.sliceBytes(0, 3040))).toEqual(Some(preview))
  )
  step("fewer bytes give no preview", () =>
    expect(File.previewOf(file.contents->File.sliceBytes(0, 2000))).toEqual(None)
  )
  step("the address of the preview gives its JPEG", async () => {
    let url = File.urlOf(File.previewOf(file.contents)->Option.getOrThrow)
    let (kind, data) = await fetched(url)
    File.revokes(url)
    expect(kind).toBe("image/jpeg")
    expect(data).toEqual(preview.data)
  })
  let drawn = length =>
    ReactDOMServer.renderToStaticMarkup(
      <Preview
        bytes={file.contents->File.sliceBytes(0, length)}
        alt="Open sets"
        otherwise={React.string("no preview")}
      />,
    )
  step("the first bytes of the file draw a picture with the size of the preview", () =>
    expect(drawn(3040)).toBe(`<img alt="Open sets" height="585" width="780"/>`)
  )
  step("fewer bytes draw what the host shows in its place", () =>
    expect(drawn(2000)).toBe("no preview")
  )
  step("the file has no preview", () => expect(File.previewOf(file.contents)).toEqual(None))

  step("the view from ({number},{number}) to ({number},{number}) has the tile {string} alone", (left, top, right, bottom, key: string) =>
    expect(
      File.table(file.contents)
      ->File.tilesIn({left, top, right, bottom})
      ->Array.map(({column, row}) => Wet.keyOf(column, row)),
    ).toEqual([key])
  )
  step("that tile reads with no other tile", async () => {
    let table = File.table(file.contents)
    let read = ref(0)
    let webp = async bytes => {
      read := read.contents + 1
      await Webp.decode(bytes)
    }
    let one = table.tiles->Array.find(({column, row}) => column == 0 && row == 0)->Option.getOrThrow
    let tile = await File.readsTile(table, one, ~webp)
    expect(read.contents).toBe(one.layers->Array.length)
    let first = before->Array.filter(tile => tile.column == 0 && tile.row == 0)
    expect(Fixture.farthest(first, [tile]) <= 1).toBe(true)
  })

  step("a pen that knows no paint and no preview opens it", async () => {
    // The tags of the two parts become tags that no pen knows.
    let bytes = file.contents->File.sliceBytes(0, file.contents->File.byteCount)
    let r: File.reader = {data: bytes, at: 0}
    ignore(File.readsVarint(r))
    for _ in 1 to File.readsVarint(r) {
      let at = r.at
      let tag = File.readsVarint(r)
      if tag == 7 || tag == 8 {
        bytes->Wet.setByte(at, tag + 90)
      }
      let length = File.readsVarint(r)
      r.at = r.at + length
    }
    file := bytes
    await opens()
  })
  step("it shows the stroke on bare paper", () => {
    expect(File.decode(file.contents)->Array.length).toBe(1)
    expect(after()->Array.length).toBe(0)
    expect(File.previewOf(file.contents)).toEqual(None)
  })
  step("I save its strokes alone", async () => file := (await File.encode(pad.strokes, pad.settings)))

  step("the file has the format {number}", (format: int) =>
    expect(File.readsVarint({data: file.contents, at: 0})).toBe(format)
  )
  step("the file says the format {number}", (format: int) => file.contents->Wet.setByte(0, format))
  step("it opens with its stroke, its paint and its preview", async () => {
    await opens()
    expect(File.decode(file.contents)->Array.length).toBe(1)
    expect(Fixture.farthest(before, after()) <= 1).toBe(true)
    expect(File.previewOf(file.contents)).toEqual(Some(preview))
  })
  step("the file does not open", () => {
    expect(() => File.decode(file.contents)).toThrow()
    expect(File.previewOf(file.contents)).toEqual(None)
  })

  let other = Pad.make(~settings=%raw(`{paper: "wet"}`))
  other.fits({width: 1000., height: 800.})
  // The pen stays inside the window: a tile is 256 units wide.
  let paints = (x, y) => {
    other.takes(Down(at(x, y)))
    other.takes(Move(at(x +. 100., y +. 40.)))
    other.takes(Up(at(x +. 200., y)))
  }
  let sameCell = (a: Wet.t, b: Wet.t, x, y) => {
    let shows = paper =>
      switch Wet.cellAt(paper, x, y) {
      | Some((tile, index)) if Wet.amountOf(tile, index) > 0. || Wet.dried(tile, index) =>
        Some((
          Array.fromInitializer(~length=4, k => tile.cells->Wet.float(4 * index + k)),
          tile.dry->Option.mapOr([], ({pixels}) => Array.fromInitializer(~length=4, k => pixels->Wet.byte(4 * index + k))),
        ))
      | _ => None
      }
    (shows(a), shows(b))
  }
  let moved = ref(Wet.make())
  step("its rows from {number} to {number} move down by {number} and back", (top: int, bottom: int, dy: int) => {
    let away = Wet.make()
    Wet.lays(away, paper, ~top, ~bottom, ~dy)
    moved := Wet.make()
    Wet.lays(moved.contents, away, ~dy=-dy)
  })
  step("no byte of the paint of these rows moved", () => {
    let count = ref(0)
    // In cells: two for a unit.
    for y in 0 to 639 {
      for x in 0 to 1535 {
        let (was, now) = sameCell(paper, moved.contents, x, y)
        if was != None && y < 600 {
          count := count.contents + 1
        }
        if now != (y < 600 ? was : None) {
          expect((x, y, now)).toEqual((x, y, y < 600 ? was : None))
        }
      }
    }
    expect(Int.toFloat(count.contents)).toBeGreaterThan(1000.)
  })
  let under = Wet.make(~scale=2)
  step("its paint lies over the paint of another drawing", () => {
    for x in 0 to 511 {
      cell(under, x, 150, {l: 0.3, c: 0.1, h: 200.}, 1.)
    }
    moved := Wet.make()
    Wet.lays(moved.contents, under)
    Wet.lays(moved.contents, paper)
  })
  step("each cell shows the upper paint, or the paint under it", () => {
    let shown = ref((0, 0))
    for x in 0 to 511 {
      let (upper, now) = sameCell(paper, moved.contents, x, 150)
      let (lower, _) = sameCell(under, moved.contents, x, 150)
      let (a, b) = shown.contents
      let painted = Wet.amountAt(paper, x, 150) > 0.
      shown := (painted ? (a + 1, b) : (a, b + 1))
      if painted {
        expect(now).toEqual(upper)
      } else {
        let cells = one => one->Option.map(((cells, _)) => cells)
        expect(cells(now)).toEqual(cells(lower))
      }
    }
    let (a, b) = shown.contents
    expect((a > 0, b > 0)).toEqual((true, true))
  })
  step("another pad, with paint of its own, loads the file", () => {
    paints(500., 600.)
    expect(other.undoable).toBe(true)
    other.loads(File.decode(file.contents), ~paper=opened.contents)
  })
  step("that pad shows the stroke and the paint of the file alone", async () => {
    expect(other.strokes->Array.length).toBe(1)
    let first = await File.paperOf(file.contents)
    let tiles = other.paper.tiles->Dict.valuesToArray
    expect(tiles->Array.length).toBe(first.tiles->Dict.valuesToArray->Array.length)
    expect(Fixture.farthest(first.tiles->Dict.valuesToArray, tiles)).toBe(0)
  })
  step("there is nothing to undo", () => expect(other.undoable).toBe(false))
  step("that pad paints past the budget of undo, then undoes it all", () => {
    let count = 8
    for index in 0 to count - 1 {
      // Over the corner of four tiles, each time.
      paints(156., 220. +. Int.toFloat(index))
    }
    let kept =
      other.box.kept.past->Array.filter(moment => EpureSurface.Surface.changed(moment.patch, Pad.wetLayer))
    expect(kept->Array.length < count).toBe(true)
    let undoes = () => {
      let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
      other.trays(Down(at, Tool(Undo)))
      other.trays(Up(at))
    }
    while other.undoable {
      undoes()
    }
  })
})
