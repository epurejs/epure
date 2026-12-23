open EpureVitest

// Steps for Game.feature. A frame is 1/60 s, as the painter would ask it.

module Surface = EpureSurface.Surface
module Game = EpureSurface.Game

given("a game on three classes with a line of ink", async ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let item = (index): Surface.item => {
    id: Int.toString(index),
    rect: {x: Int.toFloat(index - 1) *. 200., y: 0., width: 200., height: 100.},
    version: 1,
    zone: {x: 52., y: 32., width: 96., height: 36.},
  }
  pad.lays(Some({paper: "white", tiles: [], kept: [], items: [item(1), item(2), item(3)]}))
  Fixture.draws(pad, Fixture.points("70,50 90,52 130,50"))
  let play: ref<option<Game.play<Pad.stroke>>> = ref(None)
  let stopped = ref(0)
  let heard = []
  let before = pad.view
  let lost = ref(0)
  let game = (given, ~writes=?): Game.turn => {
    play := Some(given)
    {
      ?writes,
      frame: _ => (),
      touch: event =>
        switch event {
        | Down({kind}) => heard->Array.push(kind)
        | Cancel(_) => lost := lost.contents + 1
        | _ => ()
        },
      stops: () => stopped := stopped.contents + 1,
    }
  }
  let stops = ref(pad.plays(play => game(play), ~engine=EpurePhysics.Engine.loads))

  // The engine loads: the game starts a moment later.
  let waits = () => Promise.make((resolve, _) => ignore(setTimeout(() => resolve(), 5)))
  let rec loads = async () =>
    if pad.playing && pad.box.kept.game->Option.isNone {
      await waits()
      await loads()
    } else {
      await waits()
    }
  await loads()
  let play = () => play.contents->Option.getOrThrow
  let time = ref(10.)
  let frames = seconds =>
    for _ in 1 to Math.round(seconds *. 60.)->Float.toInt {
      time := time.contents +. 1. /. 60.
      pad.box.kept.game->Option.forEach(game => game.frame(time.contents))
    }
  frames(0.05)
  let place = (number: int): Game.place => {item: Int.toString(number)}
  let rect = number => play().rectOf(place(number))->Option.getOrThrow
  let middle = number => {
    let {x, y, width, height} = rect(number)
    ({x: x +. width /. 2., y: y +. height /. 2.}: Surface.point)
  }
  let hidden = () => pad.box.kept.game->Option.mapOr([], Game.hidden)
  let breaks = number => {
    play().breaks(place(number), ~force=300., ~from=middle(number), ~seed=1)
    frames(0.1)
  }
  let cracks = number => {
    play().looks(place(number), {crack: 0.5})
    frames(0.1)
  }
  let off = number => {
    let {x, y} = middle(number)
    let {view, pane} = pad
    Math.hypot((x -. view.x) *. view.zoom -. pane.width /. 2., (y -. view.y) *. view.zoom -. pane.height /. 2.)
  }
  let second = ref(false)

  step("the game reads {number} items", (count: int) => expect(play().items()->Array.length).toBe(count))
  let reads = (count: int, number: int) =>
    expect(play().ink(Int.toString(number))->Array.length).toBe(count)
  step("the game reads {number} stroke on the class {number}", reads)
  step("the game reads {number} strokes on the class {number}", reads)
  step("the class {number} is at ({number},{number}), {number} wide and {number} high", (
    number: int,
    x,
    y,
    width,
    height,
  ) => expect(rect(number)).toEqual({x, y, width, height}))
  step("the game shows the class {number} at once", number => play().shows(rect(number), ~over=0.))
  step("the game showed the class {number}", number => play().shows(rect(number), ~over=0.))
  step("the game shows the class {number} in {number} s", (number, over) => play().shows(rect(number), ~over))
  step("{number} s pass", frames)
  step("the class {number} is in the middle of the pane", (number: int) => expect(off(number)).toBeLessThan(0.01))
  step("the class {number} is not in the middle of the pane", (number: int) =>
    expect(off(number)).toBeGreaterThan(10.)
  )
  step("the game stops", () => stops.contents())
  step("the view is as before the game", () => expect(pad.view).toEqual(before))
  step("the class {number} breaks", breaks)
  step("the class {number} broke", breaks)
  step("the class {number} was cracked", cracks)
  step("the class {number} gets no look", number => {
    play().looks(place(number), {})
    frames(0.1)
  })
  step("the class {number} is poked", number => {
    play().pokes(place(number), ~push={x: 0., y: 200.}, ~from=middle(number))
    frames(0.1)
  })
  step("the class {number} was thrown", number => {
    play().throws(place(number), ~push={x: 0., y: 0.}, ~spin=0.)
    frames(0.1)
  })
  step("a finger takes the class {number} and goes to ({number},{number})", (number, x, y) => {
    expect(play().grabs(1, middle(number))).toEqual(Some(place(number)))
    play().drags(1, {x, y})
  })
  step("a finger at ({number},{number}) finds the class {number}", (x, y, number: int) =>
    expect(play().grabs(2, {x, y})).toEqual(Some(place(number)))
  )
  step("a finger at ({number},{number}) finds no class", (x, y) => expect(play().grabs(2, {x, y})).toEqual(None))
  let copy: Game.place = {item: "1", copy: 1}
  let copies = (~life=?) => {
    play().throws(copy, ~push={x: 0., y: -100.}, ~spin=0., ~soft=0.5, ~life?)
    frames(0.1)
  }
  step("a copy of the class {number} is thrown", (_: int) => copies())
  step("a copy of the class {number} was thrown for {number} s", (_: int, life) => copies(~life))
  let moves = (count: int) => expect(pad.box.kept.game->Option.mapOr(0, Game.bodies)).toBe(count)
  step("the pad moves {number} body", moves)
  step("the pad moves {number} bodies", moves)
  step("the game has no actor", () =>
    expect(pad.box.kept.game->Option.mapOr([], Game.acting)->Array.length).toBe(0)
  )
  step("the class {number} takes the color {string}", (number, color) => {
    play().looks(place(number), {color: color})
    frames(0.1)
  })
  step("the ink stands", () => play().inks(true))
  step("the pen wrote a line from ({number},{number}) to ({number},{number}) before the game", (x, y, right, bottom) => {
    let line: Pad.stroke = {id: "line", raw: [{x, y, p: 1.}, {x: right, y: bottom, p: 1.}], width: 4.}
    pad.strokes = [...pad.strokes, line]
    frames(0.1)
  })
  step("the class {number} is thrown hard", number =>
    play().throws(place(number), ~push={x: 0., y: 0.}, ~spin=0.)
  )
  let lowest = number =>
    pad.box.kept.game
    ->Option.flatMap(game =>
      game.actors->Map.get(Int.toString(number))->Option.flatMap(actor => Game.boxOf(game, actor))
    )
    ->Option.mapOr(0., ({y, height}) => y +. height)
  step("the class {number} lies over y {number}", (number: int, y: float) => expect(lowest(number)).toBeLessThan(y))
  step("the class {number} lies under y {number}", (number: int, y: float) => expect(lowest(number)).toBeGreaterThan(y))
  step("a game that lets the pen write", async () => {
    stops := pad.plays(play => game(play, ~writes=_ => true), ~engine=EpurePhysics.Engine.loads)
    await loads()
  })
  let box = () =>
    pad.box.kept.game
    ->Option.flatMap(game => game.actors->Map.get("1")->Option.flatMap(actor => Game.boxOf(game, actor)))
    ->Option.getOrThrow
  let was = ref(0.)
  step("the class {number} is {number} lower, in the air", (number, far: float) => {
    play().gravity({x: 0., y: 0.})
    play().throws(place(number), ~push={x: 0., y: far *. 2.}, ~spin=0.)
    frames(0.5)
  })
  let writes = (x, y) => {
    let from = box()
    let (cx, cy) = (from.x +. from.width /. 2., from.y +. from.height /. 2.)
    was := from.y
    Fixture.draws(pad, [{x: cx -. 20., y: cy, p: 1.}, {x: cx, y: cy +. 4., p: 1.}, {x: cx +. x, y: cy +. y, p: 1.}])
    frames(0.05)
  }
  step("the pen draws on the moving class", () => writes(20., 0.))
  step("the pen draws from the moving class to the page", () => writes(20., 200.))
  step("the pen draws beside it, from ({number},{number})", (x, y) =>
    Fixture.draws(pad, [{x, y, p: 1.}, {x: x +. 40., y, p: 1.}])
  )
  let newest = () => pad.strokes->Array.at(-1)->Option.getOrThrow
  step("the new ink is in the box of the class {number}", (number: int) => {
    let {x, y, width, height} = rect(number)
    let inside = (p: Ink.point) => p.x >= x && p.x <= x +. width && p.y >= y && p.y <= y +. height
    expect(newest().raw->Array.every(inside)).toBe(true)
  })
  step("the new ink is hidden with the class {number}", (number: int) =>
    expect(
      pad.box.kept.game
      ->Option.flatMap(game => game.actors->Map.get(Int.toString(number)))
      ->Option.mapOr(false, ({known}) => known->Set.has(newest().id)),
    ).toBe(true)
  )
  step("the new ink starts at ({number},{number})", (x: float, y: float) =>
    expect(newest().raw[0]->Option.map(p => (p.x, p.y))).toEqual(Some((x, y)))
  )
  step("the class {number} did not move", (_: int) => expect(box().y).toBe(was.contents))
  step("the class {number} moved", (_: int) => expect(box().y > was.contents +. 20.).toBe(true))
  step("the game heard only the finger", () => expect(heard).toEqual([Touch]))
  step("the tray was hidden", () => pad.trayHidden = true)
  step("the tray was shown", () => pad.trayHidden = false)
  step("the tray shows", () => expect(Pad.trayShows(pad)).toBe(true))
  step("the tray does not show", () => expect(Pad.trayShows(pad)).toBe(false))
  step("a finger rests on the page, and the pen starts to write", () => {
    pad.takes(Down(Fixture.pointer(~id=50, ~kind=Touch, ~x=500., ~y=500.)))
    pad.takes(Down(Fixture.pointer(~id=1, ~kind=Pen, ~x=300., ~y=300.)))
  })
  step("the game heard that the finger is gone", () => expect(lost.contents).toBe(1))
  step("the class {number} mends", number => play().mends(place(number)))
  step("the class {number} is hidden", (number: int) => expect(hidden()).toEqual([rect(number)]))
  step("no class is hidden", () => expect(hidden()).toEqual([]))
  step("the hidden place is at ({number},{number})", (x: float, y: float) =>
    expect(hidden()->Array.map(({x, y}) => (x, y))).toEqual([(x, y)])
  )
  step("the pieces still fall", () =>
    expect(pad.box.kept.game->Option.mapOr(0, Game.bodies) > 0).toBe(true)
  )
  step("the pad draws no game", () => expect(pad.box.kept.game->Option.isNone && !pad.playing).toBe(true))
  let counts = (count: int) => expect(pad.strokes->Array.length).toBe(count)
  step("the pad has {number} stroke", counts)
  step("the pad has {number} strokes", counts)
  step("the class {number} moves by ({number},{number})", (number: int, dx, dy) => {
    let item = item(number)
    pad.changes({
      set: [{...item, rect: {...item.rect, x: item.rect.x +. dx, y: item.rect.y +. dy}}],
      removed: [],
    })
  })
  step("the class {number} goes", (number: int) => pad.changes({set: [], removed: [Int.toString(number)]}))
  step("the class {number} came", (number: int) => pad.changes({set: [item(number)], removed: []}))
  step("the pen draws, and a finger drags", () => {
    Fixture.draws(pad, Fixture.points("300,300 340,320 380,300"))
    Fixture.drags(pad, (500., 500.), (500., 300.))
  })
  step("the game heard the pen and the finger", () => expect(heard).toEqual([Pen, Touch]))
  step("the game heard {number} stop", (count: int) => expect(stopped.contents).toBe(count))
  let starts = () =>
    pad.plays(_ => {
      second := true
      {frame: _ => ()}
    }, ~engine=EpurePhysics.Engine.loads)
  step("a second game starts", async () => {
    let _ = starts()
    await loads()
  })
  step("a second game starts and stops at once", async () => {
    let stop = starts()
    stop()
    await loads()
  })
  step("the second game never started", () => expect(second.contents).toBe(false))
  step("the pad plays", () => expect(pad.playing && second.contents).toBe(true))
  step("the pad does not play", () => expect(pad.playing).toBe(false))
})
