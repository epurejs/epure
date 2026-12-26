open EpureVitest

// Steps for Frame.feature: the picture of a drawing at half a pixel for a pad
// unit, as the pen studies it.

let scale = 0.5

given("a large sheet of paper", ({step}) => {
  let (wide, high) = (2000., 1500.)
  let pixels = value => Math.round(value *. scale)->Float.toInt
  let (width, height) = (pixels(wide), pixels(high))
  let bytes = Uint8Array.fromLength(width * height * 4)
  let sets = (index, value) => {
    for k in 0 to 2 {
      bytes->Wet.setByte(4 * index + k, value)
    }
    bytes->Wet.setByte(4 * index + 3, 255)
  }
  for index in 0 to width * height - 1 {
    sets(index, 255)
  }
  let fills = (left, top, right, bottom, colorAt) =>
    for y in pixels(top) to pixels(bottom) - 1 {
      for x in pixels(left) to pixels(right) - 1 {
        sets(y * width + x, colorAt(x, y))
      }
    }
  let frame: ref<option<Ink.bounds>> = ref(None)
  let chooses = one =>
    frame :=
      Frame.mapOf(bytes, ~width, ~height, ~paper=(255, 255, 255), ~left=0., ~top=0., ~scale)->Frame.choose(one, ~narrow=390.)
  let chosen = () => frame.contents->Option.getOrThrow(~message="there is no frame")
  let wideOf = () => chosen().right -. chosen().left

  step("a busy square at ({number},{number}) to ({number},{number})", (left, top, right, bottom) =>
    fills(left, top, right, bottom, (x, y) => mod(x / 3 + y / 3, 2) == 0 ? 20 : 200)
  )
  step("a calm square at ({number},{number}) to ({number},{number})", (left, top, right, bottom) =>
    fills(left, top, right, bottom, (_, _) => 120)
  )
  step("I choose the frame {string}", (name: string) =>
    chooses([("Close", (Close: Frame.t)), ("Fill", Fill), ("Whole", Whole)]->Array.find(((one, _)) => one == name)->Option.getOrThrow->Pair.second)
  )
  step("I choose the box ({number},{number}) to ({number},{number})", (left, top, right, bottom) =>
    chooses(Box({left, top, right, bottom}))
  )
  step("the frame holds ({number},{number}) to ({number},{number})", (left: float, top: float, right: float, bottom: float) => {
    // To the size of a spot.
    let near = 20.
    let box = chosen()
    expect(box.left <= left +. near && box.top <= top +. near).toBe(true)
    expect(box.right >= right -. near && box.bottom >= bottom -. near).toBe(true)
  })
  step("the middle of the frame is in ({number},{number}) to ({number},{number})", (left: float, top: float, right: float, bottom: float) => {
    let box = chosen()
    let (x, y) = ((box.left +. box.right) /. 2., (box.top +. box.bottom) /. 2.)
    expect(x > left && x < right && y > top && y < bottom).toBe(true)
  })
  step("the frame is less than {number} wide", (most: float) => expect(wideOf() < most).toBe(true))
  step("the frame is at least {number} wide", (least: float) => expect(wideOf() >= least).toBe(true))
  step("the frame is ({number},{number}) to ({number},{number})", (left, top, right, bottom) =>
    expect(chosen()).toEqual({left, top, right, bottom})
  )
  step("there is no frame", () => expect(frame.contents).toEqual(None))
})
