// The world on Rapier. Its soft bodies are its own: a grid of particles filled
// with triangles, and the picture of the place bends with these triangles.
// Rapier cuts no hard body, so the pieces of a break are cut here.

open World

/** Rapier counts in meters: this many units are one. */
let meter = 100.

type solid = {body: Rapier.body, pins: array<pin>, born: float, life: option<float>, floor: float}

/** A soft body. `rest` has the particles at rest, in units, and `uvs` where
 * they are in the picture. A held one wobbles where it is. */
type soft = {
  soft: Rapier.soft,
  cells: Uint32Array.t,
  rest: array<point>,
  uvs: array<point>,
  born: float,
  life: option<float>,
  held: bool,
  floor: float,
  size: rect,
}

type actor = Solids(array<solid>) | Soft(soft)

type hold = Hard(solid, float, float) | Loose(soft, array<float>, point)

/** What a finger holds, and where the finger is. */
type grab = {key: string, hold: hold, to: point}

/** The triangles of a soft body, about. */
let wanted = 60.

let get = (numbers, index) => numbers->TypedArray.get(index)->Option.getOr(0.)

/** The part of a convex polygon that is closer to `a` than to `b`. */
let closer = (corners: array<point>, a: point, b: point) => {
  let (mx, my) = ((a.x +. b.x) /. 2., (a.y +. b.y) /. 2.)
  let side = (p: point) => (p.x -. mx) *. (b.x -. a.x) +. (p.y -. my) *. (b.y -. a.y)
  let count = corners->Array.length
  corners->Array.flatMapWithIndex((p, index) => {
    let q = corners->Array.getUnsafe(mod(index + 1, count))
    let (sp, sq) = (side(p), side(q))
    let kept = sp <= 0. ? [p] : []
    if (sp < 0. && sq > 0.) || (sp > 0. && sq < 0.) {
      let k = sp /. (sp -. sq)
      [...kept, {x: p.x +. (q.x -. p.x) *. k, y: p.y +. (q.y -. p.y) *. k}]
    } else {
      kept
    }
  })
}

/** A rectangle cut into pieces: the Voronoi cells of random points. Half of
 * the points are near the hit, so the pieces are smaller there. */
let shatters = (rect: rect, hit: point, ~pieces, next: unit => float) => {
  let inside = (value, low, size) => Math.max(low, Math.min(value, low +. size))
  let sites = Array.fromInitializer(~length=pieces, (index): point => {
    let (a, b) = (next(), next())
    if mod(index, 2) == 0 {
      {x: rect.x +. a *. rect.width, y: rect.y +. b *. rect.height}
    } else {
      let far = a *. a *. 0.7
      let turn = b *. 2. *. Math.Constants.pi
      {
        x: inside(hit.x +. Math.cos(turn) *. far *. rect.width, rect.x, rect.width),
        y: inside(hit.y +. Math.sin(turn) *. far *. rect.height, rect.y, rect.height),
      }
    }
  })
  let whole: array<point> = [
    {x: rect.x, y: rect.y},
    {x: rect.x +. rect.width, y: rect.y},
    {x: rect.x +. rect.width, y: rect.y +. rect.height},
    {x: rect.x, y: rect.y +. rect.height},
  ]
  sites->Array.mapWithIndex((site, index) =>
    sites->Array.reduceWithIndex(whole, (cell, other, at) =>
      at == index || other == site ? cell : closer(cell, site, other)
    )
  )
}

let middle = (corners: array<point>): point => {
  let count = corners->Array.length->Int.toFloat
  let sum = corners->Array.reduce(({x: 0., y: 0.}: point), (sum, p) => {x: sum.x +. p.x, y: sum.y +. p.y})
  {x: sum.x /. count, y: sum.y /. count}
}

