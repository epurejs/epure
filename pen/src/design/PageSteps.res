open EpureVitest

// Steps for Page.feature. The view is at the corner of the pad at zoom 1, so
// a point of the screen is a point of the pad. A line on a page goes across
// it, 200 units under its top. The ground is read over the whole pad.

let everywhere: Ink.bounds = {left: -1e7, top: -1e7, right: 1e7, bottom: 1e7}

let near = (a, b) => Math.abs(a -. b) < 0.01

/** The page settings in words. */
let described = (page: Pages.t) => {
  let guides = switch Pages.stepOf(page) {
  | None => "no guides"
  | Some(step) => `${page.guides} every ${step->Float.toString} mm`
  }
  let margin = switch Pages.marginOf(page) {
  | 0. => "no margin"
  | share => `margin at ${Math.round(share *. 100.)->Float.toString} %`
  }
  [
    `pages ${page.on ? "on" : "off"}`,
    `page ${page.color}`,
    page.desk == "" ? "desk of the theme" : `desk ${page.desk}`,
    guides,
    margin,
  ]->Array.join(", ")
}

given("a blank pad with pages", ({step}) => {
  let pad = ref(Pad.make(~pages=true))
  let file: ref<option<File.bytes>> = ref(None)

  let ground = () =>
    Pad.groundOf(pad.contents, ~view=everywhere)->Option.getOrThrow(
      ~message="the pad lays no ground",
    )
  let isPage = (rect: Pages.rect) =>
    near(rect.width, Pages.width) && near(rect.height, Pages.height)
  let pages = () => ground().rects->Array.filter(isPage)
  let guides = () => ground().rects->Array.filter(rect => !isPage(rect))
  // The guides of each page, by the page of their middle.
  let perPage = (keep: Pages.rect => bool) =>
    pages()->Array.mapWithIndex((_, index) =>
      guides()->Array.filter(
        rect => keep(rect) && Pages.pageAt(rect.y +. rect.height /. 2.) == index + 1,
      )
    )
  let isMargin = (rect: Pages.rect) => rect.color == Pages.marginColor
  let isLine = (rect: Pages.rect) => rect.color == Pages.lineColor && rect.width > rect.height
  let isColumn = (rect: Pages.rect) => rect.color == Pages.lineColor && rect.height > rect.width

  let changes = (change: Pages.t => Pages.t) => pad.contents.setsPage(change(pad.contents.page))
  let writesOn = page => {
    let y = Pages.topOf(page) +. 200.
    Fixture.draws(
      pad.contents,
      Fixture.points(`100,${y->Float.toString} 200,${y->Float.toString} 300,${y->Float.toString}`),
    )
  }
  let saves = async (~page) => {
    let bytes = await File.encode(pad.contents.strokes, pad.contents.settings, ~page?)
    file := Some(bytes)
    bytes
  }
  let reopens = async (~page, ~asks=true) => {
    let bytes = await saves(~page)
    pad := Pad.make(~page=?File.pageOf(bytes), ~pages=asks)
    pad.contents.loads(File.decode(bytes))
  }
  // With `finger`: a phone's pad, which allows wet paper and lays no pages.
  step("a pad where the finger draws", () => pad := Pad.make(~finger=true, ~wet=true))
  step("the pane is {number} by {number} px", (width, height) => pad.contents.pane = {width, height})
  step("the view is at ({number},{number}) with zoom {number}", (x, y, zoom) =>
    pad.contents.view = {x, y, zoom}
  )
  // A tap of the pen on the option wet of the paint options.
  let wets = () =>
    if pad.contents.settings.paper != "wet" {
      let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
      pad.contents.trays(Down(at, Extra(WetPaper)))
      pad.contents.trays(Up(at))
    }
  let pixels = () => {
    pad.contents.selection = pad.contents.strokes->Array.map(stroke => stroke.id)
    let at: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
    pad.contents.trays(Down(at, Extra(WetPaper)))
    pad.contents.trays(Up(at))
  }
  step("the lines become pixels", pixels)
  step("the lines became pixels", pixels)
  step("the paper becomes wet", wets)
  step("the paper became wet", wets)
  let fingerDraws = text => Fixture.traces(pad.contents, Fixture.points(text->String.replaceRegExp(/[()]/g, "")))
  step("the finger draws through {string}", fingerDraws)
  step("the finger drew through {string}", fingerDraws)
  // The ground of a finger's pad: no page, the desk in the paper's color.
  step("the ground shows no page, on the paper's color", () => {
    let {desk, rects} = ground()
    expect(desk).toBe(Pad.deskOf(pad.contents))
    expect(rects).toEqual([])
  })
  // The view's frames wait until a step runs them.
  let waiting: array<unit => unit> = []
  step("the view of the pad gives it frames", () => pad.contents.frames = Some(next => waiting->Array.push(next)))
  step("the next frame comes", () =>
    switch waiting->Array.shift {
    | Some(next) => next()
    | None => JsError.throwWithMessage("no frame waits")
    }
  )
  step("the change to pixels is at {number}%", percent =>
    expect(pad.contents.soaking).toEqual(Some(percent /. 100.))
  )
  step("the change to pixels is done", () => {
    expect(pad.contents.soaking).toEqual(None)
  })
  step("the pad has {number} stroke(s)", (count: int) => expect(pad.contents.strokes->Array.length).toBe(count))
  step("the paper holds paint at ({number},{number})", (x, y) =>
    expect(Wet.at(pad.contents.paper, {x, y})->Option.isSome).toBe(true)
  )
  step("the paper is bare at ({number},{number})", (x, y) =>
    expect(Wet.at(pad.contents.paper, {x, y})).toEqual(None)
  )
  let shots: array<Pad.shot> = []
  step("the host asks the image of the drawing", async () => {
    pad.contents.shoots = Some(
      shot => {
        shots->Array.push(shot)
        Some("picture")
      },
    )
    ignore(await pad.contents.image(~scale=2.))
  })
  step("the image frames {number} by {number} at ({number},{number})", (width, height, x, y) => {
    let shot = shots->Array.at(-1)->Option.getOrThrow(~message="the painter drew no image")
    expect((shot.x, shot.y, Int.toFloat(shot.w) /. shot.k, Int.toFloat(shot.h) /. shot.k)).toEqual((x, y, width, height))
  })
  step("a host that does not ask for pages starts a new pad", () => pad := Pad.make())
  step("a host that asks for pages starts a new pad", () => pad := Pad.make(~pages=true))
  step(
    "the pad saves its file with no page settings and a host that does not ask for pages opens it",
    () => reopens(~page=None, ~asks=false),
  )

  step("the pen writes on page {number}", writesOn)
  step("the pen wrote on page {number}", writesOn)
  let writesOnBoth = (first, second) => {
    writesOn(first)
    writesOn(second)
  }
  step("the pen writes on page {number} and on page {number}", writesOnBoth)
  step("the pen wrote on page {number} and on page {number}", writesOnBoth)
  step("the pen draws a line from ({number},{number}) up to ({number},{number})", (
    x1,
    y1,
    x2,
    y2,
  ) =>
    Fixture.draws(
      pad.contents,
      Fixture.points(
        `${x1->Float.toString},${y1->Float.toString} ${x2->Float.toString},${y2->Float.toString}`,
      ),
    )
  )
  step("the pen undoes the last line", () => {
    let pointer: Tray.pointer = {id: Fixture.pen, kind: Pen, x: 0., y: 0.}
    pad.contents.trays(Down(pointer, Tool(Undo)))
    pad.contents.trays(Up(pointer))
  })
  let turnsOff = () => changes(page => {...page, on: false})
  step("the pages are turned off", turnsOff)
  step("the pages were turned off", turnsOff)
  let pdf: Backdrop.tile = {
    key: "pdf-1",
    image: Backdrop.image(0),
    x: 0.,
    y: 0.,
    width: 800.,
    height: 1131.,
  }
  step("the host lays the images of a PDF", () =>
    pad.contents.lays(Some({paper: "#ffffffff", tiles: [pdf], kept: []}))
  )
  let keyBefore = ref("")
  step("the host declares a {string} page of {number} by {number} at ({number},{number})", (
    theme,
    width,
    height,
    x,
    y,
  ) => {
    keyBefore := Pad.inkKey(pad.contents)
    pad.contents.lays(
      Some({paper: "#232030ff", tiles: [pdf], kept: [], pages: [{x, y, width, height, theme}]}),
    )
  })
  step("the ink takes its look again", () =>
    expect(Pad.inkKey(pad.contents) == keyBefore.contents).toBe(false)
  )
  step("the host lays the paper {string}", paper =>
    pad.contents.lays(Some({paper, tiles: [], kept: []}))
  )
  step("the host sets the desk color {string}", desk => pad.contents.setsDesk(desk))
  // The tray takes its own pointer events, in window pixels, with the cell
  // they started on: a cell that does not show is touched at the place of
  // the tray, since the tray reads the cell.
  let taps = (cell: Tray.cell) => {
    let at = Pad.cellMiddle(pad.contents, cell)->Option.getOr({
      let {x, y} = Pad.trayPlace(pad.contents)
      {x, y}
    })
    let pointer: Tray.pointer = {id: Fixture.pen, kind: Pen, x: at.x, y: at.y}
    pad.contents.trays(Down(pointer, cell))
    pad.contents.trays(Up(pointer))
  }
  // A tap on the desk swatch gives it the pen's color.
  let givesDesk = color => {
    pad.contents.sets({...pad.contents.settings, color})
    let desk: Tray.cell = Well(Tray.deskSwatch)
    taps(desk)
  }
  step("the pen gives the desk swatch the color {string}", givesDesk)
  step("the pen gave the desk swatch the color {string}", givesDesk)
  let tapsTool = name => {
    let tool: Tray.tool = switch name {
    | "undo" => Undo
    | "redo" => Redo
    | _ => JsError.throwWithMessage(`no tool named ${name}`)
    }
    taps(Tool(tool))
  }
  step("the pen taps the tool {string}", tapsTool)
  step("the pen tapped the tool {string}", tapsTool)
  step("the desk color is {string}", desk => pad.contents.setsDesk(desk))
  step("the page color is {string}", color => changes(page => {...page, color}))
  let marginWidth = marginWidth => changes(page => {...page, marginWidth})
  step("the margin width becomes {string}", marginWidth)
  step("the margin width became {string}", marginWidth)
  let marginOff = () => changes(page => {...page, margin: false})
  step("the margin is turned off", marginOff)
  step("the margin was turned off", marginOff)
  let guidesBecome = guides => changes(page => {...page, guides})
  step("the guides become {string}", guidesBecome)
  step("the guides became {string}", guidesBecome)
  let spacing = spacing => changes(page => {...page, spacing})
  step("the spacing becomes {number} mm", spacing)
  step("the spacing became {number} mm", spacing)
  step("the pad saves its file and opens it again", () => reopens(~page=Some(pad.contents.page)))
  step("the pad saves its file with no page settings and opens it again", () => reopens(~page=None))
  step("the pad saves its file", async () => (await saves(~page=Some(pad.contents.page)))->ignore)

  step("the pad lays {number} page", (count: int) => expect(pad.contents.pages).toBe(count))
  step("the pad lays {number} pages", (count: int) => expect(pad.contents.pages).toBe(count))
  step("the pad lays no page", () => {
    expect(pad.contents.pages).toBe(0)
    expect(
      Pad.groundOf(pad.contents, ~view=everywhere)->Option.mapOr([], ground => ground.rects),
    ).toEqual([])
  })
  step("the pad lays {number} white pages of {number} by {number} units, {number} units apart", (
    count: int,
    width,
    height,
    gap,
  ) => {
    let laid = pages()
    expect(pad.contents.pages).toBe(count)
    expect(laid->Array.length).toBe(count)
    laid->Array.forEachWithIndex(
      (page, index) => {
        expect(page.color).toBe(Pages.white)
        expect((page.width, Math.round(page.height))).toEqual((width, height))
        expect(page.x).toBe(Pages.left)
        laid[index + 1]->Option.forEach(
          next => expect(Math.round((next.y -. (page.y +. page.height)) *. 100.) /. 100.).toBe(gap),
        )
      },
    )
  })
  step("the desk is the theme's ground", () => expect(ground().desk).toBe(""))
  step("the desk is {string}", desk => expect(ground().desk).toBe(desk))
  step("each page has a margin line at {number} % and at {number} % of its width", (low, high) =>
    perPage(isMargin)->Array.forEach(
      lines =>
        expect(
          lines->Array.map(
            rect => Math.round((rect.x +. rect.width /. 2. -. Pages.left) /. Pages.width *. 100.),
          ),
        ).toEqual([low, high]),
    )
  )
  step("the pages have no line to write on", () =>
    expect(guides()->Array.filter(isLine)).toEqual([])
  )
  step("the pages have no margin line", () => expect(guides()->Array.filter(isMargin)).toEqual([]))
  step(
    "each page has {number} lines to write on, every {number} mm, from {number} mm under its top",
    (count: int, every, from) =>
      perPage(isLine)->Array.forEachWithIndex(
        (lines, index) => {
          let top = Pages.topOf(index + 1)
          let middles = lines->Array.map(rect => (rect.y +. rect.height /. 2. -. top) /. Pages.mm)
          expect(middles->Array.length).toBe(count)
          middles->Array.forEachWithIndex(
            (at, place) =>
              expect(Math.abs(at -. from -. Int.toFloat(place) *. every) < 0.001).toBe(true),
          )
        },
      ),
  )
  step(
    "each page has {number} columns, every {number} mm, from {number} mm right of its left edge",
    (count: int, every, from) =>
      perPage(isColumn)->Array.forEach(
        columns => {
          let middles =
            columns->Array.map(rect => (rect.x +. rect.width /. 2. -. Pages.left) /. Pages.mm)
          expect(middles->Array.length).toBe(count)
          middles->Array.forEachWithIndex(
            (at, place) =>
              expect(Math.abs(at -. from -. Int.toFloat(place) *. every) < 0.001).toBe(true),
          )
        },
      ),
  )
  step("every guide is a grey line {number} units thick", thick => {
    let all = guides()
    expect(all->Array.length > 0).toBe(true)
    all->Array.forEach(
      rect => {
        expect(Math.min(rect.width, rect.height)).toBe(thick)
        let channel = start => rect.color->String.slice(~start, ~end=start + 2)
        expect((channel(1) == channel(3), channel(3) == channel(5))).toEqual((true, true))
      },
    )
  })
  step("every line to write on is as wide as its page", () =>
    guides()
    ->Array.filter(isLine)
    ->Array.forEach(rect => expect((rect.x, rect.width)).toEqual((Pages.left, Pages.width)))
  )
  step("every column is as tall as its page", () =>
    guides()
    ->Array.filter(isColumn)
    ->Array.forEach(
      rect => {
        expect(rect.height).toBe(Pages.height)
        expect(rect.y).toBe(Pages.topOf(Pages.pageAt(rect.y +. rect.height /. 2.)))
      },
    )
  )
  step("the margin lines come after the guides", () => {
    let rects = ground().rects
    let lastGuide = rects->Array.findLastIndex(rect => isLine(rect) || isColumn(rect))
    let firstMargin = rects->Array.findIndex(isMargin)
    expect(lastGuide >= 0 && firstMargin > lastGuide).toBe(true)
  })
  step("the theme is dark", () => pad.contents.theme = "dark")
  step("the pen has place {number} of Teacher", (place: int) =>
    pad.contents.sets({...pad.contents.settings, color: Tray.teacher(place)})
  )
  step("the page gives the main color {string}", main =>
    pad.contents.tokens = {...Ink.noTokens, main}
  )
  let shown = () => {
    let line = Fixture.only(pad.contents)
    let (theme, tokens) = Pad.inkTheme(pad.contents, line)
    Look.colorOf(line, ~theme, ~tokens)
  }
  step("the page gives the main color {string}, and {string} on a light paper", (main, paper) => {
    pad.contents.tokens = {...Ink.noTokens, main}
    pad.contents.paperTokens = {...Ink.noTokens, main: paper}
  })
  step("the line shows the color {string}", color => expect(shown()).toBe(color))
  step("the line shows the text color of the light theme", () =>
    expect(shown()).toBe(Ink.opaque(Pair.first(Ink.text)))
  )
  step("the line shows the text color of the dark theme", () =>
    expect(shown()).toBe(Ink.opaque(Pair.second(Ink.text)))
  )
  step("the line shows the light variant of place {number} of Teacher", (place: int) =>
    expect(shown()).toBe(Ink.opaque(Color.hex(Pad.teacherPalette().colors->Array.getUnsafe(place))))
  )
  step("the pad holds {number} stroke", (count: int) =>
    expect(pad.contents.strokes->Array.length).toBe(count)
  )
  step("the page settings read {string}", text => expect(described(pad.contents.page)).toBe(text))
  step("the file has the format {number} and a part with the tag {number}", (
    format: int,
    tag: int,
  ) => {
    let data = file.contents->Option.getOrThrow(~message="the pad saved no file")
    let r: File.reader = {data, at: 0}
    expect(File.readsVarint(r)).toBe(format)
    let tags = Array.fromInitializer(
      ~length=File.readsVarint(r),
      _ => {
        let tag = File.readsVarint(r)
        let length = File.readsVarint(r)
        r.at = r.at + length
        tag
      },
    )
    expect(tags->Array.includes(tag)).toBe(true)
  })
})
