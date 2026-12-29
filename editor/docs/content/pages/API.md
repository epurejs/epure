# API

This page lists what each package exports. The contracts are the files
themselves: `src/index.d.ts` for TypeScript, and the `.res` files for
ReScript. Each package also ships an `llms.txt`, a guide for a coding agent.
Where this page and a contract differ, the contract wins.

In JavaScript, a ReScript labeled argument is positional, in its declared
order. `Storage.write(doc, ~id)` is `Storage.write(doc, id)`. A component is
the module's `make`: write `<View.make />` in TypeScript.

## @epure/text

The model. It draws nothing. JavaScript sees eleven modules: `Doc`,
`Section`, `Identity`, `Notation`, `Page`, `Frontmatter`, `Blocks`,
`Shortcut`, `Storage`, `Merger` and `Typed`. ReScript sees every module
under the `Text` namespace, `Text.Edit` and `Text.History` included.

### The section and the port

A section is what a host stores: `id`, `blocks`, `atoms` and `uses`. Each
block is `[id, row]`, and the row is a line of canonical markdown. An atom
has `id`, `format`, `value` and `placement`. A use is a pair
`[<atom id>.<slot>, <row id>]`.

The port is `SectionStorage`: `sections`, `update(sections)` and
`merge(base, local, remote)`. The core never writes into `sections`.

| Function | What it does |
| --- | --- |
| `Storage.read(section)` | gives the `Doc`, the model the edits change |
| `Storage.write(doc, id)` | gives the section stored under `id` |
| `Storage.commit(storage, id, doc)` | calls `storage.update([section])` |
| `Merger.section(base, local, remote, entries?)` | the default merge: blocks, atoms and uses by key, the remote order standing |
| `Merger.text(original, local, remote)` | merges a text by its words |
| `Merger.whole(original, local, remote)` | a side that changed alone wins |
| `Typed.changes(base, next)` | the entries that changed, for a store that keeps a section entry by entry |

A merge answers `{TAG: "Merged", _0: value}` or `"Conflict"`. On a conflict
the local entry stays.

### Markdown files

| Function | What it does |
| --- | --- |
| `Page.read(text, blocks?, single?, base?, mint?)` | reads a file: `page.section` is the section, `page.front` the frontmatter |
| `Page.write(page, section)` | writes the file back; a block nobody edited keeps its bytes |
| `Page.readLine(markdown, blocks?)` | reads one line of inline markdown |
| `Page.writeLine(content, atoms, blocks?)` | writes the line back |
| `Frontmatter.read(front, encoder)` | the frontmatter as a map, or `undefined` |
| `Frontmatter.write(front, encoder, value)` | the frontmatter with a new value |

Without `base`, the section id is `"page"`, block ids are `b0`, `b1`, … and
atom ids are `a1`, `a2`, …. With `base`, a block that stays keeps its id.
`Frontmatter.json` is the JSON encoder. The [Markdown](./markdown.html) page
says which shapes the reader knows.

### Blocks

`Blocks` is what a package adds to the editor. All its fields are optional.

| Field | What it holds |
| --- | --- |
| `kinds` | the callout kinds, each `{name, label, removable?}` |
| `colons` | the package's own `:::` blocks, each name with the format of its atom |
| `formats` | the formats of an atom written {{`format value`}} in a line |
| `notations` | shorter spellings, such as `{format: "latex", start: "$", end: "$"}`; `block: true` for one on its own lines |
| `shortcuts` | functions from a `Typed` to a new `Doc` or `undefined` |

`Blocks.merge(all)` joins several packages, and the later blocks win a name.
`Blocks.shortcuts(blocks)` lists the editor's shortcuts.

### The notation

`Notation.read(source, plain?, block?)` and `Notation.write(doc, labels?)`
are the test notation of the [Operations](./operations.html) page: one line
per block, `|` for the caret, `{` and `}` around a selection.

## @epure/editor

The editor: React over contentEditable. JavaScript exports `Block`,
`Blocks`, `Rule`, `View`, `Markdown`, `MarkdownField`, `FrontFields`,
`Yaml`, `SectionEditor` and `Sync`. ReScript sees them under the `Editor`
namespace, with `Editor.Image`, `Editor.Live` and `Editor.Browser`. The
peers are `react`, `react-dom`, `tilia`, `@tilia/react`,
`@rescript/runtime` and, for ReScript, `@rescript/react`.

### Choose an entry

| Entry | For a host that keeps |
| --- | --- |
| `MarkdownField` | one markdown text, saved whole |
| `Markdown.make` | the same, with no drawing: the host draws or reads the engine |
| `SectionEditor` | one section on a server, saved after a pause |
| `Sync.make` | the same, with no drawing |
| `View` | the sections of its own storage |
| `Block` | one line of inline markdown, edited in place |

### MarkdownField and Markdown