let make = (): t => {
  let vec = (x, y): Rapier.vec => {x: x /. meter, y: y /. meter}
  let space = Rapier.world(vec(0., 900.))
  space->Rapier.setTimestep(tick)
  let actors: Map.t<string, actor> = Map.make()
  let standing: Map.t<string, (rect, Rapier.collider)> = Map.make()
  let fence: ref<array<Rapier.collider>> = ref([])
  let now = ref(0.)
  let left = ref(0.)
  // The places whose bodies stop for now.
  let still: Set.t<string> = Set.make()
  let down: ref<point> = ref(({x: 0., y: 900.}: point))
  let hard = shape => shape->Rapier.bounce(0.35)->Rapier.friction(0.45)

  let blocks = ({x, y, width, height}: rect) =>
    space->Rapier.addStill(
      Rapier.box(width /. 2. /. meter, height /. 2. /. meter)
      ->Rapier.shapeAt((x +. width /. 2.) /. meter, (y +. height /. 2.) /. meter)
      ->hard,
    )

  let frees = actor =>
    switch actor {
    | Solids(solids) => solids->Array.forEach(({body}) => space->Rapier.removeBody(body))
    | Soft({soft}) => space->Rapier.removeSoft(soft)
    }
  let drops = key =>
    actors
    ->Map.get(key)
    ->Option.forEach(actor => {
      frees(actor)
      ignore(actors->Map.delete(key))
      ignore(still->Set.delete(key))
    })
  let count = () =>
    actors
    ->Map.values
    ->Array.fromIterator
    ->Array.reduce(0, (sum, actor) =>
      switch actor {
      | Solids(solids) => sum + solids->Array.length
      | Soft(_) => sum + 1
      }
    )

  // The oldest pieces go, until there is room for the new ones.
  let makesRoom = wanted => {
    let over = ref(count() + wanted - most)
    actors
    ->Map.entries
    ->Array.fromIterator
    ->Array.forEach(((key, actor)) =>
      switch actor {
      | Solids(solids) if over.contents > 0 => {
          let gone = Math.Int.min(over.contents, solids->Array.length)
          over := over.contents - gone
          frees(Solids(solids->Array.slice(~start=0, ~end=gone)))
          let kept = solids->Array.slice(~start=gone)
          kept == [] ? ignore(actors->Map.delete(key)) : actors->Map.set(key, Solids(kept))
        }
      | _ => ()
      }
    )
  }

  let solidOf = (rect: rect, corners: array<point>, ~vx, ~vy, ~spin, ~life) => {
    let center = middle(corners)
    let flat = corners->Array.flatMap(p => [(p.x -. center.x) /. meter, (p.y -. center.y) /. meter])
    Rapier.hull(Float32Array.fromArray(flat))->Option.map(shape => {
      let body =
        space->Rapier.createBody(
          Rapier.dynamic()
          ->Rapier.careful
          ->Rapier.at(center.x /. meter, center.y /. meter)
          ->Rapier.speed(vx /. meter, vy /. meter)
          ->Rapier.spin(spin),
        )
      ignore(space->Rapier.addShape(shape->hard, body))
      let pins = corners->Array.map(p => {
        dx: p.x -. center.x,
        dy: p.y -. center.y,
        u: (p.x -. rect.x) /. rect.width,
        v: (p.y -. rect.y) /. rect.height,
      })
      {body, pins, born: now.contents, life, floor: rect.y +. far}
    })
  }

  let breaks = (key, rect: rect, ~from: point, ~force, ~seed, ~pieces, ~life, ~full) => {
    drops(key)
    let pieces = Math.Int.max(2, Math.Int.min(pieces, most))
    makesRoom(pieces)
    let next = random(seed)
    let reach = Math.hypot(rect.width, rect.height)
    let solids = shatters(rect, from, ~pieces, next)->Array.filterMap(corners => {
      let (speed, side, spin, age) = (next(), next(), next(), next())
      let center = middle(corners)
      let pins = corners->Array.map(p => {
        dx: 0.,
        dy: 0.,
        u: (p.x -. rect.x) /. rect.width,
        v: (p.y -. rect.y) /. rect.height,
      })
      if corners->Array.length > 2 && full->Option.mapOr(true, full => shows(pins, full)) {
        let (dx, dy) = (center.x -. from.x, center.y -. from.y)
        let speed = force *. (0.4 +. 0.9 *. speed) /. (1. +. Math.hypot(dx, dy) /. reach)
        let turn = Math.atan2(~y=dy, ~x=dx) +. (side -. 0.5) *. 0.9
        solidOf(
          rect,
          corners,
          ~vx=Math.cos(turn) *. speed,
          ~vy=Math.sin(turn) *. speed,
          ~spin=(spin -. 0.5) *. force /. 25.,
          ~life=Some(life *. (0.8 +. 0.4 *. age)),
        )
      } else {
        None
      }
    })
    if solids != [] {
      actors->Map.set(key, Solids(solids))
    }
  }

  let softens = (rect: rect, ~soft, ~held, ~life) => {
    let {x, y, width, height} = rect
    let cell = Math.sqrt(width *. height /. wanted)
    // The stiffness goes from 600 to 40, and a higher box needs more of it.
    // Refused: soft springs in place of the elastic material. Such a box sank
    // into the floor. Refused: the room that Rapier puts around a body, 8
    // units: the box did not fit its card.
    let material = Rapier.material()
    let soft = Math.max(0., Math.min(soft, 1.))
    material->Rapier.setStiff(600. *. Math.pow(1. /. 15., ~exp=soft) *. height /. meter)
    material->Rapier.setFirm(0.4)
    material->Rapier.setDamping(0.1)
    let side = long => Math.Int.max(4, Math.Int.min(12, Math.round(long /. cell)->Float.toInt + 1))
    let desc =
      Rapier.grid(
        vec(x +. width /. 2., y +. height /. 2.),
        vec(width /. 2., height /. 2.),
        side(width),
        side(height),
      )
      ->Rapier.mass(width *. height /. meter /. meter)
      ->Rapier.made(material)
      ->Rapier.rubber
      ->Rapier.fem
      ->Rapier.matching(false)
      ->Rapier.radius(1. /. meter)
    let body =
      space->Rapier.createSoft(
        held
          ? desc->Rapier.noSurface->Rapier.weight(0.)
          : desc->Rapier.surface(Rapier.box(1., 1.)->Rapier.bounce(0.2)->Rapier.friction(0.6)),
      )
    let at = body->Rapier.particles
    let rest = Array.fromInitializer(~length=TypedArray.length(at) / 2, (index): point => {
      x: get(at, index * 2) *. meter,
      y: get(at, index * 2 + 1) *. meter,
    })
    {
      soft: body,
      cells: body->Rapier.cells,
      rest,
      uvs: rest->Array.map((p): point => {x: (p.x -. x) /. width, y: (p.y -. y) /. height}),
      born: now.contents,
      life,
      held,
      floor: y +. far,
      size: rect,
    }
  }

  let throws = (key, rect: rect, ~push: point, ~spin, ~soft, ~life) => {
    drops(key)
    let {x, y, width, height} = rect
    if soft > 0. {
      let soft = softens(rect, ~soft, ~held=false, ~life)
      let (cx, cy) = (x +. width /. 2., y +. height /. 2.)
      soft.rest->Array.forEachWithIndex((p, index) =>
        soft.soft->Rapier.setSpeed(
          index,
          vec(push.x -. (p.y -. cy) *. spin, push.y +. (p.x -. cx) *. spin),
        )
      )
      actors->Map.set(key, Soft(soft))
    } else {
      solidOf(
        rect,
        [{x, y}, {x: x +. width, y}, {x: x +. width, y: y +. height}, {x, y: y +. height}],
        ~vx=push.x,
        ~vy=push.y,
        ~spin,
        ~life,
      )->Option.forEach(solid => actors->Map.set(key, Solids([solid])))
    }
  }

  let pokes = (key, rect: rect, ~push: point, ~from: point) => {
    // A second poke pushes the body that already wobbles.
    let soft = switch actors->Map.get(key) {
    | Some(Soft({held: true} as soft)) => {...soft, born: now.contents}
    | _ => {
        drops(key)
        softens(rect, ~soft=0.8, ~held=true, ~life=Some(poking))
      }
    }
    actors->Map.set(key, Soft(soft))
    let reach = Math.hypot(rect.width, rect.height) /. 2.
    let speeds = soft.soft->Rapier.speeds
    soft.rest->Array.forEachWithIndex((p, index) => {
      let near = Math.exp(-.Math.hypot(p.x -. from.x, p.y -. from.y) /. reach)
      soft.soft->Rapier.setSpeed(
        index,
        {
          x: get(speeds, index * 2) +. push.x *. near /. meter,
          y: get(speeds, index * 2 + 1) +. push.y *. near /. meter,
        },
      )
    })
  }

  // A held body goes back to its place: a spring for each particle.
  let holds = ({soft, rest}: soft) => {
    let (at, speeds) = (soft->Rapier.particles, soft->Rapier.speeds)
    let turn = 2. *. Math.Constants.pi *. 3.
    let (pull, slow) = (turn *. turn *. tick, 2. *. 0.14 *. turn *. tick)
    rest->Array.forEachWithIndex((p, index) => {
      let next = (place, home) =>
        get(speeds, place) *. (1. -. slow) -. (get(at, place) -. home /. meter) *. pull
      soft->Rapier.setSpeed(index, {x: next(index * 2, p.x), y: next(index * 2 + 1, p.y)})
    })
  }

  let stands = (key, rect: option<rect>) => {
    let before = standing->Map.get(key)
    if before->Option.map(((rect, _)) => rect) != rect {
      before->Option.forEach(((_, shape)) => space->Rapier.removeShape(shape, true))
      switch rect {
      | Some(rect) => standing->Map.set(key, (rect, blocks(rect)))
      | None => ignore(standing->Map.delete(key))
      }
    }
  }

  let fenced = ref(None)
  let walls = (rect: option<rect>) =>
    if rect != fenced.contents {
      fenced := rect
      fence.contents->Array.forEach(shape => space->Rapier.removeShape(shape, true))
      fence := rect->Option.mapOr([], rect => around(rect)->Array.map(blocks))
    }

  // The bodies whose life is over go, and those that fell too far.
  let clears = () => {
    let over = (born, life, floor, y) =>
      life->Option.mapOr(false, life => now.contents -. born > life) || y *. meter > floor
    actors
    ->Map.entries
    ->Array.fromIterator
    ->Array.forEach(((key, actor)) =>
      switch actor {
      | Solids(solids) => {
          let kept = solids->Array.filter(({body, born, life, floor}) => {
            let gone = over(born, life, floor, (body->Rapier.place).y)
            if gone {
              space->Rapier.removeBody(body)
            }
            !gone
          })
          if kept == [] {
            ignore(actors->Map.delete(key))
          } else if kept->Array.length < solids->Array.length {
            actors->Map.set(key, Solids(kept))
          }
        }
      | Soft({soft, born, life, floor}) =>
        if over(born, life, floor, get(soft->Rapier.particles, 1)) {
          drops(key)
        }
      }
    )
  }

  let alpha = (born, life) =>
    life->Option.mapOr(1., life => Math.max(0., Math.min(1., (born +. life -. now.contents) /. fading)))

  let drawsSolid = ({body, pins, born, life}: solid, corner: corner) => {
    let a = alpha(born, life)
    let (at, turn) = (body->Rapier.place, body->Rapier.rotation)
    let (c, s) = (Math.cos(turn), Math.sin(turn))
    let gives = index => {
      let {dx, dy, u, v} = pins->Array.getUnsafe(index)
      corner(at.x *. meter +. dx *. c -. dy *. s, at.y *. meter +. dx *. s +. dy *. c, u, v, a)
    }
    for index in 1 to pins->Array.length - 2 {
      gives(0)
      gives(index)
      gives(index + 1)
    }
  }

  let drawsSoft = ({soft, cells, uvs, born, life, held}: soft, corner: corner) => {
    // A body that wobbles in its place does not fade.
    let a = held ? 1. : alpha(born, life)
    let at = soft->Rapier.particles
    for index in 0 to TypedArray.length(cells) - 1 {
      let one = cells->TypedArray.get(index)->Option.getOr(0)
      let uv = uvs->Array.getUnsafe(one)
      corner(get(at, one * 2) *. meter, get(at, one * 2 + 1) *. meter, uv.x, uv.y, a)
    }
  }

  let draws = (key, corner: corner) =>
    switch actors->Map.get(key) {
    | Some(Solids(solids)) => solids->Array.forEach(solid => drawsSolid(solid, corner))
    | Some(Soft(soft)) => drawsSoft(soft, corner)
    | None => ()
    }

  let holdsSolid = ({body} as solid: solid, p: point) => {
    let at = body->Rapier.place
    let turn = -.(body->Rapier.rotation)
    let (dx, dy) = (p.x -. at.x *. meter, p.y -. at.y *. meter)
    let (c, s) = (Math.cos(turn), Math.sin(turn))
    Hard(solid, dx *. c -. dy *. s, dx *. s +. dy *. c)
  }
  let points = numbers =>
    Array.fromInitializer(~length=TypedArray.length(numbers) / 2, (index): point => {
      x: get(numbers, index * 2) *. meter,
      y: get(numbers, index * 2 + 1) *. meter,
    })
  let partsOf = (soft: soft) => points(soft.soft->Rapier.particles)
  let speedsOf = (soft: soft) => points(soft.soft->Rapier.speeds)
  let pushHere = (soft: soft, index, {x, y}: point) => {
    soft.soft->Rapier.wakes
    soft.soft->Rapier.setSpeed(index, vec(x, y))
  }

  // A point of a body away from its center is lighter than the body.
  let pullsSolid = ({body}: solid, dx, dy, to) => {
    let (place, turn) = (body->Rapier.place, body->Rapier.rotation)
    let (c, s) = (Math.cos(turn), Math.sin(turn))
    let at: point = {
      x: place.x *. meter +. dx *. c -. dy *. s,
      y: place.y *. meter +. dx *. s +. dy *. c,
    }
    let (center, speed, spin) = (body->Rapier.center, body->Rapier.speedOf, body->Rapier.spinOf)
    let (rx, ry) = (at.x /. meter -. center.x, at.y /. meter -. center.y)
    let speed: point = {x: (speed.x -. spin *. ry) *. meter, y: (speed.y +. spin *. rx) *. meter}
    let mass = body->Rapier.massOf
    let felt = mass /. (1. +. (rx *. rx +. ry *. ry) *. mass /. body->Rapier.inertia)
    let {x, y} = pull(~at, ~speed, ~to)
    body->Rapier.impulse(vec(x *. felt, y *. felt), vec(at.x, at.y))
  }
  let holdsSoft = (soft: soft, p: point) => {
    let parts = partsOf(soft)
    let weights = feels(parts, p, soft.size)
    let at = weighted(parts, weights)
    Loose(soft, weights, {x: p.x -. at.x, y: p.y -. at.y})
  }
  let pullsSoft = (soft: soft, weights, off: point, to) => {
    let at = weighted(partsOf(soft), weights)
    let speeds = speedsOf(soft)
    let {x, y} = pull(
      ~at={x: at.x +. off.x, y: at.y +. off.y},
      ~speed=weighted(speeds, weights),
      ~to,
    )
    speeds->Array.forEachWithIndex((speed, index) => {
      let k = weights->Array.getUnsafe(index)
      pushHere(soft, index, {x: speed.x +. x *. k, y: speed.y +. y *. k})
    })
  }

  // What each finger holds. A point of a hard body is from its center. A soft
  // body has the weight of each part, and the way from their middle to the
  // finger.
  let grabs: Map.t<int, grab> = Map.make()

  let takes = (finger, p: point, ~reach) => {
    let best = ref(None)
    let tries = (key, draws, hold) => {
      let far = away(draws, p)
      if far <= reach && best.contents->Option.mapOr(true, ((least, _, _)) => far < least) {
        best := Some((far, key, hold))
      }
    }
    actors->Map.forEachWithKey((actor, key) =>
      switch actor {
      | Solids(solids) =>
        solids->Array.forEach(solid => tries(key, corner => drawsSolid(solid, corner), () => holdsSolid(solid, p)))
      | Soft({held: true}) => ()
      | Soft(soft) => tries(key, corner => drawsSoft(soft, corner), () => holdsSoft(soft, p))
      }
    )
    best.contents->Option.map(((_, key, hold)) => {
      grabs->Map.set(finger, {key, hold: hold(), to: p})
      key
    })
  }
  let drags = (finger, to) =>
    grabs->Map.get(finger)->Option.forEach(grab => grabs->Map.set(finger, {...grab, to}))

  // Each finger pulls what it holds. A body that is gone lets go.
  let pulls = () =>
    grabs->Map.entries->Array.fromIterator->Array.forEach(((finger, {key, hold, to})) => {
      let to = inside(to, fenced.contents)
      switch (hold, actors->Map.get(key)) {
      | _ if still->Set.has(key) => ()
      | (Hard(solid, dx, dy), Some(Solids(solids))) if solids->Array.some(({body}) => body === solid.body) =>
        pullsSolid(solid, dx, dy, to)
      | (Loose(soft, weights, off), Some(Soft(now))) if now.soft === soft.soft => pullsSoft(soft, weights, off, to)
      | _ => ignore(grabs->Map.delete(finger))
      }
    })

  let pushes = (key, {x, y}: point) =>
    switch actors->Map.get(key) {
    | _ if still->Set.has(key) => ()
    | Some(Solids(solids)) =>
      solids->Array.forEach(({body}) => {
        let speed = body->Rapier.speedOf
        body->Rapier.setBodySpeed({x: speed.x +. x /. meter, y: speed.y +. y /. meter})
      })
    | Some(Soft(soft)) =>
      speedsOf(soft)->Array.forEachWithIndex((speed, index) =>
        pushHere(soft, index, {x: speed.x +. x, y: speed.y +. y})
      )
    | None => ()
    }

  // Rapier sets the weight of a soft body only when it is made. So a soft body
  // with another weight gets the difference at each tick.
  let weights: Map.t<string, float> = Map.make()
  let weighs = (key, weight) => {
    weight == 1. ? ignore(weights->Map.delete(key)) : weights->Map.set(key, weight)
    switch actors->Map.get(key) {
    | Some(Solids(solids)) => solids->Array.forEach(({body}) => body->Rapier.setWeight(weight))
    | _ => ()
    }
  }
  let floats = () =>
    weights
    ->Map.entries
    ->Array.fromIterator
    ->Array.forEach(((key, weight)) =>
      switch actors->Map.get(key) {
      | Some(Soft(_)) => {
          let k = (weight -. 1.) *. tick
          pushes(key, {x: down.contents.x *. k, y: down.contents.y *. k})
        }
      | Some(Solids(_)) => ()
      | None => ignore(weights->Map.delete(key))
      }
    )

  let halts = (key, on) => {
    on ? still->Set.add(key) : ignore(still->Set.delete(key))
    switch actors->Map.get(key) {
    | Some(Solids(solids)) => solids->Array.forEach(({body}) => body->Rapier.enable(!on))
    | Some(Soft({soft})) => soft->Rapier.enableSoft(!on)
    | None => ignore(still->Set.delete(key))
    }
  }

  // Something is under a body: a contact on its lower side that faces down.
  let lands = key => {
    let long = Math.max(Math.hypot(down.contents.x, down.contents.y), 1.)
    let (gx, gy) = (down.contents.x /. long, down.contents.y /. long)
    let under = (shape, center: Rapier.vec) => {
      let found = ref(false)
      space->Rapier.touching(shape, other =>
        space->Rapier.contacts(shape, other, contact => {
          let normal = contact->Rapier.normal
          if Math.abs(normal.x *. gx +. normal.y *. gy) > 0.5 {
            for index in 0 to contact->Rapier.count - 1 {
              let at = contact->Rapier.point(index)
              let below = (at.x -. center.x) *. gx +. (at.y -. center.y) *. gy
              if below > 0. && contact->Rapier.gap(index) < 0.02 {
                found := true
              }
            }
          }
        })
      )
      found.contents
    }
    switch actors->Map.get(key) {
    | Some(Solids(solids)) =>
      solids->Array.some(({body}) => under(body->Rapier.shapeOf, body->Rapier.center))
    | Some(Soft({soft})) =>
      soft->Rapier.surfaceOf->Option.mapOr(false, shape => under(shape, soft->Rapier.centerOf))
    | None => false
    }
  }

  // A line of ink is a chain of thin sticks with round ends.
  let drawn: Map.t<string, array<Rapier.collider>> = Map.make()
  let inks = (key, line: option<(array<point>, float)>) => {
    drawn
    ->Map.get(key)
    ->Option.forEach(shapes => {
      shapes->Array.forEach(shape => space->Rapier.removeShape(shape, true))
      ignore(drawn->Map.delete(key))
    })
    line->Option.forEach(((points, width)) => {
      let radius = Math.max(width /. 2., 1.) /. meter
      let points = simpler(points, ~loose=0.75)
      let puts = (shape, x, y) =>
        space->Rapier.addStill(shape->Rapier.shapeAt(x /. meter, y /. meter)->hard)
      let shapes = switch points {
      | [] => []
      | [{x, y}] => [puts(Rapier.ball(radius), x, y)]
      | points =>
        points
        ->Array.slice(~start=1)
        ->Array.mapWithIndex((b, index) => {
          let a = points->Array.getUnsafe(index)
          let (dx, dy) = (b.x -. a.x, b.y -. a.y)
          let turn = Math.atan2(~y=dy, ~x=dx) -. Math.Constants.pi /. 2.
          puts(
            Rapier.capsule(Math.hypot(dx, dy) /. 2. /. meter, radius)->Rapier.turned(turn),
            (a.x +. b.x) /. 2.,
            (a.y +. b.y) /. 2.,
          )
        })
      }
      drawn->Map.set(key, shapes)
    })
  }

  let steps = seconds => {
    // A page that slept does not catch up.
    left := Math.min(left.contents +. seconds, 4. *. tick)
    while left.contents >= tick -. 1e-6 {
      left := left.contents -. tick
      now := now.contents +. tick
      pulls()
      floats()
      actors
      ->Map.values
      ->Array.fromIterator
      ->Array.forEach(actor =>
        switch actor {
        | Soft({held: true} as soft) => holds(soft)
        | _ => ()
        }
      )
      space->Rapier.step
      clears()
    }
  }

  {
    breaks,
    throws,
    pokes,
    grabs: takes,
    drags,
    lets: finger => ignore(grabs->Map.delete(finger)),
    drops,
    stands,
    walls,
    gravity: ({x, y} as given) => {
      down := given
      space->Rapier.setGravity(vec(x, y))
    },
    pushes,
    weighs,
    holds: halts,
    lands,
    inks,
    steps,
    acts: key => actors->Map.has(key),
    count,
    draws,
    ends: () => space->Rapier.free,
  }
}

/** The engine loads once. A second load, while the first one runs, would put
 * another engine under the worlds of the first. */
let engine: Lazy.t<promise<unit>> = Lazy.make(() => Rapier.init())

let ready = async () => {
  await Lazy.get(engine)
  warmed(make)
}
