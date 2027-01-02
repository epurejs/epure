open EpureVitest

// Steps for Painting.feature. The view is at the top left corner with zoom
// 1, so screen points and pad points are the same, and it is 1024 by 768.
// After each act, the finished ink and the live stroke follow the pad, as
// the painter does.

given("a blank pad", ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let ribbons = Ribbons.make()
  let live = Ribbons.live()
  let looks: Ribbons.looks = (stroke, ~depth) =>
    Look.make(stroke, ~theme=pad.theme, ~tokens=pad.tokens, ~settings=pad.settings, ~depth)
  let follows = () => {
    pad.live->Option.forEach(live => ribbons.fresh->Set.add(live.id))
    Ribbons.syncs(ribbons, pad, ~looks)
    Ribbons.lives(
      live,
      pad.live,
      ~tail=pad.tail,
      ~looks,
      ~normal=pad.settings.normal,
      ~seed=Ribbons.nextRow(ribbons),
    )
  }
  let named = Dict.make()
  let draws = text => {
    Fixture.draws(pad, Fixture.points(text))
    follows()
  }
  let drawsNamed = (name, text) => {
    draws(text)
    pad.strokes->Array.at(-1)->Option.forEach(last => named->Dict.set(name, last.id))
  }
  let idOf = name => named->Dict.get(name)->Option.getOrThrow(~message=`no stroke ${name}`)
  let nameOf = id =>
    named->Dict.toArray->Array.find(((_, one)) => one == id)->Option.mapOr(id, ((name, _)) => name)
  let point = (x, y): Gesture.spot => {x, y}
  let view = (): Ink.bounds => {
    let {x, y, zoom} = pad.view
    {left: x, top: y, right: x +. 1024. /. zoom, bottom: y +. 768. /. zoom}
  }
  let firstColor = () => {
    let color = Ribbons.colorOf(ribbons, 0)
    (color.r, color.g, color.b, color.a)
  }
  let curves = () => {
    let last = pad.strokes->Array.at(-1)->Option.getOrThrow(~message="the pad has no stroke")
    Ribbons.curvesOf(ribbons, pad, last.id)
  }

  step("I set the width to {number}", width => pad.sets({...pad.settings, width}))
  step("the theme is dark", () => pad.theme = "dark")
  step("the host lays a backdrop", () => pad.lays(Some({paper: "white", tiles: [], kept: []})))
  step("the host turns the glaze on", () => pad.glaze = true)
  let page = (x, y, width, height): Backdrop.tile => {
    key: "page",
    image: Backdrop.image("page"),
    x,
    y,
    width,
    height,
  }
  step("the host lays a page of {number} by {number} at ({number},{number})", (
    width,
    height,
    x,
    y,
  ) => pad.lays(Some({paper: "#e9e6df", tiles: [page(x, y, width, height)], kept: []})))
  step("the host lays a page of {number} by {number} at ({number},{number}) as the ground", (
    width,
    height,
    x,
    y,
  ) => pad.lays(Some({paper: "#e9e6df", ground: [page(x, y, width, height)], tiles: [], kept: []})))
  let blendAt = (x, y) =>
    Pad.pagesIn(pad, ~view={left: x, top: y, right: x, bottom: y}) == []
      ? Some(Effect.Over)
      : Pad.glazes(pad)
  step("the ink multiplies at ({number},{number})", (x, y) =>
    expect(blendAt(x, y)).toEqual(Some(Effect.Multiply))
  )
  step("the ink screens at ({number},{number})", (x, y) =>
    expect(blendAt(x, y)).toEqual(Some(Effect.Screen))
  )
  step("the ink covers at ({number},{number})", (x, y) =>
    expect(blendAt(x, y)).toEqual(Some(Effect.Over))
  )
  step("the ink is laid once and multiplies the page", () =>
    expect(Pad.glazes(pad)).toEqual(Some(Effect.Multiply))
  )
  step("the ink is laid once and screens the page", () =>
    expect(Pad.glazes(pad)).toEqual(Some(Effect.Screen))
  )
  step("the ink is drawn straight on the canvas", () => expect(Pad.glazes(pad)).toEqual(None))
  step("the host loads a watercolor stroke through {string}", text => {
    pad.loads([{id: "1", order: 16, raw: Fixture.points(text), brush: Brush.watercolor}])
    follows()
  })

  step("the pen taps ({number},{number})", (x, y) => {
    Fixture.draws(pad, [{x, y, p: 1.}])
    follows()
  })
  step("the pen draws through {string}", draws)
  step("the pen drew a stroke {string} through {string}", drawsNamed)
  step("the pen draws a stroke {string} through {string}", drawsNamed)
  step("the pen draws a circle of radius {number} around ({number},{number})", (r, cx, cy) => {
    Fixture.draws(
      pad,
      Array.fromInitializer(
        ~length=361,
        index => {
          let angle = Int.toFloat(index) *. Math.Constants.pi /. 180.
          ({x: cx +. r *. Math.cos(angle), y: cy +. r *. Math.sin(angle), p: 1.}: Ink.point)
        },
      ),
    )
    follows()
  })
  step(
    "the pen draws a half circle of radius {number} from ({number},{number}) over ({number},{number}) to ({number},{number})",
    (r, x0, y0, xm, ym, x1, y1) => {
      let cx = (x0 +. x1) /. 2.
      let cy = (y0 +. y1) /. 2.
      let start = Math.atan2(~y=y0 -. cy, ~x=x0 -. cx)
      let middle = turn => (
        cx +. r *. Math.cos(start +. turn /. 2.),
        cy +. r *. Math.sin(start +. turn /. 2.),
      )
      let (mx, my) = middle(Math.Constants.pi)
      let turn = Math.hypot(mx -. xm, my -. ym) < 1. ? Math.Constants.pi : -.Math.Constants.pi
      Fixture.draws(
        pad,
        Array.fromInitializer(
          ~length=181,
          index => {
            let angle = start +. turn *. Int.toFloat(index) /. 180.
            ({x: cx +. r *. Math.cos(angle), y: cy +. r *. Math.sin(angle), p: 1.}: Ink.point)
          },
        ),
      )
      follows()
    },
  )
  step("I zoom to {number}", zoom => {
    pad.view = {...pad.view, zoom}
    follows()
  })
  step("I pan the view to ({number},{number})", (x, y) => {
    pad.view = {...pad.view, x, y}
    follows()
  })
  let checks = []
  step("the pen writes through {string} without lifting", text => {
    let points = Fixture.points(text)
    let at = (p: Ink.point) => Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=p.x, ~y=p.y)
    pad.takes(Down(at(points->Array.getUnsafe(0))))
    follows()
    points->Array.forEachWithIndex(
      (p, index) =>
        if index > 0 {
          let frozen = live.frozen
          let before = Ribbons.liveCurves(live)->Array.slice(~start=0, ~end=frozen)
          pad.takes(Move(at(p)))
          follows()
          checks->Array.push(
            live.written >= frozen &&
              Ribbons.liveCurves(live)->Array.slice(~start=0, ~end=frozen) == before,
          )
        },
    )
  })
  step("the pen has the opacity {number}%", percent =>
    pad.sets({...pad.settings, opacity: percent /. 100.})
  )
  // A curve's depth is the depth of its stroke's row: the fourth float.
  step("every curve of the live ribbon has the same depth", () => {
    let lines = live.lines
    let depths = Array.fromInitializer(
      ~length=lines.curves.count,
      curve => Lines.float(lines.strokes, Lines.strokeOf(lines, curve), 4),
    )
    expect((depths->Array.length > 1, Set.fromArray(depths)->Set.size)).toEqual((true, 1))
  })
  step("the live ribbon froze at least {number} curve", (count: int) =>
    expect(live.frozen >= count).toBe(true)
  )
  step("each new point leaves the curves the live ribbon sent before the tail as they were", () => {
    expect(checks->Array.length > 0).toBe(true)
    expect(checks->Array.every(kept => kept)).toBe(true)
  })
  let goes = (x0, y0, p0, x1, y1, p1) => {
    let at = (x, y, pressure) => Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x, ~y, ~pressure)
    pad.takes(Down(at(x0, y0, p0)))
    for index in 1 to 20 {
      let t = Int.toFloat(index) /. 20.
      pad.takes(Move(at(x0 +. (x1 -. x0) *. t, y0 +. (y1 -. y0) *. t, p0 +. (p1 -. p0) *. t)))
    }
    follows()
  }
  step("the pen goes down at ({number},{number}) and moves to ({number},{number})", (
    x0,
    y0,
    x1,
    y1,
  ) => goes(x0, y0, 1., x1, y1, 1.))
  step(
    "the pen goes down at ({number},{number}) at pressure {number} and moves to ({number},{number}) at pressure {number}",
    goes,
  )
  step("I turn the pressure on", () => pad.sets({...pad.settings, pressure: true}))
  step("I set the normal pressure to {number}", normal => {
    pad.sets({...pad.settings, normal})
    follows()
  })
  step(
    "the pen draws through ({number},{number}) at pressure {number} and ({number},{number}) at pressure {number}",
    (x0, y0, p0, x1, y1, p1) => {
      Fixture.draws(pad, [{x: x0, y: y0, p: p0}, {x: x1, y: y1, p: p1}])
      follows()
    },
  )
  let paints = text => {
    pad.sets({...pad.settings, tool: "paint"})
    draws(text)
    pad.sets({...pad.settings, tool: "ink"})
  }
  step("the paint tool draws through {string}", paints)
  step("the paint tool drew through {string}", paints)
  let rubs = (x0, y0, x1, y1) => {
    pad.sets({...pad.settings, tool: "eraser"})
    Fixture.draws(
      pad,
      Array.fromInitializer(~length=101, index => {
        let t = Int.toFloat(index) /. 100.
        ({x: x0 +. (x1 -. x0) *. t, y: y0 +. (y1 -. y0) *. t, p: 1.}: Ink.point)
      }),
    )
    pad.sets({...pad.settings, tool: "ink"})
    follows()
  }
  step("the eraser goes from ({number},{number}) to ({number},{number})", rubs)
  step("the eraser went from ({number},{number}) to ({number},{number})", rubs)
  step("one finger circled through {string}", text => {
    Fixture.traces(pad, Fixture.points(text))
    follows()
  })
  step("I delete the selection", () => {
    pad.deletes()
    follows()
  })
  step("one finger drags from ({number},{number}) to ({number},{number}) and stays down", (
    x0,
    y0,
    x1,
    y1,
  ) => {
    let id = Fixture.finger()
    let at = (x, y) => Fixture.pointer(~id, ~kind=Touch, ~x, ~y)
    pad.takes(Down(at(x0, y0)))
    [0.25, 0.5, 0.75, 1.]->Array.forEach(
      t => pad.takes(Move(at(x0 +. (x1 -. x0) *. t, y0 +. (y1 -. y0) *. t))),
    )
    follows()
  })

  step("the pen writes through {string} from {number} s to {number} s", (text, from, until) => {
    let points = Fixture.points(text)
    let a = points->Array.getUnsafe(0)
    let b = points->Array.at(-1)->Option.getOrThrow
    let at = k => {
      let k = Int.toFloat(k) /. 20.
      Fixture.pointer(
        ~id=Fixture.pen,
        ~kind=Pen,
        ~x=a.x +. (b.x -. a.x) *. k,
        ~y=a.y +. (b.y -. a.y) *. k,
        ~t=(from +. (until -. from) *. k) *. 1000.,
      )
    }
    pad.takes(Down(at(0)))
    follows()
    for k in 1 to 20 {
      pad.takes(Move(at(k)))
    }
    pad.takes(Up(at(20)))
    follows()
  })
  step("the pad loads a stroke through {string} written at {number} s", (text, time) => {
    let raw = Fixture.points(text)->Array.map(point => {...point, t: time *. 1000.})
    pad.loads([{id: "loaded", raw, line: Straight(raw)}])
    follows()
  })
  let ink = (x, y) =>
    Ribbons.inkAt(ribbons, pad, point(x, y))->Option.getOrThrow(
      ~message=`no ink at (${x->Float.toString},${y->Float.toString})`,
    )
  step("the ink at ({number},{number}) lies {number} along its stroke", (x, y, along) =>
    expect(ink(x, y).along).toBeCloseTo(along, ~digits=3)
  )
  step("the ink at ({number},{number}) lies {number} along its stroke, within {number}", (
    x,
    y,
    along,
    most,
  ) => expect(Math.abs(ink(x, y).along -. along) <= most).toBe(true))
  step("the ink at ({number},{number}) was written at {number} s", (x, y, time) =>
    expect(ink(x, y).born).toBeCloseTo(time, ~digits=2)
  )
  step("the ink at ({number},{number}) was written long ago", (x, y) =>
    expect(ink(x, y).born).toBe(Ribbons.never)
  )
  step("the ink of the stroke {string} has the number {number}", (name, number) => {
    let first = Ribbons.curvesOf(ribbons, pad, idOf(name))->Array.getUnsafe(0)
    expect(ink(first.p0.x, first.p0.y).number).toBe(number)
  })

  // A wave of the pen, 60 wide at the normal pressure, which goes up and down.
  let wave = (~presses) =>
    Array.fromInitializer(~length=111, k => {
      let k = Int.toFloat(k)
      let p = 0.2 +. (presses ? 0.13 *. Math.sin(k /. 7.) : 0.)
      ({x: 120. +. k *. 6.5, y: 300. +. 40. *. Math.sin(k /. 18.), p, t: k *. 8.}: Ink.point)
    })
  let wide = width =>
    pad.sets({...pad.settings, width, pressure: true, normal: 0.2, screenWidth: false, gravity: false})
  step("the pen draws a wave {number} wide whose pressure goes up and down", width => {
    wide(width)
    Fixture.draws(pad, wave(~presses=true))
    follows()
  })
  step("the pen draws a wave {number} wide with one pressure", width => {
    wide(width)
    Fixture.draws(pad, wave(~presses=false))
    follows()
  })
  step("the pen holds a wave {number} wide whose pressure goes up and down", width => {
    wide(width)
    wave(~presses=true)->Array.forEachWithIndex((p, index) => {
      let at = Fixture.pointer(~id=Fixture.pen, ~kind=Pen, ~x=p.x, ~y=p.y, ~pressure=p.p, ~t=?p.t)
      pad.takes(index == 0 ? Down(at) : Move(at))
      follows()
    })
  })
  let lastStroke = () =>
    pad.strokes->Array.at(-1)->Option.getOrThrow(~message="the pad has no stroke")
  let halfOf = (stroke: Pad.stroke) =>
    Pad.pressedOf(
      stroke,
      ~half=Pad.widthOf(stroke, pad.settings) /. 2.,
      ~normal=pad.settings.normal,
    )->Option.getOrThrow(~message="the line has one width")
  let halvesOf = (stroke, ~to) => {
    let halfAt = halfOf(stroke)
    Array.fromInitializer(~length=to, along => halfAt(Int.toFloat(along)))
  }
  let again = async strokes =>
    File.decode(await File.encode(strokes, pad.settings, ~withPressure=true))
  step(
    "the line has the same width everywhere after a save and a load, within {number}",
    async most => {
      let stroke = lastStroke()
      let back = (await again([stroke]))->Array.getUnsafe(0)
      let (before, after) = (halvesOf(stroke, ~to=700), halvesOf(back, ~to=700))
      let off =
        before->Array.reduceWithIndex(
          0.,
          (off, half, index) => Math.max(off, Math.abs(half -. after->Array.getUnsafe(index))),
        )
      expect(off).toBeLessThanOrEqual(most)
    },
  )
  step("a second save changes no width", async () => {
    let once = await again([lastStroke()])
    let twice = await again(once)
    expect((twice->Array.getUnsafe(0)).widths).toEqual((once->Array.getUnsafe(0)).widths)
  })
  // The places near the edge that a ribbon gets wrong: inside all the circles that the pen
  // swept by more than `most` and not covered, or outside them by more and covered. The
  // circles lie close together on `curves`, with the width of the pressure at each.
  let wrong = (stroke, lines: Lines.t, curves, ~zoom, ~most) => {
    let half = Pad.widthOf(stroke, pad.settings) /. 2.
    let halfAt = Pad.pressedOf(stroke, ~half, ~normal=pad.settings.normal)->Option.getOr(_ => half)
    let along = ref(0.)
    let circles = curves->Array.flatMap(c => {
      let from = along.contents
      along := from +. Curve.length(c)
      let count = Math.ceil(Curve.length(c))->Float.toInt + 1
      Array.fromInitializer(~length=count + 1, k => {
        let t = Int.toFloat(k) /. Int.toFloat(count)
        (Curve.at(c, t), halfAt(from +. Curve.alongAt(c, t)))
      })
    })
    let found = []
    for row in 0 to 60 {
      for column in 0 to 210 {
        let spot = point(40. +. 4. *. Int.toFloat(column), 180. +. 4. *. Int.toFloat(row))
        let off =
          circles->Array.reduce(infinity, (least, (c, r)) =>
            Math.min(least, Math.hypot(c.x -. spot.x, c.y -. spot.y) -. r)
          )
        if Math.abs(off) > most && Math.abs(off) < 6. {
          let covers = Lines.drawnCovers(lines, (0, lines.curves.count), spot, ~scale=zoom)
          if covers != (off < 0.) {
            found->Array.push((spot.x, spot.y, off))
          }
        }
      }
    }
    found
  }
  let lastLine = () => {
    let stroke = pad.strokes->Array.at(-1)->Option.getOrThrow(~message="the pad has no stroke")
    (stroke, Curve.ofLine(Pad.lineOf(stroke, pad.settings)))
  }
  step("the edge of the ribbon at zoom {number} lies within {number} of the circles of the pen", (zoom, most) => {
    let (stroke, curves) = lastLine()
    expect(wrong(stroke, ribbons.lines, curves, ~zoom, ~most)).toEqual([])
  })
  step("the edge of the live ribbon at zoom {number} lies within {number} of the circles of the pen", (zoom, most) => {
    let stroke = pad.live->Option.getOrThrow(~message="no line in hand")
    expect(wrong(stroke, live.lines, Ribbons.liveCurves(live), ~zoom, ~most)).toEqual([])
  })
  step("the fitted line has fewer curves than the ribbon", () => {
    let (_, curves) = lastLine()
    expect(curves->Array.length < ribbons.lines.curves.count).toBe(true)
  })
  step("the ribbon has the curves of the fitted line", () => {
    let (_, curves) = lastLine()
    expect(ribbons.lines.curves.count).toBe(curves->Array.length)
  })

  // A pen tap on glass moves by a few tenths of a pixel before it lifts.
  step("the pen taps ({number},{number}) with a tremor", (x, y) => {
    let tremor = [(0., 0.), (0.2, 0.1), (0.3, -0.1), (0.1, -0.2), (-0.1, 0.), (0., 0.2)]
    Fixture.draws(
      pad,
      tremor->Array.mapWithIndex(((dx, dy), index) => (
        {x: x +. dx, y: y +. dy, p: 1., t: Int.toFloat(index) *. 8.}: Ink.point
      )),
    )
    follows()
  })
  // Points of the disc, on 32 rays at four distances, that the ribbon drawn
  // at `zoom` leaves out.
  let missed = (x, y, r, zoom) =>
    Array.fromInitializer(~length=32 * 4 + 1, index => {
      let angle = Int.toFloat(mod(index, 32)) *. Math.Constants.pi /. 16.
      let far = r *. Int.toFloat(index / 32) /. 4.
      point(x +. far *. Math.cos(angle), y +. far *. Math.sin(angle))
    })->Array.filter(spot =>
      !Lines.drawnCovers(ribbons.lines, (0, ribbons.lines.curves.count), spot, ~scale=zoom)
    )
  step("the ribbon as the GPU draws it at zoom {number} covers the disc of radius {number} around ({number},{number})", (
    zoom,
    r,
    x,
    y,
  ) => expect(missed(x, y, r, zoom)).toEqual([]))
  step("the stroke is fitted in curves", () =>
    switch pad.strokes->Array.at(-1)->Option.flatMap(stroke => stroke.line) {
    | Some(Bezier(_)) => ()
    | _ => failwith("the stroke is not fitted in curves")
    }
  )
  step("the stroke is drawn in straight pieces", () =>
    switch pad.strokes->Array.at(-1)->Option.flatMap(stroke => stroke.line) {
    | Some(Straight(_)) => ()
    | _ => failwith("the stroke is not in straight pieces")
    }
  )
  step("the ribbon covers ({number},{number})", (x, y) =>
    expect(Ribbons.covers(ribbons, pad, point(x, y))).toBe(true)
  )
  step("the ribbon does not cover ({number},{number})", (x, y) =>
    expect(Ribbons.covers(ribbons, pad, point(x, y))).toBe(false)
  )
  step("the live ribbon covers ({number},{number})", (x, y) =>
    expect(Ribbons.liveCovers(live, point(x, y))).toBe(true)
  )
  step("the live ribbon does not cover ({number},{number})", (x, y) =>
    expect(Ribbons.liveCovers(live, point(x, y))).toBe(false)
  )
  // The farthest the pieces of the curves lie from the curves, in pixels.
  let farthest = zoom =>
    curves()->Array.reduce(0., (most, curve) => {
      let n = Curve.pieces(curve, ~scale=zoom)
      let on = t => Ink.bezier(curve, t)
      Array.fromInitializer(~length=n, k => k)->Array.reduce(
        most,
        (most, k) => {
          let a = on(Int.toFloat(k) /. Int.toFloat(n))
          let b = on(Int.toFloat(k + 1) /. Int.toFloat(n))
          Array.fromInitializer(~length=17, j => j)->Array.reduce(
            most,
            (most, j) => {
              let p = on((Int.toFloat(k) +. Int.toFloat(j) /. 16.) /. Int.toFloat(n))
              let dx = b.x -. a.x
              let dy = b.y -. a.y
              let length = dx *. dx +. dy *. dy
              let t =
                length == 0.
                  ? 0.
                  : Math.max(0., Math.min(1., ((p.x -. a.x) *. dx +. (p.y -. a.y) *. dy) /. length))
              Math.max(most, Math.hypot(p.x -. a.x -. t *. dx, p.y -. a.y -. t *. dy) *. zoom)
            },
          )
        },
      )
    })
  let pieces = zoom =>
    curves()->Array.reduce(0, (sum, curve) => sum + Curve.pieces(curve, ~scale=zoom))
  step("at zoom {number} every piece is within {number} px of the stroke's curves", (
    zoom,
    most,
  ) => {
    expect(curves()->Array.length > 0).toBe(true)
    expect(farthest(zoom) <= most).toBe(true)
  })
  step("the curves take more pieces at zoom {number} than at zoom {number}", (more, less) =>
    expect(pieces(more) > pieces(less)).toBe(true)
  )
  step("at zoom {number} each curve of the stroke takes {number} piece", (zoom, count: int) => {
    expect(curves()->Array.length > 0).toBe(true)
    curves()->Array.forEach(curve => expect(Curve.pieces(curve, ~scale=zoom)).toBe(count))
  })
  step("at zoom {number} each curve of the stroke takes {number} pieces at most", (zoom, most) => {
    expect(curves()->Array.length > 0).toBe(true)
    curves()->Array.forEach(
      curve => expect(Math.ceil(Curve.need(curve, ~scale=zoom)) <= most).toBe(true),
    )
  })
  step("the stroke {string} is nearer than the stroke {string}", (near, far) => {
    let depth = name =>
      Ribbons.depthOf((Ribbons.entryOf(ribbons, pad, idOf(name))->Option.getOrThrow).rank)
    expect(depth(near) < depth(far)).toBe(true)
  })
  step("the buffer was not built again", () => expect(ribbons.builds).toBe(0))
  let counts = (count: int) => expect(ribbons.entries->Map.size).toBe(count)
  step("the buffer holds {number} stroke", counts)
  step("the buffer holds {number} strokes", counts)
  step("the buffer has room for {number} curves", (count: int) =>
    expect(ribbons.lines.curves.count).toBe(count)
  )
  step("the buffer did not change", () => {
    let changes = ribbons.changes
    follows()
    expect(ribbons.changes).toBe(changes)
  })
  step("the newest ink at ({number},{number}) is the stroke {string}", (x, y, name) =>
    expect(
      Ribbons.entriesAt(ribbons, pad, point(x, y))[0]->Option.map(entry => entry.stroke.id),
    ).toEqual(Some(idOf(name)))
  )
  step("I undo", () => {
    Fixture.undo(pad)
    follows()
  })
  let parts = () =>
    Ribbons.parts(
      ribbons,
      ~seen=Pad.strokesIn(pad, view()),
      ~moving=pad.hand == Moving ? Pad.selected(pad) : [],
    )
  let names = ranges =>
    ranges
    ->Array.flatMap(range => Ribbons.idsIn(ribbons, range))
    ->Array.map(nameOf)
    ->Array.join(" ")
  step("the frame draws {string}", still => {
    let (stays, _) = parts()
    expect(names(stays)).toBe(still)
  })
  step("the frame draws the lines in {number} call", (count: int) => {
    let (stays, _) = parts()
    expect(stays->Array.length).toBe(count)
  })
  step("the frame draws no paint area", () =>
    expect(Ribbons.areasIn(ribbons, Pad.strokesIn(pad, view()))).toEqual([])
  )
  step("the frame draws {string}, then {string} moved by ({number},{number})", (
    still,
    moved,
    dx,
    dy,
  ) => {
    let (stays, moves) = parts()
    expect(names(stays)).toBe(still)
    expect(names(moves)).toBe(moved)
    expect((pad.moved.x, pad.moved.y)).toEqual((dx, dy))
  })
  let numbers = text =>
    switch text->String.split(" ")->Array.map(word => Float.parseFloat(word)) {
    | [a, b, c, d] => (a, b, c, d)
    | _ => throw(Failure(`four numbers, not "${text}"`))
    }
  step("the host gives the numbers {string}", text => pad.host = numbers(text))
  step("the host's numbers are {string}", text => {
    let (a, b, c, d) = pad.host
    expect((a, b, c, d)).toEqual(numbers(text))
  })
  step("every shader of a ribbon, particles and screen pass declares {string}", line => {
    let passes: array<Effect.pass> = [
      Ribbon({}),
      Particles({count: 1, vertex: "Spark spark(int id) { return none(id); }"}),
      Screen({fragment: "vec4 fragment(vec2 at) { return below(at); }"}),
    ]
    passes->Array.forEach(
      pass => {
        let (vertex, fragment) = Effect.sources(pass)->Option.getOrThrow
        expect(vertex->String.includes(line)).toBe(true)
        expect(fragment->String.includes(line)).toBe(true)
      },
    )
  })
  step("the ribbon has the dark theme's text color", () => {
    let (_, dark) = Ink.text
    let color = Ribbon.colorOf(Ink.opaque(dark), 1.)
    let (r, g, b, _) = firstColor()
    expect((r, g, b)).toEqual((color.r, color.g, color.b))
  })
  step("the ribbon's opacity is {number}", opacity => {
    let (_, _, _, a) = firstColor()
    expect(Math.abs(Int.toFloat(a) /. 255. -. opacity) < 0.01).toBe(true)
  })

  let shots: array<Pad.shot> = []
  let picture = ref(None)
  let shot = () => shots->Array.at(-1)->Option.getOrThrow(~message="the painter drew no snapshot")
  step("a painter that keeps its snapshots", () =>
    pad.shoots = Some(
      shot => {
        shots->Array.push(shot)
        Some("picture")
      },
    )
  )
  step(
    "the host asks a snapshot of {number} by {number} at ({number},{number}) with scale {number}",
    (width, height, x, y, scale) => picture := Pad.shoot(pad, ~x, ~y, ~width, ~height, ~scale),
  )
  step("the painter draws from ({number},{number}) with {number} pixels for each unit", (x, y, k) =>
    expect((shot().x, shot().y, shot().k)).toEqual((x, y, k))
  )
  step("the painter draws {number} by {number} pixels", (w, h) =>
    expect((Int.toFloat(shot().w), Int.toFloat(shot().h))).toEqual((w, h))
  )
  step("the host gets no picture", () => expect(picture.contents).toEqual(None))
})
