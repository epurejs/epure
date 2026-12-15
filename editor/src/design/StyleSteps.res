open EpureVitest
open Text
open World

// Steps for Style.feature. jsdom reads no rule of a layer, so the page's
// stylesheet is the mark of `editor.css` alone. How it looks is tested in
// the browser, by `style.spec.mjs`.

// Sets the mode of the build, until the scenario ends.
let setMode: (string, (unit => unit) => unit) => unit = %raw(`(mode, finished) => {
  const before = process.env.NODE_ENV
  process.env.NODE_ENV = mode
  finished(() => { process.env.NODE_ENV = before })
}`)

// What the console is warned of, until the scenario ends.
let warnings: ((unit => unit) => unit) => array<string> = %raw(`finished => {
  const before = console.warn
  const said = []
  console.warn = (...args) => { said.push(args.join(" ")) }
  finished(() => { console.warn = before })
  return said
}`)

let addSheet: ((unit => unit) => unit) => unit = %raw(`finished => {
  const sheet = document.createElement("style")
  sheet.textContent = ".editor { --epure-editor: 1 }"
  document.head.append(sheet)
  finished(() => sheet.remove())
}`)

given1("a page in {string}", (on, mode: string) => {
  let finished = cleanup => on.test.onTestFinished(_ => cleanup())
  setMode(mode, finished)
  View.warned.contents = false
  let said = warnings(finished)

  let open_ = (text, ~editable) => {
    let section: Section.t = {id: "s", blocks: [("a", text)], atoms: [], uses: []}
    let storage: Section.storage = {
      sections: [],
      update: _ => (),
      merge: (~base as _, ~local as _, ~remote) => remote,
    }
    render(on, <View state={View.prepare(section)} storage editable />)->ignore
  }

  on.step("the page has no editor stylesheet", () => ())
  on.step("the page has the editor stylesheet", () => addSheet(finished))
  on.step("the editor opens on {string}", (text: string) => open_(text, ~editable=true))
  on.step("a reader opens {string}", (text: string) => open_(text, ~editable=false))
  on.step("the console holds {number} warning that names {string}", (count: int, name: string) => {
    expect(said->Array.length).toBe(count)
    expect(said->Array.every(text => text->String.includes(name))).toBe(true)
  })
  on.step("the console holds no warning", () => expect(said).toEqual([]))
})
