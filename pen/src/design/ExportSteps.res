open EpureVitest

// Steps for Export.feature. The view is at the top left corner with zoom 1,
// so screen points and pad points are the same. The picture's background is
// cream.

let background = "#f6f1e3"

external parts: RegExp.Result.t => array<Nullable.t<string>> = "%identity"

/** The first match of a pattern in the picture: the whole match, then its
 * groups. */
let found = (text: string, pattern: string) =>
  RegExp.fromString(pattern)
  ->RegExp.exec(text)
  ->Option.map(result => result->parts->Array.map(one => one->Nullable.toOption->Option.getOr("")))

let groups = (text: string, pattern: string) =>
  switch found(text, pattern) {
  | Some(all) => all->Array.slice(~start=1)
  | None => JsError.throwWithMessage(`no ${pattern} in ${text}`)
  }

let float = text => Float.fromString(text)->Option.getOr(Float.Constants.nan)

given("a blank pad to export", ({step}) => {
  let pad = Fixture.pad(Fixture.host())
  let picture = () =>
    Export.svg(pad.strokes, ~settings=pad.settings, ~theme=pad.theme, ~tokens=pad.tokens, ~background)
  let drawn = () => picture()->Option.getOrThrow(~message="the pad gives no picture")
  let draws = text => Fixture.draws(pad, Fixture.points(text))

  step("I set the width to {number}", width => pad.sets({...pad.settings, width}))
  step("the theme is dark", () => pad.theme = "dark")
  step("the pages are on", () => pad.setsPage({...pad.page, on: true}))
  step("the pen color is {string} at opacity {number}", (color, opacity) =>
    pad.sets({...pad.settings, color, opacity})
  )
  step("the width follows the pressure", () => pad.sets({...pad.settings, pressure: true}))
  step("the pen draws through {string}", draws)
  step("the paint tool draws through {string}", text => {
    pad.sets({...pad.settings, tool: "paint"})
    draws(text)
    pad.sets({...pad.settings, tool: "ink"})
  })

  step("there is no picture", () => expect(picture()).toEqual(None))
  let document = () =>
    Export.pdf(pad.strokes, ~settings=pad.settings, ~themeOf=stroke => Pad.inkTheme(pad, stroke), ~page=pad.page, ~canvas=?pad.canvas)
  step("the drawing has a canvas of {number} by {number}", (width, height) => pad.canvas = Some({width, height}))
  let printed = () => document()->Option.getOrThrow(~message="the pad gives no PDF")
  let all = (text, pattern) =>
    text->String.match(RegExp.fromString(pattern, ~flags="g"))->Option.mapOr(0, found => found->Array.length)
  let contents = () =>
    printed()
    ->String.split("stream\n")
    ->Array.slice(~start=1)
    ->Array.map(part => part->String.split("\nendstream")->Array.getUnsafe(0))
    ->Array.filter(content => content->String.includes(" cm"))
  step("the pen has the mode {string}", mix => pad.sets({...pad.settings, mix}))
  step("the picture has the blend mode {string}", blend => {
    expect(all(drawn(), `<g style="mix-blend-mode:${blend}">`)).toBe(1)
    expect(all(drawn(), `<g style="isolation:isolate">`)).toBe(1)
  })
  step("the picture has no blend mode", () => expect(all(drawn(), "mix-blend-mode")).toBe(0))
  step("the PDF has the blend mode {string}", blend => {
    expect(all(printed(), `/BM /${blend}`) > 0).toBe(true)
    expect(all(printed(), "/Ink Do")).toBe(1)
  })
  step("the PDF has no blend mode", () => expect(all(printed(), "/BM")).toBe(0))
  step("there is no PDF", () => expect(document()).toEqual(None))
  let pages = (count, width, height) => {
    let pdf = printed()
    expect((all(pdf, "/Type /Page "), all(pdf, `/MediaBox \\[0 0 ${width->Float.toString} ${height->Float.toString}\\]`))).toEqual((count, count))
  }
  step("the PDF has {number} pages of {number} by {number} points", pages)
  step("the PDF has {number} page of {number} by {number} points", pages)
  step("the ink of PDF page {number} starts {number} pt right and {number} pt down from its corner", (index, x, y) => {
    let content = contents()->Array.getUnsafe(index->Float.toInt - 1)
    let cm = groups(content, `([-\\d.]+) 0 0 ([-\\d.]+) ([-\\d.]+) ([-\\d.]+) cm`)->Array.map(float)
    let start = groups(content, `([-\\d.]+) ([-\\d.]+) m`)->Array.map(float)
    let (a, d, e, f) = (cm->Array.getUnsafe(0), cm->Array.getUnsafe(1), cm->Array.getUnsafe(2), cm->Array.getUnsafe(3))
    let height = groups(printed(), `/MediaBox \\[0 0 [\\d.]+ ([\\d.]+)\\]`)->Array.map(float)->Array.getUnsafe(0)
    let shown = (
      Math.round((a *. start->Array.getUnsafe(0) +. e) *. 100.) /. 100.,
      Math.round((height -. (d *. start->Array.getUnsafe(1) +. f)) *. 100.) /. 100.,
    )
    expect(shown).toEqual((x, y))
  })
  step("the line of PDF page {number} has the color {string}", (index, color) => {
    let content = contents()->Array.getUnsafe(index->Float.toInt - 1)
    expect(groups(content, `([\\d.]+ [\\d.]+ [\\d.]+) RG`)->Array.getUnsafe(0)).toBe(color)
  })
  step("PDF page {number} is filled with {string} before its ink", (index, color) => {
    let content = contents()->Array.getUnsafe(index->Float.toInt - 1)
    let (width, height) = Export.a4
    expect(content->String.startsWith(`${color} rg 0 0 ${width->Float.toString} ${height->Float.toString} re f`)).toBe(true)
  })
  step("the picture spans from ({number},{number}) to ({number},{number})", (left, top, right, bottom) => {
    let box = groups(drawn(), `viewBox="([-\\d.]+) ([-\\d.]+) ([\\d.]+) ([\\d.]+)"`)->Array.map(float)
    expect(box).toEqual([left, top, right -. left, bottom -. top])
  })
  step("the picture lays {string} over its whole box", color => {
    let svg = drawn()
    let box = groups(svg, `viewBox="([^"]+)"`)
    let rect = groups(svg, `<rect x="([^"]+)" y="([^"]+)" width="([^"]+)" height="([^"]+)" fill="([^"]+)"/>`)
    expect(rect->Array.slice(~start=0, ~end=4)->Array.join(" ")).toBe(box->Array.getUnsafe(0))
    expect(rect->Array.getUnsafe(4)).toBe(color)
  })
  step("the line has the color {string}, the width {number} and the opacity {number}", (color, width, opacity) => {
    let path = groups(drawn(), `(<path d="[^"]+" fill="none" stroke="([^"]+)" stroke-width="([^"]+)"[^>]*/>)`)
    let shown =
      found(path->Array.getUnsafe(0), `stroke-opacity="([^"]+)"`)->Option.mapOr(1., all => float(all->Array.getUnsafe(1)))
    expect((path->Array.getUnsafe(1), float(path->Array.getUnsafe(2)), shown)).toEqual((
      color,
      width,
      opacity,
    ))
  })
  step("the paint area comes before the line", () => {
    let svg = drawn()
    let area = svg->String.indexOf(`fill-rule="evenodd"`)
    let line = svg->String.indexOf(`fill="none"`)
    expect((area > 0, area < line)).toEqual((true, true))
  })
  step("the line is a group of pieces", () => {
    let group = groups(drawn(), `<g fill="none" stroke="[^"]+"[^>]*>(.*)</g>`)->Array.getUnsafe(0)
    let pieces = group->String.split("<path")->Array.length - 1
    expect(pieces >= Export.pieces).toBe(true)
  })
})
