// A game on a surface. An app starts it with one call, `pad.plays(game)`, on
// the content and the ink that are there. The game moves the view and gives
// looks to places: it never writes the ink or the items. So `stop` makes all
// whole again. The world of `@epure/physics` moves what breaks, falls and
// wobbles. The app gives its engine, `EpurePhysics.Engine.loads`, so the
// surface names no engine: an app with no game never bundles Rapier.

open Model

module World = EpurePhysics.World

type view = View.t

type size = {width: float, height: float}

/** An item, or a part of it, from the corner of the item's `rect`. With no
 * part, it is what the item shows: its body, or else its follow zone. With a
 * number in `copy`, it is a copy of that place, with its own look and body:
 * the content stays where it is. A copy is gone when its body is. */
type place = {item: string, part?: rect, copy?: int}

/** How a place looks. `crack` and `fade` go from 0 to 1. `shift` is in units,
 * and `turn` in radians, around the middle of the place. `color`, as
 * "#rrggbb", takes the place of black and gray: the white stays white, and ink
 * with a color of its own keeps it. `glow`,
 * from 0 to 1, is a halo of that color. */
type look = {
  crack?: float,
  fade?: float,
  shift?: point,
  scale?: float,
  turn?: float,
  color?: string,
  glow?: float,
}

/** What a game reads and does. */
type play<'stroke> = {
  items: unit => array<item>,
  /** The strokes that follow an item, as they were written. */
  ink: string => array<'stroke>,
  backdrop: unit => option<Backdrop.t>,
  view: unit => view,
  pane: unit => size,
  /** Where a place is now: none when its item is gone. */
  rectOf: place => option<rect>,
  /** The view goes to this rectangle, in `over` seconds: 0 jumps. */
  shows: (rect, ~over: float) => unit,
  looks: (place, look) => unit,
  /** The place falls apart. The pieces fly away from `from`, at about `force`
   * units a second, and fade after about `life` seconds: 4 with none. */
  breaks: (place, ~force: float, ~from: point, ~seed: int, ~pieces: int=?, ~life: float=?) => unit,
  /** The place falls whole, at this speed. `soft` goes from 0, hard, to 1. */
  throws: (place, ~push: point, ~spin: float, ~soft: float=?, ~life: float=?) => unit,
  /** The place wobbles as jelly, and comes to rest where it was. */
  pokes: (place, ~push: point, ~from: point) => unit,
  /** A finger, with the id of its pointer, takes the body at a point, or the
   * closest one at most `reach` units away: 12 with none. It answers the place
   * of the body: a place that fell, or a piece of one that broke. */
  grabs: (int, point, ~reach: float=?) => option<place>,
  /** The body follows the finger, and bounces on what it meets. */
  drags: (int, point) => unit,
  /** The finger lets go: the body flies on. */
  lets: int => unit,
  /** The body of a place gets this much more speed, in units a second. */
  pushes: (place, point) => unit,
  /** The gravity of the body of a place: 1 is all of it, 0 none, and less than
   * 0 makes it rise. */
  weighs: (place, float) => unit,
  /** The body of a place has something under it now. */
  lands: place => bool,
  /** The bodies bounce on the ink. The ink of a place that is hidden does not
   * count. */
  inks: bool => unit,
  /** The bodies bounce on this place, while it shows. */
  stands: (place, bool) => unit,
  /** The bodies stay in this rectangle. */
  walls: option<rect> => unit,
  /** In units for each second, each second: 900 down, until the game sets it. */
  gravity: point => unit,
  /** The place is whole again. */
  mends: place => unit,
}

/** What the surface calls. `frame` comes before each draw, with the time in
 * seconds on the clock of `performance.now()`. `touch` gets the pencil and the
 * fingers, in CSS pixels from the corner of the pane. With `writes`, the tray
 * shows, and the game tells for each contact of the pen if the pen writes.
 * While it writes, the fingers do nothing: a hand lies on the page. */
type turn = {
  frame: float => unit,
  touch?: Pointer.event => unit,
  writes?: Pointer.pointer => bool,
  stops?: unit => unit,
}

type game<'stroke> = play<'stroke> => turn

/** What a place does. A place that wobbles is still afterwards. One that
 * falls, whole or in pieces, stays hidden until `mends`. */
type act = Still | Wobbles | Falls

/** The break of a place, for its grains. */
type burst = {at: float, from: point, force: float, seed: int}

/** A place that has a look or a body. The surface hides it in the content,
 * and draws its picture. */
