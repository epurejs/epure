open EpureVitest

// Steps for Tiles.feature. A letter takes 0.2 s, and the pen is up for 0.1 s
// between two pen strokes. A letter is a `v`, 8 wide and 10 high. A tile is
// named by its place in the order of the first pen strokes.

let points = (text: string): array<Model.point> =>
  text
  ->String.split(" ")
  ->Array.map(word =>
    switch word->String.split(",")->Array.map(Float.fromString) {
    | [Some(x), Some(y)] => ({x, y}: Model.point)
    | _ => JsError.throwWithMessage(`not a point: ${word}`)
    }
  )

let cell = (index): Model.item => {
  id: Int.toString(index + 1),
  rect: {
    x: Int.toFloat(mod(index, 3)) *. 100.,
    y: index < 3 ? 0. : 120.,
    width: 100.,
    height: 84.,
  },
  version: 1,
  zone: {x: 12., y: 32., width: 76., height: 20.},
}

given("two rows of three classes", ({step}) => {
  let ink = Tiles.make()
  ignore(ink->Tiles.lay({set: Array.fromInitializer(~length=6, cell), removed: []}))
  let time = ref(0.)
  let count = ref(0)
  let zoom = ref(Tiles.tunedZoom)
  let order: array<string> = []
  let written: Dict.t<array<Model.point>> = Dict.make()
  let last = ref(None)
  let cuts = ref([])

  let watches = () =>
    ink
    ->Tiles.madeTiles
    ->Array.toSorted((a, b) => Float.compare(Float.parseFloat(a.id->String.slice(~start=1)), Float.parseFloat(b.id->String.slice(~start=1))))
    ->Array.forEach(tile =>
      if !(order->Array.includes(tile.id)) {
        order->Array.push(tile.id)
      }
    )
  let pen = (id, points): Tiles.pen => {
    let down = time.contents +. 0.1
    time := down +. 0.2
    written->Dict.set(id, points)
    {id, points, down, up: time.contents}
  }
  let draws = points => {
    count := count.contents + 1
    let (made, patch) = ink->Tiles.write(pen(`p${Int.toString(count.contents)}`, points), ~zoom=zoom.contents)
    cuts := made
    last := Some(patch)
    watches()
  }
  let parts = id => ink.pens->Tiles.listed(id)
  let drags = (number, dx, dy) => {
    let id = `p${Int.toString(number)}`
    let points = written->Dict.get(id)->Option.getOrThrow
    time := time.contents +. 60.
    let moved = points->Array.map((p): Model.point => {x: p.x +. dx, y: p.y +. dy})
    let (_, patch) = ink->Tiles.again([pen(id, moved)], ~gone=parts(id), ~zoom=zoom.contents)
    last := Some(patch)
    watches()
  }
  let writes = (from, to, y) => {
    let letter = x => draws([{x, y}, {x: x +. 4., y: y +. 10.}, {x: x +. 8., y}])
    let x = ref(from)
    while x.contents +. 20. <= to {
      letter(x.contents)
      x := x.contents +. 12.
    }
    letter(to -. 8.)
  }
  let tile = number =>
    switch order->Array.get(number - 1)->Option.flatMap(id => ink.tiles->Map.get(id)) {
    | Some(tile) => tile
    | None => JsError.throwWithMessage(`no tile ${Int.toString(number)}`)
    }
  let changes = (number, change) => {
    let item = ink.items->Map.get(Int.toString(number))->Option.getOrThrow
    last := Some(ink->Tiles.lay({set: [change(item)], removed: []}))
  }
  let tiles = () => ink->Tiles.madeTiles
  let counts = number => expect(tiles()->Array.length).toBe(number)
  let held = () =>
    ink.holds
    ->Map.values
    ->Array.fromIterator
    ->Array.filterMap(hold =>
      switch ink.tiles->Map.get(hold.tile) {
      | Some({kind: Follow(item)}) => Some(item)
      | _ => None
      }
    )
  let inkOf = (number): Model.rect => {
    let found =
      ink.members
      ->Tiles.listed(tile(number).id)
      ->Array.flatMap(id => {
        let hold = ink.holds->Map.get(id)->Option.getOrThrow
        let place = ink->Tiles.shown(id)->Option.getOrThrow
        written
        ->Dict.get(hold.pen)
        ->Option.getOrThrow
        ->Array.map((p): Model.point => {x: p.x *. place.stretch +. place.x, y: p.y +. place.y})
      })
    Geometry.bounds(found)
  }

  step("the pen drew {string}", text => draws(points(text)))
  step("the pen draws {string}", text => draws(points(text)))
  step("the pen wrote a word from {number} to {number} at y {number}", writes)
  step("the pen writes a word from {number} to {number} at y {number}", writes)
  step("{number} s passed", seconds => time := time.contents +. seconds)
  step("the pen stroke {number} is dragged by {number},{number}", drags)
  let state = () => {
    let sorted = map => map->Map.entries->Array.fromIterator->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
    let sets = map => sorted(map)->Array.map(((id, _)) => (id, map->Tiles.listed(id)->Array.toSorted(String.compare)))
    (
      (sorted(ink.tiles), sorted(ink.holds), ink.mark, ink.turn),
      (sets(ink.members), sets(ink.pens), sets(ink.followers), Log.count(ink.log)),
    )
  }
  let (before, previewed) = (ref(None), ref([]))
  step("a drag of the pen stroke {number} by {number},{number} is previewed", (number, dx, dy) => {
    let id = `p${Int.toString(number)}`
    let moved =
      written->Dict.get(id)->Option.getOrThrow->Array.map((p): Model.point => {x: p.x +. dx, y: p.y +. dy})
    before := Some(state())
    previewed :=
      ink->Tiles.preview(
        [{id, points: moved, down: time.contents +. 60., up: time.contents +. 61.}],
        ~gone=parts(id),
        ~zoom=zoom.contents,
        _ => ink->Tiles.madeTiles->Array.map(Tiles.followed),
      )
  })
  step("in the preview, the only tile follows {string}", item => expect(previewed.contents).toEqual([Some(item)]))
  step("the ink is as before the preview", () => expect(Some(state())).toEqual(before.contents))
  step("the line of the tile {number} goes from {number},{number} to {number},{number}", (number, x0, y0, x1, y1) =>
    expect(ink->Tiles.linkOf(tile(number))).toEqual(Some(({x: x0, y: y0}, {x: x1, y: y1})))
  )
  step("the tile {number} has no line", number => expect(ink->Tiles.linkOf(tile(number))).toEqual(None))
  step("the class {number} moves by {number},{number}", (number, dx, dy) =>
    changes(
      number,
      item => {
        ...item,
        Model.rect: {...item.rect, x: item.rect.x +. dx, y: item.rect.y +. dy},
      },
    )
  )
  step("the class {number} gets {number} wide", (number, width) =>
    changes(
      number,
      item => {...item, Model.rect: {...item.rect, width}, zone: {x: 12., y: 32., width: width -. 24., height: 20.}},
    )
  )
  step("the classes {number} and {number} show a picture from y {number}", (one, two, y) =>
    [one, two]->Array.forEach(number =>
      changes(number, item => {
        ...item,
        Model.body: {x: 12., y: y -. item.rect.y, width: 76., height: item.rect.y +. 32. -. y},
      })
    )
  )
  step("the class {number} is deleted", number =>
    last := Some(ink->Tiles.lay({set: [], removed: [Int.toString(number)]}))
  )

  step("there is {number} tile", counts)
  step("there are {number} tiles", counts)
  step("the classes {string} hold ink", text =>
    expect(held()).toEqual(text->String.split(" "))
  )
  step("no class holds ink", () => expect(held()).toEqual([]))
  step("the tile {number} is {number} wide", (number, width) =>
    expect(Tiles.boxOf(tile(number)).width).toBe(width)
  )
  step("the tile {number} is {number} high", (number, height) =>
    expect(Tiles.boxOf(tile(number)).height).toBe(height)
  )
  step("the tile {number} follows {string}", (number, item) =>
    expect(Tiles.followed(tile(number))).toEqual(Some(item))
  )
  step("the tile follows {string}", item =>
    expect(tiles()->Array.map(Tiles.followed)).toEqual([Some(item)])
  )
  step("the tile spans {number},{number} to {number},{number}", (left, top, right, bottom) =>
    expect(
      tiles()->Array.map(tile => {
        let {x, y, width, height} = Tiles.boxOf(tile)
        (x, y, x +. width, y +. height)
      }),
    ).toEqual([(left, top, right, bottom)])
  )
  step("the tile {number} is free", number => expect(Tiles.followed(tile(number))).toEqual(None))
  step("the tile {number} is an orphan", number => expect(tile(number).orphan).toBe(true))
  step("the tile {number} moved by {number},{number}", (number, dx, dy) => {
    let tile = tile(number)
    expect((tile.x, tile.y)).toEqual((dx, dy))
  })
  step("the zoom is {number}", value => zoom := value)
  step("the ink of the tile {number} is {number} wide", (number, width) =>
    expect(inkOf(number).width).toBeCloseTo(width, ~digits=3)
  )
  step("the ink goes from x {number} to x {number}", (left, right) => {
    let xs =
      ink.holds
      ->Map.entries
      ->Array.fromIterator
      ->Array.flatMap(((id, hold)) => {
        let place = ink->Tiles.shown(id)->Option.getOrThrow
        written->Dict.get(hold.pen)->Option.getOrThrow->Array.map(p => p.x *. place.stretch +. place.x)
      })
    expect(Math.minMany(xs)).toBeCloseTo(left, ~digits=3)
    expect(Math.maxMany(xs)).toBeCloseTo(right, ~digits=3)
  })
  let follow = number => ink->Tiles.tileBox(ink.items->Map.get(Int.toString(number))->Option.getOrThrow)
  step("the follow tile of the class {number} starts at x {number}", (number, x) =>
    expect(follow(number).x).toBe(x)
  )
  step("the follow tile of the class {number} ends at x {number}", (number, x) => {
    let box = follow(number)
    expect(box.x +. box.width).toBe(x)
  })
  step("the act is undone", () =>
    last := last.contents->Option.map(patch => ink->Tiles.swap(patch))
  )
  let changed = (some, strokes) => {
    let patch = last.contents->Option.getOrThrow
    expect((patch.tiles->Map.size, patch.holds->Map.size)).toEqual((some, strokes))
  }
  step("it changed {number} tile and {number} stroke", changed)
  step("it changed {number} tiles and {number} strokes", changed)
  step("{number} more words far away", number =>
    for index in 1 to number {
      time := time.contents +. 60.
      let x = 2000. +. Int.toFloat(index) *. 200.
      writes(x, x +. 60., 2000.)
    }
  )
  step("its parts are {string}", text =>
    expect(
      cuts.contents
      ->Array.map(({from, to}: Tiles.part) => `${from->Float.toFixed(~digits=2)}-${to->Float.toFixed(~digits=2)}`)
      ->Array.join(" "),
    ).toBe(text)
  )
})
