open EpureVitest

// Steps for Carried.feature. A picture lies from its bottom left corner, as on the GPU: the
// steps count pixels from the top left.

given("a picture of the whole screen", ({step}) => {
  let (w, h) = (800., 600.)
  let from: Carried.Placed.frame = {x: 0., y: 0., k: 1.}
  let to = ref(from)
  let runs: ref<array<Ribbons.run>> = ref([])
  let share = ref(1.)
  let bounds = ref(Ink.empty)
  let place = () => Carried.placeOf(~from, ~to=to.contents, ~w, ~h)
  let serves = () => Carried.serves(~from, ~to=to.contents, ~w, ~h)
  step("the view goes to ({number},{number}) with the zoom {number}", (x, y, k) => to := {x, y, k})
  step("the view goes to ({number},{number}) with the zoom {number} and the angle {number}", (x, y, k, angle) =>
    to := {x, y, k, angle}
  )
  step("the picture stands for the drawing", () => expect(serves()).toBe(true))
  step("the drawing is drawn again", () => expect(serves()).toBe(false))
  step("the pixel ({number},{number}) of the screen shows the pixel ({number},{number}) of the picture", (
    x,
    y,
    px,
    py,
  ) => {
    let {start: (u, v), right: (ru, rv), up: (uu, uv)} = place()
    let (across, above) = (x /. w, 1. -. y /. h)
    expect((u +. ru *. across +. uu *. above) *. w).toBeCloseTo(px, ~digits=3)
    expect((1. -. (v +. rv *. across +. uv *. above)) *. h).toBeCloseTo(py, ~digits=3)
  })
  step("about {number}% of the screen is bare", (percent: float) =>
    expect(Math.abs(Carried.bareOf(place()) *. 100. -. percent)).toBeLessThan(4.)
  )
  let (screenWide, screenHigh) = (800, 600)
  let ring = Carried.ringOf(from, ~w=screenWide, ~h=screenHigh)
  let (wide, high) = Carried.ringSize(~w=screenWide, ~h=screenHigh)
  let roomy = () => Carried.roomy(~from=ring, ~to=to.contents, ~w=screenWide, ~h=screenHigh)
  step("the ring has {number} by {number} pixels", (w: int, h: int) => expect((wide, high)).toEqual((w, h)))
  step("the ring starts at ({number},{number})", (x: float, y: float) => expect((ring.x, ring.y)).toEqual((x, y)))
  step("the parts of the ring start at these points:", (rows: array<array<string>>) =>
    rows
    ->Array.flat
    ->Array.forEachWithIndex((point, index) => {
      let part = Carried.wholeRing->Array.getUnsafe(index)
      let ({x, y}: Carried.Placed.frame, _, (left, bottom)) = Carried.partOf(ring, part, ~w=screenWide, ~h=screenHigh)
      expect(`${x->Float.toString},${y->Float.toString}`).toBe(point->String.trim)
      // The pixels of the part, from the bottom left corner of the ring.
      expect((left, bottom)).toEqual((Float.toInt(x +. 200.), 900 - 300 - Float.toInt(y +. 150.)))
    })
  )
  let panned = () => Carried.panned(~from=ring, ~to=to.contents, ~w=screenWide, ~h=screenHigh)
  step("the next ring lies {number} column and {number} rows farther", (columns: int, rows: int) =>
    expect(panned()->Option.map(((columns, rows, _)) => (columns, rows))).toEqual(Some((columns, rows)))
  )
  step("it draws {number} of its {number} tiles", (count: int, _: int) =>
    expect(panned()->Option.map(((_, _, parts)) => parts->Array.length)).toEqual(Some(count))
  )
  step("the whole ring is drawn", () => expect(panned()).toEqual(None))
  step("the ring has room around the screen", () => expect(roomy()).toBe(true))
  step("the ring has no room around the screen", () => expect(roomy()).toBe(false))
  step("about {number}% of the screen is bare in the ring", (percent: float) => {
    let size = (Int.toFloat(wide), Int.toFloat(high))
    let bare = Carried.bareOf(Carried.placeOf(~from=ring, ~to=to.contents, ~size, ~w, ~h))
    expect(Math.abs(bare *. 100. -. percent)).toBeLessThan(1.)
  })
  step("a drawing with {number} lines that mix, on {number}% of the screen", (count: int, percent: float) => {
    share := percent /. 100.
    runs := [
        Plain([]),
        Mixed({
          boxes: [],
          lines: Array.fromInitializer(~length=count, _ => (1, ({first: 0, count: 1, widest: 1.}: Ribbons.drawn), 0)),
        }),
      ]
  })
  let weight = () => Carried.weightOf(Carried.costOf(runs.contents), ~share=share.contents)
  step("a drawing from ({number},{number}) to ({number},{number})", (left, top, right, bottom) =>
    bounds := {left, top, right, bottom}
  )
  let box = () => Carried.boxOf(bounds.contents, from, ~w=screenWide, ~h=screenHigh)->Option.getOrThrow
  step("the box of the drawing has {number} by {number} pixels at ({number},{number})", (w, h, x, y) => {
    let expected: Carried.box = {x, y, w, h}
    expect(Pair.first(box())).toEqual(expected)
  })
  step("it holds the whole drawing", () => expect(Pair.second(box())).toBe(true))
  step("it does not hold the whole drawing", () => expect(Pair.second(box())).toBe(false))
  step("the picture of the whole drawing stands for it", () =>
    expect(Carried.serves(~from, ~to=to.contents, ~whole=true, ~w, ~h)).toBe(true)
  )
  step("the drawing is light", () => expect(weight() < Carried.heavy).toBe(true))
  step("the drawing is heavy", () => expect(weight() >= Carried.heavy).toBe(true))
})