type actor = {
  key: string,
  place: place,
  mutable rect: rect,
  mutable look: look,
  mutable act: act,
  mutable burst: option<burst>,
  /** Its item is there. */
  mutable there: bool,
  /** The strokes that were in the place when its picture was taken: they are
   * hidden with it. A stroke written there later shows. */
  mutable known: Set.t<string>,
  /** How many of them are still there: an undo or the eraser changes it. */
  mutable inked: int,
  /** Counts the pictures that the place needs. */
  mutable version: int,
}

/** A stroke of the ink where it is now. The key changes when it moves. */
type trace = {id: string, key: string, points: unit => array<point>, width: float}

/** What the pad gives to a game. */
type host<'stroke> = {
  items: unit => array<item>,
  item: string => option<item>,
  ink: string => array<'stroke>,
  backdrop: unit => option<Backdrop.t>,
  view: unit => view,
  sees: view => unit,
  pane: unit => size,
  /** The strokes in a rectangle, by their ids. */
  inkIn: rect => array<string>,
  /** All the strokes: the same array while no stroke changed. */
  traces: unit => array<trace>,
}

/** Tells if the picture of a place shows something at a point of it, from
 * (0,0) to (1,1). */
type full = (float, float) => bool

type t = {
  world: World.t,
  actors: Map.t<string, actor>,
  /** The painter takes the picture of a place. None with no painter. */
  mutable pictures: option<actor => option<full>>,
  /** The gravity. */
  pull: unit => point,
  mutable now: float,
  frame: float => unit,
  touch: Pointer.event => unit,
  writes: option<Pointer.pointer => bool>,
  /** The pen touches a point: a body under it stops, for the pen to write on
   * it. */
  pins: point => unit,
  /** The points of a pen stroke on the body that stopped, where they are on
   * the content at rest. Those beside the body are none. */
  onBody: array<point> => option<array<option<point>>>,
  /** The strokes with these ids are on that body now. */
  sticks: array<string> => unit,
  /** The pen lifts: the body goes on a moment later, so a word can follow. */
  unpins: unit => unit,
  stop: unit => unit,
}

/** A body waits this long after the pen, in seconds. */
let waiting = 1.

/** The key of a place, the same one for its copies. */
let baseOf = ({item, ?part}: place) =>
  switch part {
  | None => item
  | Some({x, y, width, height}) =>
    `${item} ${[x, y, width, height]->Array.map(n => Float.toString(n))->Array.join(" ")}`
  }

let keyOf = (place: place) =>
  switch place.copy {
  | None => baseOf(place)
  | Some(number) => `${baseOf(place)} #${Int.toString(number)}`
  }

let rectIn = (item: item, part: option<rect>): rect =>
  switch part->Option.orElse(item.body)->Option.orElse(item.zone) {
  | Some(part) => {...part, x: item.rect.x +. part.x, y: item.rect.y +. part.y}
  | None => item.rect
  }

/** The view that shows a rectangle in the middle of the pane. */
let fits = (rect: rect, pane: size): view => {
  let zoom = Math.min(pane.width /. rect.width, pane.height /. rect.height)
  let zoom = Math.max(Shape.smallest, Math.min(zoom, Shape.largest))
  {
    x: rect.x +. (rect.width -. pane.width /. zoom) /. 2.,
    y: rect.y +. (rect.height -. pane.height /. zoom) /. 2.,
    zoom,
  }
}

/** A view on the way from one to another: the rectangle that it shows goes
 * straight. */
let between = (a: view, b: view, k): view => {
  let mix = (a, b) => a +. (b -. a) *. k
  let angle = mix(View.angleOf(a), View.angleOf(b))
  {
    x: mix(a.x, b.x),
    y: mix(a.y, b.y),
    zoom: 1. /. mix(1. /. a.zoom, 1. /. b.zoom),
    angle: ?(angle == 0. ? None : Some(angle)),
  }
}

let eases = k => k *. k *. (3. -. 2. *. k)

/** The triangles of a place: those of its bodies, or its rectangle with its
 * look. */
