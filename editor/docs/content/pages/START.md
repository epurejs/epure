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

Import the stylesheet of the editor once, in the entry of the app:

```js
import "@epure/editor/editor.css";
```

It draws what the editor adds around the text: the grips, the line and the
ghost of a drag, the menus, the edit button, the box, the pane, the card of a
link, what is selected, the place of an image, the indent of a nested list and
the bar of a block that changed.
In development, an editor that finds no stylesheet warns once in the console.

Four variables give its colors:

```css
:root {
  --editor-accent: #e2231a; /* the line, the edit button, the selection */
  --editor-surface: #ffffff; /* the ground of the ghost, a menu and a card */
  --editor-changed: #2da44e66; /* the bar of a block that changed */
  --editor-doing: #e08a1e; /* the box of a task in work */
}
```

Without them, the bar is green, the box is orange, the accent is the color of the text, and the surface follows the
`color-scheme` of the page. A dark page that sets no `color-scheme` sets
`--editor-surface`.

All the rules are in the layer `epure.editor`, so a rule of yours that is in no
layer wins. When your own rules are in layers, as with Tailwind, give the
order before the imports:

```css
@layer theme, base, epure, components, utilities;
```

The grips stand in the left margin of the editor. Leave 1.5rem there for the
grip, or 3.25rem with the edit button.

The indent of a nested list is the exception: it wins over your margins on `ul`
and `ol`. Set `--editor-step` to change the indent of one step, `1.6em` by
default.

The stylesheet sets no font and no size of the text. The host styles the class
names of the text, such as `callout`, `table` and `atom`. The stylesheet of
this site is one example: `docs/assets/style.css` in the repository.

In a shadow root, put the stylesheet inside that root.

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
