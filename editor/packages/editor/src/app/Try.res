// The try page: the editor on the whole page, under the bar that the page's
// HTML holds. Open reads a markdown file, save downloads the text, sample
// loads a page of the course, and clear empties the page after a confirm.
// The page keeps the text in the browser after each change, and a reload
// opens it again. A first visit, with no text kept, opens the sample.

@module("./sample.md?raw") external sample: string = "default"

let textKey = "editor.try.text"
let nameKey = "editor.try.name"

@val @scope("localStorage") external getItem: string => Nullable.t<string> = "getItem"
@val @scope("localStorage") external setItem: (string, string) => unit = "setItem"

// A browser may refuse the storage, as a private window does: the page then
// keeps nothing.
let stored = key =>
  try getItem(key)->Nullable.toOption catch {
  | _ => None
  }

let stores = (key, value) =>
  try setItem(key, value) catch {
  | _ => ()
  }

let kinds: array<Text.Blocks.kind> = [
  {name: "definition", label: "Definition"},
  {name: "theorem", label: "Theorem"},
  {name: "proof", label: "Proof"},
  {name: "note", label: "Note"},
]

let blocks: Blocks.t = {
  kinds,
  formats: ["latex"],
  notations: [
    {format: "latex", start: "$", end: "$"},
    {format: "latex", start: "$$", end: "$$", block: true},
  ],
  rules: Course.rules,
}

@val @scope("document") external byId: string => Nullable.t<Dom.element> = "getElementById"
@send external listens: (Dom.element, string, Dom.event => unit) => unit = "addEventListener"
@set external setDisabled: (Dom.element, bool) => unit = "disabled"
@set external setHidden: (Dom.element, bool) => unit = "hidden"
@send external clicks: Dom.element => unit = "click"

let element = id => byId(id)->Nullable.toOption
let each = (id, does) => element(id)->Option.forEach(does)

// Save and clear wait for a text, and the sample waits for an empty page, so it
// never replaces a text.
let shows = (text: string) => {
  let empty = text->String.trim == ""
  each("try-save", setDisabled(_, empty))
  each("try-clear", setDisabled(_, empty))
  each("try-sample", setDisabled(_, !empty))
}

let keeps = text => {
  stores(textKey, text)
  shows(text)
}

type opened = {count: int, engine: Markdown.t<dict<JSON.t>>}

let opens = (count, text) => {
  count,
  engine: Markdown.make(~markdown=text, ~onChange=keeps, ~options={blocks: [blocks]}),
}

let sampleName = "compact-spaces.md"

let first = switch stored(textKey) {
| Some(text) => text
| None =>
  stores(nameKey, sampleName)
  sample
}

let (current, setsCurrent) = Tilia.signal(opens(0, first))

// The old engine hands over its waiting text before the new text is kept.
let replaces = (text, ~name) => {
  current.value.engine.close()
  stores(nameKey, name)
  keeps(text)
  setsCurrent(opens(current.value.count + 1, text))
}

let downloads: (string, string) => unit = %raw(`(name, text) => {
  const url = URL.createObjectURL(new Blob([text], {type: "text/markdown"}))
  const link = document.createElement("a")
  link.href = url
  link.download = name
  document.body.appendChild(link)
  link.click()
  link.remove()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}`)

/** "text-2026-12-04-1530.md", in local time. */
let stem: unit => string = %raw(`() => {
  const now = new Date()
  const two = value => String(value).padStart(2, "0")
  return "text-" + now.getFullYear() + "-" + two(now.getMonth() + 1) + "-" + two(now.getDate()) + "-" + two(now.getHours()) + two(now.getMinutes()) + ".md"
}`)

let saves = () => {
  let engine = current.value.engine
  engine.flush()
  downloads(stored(nameKey)->Option.filter(name => name != "")->Option.getOr(stem()), engine.text())
}

/** The name and the text of the file the input chose. The input forgets it,
 * so the same file opens again. */
let chosen: Dom.event => promise<option<(string, string)>> = %raw(`async event => {
  const input = event.target
  const file = input.files && input.files[0]
  input.value = ""
  return file ? [file.name, await file.text()] : undefined
}`)

let reads = async event =>
  switch await chosen(event) {
  | Some((name, text)) => replaces(text, ~name)
  | None => ()
  }

// A pointer down anywhere but on the confirm calls it off.
let outside: (Dom.event, unit => unit) => unit = %raw(`(event, callback) => {
  if (!(event.target && event.target.closest && event.target.closest(".try__clear"))) callback()
}`)

@val @scope("document") external listensDocument: (string, Dom.event => unit, bool) => unit = "addEventListener"

let confirms = (asking: bool) => {
  each("try-clear", setHidden(_, asking))
  each("try-confirm", setHidden(_, !asking))
}

each("try-open", button => button->listens("click", _ => each("try-file", clicks)))
each("try-file", input => input->listens("change", event => reads(event)->ignore))
each("try-save", button => button->listens("click", _ => saves()))
each("try-sample", button => button->listens("click", _ => replaces(sample, ~name=sampleName)))
each("try-clear", button => button->listens("click", _ => confirms(true)))
each("try-yes", button =>
  button->listens("click", _ => {
    confirms(false)
    replaces("", ~name="")
  })
)
each("try-no", button => button->listens("click", _ => confirms(false)))
listensDocument("pointerdown", event => outside(event, () => confirms(false)), true)

shows(current.value.engine.text())

module Page = {
  @react.component
  let make = TiliaReact.leaf(() => {
    let {count, engine} = current.value
    <MarkdownField key={Int.toString(count)} engine />
  })
}

ReactDOM.querySelector("#try-editor")->Option.forEach(root =>
  ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Page />)
)