let draws = (game: t, actor: actor, corner: World.corner) => {
  let fade = 1. -. Math.max(0., Math.min(actor.look.fade->Option.getOr(0.), 1.))
  switch actor.act {
  | Wobbles | Falls => game.world.draws(actor.key, (x, y, u, v, a) => corner(x, y, u, v, a *. fade))
  | Still => {
      let {x, y, width, height} = actor.rect
      let {x: dx, y: dy} = actor.look.shift->Option.getOr({x: 0., y: 0.})
      let scale = actor.look.scale->Option.getOr(1.)
      let turn = actor.look.turn->Option.getOr(0.)
      let (c, s) = (Math.cos(turn) *. scale, Math.sin(turn) *. scale)
      let gives = (u, v) => {
        let (px, py) = ((u -. 0.5) *. width, (v -. 0.5) *. height)
        corner(
          x +. width /. 2. +. dx +. px *. c -. py *. s,
          y +. height /. 2. +. dy +. px *. s +. py *. c,
          u,
          v,
          fade,
        )
      }
      gives(0., 0.)
      gives(1., 0.)
      gives(0., 1.)
      gives(1., 0.)
      gives(1., 1.)
      gives(0., 1.)
    }
  }
}

/** Where a point is in the picture of a place, from (0,0) to (1,1), when one of
 * its triangles holds it. */
let uvAt = (draws: World.corner => unit, p: point): option<(float, float)> => {
  let corners = []
  draws((x, y, u, v, _) => corners->Array.push((x, y, u, v)))
  let found = ref(None)
  for index in 0 to corners->Array.length / 3 - 1 {
    if found.contents == None {
      let get = k => corners->Array.getUnsafe(index * 3 + k)
      let ((ax, ay, au, av), (bx, by, bu, bv), (cx, cy, cu, cv)) = (get(0), get(1), get(2))
      let all = (bx -. ax) *. (cy -. ay) -. (cx -. ax) *. (by -. ay)
      let b = ((p.x -. ax) *. (cy -. ay) -. (cx -. ax) *. (p.y -. ay)) /. all
      let c = ((bx -. ax) *. (p.y -. ay) -. (p.x -. ax) *. (by -. ay)) /. all
      if b >= -0.001 && c >= -0.001 && b +. c <= 1.001 {
        found := Some((au +. (bu -. au) *. b +. (cu -. au) *. c, av +. (bv -. av) *. b +. (cv -. av) *. c))
      }
    }
  }
  found.contents
}

/** The box around what a place draws now. */
let boxOf = (game: t, actor: actor): option<rect> => {
  let (xs, ys) = ([], [])
  draws(game, actor, (x, y, _, _, _) => {
    xs->Array.push(x)
    ys->Array.push(y)
  })
  if xs == [] {
    None
  } else {
    let (x, y) = (Math.minMany(xs), Math.minMany(ys))
    Some({x, y, width: Math.maxMany(xs) -. x, height: Math.maxMany(ys) -. y})
  }
}

/** The bodies that move now. */
let bodies = (game: t) => game.world.count()

/** The actors of now. */
let acting = (game: t) => game.actors->Map.values->Array.fromIterator

/** The actors that take the place of their content. */
let hiding = (game: t) => acting(game)->Array.filter(({there, place}) => there && place.copy == None)

/** The rectangles of the content that do not show. */
let hidden = (game: t) => hiding(game)->Array.map(actor => actor.rect)

