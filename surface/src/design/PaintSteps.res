open EpureVitest

given("a surface with a wet layer and a brush layer over it", ({step}) => {
  let parts = text => text->String.split(", ")
  // A layer whose paint is a list of lines.
  let held: Dict.t<ref<array<string>>> = Dict.make()
  let before: Dict.t<ref<option<array<string>>>> = Dict.make()
  let of_ = (store, name) => store->Dict.get(name)->Option.getOrThrow
  let opens = name =>
    if of_(before, name).contents == None {
      of_(before, name) := Some(of_(held, name).contents)
    }
  let rec change = (name, was): Paint.change => {
    swaps: () => {
      let now = of_(held, name).contents
      of_(held, name) := was
      change(name, now)
    },
    bytes: () => 1.,
  }
  let layerOf = (name): Surface.layer => {
    held->Dict.set(name, ref([]))
    before->Dict.set(name, ref(None))
    {
      name,
      wipes: (_, _, ~width as _) => {
        opens(name)
        of_(held, name) := []
      },
      ends: () => {
        let was = of_(before, name).contents
        of_(before, name) := None
        was->Option.map(was => change(name, was))
      },
      clears: () => {
        let was = of_(held, name).contents
        of_(held, name) := []
        was == [] ? None : Some(change(name, was))
      },
    }
  }
  let surface = Surface.make()
  surface.paints = ["wet", "brush"]->Array.map(layerOf)
  let patch: ref<option<Surface.patch>> = ref(None)
  let ends = () => patch := surface->Surface.ends
  step("a line {string} in the layer {string}", (line: string, name: string) => {
    opens(name)
    of_(held, name) := [...of_(held, name).contents, line]
  })
  step("the surface ends the line", ends)
  step("the surface ended the line", ends)
  step("the surface takes the line back", () => surface->Surface.takesBack)
  step("the eraser goes over the paint", () =>
    surface->Surface.wipes({x: 0., y: 0.}, {x: 10., y: 0.}, ~width=4.)
  )
  step("the two patches are joined", () =>
    patch := Surface.join(patch.contents, surface->Surface.ends)
  )
  step("the patch goes back", () =>
    patch := patch.contents->Option.map(patch => surface->Surface.swap(patch))
  )
  step("the patch gives up {string}", (name: string) => patch := Surface.sheds(patch.contents, name))
  step("the surface clears", () => surface->Surface.clears)
  step("there is no patch", () => expect(patch.contents).toBe(None))
  step("the patch changes {string}", (names: string) =>
    expect(
      patch.contents->Option.mapOr([], patch => patch.paints->Array.map(((name, _)) => name)),
    ).toEqual(parts(names))
  )
  step("the patch keeps {number} byte of {string}", (count: float, name: string) =>
    expect(Surface.bytes(patch.contents, name)).toBe(count)
  )
  step("the layer {string} holds {string}", (name: string, lines: string) =>
    expect(of_(held, name).contents->Array.join(" ")).toBe(lines)
  )
})
