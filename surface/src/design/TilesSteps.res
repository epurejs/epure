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
  zone: {x: 0., y: 20., width: 100., height: 44.},
}

given("two rows of three classes", ({step}) => {
  let layout = ref(Array.fromInitializer(~length=6, cell))
  let ink = ref(Tiles.empty)
  let time = ref(0.)
  let count = ref(0)
  let order: array<string> = []
  let corners = Dict.make()

  let draws = points => {
    count := count.contents + 1
    let down = time.contents +. 0.1
    time := down +. 0.2
    let id = `p${Int.toString(count.contents)}`
    ink := Tiles.write(layout.contents, ink.contents, {id, points, down, up: time.contents})
    ink.contents.tiles->Array.forEach(tile =>
      if !(order->Array.includes(tile.id)) {
        order->Array.push(tile.id)
        corners->Dict.set(tile.id, (tile.x, tile.y))
      }
    )
  }
  let drags = (number, dx, dy) => {
    let id = `p${Int.toString(number)}`
    let (left, points) = Tiles.take(layout.contents, ink.contents, id)
    ink := left
    time := time.contents +. 60.
    draws(points->Array.map((p): Model.point => {x: p.x +. dx, y: p.y +. dy}))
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
  let tile = number => {
    let id = order->Array.get(number - 1)
    switch ink.contents.tiles->Array.find(tile => Some(tile.id) == id) {
    | Some(tile) => tile
    | None => JsError.throwWithMessage(`no tile ${Int.toString(number)}`)
    }
  }
  let lays = next => {
    ink := Tiles.locate(next, ink.contents, ~before=layout.contents)
    layout := next
  }
  let changes = (number, change) =>
    lays(layout.contents->Array.map(item => item.id == Int.toString(number) ? change(item) : item))
  let counts = number => expect(ink.contents.tiles->Array.length).toBe(number)

  step("the pen drew {string}", text => draws(points(text)))
  step("the pen draws {string}", text => draws(points(text)))
  step("the pen wrote a word from {number} to {number} at y {number}", writes)
  step("the pen writes a word from {number} to {number} at y {number}", writes)
  step("{number} s passed", seconds => time := time.contents +. seconds)
  step("the pen stroke {number} is dragged by {number},{number}", drags)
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
    changes(number, item => {...item, Model.rect: {...item.rect, width}})
  )
  step("the class {number} is deleted", number =>
    lays(layout.contents->Array.filter(item => item.id != Int.toString(number)))
  )

  step("there is {number} tile", counts)
  step("there are {number} tiles", counts)
  step("the classes {string} hold ink", text =>
    expect(
      ink.contents.strokes->Array.map(
        stroke =>
          switch stroke.anchor {
          | Item({item}) | Held({item}) => item
          | Free => "free"
          },
      ),
    ).toEqual(text->String.split(" "))
  )
  step("no class holds ink", () => expect(ink.contents.strokes->Array.length).toBe(0))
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
    expect(ink.contents.tiles->Array.map(Tiles.followed)).toEqual([Some(item)])
  )
  step("the tile spans {number},{number} to {number},{number}", (left, top, right, bottom) =>
    expect(
      ink.contents.tiles->Array.map(tile => {
        let {x, y, width, height} = Tiles.boxOf(tile)
        (x, y, x +. width, y +. height)
      }),
    ).toEqual([(left, top, right, bottom)])
  )
  step("the tile {number} is free", number => expect(Tiles.followed(tile(number))).toEqual(None))
  step("the tile {number} is an orphan", number => expect(tile(number).orphan).toBe(true))
  step("the tile {number} moved by {number},{number}", (number, dx, dy) => {
    let tile = tile(number)
    let (x, y) = corners->Dict.get(tile.id)->Option.getOr((0., 0.))
    expect((tile.x -. x, tile.y -. y)).toEqual((dx, dy))
  })
})