let start = (host: host<'stroke>, world: World.t, game: game<'stroke>): t => {
  let actors: Map.t<string, actor> = Map.make()
  let standing: Map.t<string, place> = Map.make()
  let first = host.view()
  let way: ref<option<(view, view, option<float>, float)>> = ref(None)
  let last: ref<option<float>> = ref(None)
  let self: ref<option<t>> = ref(None)
  let pulls: ref<point> = ref({x: 0., y: 900.})
  // The ink stands, the strokes that stand with their keys, and what they were
  // made from.
  let inked = ref(false)
  let laid: Map.t<string, string> = Map.make()
  let from = ref(([], ""))
  let rectOf = ({item, ?part}: place) => host.item(item)->Option.map(item => rectIn(item, part))

  // The actor of a place, made when it has none. A place with no item has none.
  let actorOf = (place: place) => {
    let key = keyOf(place)
    switch (actors->Map.get(key), rectOf(place)) {
    | (Some(actor), _) => Some(actor)
    | (None, Some(rect)) => {
        let known = Set.fromArray(host.inkIn(rect))
        let actor = {key, place, rect, look: {}, act: Still, burst: None, there: true, known, inked: -1, version: 0}
        actors->Map.set(key, actor)
        Some(actor)
      }
    | (None, None) => None
    }
  }
  let mends = place => {
    let key = keyOf(place)
    world.drops(key)
    ignore(actors->Map.delete(key))
  }
  // A place that falls or that is gone acts again only after `mends`.
  let ready = (place, act) =>
    actorOf(place)->Option.forEach(actor =>
      if actor.act != Falls && actor.there {
        // The ink that was written on the place since then goes with it.
        if actor.act == Still {
          actor.known = Set.fromArray(host.inkIn(actor.rect))
          actor.version = actor.version + 1
        }
        act(actor)
      }
    )
  let play = {
    items: host.items,
    ink: host.ink,
    backdrop: host.backdrop,
    view: host.view,
    pane: host.pane,
    rectOf,
    shows: (rect, ~over) => {
      let to = fits(rect, host.pane())
      if over > 0. {
        way := Some((host.view(), to, None, over))
      } else {
        way := None
        host.sees(to)
      }
    },
    looks: (place, look) => {
      let whole = look == {}
      switch actors->Map.get(keyOf(place)) {
      | Some({act: Still}) if whole => mends(place)
      | None if whole => ()
      | _ => actorOf(place)->Option.forEach(actor => actor.look = look)
      }
    },
    breaks: (place, ~force, ~from, ~seed, ~pieces=24, ~life=4.) =>
      ready(place, actor => {
        let full = self.contents->Option.flatMap(game => game.pictures)->Option.flatMap(take => take(actor))
        world.breaks(
          actor.key,
          (actor.rect :> World.rect),
          ~from=(from :> World.point),
          ~force,
          ~seed,
          ~pieces,
          ~life,
          ~full,
        )
        actor.act = Falls
        actor.burst = last.contents->Option.map(at => {at, from, force, seed})
      }),
    throws: (place, ~push, ~spin, ~soft=0., ~life=?) =>
      ready(place, actor => {
        world.throws(actor.key, (actor.rect :> World.rect), ~push=(push :> World.point), ~spin, ~soft, ~life)
        actor.act = Falls
      }),
    pokes: (place, ~push, ~from) =>
      ready(place, actor => {
        world.pokes(
          actor.key,
          (actor.rect :> World.rect),
          ~push=(push :> World.point),
          ~from=(from :> World.point),
        )
        actor.act = Wobbles
      }),
    grabs: (finger, at, ~reach=12.) =>
      world.grabs(finger, (at :> World.point), ~reach)
      ->Option.flatMap(key => actors->Map.get(key))
      ->Option.map(actor => actor.place),
    drags: (finger, at) => world.drags(finger, (at :> World.point)),
    lets: finger => world.lets(finger),
    pushes: (place, speed) => world.pushes(keyOf(place), (speed :> World.point)),
    weighs: (place, weight) => world.weighs(keyOf(place), weight),
    lands: place => world.lands(keyOf(place)),
    inks: on => inked := on,
    stands: (place, on) => {
      let key = keyOf(place)
      if on {
        standing->Map.set(key, place)
      } else {
        ignore(standing->Map.delete(key))
        world.stands(key, None)
      }
    },
    walls: rect => world.walls((rect :> option<World.rect>)),
    gravity: pull => {
      world.gravity((pull :> World.point))
      pulls := pull
    },
    mends,
  }
  let turn = game(play)

  // The places follow their items. What fell stays hidden in the content.
  let follows = () => {
    actors
    ->Map.values
    ->Array.fromIterator
    ->Array.forEach(actor => {
      let moves = world.acts(actor.key)
      switch rectOf(actor.place) {
      | Some(rect) => {
          actor.there = true
          actor.rect = rect
        }
      | None => actor.there = false
      }
      if actor.act == Wobbles && !moves {
        actor.act = Still
      }
      let over = switch (actor.act, actor.there) {
      | (Falls, true) => actor.place.copy != None && !moves
      | (Falls, false) => !moves
      | (_, true) => actor.act == Still && actor.look == {}
      | (_, false) => true
      }
      if over {
        world.drops(actor.key)
        ignore(actors->Map.delete(actor.key))
      }
    })
    standing->Map.forEachWithKey((place, key) => {
      let falls = actors->Map.get(key)->Option.mapOr(false, actor => actor.act == Falls)
      world.stands(key, falls ? None : (rectOf(place) :> option<World.rect>))
    })
  }
  // The strokes that show stand. Only those that changed are laid again.
  let inks = () => {
    let traces = inked.contents ? host.traces() : []
    let hiding =
      actors->Map.values->Array.fromIterator->Array.filter(({there, place}) => there && place.copy == None)
    let sign = hiding->Array.map(({key, version}) => `${key} ${Int.toString(version)}`)->Array.join("\n")
    let (before, signed) = from.contents
    if (inked.contents || laid->Map.size > 0) && (traces !== before || sign != signed) {
      from := (traces, sign)
      let shown = Map.fromArray(
        traces
        ->Array.filter(({id}) => !(hiding->Array.some(({known}) => known->Set.has(id))))
        ->Array.map(trace => (trace.id, trace)),
      )
      laid
      ->Map.keys
      ->Array.fromIterator
      ->Array.forEach(id =>
        if !(shown->Map.has(id)) {
          world.inks(id, None)
          ignore(laid->Map.delete(id))
        }
      )
      shown->Map.forEachWithKey(({key, points, width}, id) =>
        if laid->Map.get(id) != Some(key) {
          world.inks(id, Some(((points() :> array<World.point>), width)))
          laid->Map.set(id, key)
        }
      )
    }
  }
  // A stroke on a place came or went: the place needs a new picture.
  let counted = ref([])
  let counts = () => {
    let traces = host.traces()
    let fresh = traces !== counted.contents
    counted := traces
    actors->Map.forEach(actor =>
      if fresh || actor.inked < 0 {
        let inked = traces->Array.filter(({id}) => actor.known->Set.has(id))->Array.length
        if actor.inked >= 0 && inked != actor.inked {
          actor.version = actor.version + 1
        }
        actor.inked = inked
      }
    )
  }

  // The body that the pen writes on, and when it goes on.
  let pinned: ref<option<(actor, option<float>)>> = ref(None)
  let frees = () => {
    pinned.contents->Option.forEach((({key}, _)) => world.holds(key, false))
    pinned := None
  }
  let pins = (p: point) => {
    let holds = ({x, y, width, height}: rect) =>
      p.x >= x && p.x <= x +. width && p.y >= y && p.y <= y +. height
    // The content is over the bodies.
    let covered =
      host.items()->Array.some(item =>
        holds(rectIn(item, None)) && !(actors->Map.has(item.id))
      )
    let under = covered
      ? None
      : actors
        ->Map.values
        ->Array.fromIterator
        ->Array.findLast(({key, act, there}) =>
          act == Falls && there && uvAt(corner => world.draws(key, corner), p) != None
        )
    switch (under, pinned.contents) {
    | (Some(actor), Some((before, _))) if before === actor => pinned := Some((actor, None))
    | _ => {
        frees()
        under->Option.forEach(actor => {
          world.holds(actor.key, true)
          pinned := Some((actor, None))
        })
      }
    }
  }
  let onBody = points =>
    switch pinned.contents {
    | Some(({key, rect}, None)) =>
      Some(
        points->Array.map(p =>
          uvAt(corner => world.draws(key, corner), p)->Option.map(((u, v)): point => {
            x: rect.x +. u *. rect.width,
            y: rect.y +. v *. rect.height,
          })
        ),
      )
    | _ => None
    }
  // The ink is on the place, so it is on each copy of it too.
  let sticks = ids =>
    pinned.contents->Option.forEach((({place}, _)) =>
      actors->Map.forEach(actor =>
        if baseOf(actor.place) == baseOf(place) {
          ids->Array.forEach(id => actor.known->Set.add(id))
        }
      )
    )
  let unpins = () =>
    switch pinned.contents {
    | Some((actor, None)) => pinned := Some((actor, Some(last.contents->Option.getOr(0.) +. waiting)))
    | _ => ()
    }
  let frame = now => {
    let since = last.contents->Option.mapOr(0., last => Math.max(0., now -. last))
    last := Some(now)
    self.contents->Option.forEach(game => game.now = now)
    follows()
    counts()
    inks()
    switch pinned.contents {
    | Some((_, Some(until))) if now > until => frees()
    | _ => ()
    }
    world.steps(since)
    switch way.contents {
    | Some((from, to, began, over)) => {
        let began = began->Option.getOr(now)
        let k = Math.min(1., (now -. began) /. over)
        way := (k < 1. ? Some((from, to, Some(began), over)) : None)
        host.sees(between(from, to, eases(k)))
      }
    | None => ()
    }
    turn.frame(now)
    follows()
  }
  let stop = () => {
    turn.stops->Option.forEach(stops => stops())
    actors->Map.keys->Array.fromIterator->Array.forEach(key => world.drops(key))
    actors->Map.clear
    host.sees(first)
  }
  let made = {
    world,
    actors,
    pictures: None,
    pull: () => pulls.contents,
    now: 0.,
    frame,
    touch: event => turn.touch->Option.forEach(touch => touch(event)),
    writes: turn.writes,
    pins,
    onBody,
    sticks,
    unpins,
    stop,
  }
  self := Some(made)
  made
}

/** What makes the world of a game: `EpurePhysics.Engine.loads`. It loads the
 * engine the first time. */
type engine = unit => promise<World.t>
