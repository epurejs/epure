open EpureVitest

// Steps for Phone.feature. Places are in px of the window. Only the line
// button is bound here, on the tray of the pen.

let finger = 20

given("a pad where the finger draws", ({step}) => {
  let host = Fixture.host()
  let pad = Fixture.pad(host, ~finger=true)
  // Where the finger on the tray is.
  let at: ref<Tray.spot> = ref({Gesture.x: 0., y: 0.})
  let lineMiddle = () => {
    let {x, y} = Pad.trayPlace(pad)
    Tray.middleOf(~column=Tray.lineColumn, ~row=Tray.penRow, ~place={x, y}, ~hand=pad.settings.hand)
  }
  let pointer = (spot: Tray.spot): Tray.pointer => {id: finger, kind: Touch, x: spot.x, y: spot.y}
  let down = (cell: Tray.cell, spot: Tray.spot) => {
    at := spot
    pad.trays(Down(pointer(spot), cell))
  }
  let moves = (spot: Tray.spot) => {
    at := spot
    pad.trays(Move(pointer(spot)))
  }
  let lifts = () => pad.trays(Up(pointer(at.contents)))

  step("the pen is set to the width {number} at {number}%", (width, percent) =>
    pad.sets({...pad.settings, width, opacity: percent /. 100.})
  )
  step("the paper became wet", () => pad.sets({...pad.settings, paper: "wet"}))
  step("the setting {string} is on", name =>
    switch name {
    | "gravity" => pad.sets({...pad.settings, gravity: true})
    | _ => JsError.throwWithMessage(`no setting named ${name}`)
    }
  )
  step("the phone is {number}° up", tilt => pad.tilts(tilt))
  step("a finger drags the line button by ({number},{number})", (dx, dy) => {
    let from = lineMiddle()
    down(LineButton, from)
    [0.25, 0.5, 0.75, 1.]->Array.forEach(t => moves({x: from.x +. dx *. t, y: from.y +. dy *. t}))
    lifts()
  })
  step("a finger touches the line button", () => down(LineButton, lineMiddle()))
  step("a finger taps the line button", () => {
    down(LineButton, lineMiddle())
    lifts()
  })
  step("the pen has the width {number} at {number}%", (width, percent) =>
    expect((pad.settings.width, pad.settings.opacity)).toEqual((width, percent /. 100.))
  )
  step("the pen has a width of about {number}", (width: float) =>
    expect(pad.settings.width).toBeCloseTo(width, ~digits=3)
  )
  step("the preview of the line is {number} px wide, at the top left of the finger", (
    width: float,
  ) => {
    let (line, kind) =
      Tray.dialOf(pad.tray)->Option.getOrThrow(~message="the line button does not turn")
    let shown = Pad.dialShown(pad, line, kind)
    let box = Tray.previewBox(line, ~shown)
    expect((shown, box.x +. box.w <= at.contents.x, box.y +. box.h <= at.contents.y)).toEqual((
      width,
      true,
      true,
    ))
  })
  // The sheet of the croquis is the row of settings of the tray.
  step("the sheet is open", () => expect(pad.panel).toBe(true))
})
