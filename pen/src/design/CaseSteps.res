open EpureVitest

// Steps for Case.feature: cases made by hand, played into a phone pad.

let event = (kind, ~x, ~t): Case.event => {kind, id: 1, pointer: "touch", x, y: 200., p: 0.1, t}

let caseOf = (events): Case.t => {
  name: "case-1",
  screen: {width: 390., height: 844.},
  view: {x: 0., y: 0., zoom: 1.},
  events,
}

let line = ms =>
  caseOf([
    event("down", ~x=50., ~t=0.),
    ...Array.fromInitializer(~length=20, k => {
      let part = Int.toFloat(k + 1) /. 20.
      event("move", ~x=50. +. 200. *. part, ~t=ms *. part)
    }),
    event("up", ~x=250., ~t=ms +. 1.),
  ])

let make = () => {
  let pad = Pad.make(~finger=true, ~mobile=true, ~wet=true)
  pad.fits({width: 390., height: 844.})
  pad.sets({...pad.settings, paper: "strokes"})
  pad
}

let pointsOf = (pad: Pad.t) => pad.strokes->Array.map(stroke => stroke.raw)

given("a phone pad on dry paper", ({step}) => {
  let pad = make()
  let played = ref(None)
  let plays = case => {
    played := Some(case)
    Case.replays(pad, case, ~until=Float.Constants.positiveInfinity)
  }
  step("a case plays a finger that draws a line in {number} ms", ms => plays(line(ms)))
  step("a case plays a finger that rests for {number} ms", ms =>
    plays(caseOf([event("down", ~x=50., ~t=0.), event("up", ~x=50., ~t=ms)]))
  )
  step("a case plays a tilt of {number} degrees", degrees =>
    plays(caseOf([{...event("tilt", ~x=0., ~t=0.), p: degrees}]))
  )
  let holds = count => expect(pad.strokes->Array.length).toBe(count)
  step("the pad holds {number} stroke", holds)
  step("the pad holds {number} strokes", holds)
  step("the same case in pieces of {number} ms gives the same points", piece => {
    let case = played.contents->Option.getOrThrow
    let other = make()
    let player = Case.player(other, case)
    let at = ref(0.)
    while at.contents < Case.duration(case) +. piece {
      Case.plays(player, ~until=at.contents)
      at := at.contents +. piece
    }
    expect(pointsOf(other)).toEqual(pointsOf(pad))
  })
  let kept = ref([])
  step("the pen hovers for {number} ms before a line of {number} ms, on a phone tilted by {number} degrees", (wait, ms, degrees) => {
    let hover = [100., 2000., 3900.]->Array.map(t => event("move", ~x=10., ~t))
    let drawn = line(ms).events->Array.map(one => {...one, t: one.t +. wait})
    let after = event("move", ~x=300., ~t=wait +. ms +. 900.)
    kept :=
      Case.trimmed([{...event("tilt", ~x=0., ~t=9.), p: 10.}, {...event("tilt", ~x=0., ~t=50.), p: degrees}, ...hover, ...drawn, after])
  })
  step("the case kept starts with a tilt at {number} ms and a touch at {number} ms", (tilt, touch) =>
    expect(kept.contents->Array.slice(~start=0, ~end=2)->Array.map(one => (one.kind, one.t))).toEqual([
      ("tilt", tilt),
      ("down", touch),
    ])
  )
  step("the case kept lasts {number} ms and holds no hover", ms => {
    expect(Case.duration(caseOf(kept.contents))).toBe(ms)
    expect(kept.contents->Array.length).toBe(23)
  })
  let twoLines = (color: string) => {
    let later = line(300.).events->Array.map(one => {...one, t: one.t +. 1000.})
    let settings = JSON.Object(Dict.fromArray([("color", JSON.String(color))]))
    let set: Case.event = {...event("set", ~x=0., ~t=1000.), id: -1, pointer: "", settings}
    caseOf([...line(300.).events, set, ...later])
  }
  step("a case plays a line, the color {string}, then a line", color => plays(twoLines(color)))
  step("a case plays at opacity {number} a line, the color {string}, then a line", (opacity, color) => {
    let case = twoLines(color)->Case.holding(Dict.fromArray([("opacity", JSON.Number(opacity))]))
    pad.sets(Pad.read(case.settings->Option.getOrThrow))
    plays(case)
  })
  step("each stroke has the opacity {number}", (opacity: float) => {
    // The ink holds the opacity as the last two digits of its color.
    let alpha = Math.round(opacity *. 255.)->Float.toInt->Int.toString(~radix=16)
    expect(
      pad.strokes->Array.map(stroke =>
        JSON.stringifyAny(stroke.ink)->Option.getOr("")->String.includes(alpha ++ "\"")
      ),
    ).toEqual([true, true])
  })
  step("the last stroke is {string} and the first is not", (color: string) => {
    expect(pad.strokes->Array.length).toBe(2)
    expect(pad.strokes->Array.map(stroke => stroke.ink->Option.mapOr(false, ink => JSON.stringifyAny(ink)->Option.getOr("")->String.includes(color->String.slice(~start=0, ~end=7))))).toEqual([false, true])
  })
  step("the tilt widens the line of a finger", () => expect(pad.leans() > 1.).toBe(true))
})
