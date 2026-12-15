open EpureVitest
open World

// Steps for Changed.feature. A field makes its own engine and takes the
// earlier text as a prop, except where the host says that a drawing
// changed: that host holds the engine. The formulas are written between two
// `$$` lines.

let unescaped = MarkdownSteps.unescaped

let options: Markdown.options = {
  blocks: [
    {
      notations: [{format: "latex", start: "$$", end: "$$", block: true}],
      rules: rules(~records=Dict.make(), ~paned=ref(None)),
    },
  ],
}

let field = (on: given, written: string, ~editable) => {
  let received: ref<array<string>> = ref([])
  let held = ref(unescaped(written))
  let since = ref(None)
  let engine: ref<option<Markdown.t<dict<JSON.t>>>> = ref(None)
  let onChange = markdown => received := received.contents->Array.concat([markdown])
  let element = () =>
    switch engine.contents {
    | Some(engine) => <MarkdownField key="host" engine editable />
    | None =>
      <MarkdownField
        key="own" markdown=held.contents since=?{since.contents} pause=0 editable options onChange
      />
    }
  let container = createElement("div")
  appendToBody(container)
  let root = ReactDOM.Client.createRoot(container)
  let draw = () => act(() => root->ReactDOM.Client.Root.render(element()))
  on.test.onTestFinished(_ => act(() => root->ReactDOM.Client.Root.unmount()))
  draw()

  let editor = () => container->querySelector("[data-editor]")->Nullable.toOption->Option.getOrThrow
  let marked = selector => container->querySelectorAll(selector ++ ".editor__changed")->elements

  let gives = text => {
    since := Some(text)
    draw()
  }
  on.step("its earlier text {string}", (text: string) => gives(unescaped(text)))
  on.step("its earlier text is the same", () => gives(held.contents))
  on.step("the host gives the earlier text {string}", (text: string) => gives(unescaped(text)))
  on.step("the host gives the field {string}", (text: string) => {
    held := unescaped(text)
    draw()
  })
  on.step("the host says that the drawing {string} changed", (source: string) => {
    let made = Markdown.make(
      ~markdown=held.contents,
      ~onChange,
      ~options,
      ~pause=0,
      ~since=?since.contents,
    )
    engine := Some(made)
    draw()
    act(() => made.state.touched = Some(atom => atom.value == JSON.String(source)))
  })
  on.step("the person types {string} after {string}", (text: string, before: string) =>
    MarkdownSteps.typeAfter(editor(), text, ~before)
  )
  on.step("the person undoes", () =>
    act(() =>
      editor()->dispatchEvent(
        inputEvent(
          "beforeinput",
          {"inputType": "historyUndo", "data": Nullable.null, "bubbles": true, "cancelable": true},
        ),
      )
    )
  )

  on.step("the marked blocks are {string}", (texts: string) =>
    expect(marked("")->Array.map(Browser.plainText)->Array.join(" | ")).toBe(texts)
  )
  on.step("no block is marked", () => expect(marked("")->Array.length).toBe(0))
  on.step("{number} row of a table is marked", (count: int) =>
    expect((marked("tr")->Array.length, marked("")->Array.length)).toEqual((count, count))
  )
  on.step("the code block is marked", () =>
    expect((marked("pre.code")->Array.length, marked("")->Array.length)).toEqual((1, 1))
  )
  on.step("the drawing is marked", () =>
    expect((marked(".display")->Array.length, marked("")->Array.length)).toEqual((1, 1))
  )
  on.step("the host receives nothing", () => expect(received.contents).toEqual([]))
}

given1("a markdown field {string}", (on, written: string) => field(on, written, ~editable=true))
given1("a markdown field {string} that a reader opens", (on, written: string) =>
  field(on, written, ~editable=false)
)
