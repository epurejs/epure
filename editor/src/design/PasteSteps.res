open EpureVitest
open Text
open World

// Steps for Paste.feature. The section renders into jsdom, and a paste goes
// through the DOM as the browser fires it: a `beforeinput` of
// `insertFromPaste` whose transfer holds each type the scenario gives.

type lineRow = {line: string}
type dataRow = {@as("type") kind: string, data: string}

let linesOf = table => toRecords(table)->Array.map((row: lineRow) => row.line)->Array.join("\n")

given1("a section", (on, table) => {
  let given = Notation.read(linesOf(table)).doc
  let storage: Section.storage = {
    sections: [],
    update: _ => (),
    merge: (~base as _, ~local as _, ~remote) => remote,
  }
  let state = View.prepare(Storage.write(given, ~id="s"))
  View.load(state, given)
  let container = render(on, <View state storage />)
  let editor = () =>
    switch container->querySelector(".editor")->Nullable.toOption {
    | Some(root) => root
    | None => panic("No section editor is drawn")
    }
  let copied = Dict.make()

  on.step("the person pastes", table => {
    let data = toRecords(table)->Array.map((row: dataRow) => (row.kind, row.data))->Dict.fromArray
    let event = inputEvent(
      "beforeinput",
      {"inputType": "insertFromPaste", "data": Nullable.null, "bubbles": true, "cancelable": true},
    )
    event->defineTransfer({"value": {getData: kind => data->Dict.get(kind)->Option.getOr("")}})
    act(() => editor()->dispatchEvent(event))
  })
  on.step("the person copies", () => {
    let copy = event("copy", {"bubbles": true})
    copy->defineCopied({
      "value": {
        getData: kind => copied->Dict.get(kind)->Option.getOr(""),
        setData: (kind, data) => copied->Dict.set(kind, data),
      },
    })
    act(() => editor()->dispatchEvent(copy))
  })
  on.step("the copied html is in a div marked {string}", (mark: string) =>
    expect(
      copied
      ->Dict.get("text/html")
      ->Option.map(html => html->String.startsWith(`<div ${mark}="">`) && html->String.endsWith("</div>")),
    ).toEqual(Some(true))
  )
  on.step("the section reads", table =>
    expect(Notation.write(View.doc(state))).toBe(Notation.write(Notation.read(linesOf(table)).doc))
  )
})
