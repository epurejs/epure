open EpureVitest

// Steps for Board.feature. The pad starts under the Board, in a window of
// 1024 by 768. The tray takes its own pointer events, in window pixels, with
// the cell they started on. A point of the board is given from its top left
// corner. A stroke of the pen moves in steps of 2 px, and a drag of a finger
// in four steps.

let names = [("text", 0), ("accent", 1), ("red", 2), ("blue", 3), ("amber", 4)]

let indexOf = (name: string) =>
  switch names->Array.find(((one, _)) => one == name) {
  | Some((_, index)) => index
  | None => JsError.throwWithMessage(`no well named ${name}`)
  }

let toolOf = (name: string): Tray.tool =>
  switch name {
  | "eraser" => Eraser
  | "picker" => Picker
  | "undo" => Undo
  | _ => JsError.throwWithMessage(`no tool named ${name}`)
  }

let finger = 20

given("a blank pad with a board of paint", ({step}) => {
  let host = Fixture.host()
  host.saved = Some(Pad.saving(Ink.defaults, Tray.first(), None))
  let fingers = ref(false)
  let make = () => {
    let pad = Pad.make(~finger=fingers.contents, ~settings=?host.saved, ~onSettings=json => {
      host.saved = Some(json)
      host.heard->Array.push(json)
    })
    pad.fits({width: 1024., height: 768.})
    // The board is open, in every kind of palette.
    pad.boardShut = false
    pad
  }
  let pad = ref(make())
  let drew = Array.make(~length=Tray.wells, 0)
  let boardDrew = ref(0)

  let place = (): Tray.spot => {
    let {x, y} = Pad.trayPlace(pad.contents)
    {x, y}
  }
  // A cell is touched at its middle, or at the place of the tray when it
  // does not show: the tray reads the cell.
  let middle = cell => Pad.cellMiddle(pad.contents, cell)->Option.getOr(place())
  let wellMiddle = (index): Tray.spot => middle(Well(index))
  let toolMiddle = name => middle(Tool(toolOf(name)))
  // A point of the board, in px of the board from its top left corner.
  let onBoard = (x, y): Tray.spot => {
    let box = Pad.boardBoxOf(pad.contents)
    let k = box.w /. Board.width
    {x: box.x +. x *. k, y: box.y +. y *. k}
  }
  let at: ref<Tray.spot> = ref({Gesture.x: 0., y: 0.})
  let pointer = (~id, ~kind, spot: Tray.spot): Tray.pointer => {id, kind, x: spot.x, y: spot.y}
  let down = (~id=Fixture.pen, ~kind=Gesture.Pen, cell: Tray.cell, spot: Tray.spot) => {
    at := spot
    pad.contents.trays(Down(pointer(~id, ~kind, spot), cell))
  }
  let moves = (~id=Fixture.pen, ~kind=Gesture.Pen, spot: Tray.spot) => {
    at := spot
    pad.contents.trays(Move(pointer(~id, ~kind, spot)))
  }
  let lifts = (~id=Fixture.pen, ~kind=Gesture.Pen) => pad.contents.trays(Up(pointer(~id, ~kind, at.contents)))
  let taps = (~id=Fixture.pen, ~kind=Gesture.Pen, cell, spot) => {
    down(~id, ~kind, cell, spot)
    lifts(~id, ~kind)
  }
  let goes = (~id=Fixture.pen, ~kind=Gesture.Pen, cell, from: Tray.spot, to: Tray.spot) => {
    down(~id, ~kind, cell, from)
    let count = kind == Touch ? 4 : Math.Int.max(1, Math.ceil(Rings.dist(from, to) /. 2.)->Float.toInt)
    for index in 1 to count {
      moves(~id, ~kind, Rings.add(from, Rings.scale(Rings.sub(to, from), Int.toFloat(index) /. Int.toFloat(count))))
    }
    lifts(~id, ~kind)
  }

  let tapsWell = name => taps(Well(indexOf(name)), wellMiddle(indexOf(name)))
  let tapsTool = name => taps(Tool(toolOf(name)), toolMiddle(name))
  let tapsPalette = sign =>
    switch Tray.palettesOf(pad.contents.tray, ~hand=pad.contents.settings.hand)
    ->Option.mapOr([], Around.places)
    ->Array.find(((palette, _)) => palette.sign == sign) {
    | Some((palette, spot)) => taps(Palette(palette.picker), spot)
    | None => JsError.throwWithMessage(`no hexagon of the palette ${sign} is open`)
    }
  let chooses = sign => {
    tapsTool("picker")
    tapsPalette(sign)
  }
  let lays = (name, x, y) => {
    tapsWell(name)
    taps(Board, onBoard(x, y))
  }
  let strokes = (x0, y0, x1, y1) => goes(Board, onBoard(x0, y0), onBoard(x1, y1))
  // A stroke through points "(x,y) (x,y) …", in steps of 2 px.
  let strokesThrough = text => {
    let spots = Fixture.points(text->String.replaceRegExp(/[()]/g, ""))->Array.map(p => onBoard(p.x, p.y))
    spots->Array.forEachWithIndex((spot, index) =>
      if index == 0 {
        down(Board, spot)
      } else {
        let from = spots->Array.getUnsafe(index - 1)
        let count = Math.Int.max(1, Math.ceil(Rings.dist(from, spot) /. 2.)->Float.toInt)
        for step in 1 to count {
          moves(Rings.add(from, Rings.scale(Rings.sub(spot, from), Int.toFloat(step) /. Int.toFloat(count))))
        }
      }
    )
    lifts()
  }
  let brush = () => Pad.wetBrush(pad.contents)
  let brushColor = () => brush().color->Option.getOrThrow(~message="the brush holds no paint")
  let paintAt = (x, y) => Board.at(pad.contents.board, {x, y})
  let shownOf = name => Ink.opaque(Pad.shownColor(pad.contents, Tray.first()->Array.getUnsafe(indexOf(name))->Option.flatMap(well => well.color)->Option.getOr("")))

  step("the picker shows the Ring", () => pad.contents.sets({...pad.contents.settings, picker: "R"}))
  step("the pen tapped the tool {string}", tapsTool)
  step("the pen taps the tool {string}", tapsTool)
  step("the pad does the last step again", () => Fixture.redo(pad.contents))
  step("the pen tapped the {string} well", tapsWell)
  step("the pen taps the palette {string}", tapsPalette)
  step("the pen chooses the palette {string}", chooses)
  step("the pen chose the palette {string}", chooses)
  step("the pen laid the {string} well at ({number},{number}) on the board", lays)
  step("the pen taps the board at ({number},{number})", (x, y) => taps(Board, onBoard(x, y)))
  step("the pen strokes the board from ({number},{number}) to ({number},{number})", strokes)
  step("the pen strokes the board through {string}", strokesThrough)
  step("a pad where the finger draws", () => {
    fingers := true
    pad := make()
  })
  step("a finger strokes the board from ({number},{number}) to ({number},{number})", (x0, y0, x1, y1) =>
    goes(~id=finger, ~kind=Touch, Board, onBoard(x0, y0), onBoard(x1, y1))
  )
  step("a finger taps the board at ({number},{number})", (x, y) => taps(~id=finger, ~kind=Touch, Board, onBoard(x, y)))
  // The view's timer tells the tray, frame by frame, that the finger stays.
  step("a finger stays {number} ms on the board at ({number},{number})", (ms, x, y) => {
    down(~id=finger, ~kind=Touch, Board, onBoard(x, y))
    let t = ref(Fixture.frame)
    while t.contents < ms {
      pad.contents.trays(Rests(finger, t.contents))
      t := t.contents +. Fixture.frame
    }
    pad.contents.trays(Rests(finger, ms))
    lifts(~id=finger, ~kind=Touch)
  })
  let tapsColor = () => taps(PenCell, middle(PenCell))
  step("the pen opened the paint options", tapsColor)
  step("the pen closed the paint options", tapsColor)
  step("the pen taps the color button", tapsColor)
  let tapsCell = (cell: Tray.cell) => taps(cell, middle(cell))
  // The paint options are open: the background opened them.
  step("the pen opened the palette options", () => {
    if pad.contents.paintRow == None {
      tapsColor()
    }
    tapsCell(Extra(Numbers))
  })
  step("the pen closes the palette options", () => tapsCell(Extra(Numbers)))
  step("the pen taps the palette {number}", (number: int) => tapsCell(Numbered(number - 1)))
  step("the palette {number} is open", (number: int) => expect(pad.contents.settings.palette).toBe(number - 1))
  step("the pen tapped the copy of the board", () => tapsCell(Extra(CopyBoard)))
  step("the pen taps the paste of the board", () => tapsCell(Extra(PasteBoard)))
  step("the copy of the board shows", () => expect(Pad.cellMiddle(pad.contents, Extra(CopyBoard)) != None).toBe(true))
  step("the copy of the board is hidden", () => expect(Pad.cellMiddle(pad.contents, Extra(CopyBoard))).toEqual(None))
  step("the pen tapped the drop of the bar", () => tapsCell(Extra(Drop)))
  step("the bar holds {string}", text =>
    expect(
      Tray.barCells(Pad.trayShape(pad.contents), ~wet=pad.contents.wet)
      ->Array.map(cell =>
        switch cell {
        | Tool(Undo) => "undo"
        | Tool(Paint) => "fill"
        | Extra(Drop) => "drop"
        | PenCell => "color"
        | LineButton => "line"
        | Tool(Eraser) => "eraser"
        | _ => "other"
        }
      )
      ->Array.join(", "),
    ).toBe(text)
  )
  step("the brush is clean", () => expect(brush()).toEqual({color: None, load: 0.}))
  step("the brush is full, and the drop is {string}", drop =>
    expect((brush().load, pad.contents.settings.drop)).toEqual((1., drop))
  )
  step("the hand is {string}", hand => pad.contents.sets({...pad.contents.settings, hand}))
  step("the pen paints the board from ({number},{number}) to ({number},{number}) and stays down", (x0, y0, x1, y1) => {
    down(Board, onBoard(x0, y0))
    moves(onBoard(x1, y1))
  })
  step("the pen slides on the board from ({number},{number}) to ({number},{number}) and stays down", (x0, y0, x1, y1) => {
    down(Board, onBoard(x0, y0))
    for step in 1 to 20 {
      let k = Int.toFloat(step) /. 20.
      moves(onBoard(x0 +. (x1 -. x0) *. k, y0 +. (y1 -. y0) *. k))
    }
  })
  step("a dot and a drop show the color of the {string} well", name => {
    expect(Tray.fingerMarks(pad.contents.tray) != None).toBe(true)
    expect(pad.contents.fingerDrop->Option.map(drop => Ink.opaque(drop.color))).toEqual(Some(shownOf(name)))
  })
  step("the pen lifts", () => lifts())
  step("the brush was emptied", () => pad.contents.brush = Some({color: None, load: 0.}))
  step("the drop is {string}", drop => pad.contents.sets({...pad.contents.settings, drop}))
  step("the pen holds the {string} well", name => {
    down(Well(indexOf(name)), wellMiddle(indexOf(name)))
    pad.contents.trays(Held(Fixture.pen))
  })
  step("the tray is at ({number},{number}) in a window of {number} by {number}", (x, y, width, height) => {
    pad.contents.fits({width, height})
    pad.contents.trayAt = Some({x, y})
  })
  step("a finger drags from the {string} well by ({number},{number})", (name, dx, dy) => {
    let from = wellMiddle(indexOf(name))
    goes(~id=finger, ~kind=Touch, Well(indexOf(name)), from, {x: from.x +. dx, y: from.y +. dy})
  })
  step("a finger drags from the board by ({number},{number})", (dx, dy) => {
    let from = onBoard(144., 72.)
    goes(~id=finger, ~kind=Touch, Board, from, {x: from.x +. dx, y: from.y +. dy})
  })
  step("one finger taps the page", () => Fixture.taps(pad.contents, 300., 600.))
  step("the host loads the pad again from its settings", () => pad := make())
  step("the wells are watched", () =>
    drew->Array.forEachWithIndex((_, index) => {
      let seen = ref(false)
      let read = ref(None)
      Tilia.observe(() => {
        read := pad.contents.wells->Array.getUnsafe(index)
        if seen.contents {
          drew->Array.setUnsafe(index, drew->Array.getUnsafe(index) + 1)
        }
        seen := true
      })->ignore
    })
  )
  step("the board is watched", () => {
    let seen = ref(false)
    let read = ref(0)
    Tilia.observe(() => {
      read := pad.contents.painted
      if seen.contents {
        boardDrew := boardDrew.contents + 1
      }
      seen := true
    })->ignore
  })

  step("the board shows", () => expect(Pad.boardShows(pad.contents)).toBe(true))
  step("the board is hidden", () => expect(Pad.boardShows(pad.contents)).toBe(false))
  step("the board holds the color of the {string} well at ({number},{number})", (name, x, y) =>
    expect(paintAt(x, y)->Option.map(color => Ink.opaque(Color.hex(color)))).toEqual(Some(shownOf(name)))
  )
  step("the board is empty at ({number},{number})", (x, y) => expect(paintAt(x, y)).toEqual(None))
  step("the board at ({number},{number}) holds a mix of the {string} and the {string} wells", (x, y, one, other) => {
    let mixed = paintAt(x, y)->Option.getOrThrow(~message="the board holds no paint there")
    let a = Color.ofHex(shownOf(one))
    let b = Color.ofHex(shownOf(other))
    expect(Fixture.mixes(mixed, a, b)).toEqual((true, true))
  })
  step("the pen has the color of the {string} well", name =>
    expect(Ink.opaque(Pad.shownColor(pad.contents, Pad.penColor(pad.contents)))).toBe(shownOf(name))
  )
  step("the pen has the color that the board holds at ({number},{number})", (x, y) =>
    expect(Some(Ink.opaque(Pad.shownColor(pad.contents, Pad.penColor(pad.contents))))).toEqual(
      paintAt(x, y)->Option.map(color => Ink.opaque(Color.hex(color))),
    )
  )
  step("the brush holds the color of the {string} well with a full load", name => {
    expect(Fixture.apart(brushColor(), Color.ofHex(shownOf(name)))).toBeLessThan(0.01)
    expect(brush().load).toBe(1.)
  })
  step("the brush holds a mix of the {string} and the {string} wells", (one, other) =>
    expect(Fixture.mixes(brushColor(), Color.ofHex(shownOf(one)), Color.ofHex(shownOf(other)))).toEqual((true, true))
  )
  step("the brush is empty", () => expect(brush().load).toBe(0.))
  step("the brush has a load of about {number}", (load: float) =>
    expect(brush().load).toBeCloseTo(load, ~digits=1)
  )
  step("the board is {number} by {number} px, under the wells", (width, height) => {
    let box = Pad.boardBoxOf(pad.contents)
    let last = wellMiddle(Tray.shown - 1)
    let tray = Pad.trayLayout(pad.contents)
    expect((box.w, box.h, box.x, box.w)).toEqual((width, height, tray.place.x, tray.width))
    expect(box.y > last.y).toBe(true)
  })
  step("the pen taps the handle", () => taps(Grip, middle(Grip)))
  step("the pen tapped the handle", () => taps(Grip, middle(Grip)))
  step("the picker shows the Teacher colors", () =>
    pad.contents.sets({...pad.contents.settings, picker: "T"})
  )
  step("the picker shows {string}", picker => expect(pad.contents.settings.picker).toBe(picker))
  step("the pen drags from the handle by ({number},{number})", (dx, dy) => {
    let from = middle(Grip)
    goes(Grip, from, {x: from.x +. dx, y: from.y +. dy})
  })
  step("a finger drags from the handle by ({number},{number})", (dx, dy) => {
    let from = middle(Grip)
    goes(~id=Fixture.finger(), ~kind=Touch, Grip, from, {x: from.x +. dx, y: from.y +. dy})
  })
  step("the finger mode is turned on", () => pad.contents.sets({...pad.contents.settings, finger: true}))
  step("the picker is {string}", picker => expect(pad.contents.settings.picker).toBe(picker))
  step("the pen tapped the handle", () => taps(Grip, middle(Grip)))
  step("the pen dragged the handle to show the whole board", () => {
    let from = middle(Grip)
    goes(Grip, from, {x: from.x, y: from.y +. 200.})
  })
  step("the pen dragged the handle by ({number},{number})", (dx, dy) => {
    let from = middle(Grip)
    goes(Grip, from, {x: from.x +. dx, y: from.y +. dy})
  })
  step("the well options of the {string} well are open", name =>
    expect(pad.contents.wellRow).toEqual(Some(indexOf(name)))
  )
  step("no ring is open", () => expect(Tray.menuOf(pad.contents.tray)).toEqual(None))
  step("the tray is at ({number},{number})", (x, y) => {
    let at = place()
    expect((at.x, at.y)).toEqual((x, y))
  })
  step("the ring of hues of the {string} well is open", name =>
    expect(
      switch Tray.menuOf(pad.contents.tray) {
      | Some({well, phase: Coloring(_)}) => Some(well)
      | _ => None
      },
    ).toEqual(Some(indexOf(name)))
  )
  step("the page is blank", () => expect(pad.contents.strokes->Array.length).toBe(0))
  step("no well drew again", () => expect(drew->Array.reduce(0, (sum, count) => sum + count)).toBe(0))
  step("the board did not draw again", () => expect(boardDrew.contents).toBe(0))
})
