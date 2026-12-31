open EpureVitest

// Steps for Follow.feature. A word is four letters, each a `v` 8 wide and 10
// high, 12 apart. It starts with the top left of its first letter.

module Surface = EpureSurface.Surface
module Tiles = EpureSurface.Tiles

let item = (index): Surface.item => {
  id: Int.toString(index + 1),
  rect: {x: Int.toFloat(index) *. 200., y: 0., width: 200., height: 100.},
  version: 1,
  zone: {x: 52., y: 32., width: 96., height: 36.},
}

given("a pad with three classes", ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let items = Array.fromInitializer(~length=3, item)
  pad.sets({...pad.settings, width: 4.})
  pad.lays(Some({paper: "white", tiles: [], kept: [], items}))
  let ribbons = Ribbons.make()
  let looks: Ribbons.looks = (stroke, ~depth) =>
    Look.make(stroke, ~theme=pad.theme, ~tokens=pad.tokens, ~settings=pad.settings, ~depth)
  let before = ref([])
  let follows = () => Ribbons.syncs(ribbons, pad, ~looks)
  let ink = pad.box.kept.ink
  let time = ref(0.)
  let draws = (points: array<Ink.point>) => {
    time := time.contents +. 100.
    let points = points->Array.map(point => {
      time := time.contents +. 8.
      {...point, t: time.contents}
    })
    Fixture.draws(pad, points)
    follows()
  }
  let line = (x0, y0, p0, x1, y1, p1) =>
    Array.fromInitializer(~length=21, (index): Ink.point => {
      let k = Int.toFloat(index) /. 20.
      {x: x0 +. (x1 -. x0) *. k, y: y0 +. (y1 -. y0) *. k, p: p0 +. (p1 -. p0) *. k}
    })
  let goes = (x0, y0, x1, y1) => draws(line(x0, y0, 1., x1, y1, 1.))
  let words = (x, y) =>
    for index in 0 to 3 {
      let x = x +. Int.toFloat(index) *. 12.
      draws([{x, y, p: 1.}, {x: x +. 4., y: y +. 10., p: 1.}, {x: x +. 8., y, p: 1.}])
    }
  let changes = (number, change: Surface.item => Surface.item) => {
    before := pad.strokes
    follows()
    let {curves, strokes, tiles}: Lines.t = ribbons.lines
    [curves, strokes, tiles]->Array.forEach(table => table.spans = [])
    let item = ink.items->Map.get(Int.toString(number))->Option.getOrThrow
    pad.changes({set: [change(item)], removed: []})
    follows()
  }
  let moves = (number, dx, dy) =>
    changes(number, item => {...item, rect: {...item.rect, x: item.rect.x +. dx, y: item.rect.y +. dy}})
  let loops = (x0, y0, x1, y1) =>
    Fixture.traces(
      pad,
      [
        {x: x0, y: y0, p: 1.},
        {x: x1, y: y0, p: 1.},
        {x: x1, y: y1, p: 1.},
        {x: x0, y: y1, p: 1.},
        {x: x0, y: y0 +. 5., p: 1.},
      ],
    )
  let tool = (tool, act) => {
    pad.sets({...pad.settings, tool})
    act()
    pad.sets({...pad.settings, tool: "ink"})
    follows()
  }
  let rubs = (x0, y0, x1, y1) => tool("eraser", () => goes(x0, y0, x1, y1))
  let covers = (x, y) => Ribbons.covers(ribbons, pad, {x, y})
  let shown = () => Pad.shown(pad)->Array.flatMap(stroke => stroke.raw)

  step("the pen draws from ({number},{number}) to ({number},{number})", goes)
  step("the pen drew from ({number},{number}) to ({number},{number})", goes)
  step("the pen draws with the pressure", () => pad.sets({...pad.settings, pressure: true}))
  step("the pen draws from ({number},{number}) at pressure {number} to ({number},{number}) at pressure {number}", (
    x0,
    y0,
    p0,
    x1,
    y1,
    p1,
  ) => draws(line(x0, y0, p0, x1, y1, p1)))
  step("the pen wrote a word at ({number},{number})", words)
  step("{number} s passed", seconds => time := time.contents +. seconds *. 1000.)
  step("the class {number} moves by ({number},{number})", moves)
  step("the class {number} moved by ({number},{number})", moves)
  step("the class {number} gets {number} wide", (number, width) =>
    changes(number, item => {
      ...item,
      rect: {...item.rect, width},
      zone: {x: 52., y: 32., width: width -. 104., height: 36.},
    })
  )
  step("the class {number} goes", number => {
    pad.changes({set: [], removed: [Int.toString(number)]})
    follows()
  })
  let selectsWord = (x, y) => loops(x -. 10., y -. 10., x +. 60., y +. 20.)
  step("a loop selected the word at ({number},{number})", selectsWord)
  step("a loop goes around ({number},{number}) to ({number},{number})", loops)
  step("a loop went around ({number},{number}) to ({number},{number})", loops)
  step("a finger drags the selection by ({number},{number})", (dx, dy) => {
    Fixture.drags(pad, (500., 400.), (500. +. dx, 400. +. dy))
    follows()
  })
  step("a finger holds the selection at ({number},{number}) from its place", (dx, dy) =>
    Fixture.traces(
      pad,
      [0., 0.25, 0.5, 0.75, 1.]->Array.map((t): Ink.point => {x: 500. +. dx *. t, y: 400. +. dy *. t, p: 1.}),
      ~lifts=false,
    )
  )
  step("the host shows the lines always", () => pad.links = Always)
  step("the host shows the lines never", () => pad.links = Never)
  step("no line shows", () => expect(pad.lines).toEqual([]))
  step("a line goes to the class {string}", text =>
    expect(
      pad.lines
      ->Array.map(((_, to)) => Int.toString(Math.Int.floor(to.x /. 200.) + 1))
      ->Array.join(" "),
    ).toBe(text)
  )
  step("the made tiles follow {string}", text =>
    expect(ink->Tiles.madeTiles->Array.filterMap(Tiles.followed)->Array.join(" ")).toBe(text)
  )
  step("the selection was deleted", () => {
    pad.deletes()
    follows()
  })
  step("the eraser goes from ({number},{number}) to ({number},{number})", rubs)
  step("the eraser cut the first letter", () => {
    pad.sets({...pad.settings, eraser: 5.})
    rubs(58., 109., 63., 109.)
  })
  step("the paint tool drew a square from ({number},{number}) to ({number},{number})", (x0, y0, x1, y1) =>
    tool("paint", () =>
      draws([
        {x: x0, y: y0, p: 1.},
        {x: x1, y: y0, p: 1.},
        {x: x1, y: y1, p: 1.},
        {x: x0, y: y1, p: 1.},
        {x: x0, y: y0, p: 1.},
      ])
    )
  )
  step("the host keeps only the first stroke", () => {
    pad.strokes = pad.strokes->Array.slice(~start=0, ~end=1)
    follows()
  })
  step("I undo", () => {
    Fixture.undo(pad)
    follows()
  })
  step("I redo", () => {
    Fixture.redo(pad)
    follows()
  })

  let has = (count: int) => expect(pad.strokes->Array.length).toBe(count)
  step("the pad has {number} strokes", has)
  step("the pad has {number} stroke", has)
  step("each stroke starts where the stroke before it ends", () => {
    let strokes = pad.strokes
    expect(strokes->Array.length > 1).toBe(true)
    strokes->Array.forEachWithIndex((stroke, index) =>
      strokes[index - 1]->Option.forEach(last => {
        let (a, b) = (last.raw->Array.at(-1)->Option.getOrThrow, stroke.raw[0]->Option.getOrThrow)
        expect(Math.hypot(a.x -. b.x, a.y -. b.y) < 1e-6).toBe(true)
        let ends = (stroke: Pad.stroke) =>
          switch stroke.line {
          | Some(Bezier(curves)) => (curves[0]->Option.getOrThrow, curves->Array.at(-1)->Option.getOrThrow)
          | _ => JsError.throwWithMessage("no curves")
          }
        let ((_, end), (start, _)) = (ends(last), ends(stroke))
        expect(Math.hypot(end.p3.x -. start.p0.x, end.p3.y -. start.p0.y) < 1e-6).toBe(true)
      })
    )
  })
  step("the width is the same on the two sides of each cut", () => {
    let ends = (stroke: Pad.stroke) => {
      let {first, count} = Ribbons.entryOf(ribbons, pad, stroke.id)->Option.getOrThrow
      (Lines.valueOf(ribbons.lines, first, 8), Lines.valueOf(ribbons.lines, first + count - 1, 9))
    }
    expect(pad.strokes->Array.length).toBe(2)
    pad.strokes->Array.forEachWithIndex((stroke, index) =>
      pad.strokes[index - 1]->Option.forEach(last => {
        let ((_, end), (start, _)) = (ends(last), ends(stroke))
        expect(start).toBeCloseTo(end, ~digits=1)
      })
    )
  })
  step("the ink covers ({number},{number})", (x, y) => expect(covers(x, y)).toBe(true))
  step("the ink does not cover ({number},{number})", (x, y) => expect(covers(x, y)).toBe(false))
  step("the ink goes from x {number} to x {number}", (left, right) => {
    let box = Ink.bounds(shown())
    expect((Math.round(box.left), Math.round(box.right))).toEqual((left, right))
  })
  step("the first stroke ends at the edge of the follow tile, at x {number}", x => {
    let last = Pad.shown(pad)[0]->Option.flatMap(stroke => stroke.raw->Array.at(-1))->Option.getOrThrow
    expect(last.x).toBeCloseTo(x, ~digits=3)
  })
  step("the pad has the same strokes", () => expect(pad.strokes === before.contents).toBe(true))
  step("the buffer was not built again", () => expect(ribbons.builds).toBe(0))
  step("the GPU gets {number} rows and no curve", (count: int) => {
    let sent = (table: Lines.table) => table.spans->Array.reduce(0, (sum, (from, to)) => sum + to - from)
    let {curves, strokes, tiles}: Lines.t = ribbons.lines
    expect((sent(tiles) + sent(strokes), sent(curves))).toEqual((count, 0))
  })
  step("the GPU fades it", () => {
    let row = ribbons.tileRows->Map.get("item:1")->Option.getOrThrow
    expect(Lines.float(ribbons.lines.tiles, row, 2)).toBeCloseTo(Pad.faded, ~digits=3)
  })
  step("the frame of the selection starts at y {number}", y =>
    expect(pad.selectionBox->Option.map(box => box.top)).toEqual(Some(y))
  )
  step("there is {number} made tile", (count: int) => expect(ink->Tiles.madeTiles->Array.length).toBe(count))
  let selects = (count: int) => {
    expect(pad.selection->Array.length).toBe(count)
    expect(Pad.selected(pad)->Array.length).toBe(count)
  }
  step("{number} strokes are selected", selects)
  step("{number} stroke is selected", selects)
  step("the classes {string} hold ink", text =>
    expect(
      pad.strokes
      ->Array.filterMap(stroke =>
        switch ink->Tiles.holdOf(stroke.id)->Option.flatMap(hold => ink.tiles->Map.get(hold.tile)) {
        | Some({kind: Follow(item)}) => Some(item)
        | _ => None
        }
      )
      ->Array.join(" "),
    ).toBe(text)
  )
  step("all the ink moved by ({number},{number})", (dx, dy) => {
    expect(pad.strokes->Array.length > 4).toBe(true)
    pad.strokes->Array.forEach(stroke => {
      let was = stroke.raw[0]->Option.getOrThrow
      let now = Pad.shownStroke(pad, stroke).raw[0]->Option.getOrThrow
      expect((Math.round(now.x -. was.x), Math.round(now.y -. was.y))).toEqual((dx, dy))
    })
  })
  step("the first point for the file is ({number},{number})", (x, y) => {
    let first = shown()[0]->Option.getOrThrow
    expect((first.x, first.y)).toEqual((x, y))
  })
})
