open EpureVitest

// Steps for World.feature.

await Rapier.init()

given("a world with walls", ({step}) => {
  let rect: World.rect = {x: 100., y: 100., width: 120., height: 80.}
  let fresh = () => {
    let world = RapierWorld.make()
    world.walls(Some({x: 0., y: 0., width: 600., height: 400.}))
    world
  }
  let world = fresh()
  let full = ref(None)
  let breaks = (world: World.t, key, ~seed=1, ~pieces=30, ~life=60.) =>
    world.breaks(key, rect, ~from={x: 160., y: 140.}, ~force=400., ~seed, ~pieces, ~life, ~full=full.contents)
  let waits = (world: World.t, seconds) =>
    for _ in 1 to Math.round(seconds *. 60.)->Float.toInt {
      world.steps(World.tick)
    }
  // The corners of the triangles, three for each.
  let corners = (world: World.t, key) => {
    let all = []
    world.draws(key, (x, y, u, v, _) => all->Array.push((x, y, u, v)))
    all
  }
  let range = (world, key, read) => {
    let all = corners(world, key)->Array.map(read)
    (Math.minMany(all), Math.maxMany(all))
  }
  let xs = key => range(world, key, ((x, _, _, _)) => x)
  let ys = key => range(world, key, ((_, y, _, _)) => y)
  let high = key => {
    let (top, bottom) = ys(key)
    bottom -. top
  }
  let throws = (key, ~soft=0.) =>
    world.throws(key, rect, ~push={x: 0., y: 0.}, ~spin=0., ~soft, ~life=None)
  let twice = ref(([], []))
  // How far the corners are from where they are at rest.
  let off = key =>
    corners(world, key)
    ->Array.map(((x, y, u, v)) =>
      Math.hypot(x -. rect.x -. u *. rect.width, y -. rect.y -. v *. rect.height)
    )
    ->Math.maxMany

  step("the picture of {string} shows only its left half", _ => full := Some((u, _) => u < 0.5))
  step("{string} breaks into {number} pieces", (key, pieces: int) => breaks(world, key, ~pieces))
  step("{string} breaks into {number} pieces that live {number} s", (key, pieces: int, life: float) =>
    breaks(world, key, ~pieces, ~life)
  )
  step("{number} s pass", seconds => waits(world, seconds))
  step("{string} has {number} pieces", (_, count: int) => expect(world.count()).toBe(count))
  step("{string} has {number} piece", (_, count: int) => expect(world.count()).toBe(count))
  step("the world has {number} pieces", (count: int) => expect(world.count()).toBe(count))
  step("{string} has fewer than {number} pieces", (_, count: int) =>
    expect(world.count() < count && world.count() > 0).toBe(true)
  )
  step("each piece of {string} meets the left half", key => {
    let (least, most) = range(world, key, ((_, _, u, _)) => u)
    expect(least < 0.01 && most < 0.9).toBe(true)
  })
  step("the triangles of {string} cover an area of {number}", (key, area: float) => {
    let all = corners(world, key)
    let sum = ref(0.)
    for index in 0 to all->Array.length / 3 - 1 {
      let at = k => {
        let (x, y, _, _) = all->Array.getUnsafe(index * 3 + k)
        ({x, y}: World.point)
      }
      sum := sum.contents +. World.areaOf([at(0), at(1), at(2)])
    }
    expect(Math.round(sum.contents)).toBe(area)
  })
  let plays = seed => {
    let world = fresh()
    breaks(world, "a", ~seed)
    waits(world, 1.)
    corners(world, "a")
  }
  step("{string} breaks with the seed {number} for {number} s, two times", (_, seed: int, _: float) =>
    twice := (plays(seed), plays(seed))
  )
  step("{string} breaks with the seed {number} and with the seed {number}", (_, a: int, b: int) =>
    twice := (plays(a), plays(b))
  )
  step("the two times are the same", () => {
    let (a, b) = twice.contents
    expect(a == b && a != []).toBe(true)
  })
  step("the two times are not the same", () => {
    let (a, b) = twice.contents
    expect(a == b).toBe(false)
  })
  step("{number} places break into {number} pieces each", (count: int, pieces: int) =>
    for index in 1 to count {
      breaks(world, Int.toString(index), ~pieces)
    }
  )
  step("{string} is thrown", key => throws(key))
  step("{string} is thrown soft", key => throws(key, ~soft=0.7))
  step("{string} was thrown {number} s ago", (key, seconds) => {
    throws(key)
    waits(world, seconds)
  })
  step("{string} was thrown soft {number} s ago", (key, seconds) => {
    throws(key, ~soft=0.5)
    waits(world, seconds)
  })
  step("{string} is thrown very soft", key => throws(key, ~soft=1.))
  step("the lowest point of {string} is at y {number}, give or take {number}", (key, y: float, most: float) => {
    let (_, low) = ys(key)
    expect(Math.abs(low -. y)).toBeLessThan(most +. 0.001)
  })
  step("for {number} s {string} is never under y {number}", (seconds, key, most: float) => {
    let lowest = ref(0.)
    for _ in 1 to Math.round(seconds *. 60.)->Float.toInt {
      waits(world, World.tick)
      let (_, low) = ys(key)
      lowest := Math.max(lowest.contents, low)
    }
    expect(lowest.contents).toBeLessThan(most)
  })
  // The finger takes the middle of the picture. `held` follows that point.
  let held = key => {
    let near =
      corners(world, key)->Array.toSorted(((_, _, u, v), (_, _, s, t)) =>
        Math.hypot(u -. 0.5, v -. 0.5) -. Math.hypot(s -. 0.5, t -. 0.5)
      )
    switch near[0] {
    | Some((_, _, u, v)) if Math.hypot(u -. 0.5, v -. 0.5) < 0.2 => {
        let (x, y, _, _) = near->Array.getUnsafe(0)
        ({x, y}: World.point)
      }
    | _ => {
        let ((l, r), (t, b)) = (xs(key), ys(key))
        {x: (l +. r) /. 2., y: (t +. b) /. 2.}
      }
    }
  }
  let takes = (key, x, y) => {
    expect(world.grabs(1, held(key), ~reach=10.)).toEqual(Some(key))
    world.drags(1, {x, y})
  }
  step("a finger takes {string} and goes to ({number},{number})", takes)
  step("a finger took {string} to ({number},{number})", (key, x, y) => {
    takes(key, x, y)
    waits(world, 1.)
  })
  step("the finger holds {string} at ({number},{number}), give or take {number}", (key, x, y, most: float) => {
    let at = held(key)
    expect(Math.hypot(at.x -. x, at.y -. y)).toBeLessThan(most)
  })
  step("the finger lets go", () => world.lets(1))
  step("a finger at ({number},{number}) takes nothing", (x, y) =>
    expect(world.grabs(1, {x, y}, ~reach=10.)).toEqual(None)
  )
  step("{string} is dropped", key => world.drops(key))
  step("a place stands from ({number},{number}) to ({number},{number})", (x, y, right, bottom) =>
    world.stands("b", Some({x, y, width: right -. x, height: bottom -. y}))
  )
  step("{string} is thrown soft, down at {number}", (key, speed) =>
    world.throws(key, rect, ~push={x: 0., y: speed}, ~spin=0., ~soft=0.5, ~life=None)
  )
  step("{string} is pushed by ({number},{number})", (key, x, y) => world.pushes(key, {x, y}))
  step("{string} gets the weight {number}", (key, weight) => world.weighs(key, weight))
  step("{string} is held", key => world.holds(key, true))
  step("{string} is held no more", key => world.holds(key, false))
  step("{string} has something under it", key => expect(world.lands(key)).toBe(true))
  step("{string} has nothing under it", key => expect(world.lands(key)).toBe(false))
  step("a line of ink {number} wide goes from ({number},{number}) to ({number},{number})", (
    width,
    x,
    y,
    right,
    bottom,
  ) => world.inks("line", Some(([{x, y}, {x: (x +. right) /. 2., y: (y +. bottom) /. 2.}, {x: right, y: bottom}], width))))
  step("the line of ink goes", () => world.inks("line", None))
  step("the place stands no more", () => world.stands("b", None))
  step("the world has no walls", () => world.walls(None))
  let between = ((from, to), low: float, high: float) =>
    expect(from >= low && to <= high).toBe(true)
  step("{string} is between y {number} and y {number}", (key, low, high) => between(ys(key), low, high))
  step("{string} is between x {number} and x {number}", (key, low, high) => between(xs(key), low, high))
  step("{string} gets less than {number} high", (key, most: float) => {
    let least = ref(high(key))
    for _ in 1 to 120 {
      waits(world, World.tick)
      least := Math.min(least.contents, high(key))
    }
    expect(least.contents).toBeLessThan(most)
  })
  step("after {number} s {string} is about {number} high", (seconds, key, wanted: float) => {
    waits(world, seconds)
    expect(Math.abs(high(key) -. wanted)).toBeLessThan(12.)
  })
  step("{string} is poked", key => world.pokes(key, rect, ~push={x: 300., y: 0.}, ~from={x: 100., y: 140.}))
  step("{string} moves by at least {number}", (key, least: float) => {
    let most = ref(0.)
    for _ in 1 to 20 {
      waits(world, World.tick)
      most := Math.max(most.contents, off(key))
    }
    expect(most.contents).toBeGreaterThan(least)
  })
  step("{string} is at most {number} from its own place", (key, most: float) =>
    expect(off(key)).toBeLessThan(most)
  )
  let gone = key => expect(world.acts(key)).toBe(false)
  step("{string} has no body", gone)
  step("after {number} s {string} has no body", (seconds, key) => {
    waits(world, seconds)
    gone(key)
  })
})