`MarkdownField.make` takes `markdown` and `onChange`, or an `engine`. It
gives the whole text to `onChange` `pause` milliseconds after the last
edit, 300 by default. A new `markdown` replaces the content. The
frontmatter shows as fields above the text, and `fields={false}` hides
them. Its other props are `options` (the host's `blocks`), `since`,
`editable`, `highlight` and `onFollow`.

`Markdown.make(markdown, onChange, options?, pause?, encoder?, front?,
defaultValue?, since?)` makes the engine. It has:

| Member | What it does |
| --- | --- |
| `text()` | the whole text as it stands |
| `land(markdown, base?)` | a new text from the host, merged with the changes the host has not received |
| `since(markdown?)` | an earlier text, such as the last commit: each block it does not hold has the class `editor__changed` |
| `unsaved()` | whether the text holds a change the host has not received |
| `flush()` | gives the host the text now |
| `start()`, `close()` | watch the edits, and stop after giving a waiting text |
| `json`, `front.value` | the frontmatter as a tilia object, and the parser's answer |

`Yaml.encoder` is the default frontmatter encoder. A write changes only the
bytes of a changed value.

### View

`View.prepare(section, blocks?, doc?)` makes the state of an editor over one
section, with the host's blocks merged. `View.make` takes `state` and
`storage`. Its other props are `mint`, `mintAtom`, `paste`, `merge`,
`onDone`, `editable`, `paneAt`, `onFollow`, `block`, `prefix` and
`highlight`.

`View.make` saves at once only an act that changes the list of blocks.
Typed text reaches `storage.update` when the host calls
`View.save(state, storage)`. `View.land(state, storage, section)` merges a
section that landed, and returns the ids of the blocks it rebuilt.

`state.since` is an earlier section: each block it does not hold has the
class `editor__changed`. `state.touched` is a function of an atom, for a
drawing that changed while its value did not.

### SectionEditor and Sync

`SectionEditor.make` edits one section kept on a server. It takes
`section`, `version` and `onUpdate(section, over)`. It saves `pause`
milliseconds after the first unsaved change, 1000 by default. A new
`version` lands the section. Its `ref` exposes `flush()`.

`Sync.make(section, version, onUpdate, pause?, blocks?, text?)` is the same
with no drawing. Pass its `state`, `storage` and `merge` to `View.make`.

### Rules

A rule draws and edits the atoms of one format. Build it with
`Rule.make({data: {parse, encode, merge?}, view: {render, editor?,
pane?}})`. `render` receives `atom`, `value`, `placement` and `display`. The
host gives each rule under its format, in the `rules` of its blocks. Cmd+M
inserts an atom of format `latex`, so a host that wants formulas gives a
`latex` rule, and installs `katex` if the rule uses it. In ReScript,
`Editor.Image.rule(~image, ~hold, ~replace=?)` is the image rule.

### Block

`Block.make` edits one line of inline markdown in place. Its props are
`markdown`, `onChange`, `onEnter`, `onBackspaceAtStart`, `onLeave`,
`shortcuts`, `blocks`, `tag` (`"span"`, `"p"`, `"li"` or `"h3"`),
`editable` and `ref`. The `ref` exposes `focus(at)`, where `at` is
`"start"`, `"end"` or an offset. A line is never a heading or an item.

### Code blocks

`highlight(language, code, before, after)` colours code blocks. It returns
`{html?, attributes?}` or `undefined`. Keep the same function between
renders: a new one draws every code block again.

## @epure/pen

The pen, in ReScript only, under the `Pen` namespace. It has no JavaScript
entry and no types. Use a bundler such as Vite: the icons import SVG files
with `?raw`, and the fonts import JSON modules.

### The pad and the view

`Pen.Pad.make` returns a `Pen.Pad.t`, a tilia object. Its labeled arguments
are all optional:

| Argument | What it does |
| --- | --- |
| `~settings` | the JSON that `onSettings` gave last |
| `~onSettings` | hears each change of the settings, the wells, the tray and the board |
| `~onTheme` | shows the Theme switch, and hears `"light"` or `"dark"` |
| `~onTap` | hears a tap at a pad point, and returns `true` to take it |
| `~page`, `~pages`, `~onPage` | the page settings, pages on for a new pen, and each change the tray makes |

Every pad has all the brushes and all the mixing modes: no argument turns one
off. The settings keep the style of the pen: `paper` is `"wet"` for gouache, and
`brushOn` with `brushName` says that the pen paints with `"ink"` or `"pencil"`.
`Pen.Pad.styleOf(pad)` gives its name. `pad.paintsWith` is `Some(Ink)` or
`Some(Pencil)` then, from `Tip`. The lines of a brush are paint from the lift, in
tiles over the wet paper and under the vector lines: `pad.strokes` holds none of
them. So a host saves the paint too: `Pen.Pad.wholePaper(pad)` is the paper with the
paint of the brush in hand, for the `~paper` of `Pen.File.encode`, and
`Pen.File.paperOf` reads it back for `pad.loads(strokes, ~paper)`. `pad.wetted`
counts the changes of the paint, and `Pen.Check.isEmpty(pad)` knows it. A host that
lays the drawing elsewhere in its file moves the paint with `Pen.Wet.lays`. The
brushes need a GPU that draws into float textures: without one, the pen draws
vector lines.

`<Pen.ScribbleView pad />` draws the pad, the selection and the tray. Its
other props are `theme`, `mode` (`#cover` or `#glaze`), `effect`,
`onEvent`, `onPoint`, `tools`, `meter` and `painter`. The pen and the mouse
draw. A finger selects, moves a selection, scrolls and taps.

| Member | What it does |
| --- | --- |
| `pad.strokes` | the drawing, a frozen array that each change replaces |
| `pad.loads(strokes, ~paper, ~angle)` | replaces the drawing and starts a new history; `~paper` is the paint of a file (`Pen.File.paperOf`), and `~angle` its angle (`Pen.File.angleOf`). Both are optional |
| `pad.clears()` | gives a blank page |
| `pad.page`, `pad.setsPage(page)`, `pad.setsDesk(color)` | the desk, the pages, their color, guides and margin |
| `pad.lays(Some(backdrop))` | lays an image under the ink; `pad.lays(None)` takes it away |
| `pad.links` | when a thin line shows the item that the ink follows: `Never`, `Selected` (the default) or `Always` |
| `pad.effect` | the shader passes: `Ink`, `Ribbon(...)`, `Particles(...)` or `Screen(...)` |
| `pad.snapshot(~x, ~y, ~width, ~height, ~scale)` | a PNG as base64, or `None` |

### The file

| Function | What it does |
| --- | --- |
| `Pen.File.encode(strokes, settings)` | the bytes of a pen file; `~withPressure`, `~withTime`, `~withBoxes`, `~page`, `~paper` (the paint, `pad.paper`), `~loss`, `~webp`, `~preview`, `~angle` and `~canvas` are optional |
| `Pen.make()`, `<Pen.Draw pad />` | a pad, and its view: `Pen.Pad.make` and `Pen.ScribbleView`. `~canvas={width: 300., height: 400.}` keeps the drawing in a sheet of this size, which is then its preview |
| `Pen.save(pad)`, `Pen.load(pad, file)`, `Pen.clear(pad)` | the simple work: the file of the drawing or `None`, a file to go on with, and a blank page |
| `<Pen.View file />` | shows a file, as `Pen.Viewer` below |
| `Pen.Saving.save(pad)` | the whole save: the person chooses the region of the preview, then the host gets the file, or `None` for an empty drawing and when the person goes back. `~look` is optional |
| `<Pen.Viewer bytes />` | shows the drawing of a file in the box of the host, to move, zoom and turn. `bytes` is `Some(file)`, or its first bytes while the rest loads. `fill` covers the box, `alt` names the picture, and `otherwise` shows with no preview |
| `Pen.Saving.region(pad)` | the person chooses the region of the preview on the drawing: the frame for `~look`, or `None` to go back |
| `Pen.Saving.encode(pad)` | the same for a mounted pad, with its paint, its preview and its angle; `~look` sets the width, the format and the frame of the preview, and `~loss` the compression of the paint. Call `pad.flattens` first |
| `Pen.File.decode(bytes)` | the strokes; it throws on a file that is not of format 2 or 3 |
| `Pen.File.pageOf(bytes)` | the page settings of a file, or `None` |
| `Pen.File.paperOf(bytes)` | the paint |
| `Pen.File.angleOf(bytes)` | how far the person left the drawing turned, in radians; 0 when it is straight |
| `Pen.File.canvasOf(bytes)` | the canvas of the drawing, or `None` |
| `Pen.File.previewOf(bytes)` | the preview and its frame, or `None`; the first bytes of the file are enough |
| `<Pen.Preview bytes alt />` | the preview as an `<img>`, from the file or its first bytes. The browser reads the picture, so it needs no codec. `className` goes on the `<img>`, and `otherwise` shows when there is no preview |
| `Pen.File.urlOf(preview)` | the address of the preview for an `<img>`, in a host with no React; `Pen.File.revokes(url)` frees it |
| `Pen.File.toBase64`, `Pen.File.ofBase64` | the bytes as text, and back |

The paint is in WebP. The codec, `@jsquash/webp`, comes with the pen and loads
at its first use. `~webp=None` saves with deflate, about 1.6 times larger. With
Vite, set `optimizeDeps: {exclude: ["@jsquash/webp"]}`.

### Text in ink

`Pen.Written.writes(text, ~font, ~size, ~width)` turns a markdown text with
formulas into strokes. It returns the strokes and their height, or the
reason of a refusal. `$…$` is an inline formula, and `$$…$$` a formula on its
own line. `Pen.Hershey.font` is a line font and `Pen.LatinModern.font` a fill
font. `Pen.Written` imports MathJax, which is an optional peer.

The [Pen](./pen.html) page says how the gestures, the tray, the effects and
the file work. The [Written lab](./written.html) shows text in ink.
