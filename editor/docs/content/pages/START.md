# Getting started

Three packages make the editor and the pen. Each one publishes on its own.

| Package | What it holds | Languages |
| --- | --- | --- |
| `@epure/text` | the model: the types, the pure edits, markdown in and out, and the storage port | TypeScript, JavaScript, ReScript |
| `@epure/editor` | the editor: React over contentEditable, with the blocks drawn through tilia | TypeScript, JavaScript, ReScript |
| `@epure/pen` | an ink surface for the iPad: the ink, the gestures, the tray and a file of curves | ReScript |

`@epure/text` draws nothing and depends on nothing but the ReScript runtime.
`@epure/editor` draws the model of `@epure/text` in the browser.
`@epure/pen` stands alone.

## Install

The model alone:

```sh
npm install @epure/text @rescript/runtime
```

The editor, with its peers:

```sh
npm install @epure/editor @epure/text tilia @tilia/react react react-dom @rescript/runtime
```

A ReScript project also installs `@rescript/react`. It adds `@epure/editor`
and `@epure/text` to the `dependencies` of `rescript.json`.

The pen is ReScript only. It has no JavaScript entry and no types:

```sh
npm install @epure/pen tilia @tilia/react react react-dom @rescript/react @rescript/runtime
```

`@epure/pen` is not on npm yet. Until its first release, it lives in
`packages/pen` of the repository. `mathjax-full` is an optional peer: install
it only to write text in ink with `Pen.Written`.

## A first editor

A host gives the editor a section and a storage. A section holds the blocks
of one text, each as a line of markdown with an id. The storage receives the
section after each change, and merges a section that another writer changed.

```tsx
import { createRoot } from "react-dom/client";
import { View } from "@epure/editor";
import { Merger, type Section, type SectionStorage } from "@epure/text";

const section: Section = {
  id: "notes",
  blocks: [
    ["a", "# Open sets"],
    ["b", "A set is **open** when it holds a ball around each point."],
  ],
  atoms: [],
  uses: [],
};

const storage: SectionStorage = {
  sections: [section],
  update: (sections) => console.log(sections),
  merge: (base, local, remote) => Merger.section(base, local, remote),
};

const state = View.prepare(section);

createRoot(document.getElementById("editor")!).render(
  <View.make state={state} storage={storage} />,
);
```

The same host in ReScript:

```rescript
let section: Text.Section.t = {
  id: "notes",
  blocks: [("a", "# Open sets"), ("b", "A set is **open** when it holds a ball around each point.")],
  atoms: [],
  uses: [],
}

let storage: Text.Section.storage = {
  sections: [section],
  update: sections => Console.log(sections),
  merge: (~base, ~local, ~remote) => Text.Merger.section(~base, ~local, ~remote),
}

let state = Editor.View.prepare(section)

ReactDOM.querySelector("#editor")->Option.forEach(root =>
  ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<Editor.View state storage />)
)
```

## One markdown text

A host that keeps one markdown text, and saves it whole, uses
`MarkdownField`. It reads the text, and gives the whole text back to
`onChange` after each pause in the typing. The [try page](./try-editor.html)
is such a host: it keeps the text in the browser.

```tsx
import { MarkdownField } from "@epure/editor";

const Notes = ({ text, save }: { text: string; save: (markdown: string) => void }) => (
  <MarkdownField.make markdown={text} onChange={save} />
);
```

A formula needs a rule that draws it. The host gives the blocks of its
packages: the callout kinds, the formats of its atoms, their notations such
as `$` and `$$`, and a rule for each format. The [API](./api.html) page lists
them.

## Styles

`@epure/editor` ships no stylesheet. The host styles its class names, such as
`editor`, `callout`, `table` and `atom`. The stylesheet of this site is one
example: `docs/assets/style.css` in the repository.

`@epure/pen` ships `src/view/pen.css`. Its rules hold inside `.scribble`. The
host gives the tokens `--bg`, `--panel`, `--muted`, `--faint`, `--line`,
`--border`, `--bad` and `--mono`.

## A first pen

The pen is a pad and a view. The pad is a tilia object that holds the
strokes. The view draws them, with the tray, and sends it the pointer events.

```rescript
// `saved: option<JSON.t>` and `keep: (string, string) => unit` are the host's.
let pad = Pen.Pad.make(~settings=?saved, ~onSettings=json => keep("pen-settings", JSON.stringify(json)))

module Page = {
  @react.component
  let make = () => <Pen.ScribbleView pad theme="light" mode=#cover />
}

let saves = async () => {
  let bytes = await Pen.File.encode(pad.strokes, pad.settings)
  keep("drawing", Pen.File.toBase64(bytes))
}
```

The [play page](./pen-demo/play.html) is such a host, with a bar to open,
save and export the drawing.
