# Session

Step 1 of the session fills **Intention**, step 3 fills **Technical**. When
the session closes, each lasting refusal goes into the description of its
feature, and this file is cleared back to exactly what you are reading. See
`CONTRIBUTING.md`.

## Intention (2026-11-27): a render shape for what tilia draws, with Mark and Footnote

Anna asked to start the literate-testing plan with Mark and Footnote. Today
both are Gherkin `.feature` files. They are not on the docs, and a reviewer
reads them as stories.

**What changes, and for whom.** The reviewer of the editor reads each rule
as a card on the Operations page: the page as written, then what the person
sees. The same YAML runs in tilia's tests.

- A new fixture shape, **render**, in `packages/tilia/src/design/render/`.
  Each scenario holds:
  - `marks`: the host's code prefixes and their names, such as `{"!": mark}`.
  - `page`: the markdown text. `|` is the caret, as in the notation.
  - `when`: the acts, in the notation of the operations. It is optional.
  - `draws`: the HTML of the elements the page draws, in their order.
  - `shows`: the text the person sees, one line per block, after the acts.
    It holds no caret.
  - A page with no caret is drawn for a person who may only read. A page
    with a caret is drawn for a person who edits it.
  - `writes`: the markdown the host receives after the acts.
- `Mark.yaml` holds the `!` rule from minidoc. A mark starts only after the
  prefix and a space, or after the prefix, a word and a space. `!`,
  `!Hausdorff`, `!=`, `![](cover.png)` and `![an open cover](cover.png)`
  draw as code.
- `Footnote.yaml` holds the nine scenarios of `Footnote.feature`.
- The docs draw a render card. On the left is the page as written. On the
  right is the drawing, with the site's styles, and its HTML under it.
  Footnote cards go under the Footnote section, and a new section "Marked
  code" holds the Mark cards.
- `Mark.feature`, `Footnote.feature` and their steps go away.

**The fixture:** `packages/tilia/src/design/render/Mark.yaml` (15
scenarios) and `Footnote.yaml` (9 scenarios). Agreed on 2026-11-29.

### Technical (2026-11-29): the render shape, minimal

Only what `Mark.yaml` and `Footnote.yaml` need. A later fixture that needs
more adds it then.

**The runner**
- tilia's `vitest.config.mjs` also includes `src/design/render/*.yaml`.
- `render/steps.res` binds "a drawn page". Its `example` holds `marks`,
  `page`, `when`, `draws`, `shows` and `writes`. Only `page` is required.
- The step draws the field with `MarkdownSteps.field`, with no pause.
  `marks` becomes one host block, `{marks: [{prefix, name}]}`.
- A page with a caret is editable. A page with no caret is read-only.

**The caret**
- The step finds the caret in the model. A folded reference draws `1`, so
  a DOM offset cannot reach `[^co|ver]`.
- The step puts U+E000 in place of `|` and reads the page with the
  model's reader. The block and the index of U+E000 give the caret. The
  field then loads the page without it, and the step applies
  `focus(block, offset)`.

**The acts**
- Only the two acts the fixtures use: `down`, a `keydown` on the field,
  and `input(...)`, typed as `MarkdownSteps.typeAfter` types.
- Any other act fails with its name.

**The checks**
- `draws`: each line, `serialized`, equals the `outerHTML` of an element
  in the field, in the order of the list.
- `shows`: the plain text of each block, one line for each block.
- `writes`: the last markdown the host received. The trailing new lines
  are not compared.

**The docs**
- A transform `render` in `docs/src/render.mjs` draws one card for each
  scenario: the page as written on the left, the fixture's `draws`,
  `shows` or `writes` on the right.
- The `draws` HTML draws with tilia's styles for `.code--mark` and
  `.footnote`, and as code under it.
- `{{footnoteRender}}` goes under Footnote. A new section, "Marked code",
  holds `{{markRender}}`.

**What goes away**
- `Mark.feature`, `MarkSteps.res`, `Footnote.feature`, `FootnoteSteps.res`.

**Rejected**
- A server render of the card with `react-dom/server`: the field needs a
  DOM, a focus and tilia. The test asserts the fixture's lines.
- One `draws` for the whole field: a change of a wrapper would break every
  scenario.

### Triage (2026-11-29): which `.feature` files move to YAML

A scenario fits the render shape when it holds a markdown page, at most a
key or a typed line, and what the person sees or the host receives. Mouse
drags, timers, host calls and rule objects do not fit.

**Move whole**
- `Mark.feature` (10) and `Footnote.feature` (9): this session.

**Split: the drawing moves, the rest stays Gherkin**
- `Block.feature` (22): the 4 "draws as p, li, h3" and "draws its marks"
  scenarios need a `tag` key. The host's events, focus and new markdown
  stay.
- `Rule.feature` (6): "draws as a line" and "a reader sees the line" move.
  Backspace and a typed letter on a selected rule repeat
  `operations/rule.yaml` and go away. The click stays.
- `Callout.feature` (9): "draws a ×", "another kind draws no ×" and "a
  reader sees no ×" need a `removes` key. The clicks stay.
- `Markdown.feature` (27): "three blank lines show as two empty
  paragraphs" and "a block left alone keeps its bytes" move. The pause,
  the new texts and the merges stay.
- `Code.feature` (16): the draws need a `highlight` key that names a test
  host. Later, when a third key is worth it.

**Stay Gherkin**
- tilia: `Atoms` (76), `Conflict` (23), `Frontmatter` (59), `Grip` (33),
  `Sync` (25), `Cells` (8), `Links` (5), `Section` (7), `Blocks` (3). They
  test mouse acts, timers, host calls or rule objects.
- tilia `Merge` (17) is a model rule, not a drawing. It may move to the
  editor's storage YAML in its own session.
- editor `storage/Typed.feature` (30), `radif` (3 files) and `pen` (6
  files) draw no markdown page.

## Intention (2026-12-04): a selection the pen drags stays under the pen

Anna finds the selection with the pen slow, and it jumps. The view reads
each `selectionchange`, makes an act, redraws, and writes an older
selection back with `setBaseAndExtent`.

**The fixture:** `packages/editor/src/design/Selection.feature` (6
scenarios). Agreed on 2026-12-04.

### Technical (2026-12-04): no write-back while a pointer is down

**The view** (`packages/editor/src/view/View.res`)
- The view keeps `pointing`: true from a `pointerdown` in the root until
  the `pointerup` or `pointercancel` on the window. Any pointer type
  counts.
- While `pointing`, `onSelection` does not read. It asks for one frame,
  if none is pending. The frame reads the selection and applies
  `Edit.select`, as today.
- At the lift, the view cancels a pending frame, reads the selection once
  and applies `Edit.select`. Then `pointing` is false.
- The view keeps `lastRead`, the last selection it read from the DOM.
- The layout effect writes nothing while `pointing`. After it, it writes
  only when the model's selection differs from `lastRead`: an atom, a
  whole block, a key or an edit changed it. The `loose` check stays.
- `Browser.res` binds `requestAnimationFrame` and
  `cancelAnimationFrame`.

**The steps** (`SelectionSteps.res`)
- "a section" and "its atoms" reuse the givens of `AtomsSteps.res`,
  moved into `World.res` when two files need them.
- `setBaseAndExtent` on `Selection.prototype` is wrapped with a counter.
  "the browser selects …" calls the original, then dispatches
  `selectionchange` on the document, as jsdom does not.
- "the editor read the selection n times" counts the acts of a read:
  the host's `onEdit` calls.
- `window.requestAnimationFrame` is a queue. "the next frame comes" runs
  it inside React's `act`.
- "the pen goes down" and "the mouse goes down" dispatch a `pointerdown`
  with its `pointerType` on the block. "the pen lifts" dispatches a
  `pointerup` on the window.

**A fixture change**
In plain text, Shift+ArrowLeft is the browser's, not the editor's. So
scenario 6 uses an edit: "A caret that an edit moves is written to the
browser". The person types "." at the end of the block. The editor writes
the selection, and the browser caret is at the end of block "a".

**Steps**
1. Write `SelectionSteps.res`; the six scenarios fail for the right
   reason.
2. Add the frame bindings and `pointing` with its listeners.
3. Read once in each frame and once at the lift.
4. Keep `lastRead`; the layout effect writes only a changed selection.
5. Run all the editor's features; the Atoms and Section scenarios that
   drag or click still pass.
6. Add one sentence to `docs/content/pages/EDITOR.md`, under the input
   layer.

## Intention (2026-12-14): nested lists that the editor edits

Anna writes tasks with sub-tasks in maia's kanban cards. A card shows them
through this editor. Today a nested list is one opaque block: it shows its
source, and the person cannot tick a sub-task or edit an item in place.
Accepted on 2026-12-14 (maia note "Nested tasks in a card", proposal A).

**What changes, and for whom.** The person who writes a list in a card, a
note or a page.

- An item, a task and a numbered item have a step: 0, 1, 2 and on. An
  item is at most one step under the item above it.
- The reader reads an item indented under the text of the item above as
  one step under it. The writer writes an unchanged list with its bytes,
  and a new or moved item with its marker under the text of its parent.
- Tab puts an item one step deeper, Shift-Tab one step up. The items under
  it move with it.
- Enter opens an item at the same step. Enter on an empty nested item and
  backspace at the start of a nested item put it one step up.
- A numbered list counts at each step on its own.
- The view draws each run of items at one step as its own list, marked
  with its step. The host's CSS indents it.
- The notation writes two spaces for each step, before the marker.

**The fixture:**
- `text/src/design/operations/nest.yaml` (21 scenarios).
- `text/src/design/storage/Page.yaml`: 12 scenarios in place of "a nested
  list is one opaque block".
- `editor/src/design/render/Nest.yaml` (5 scenarios).

### Technical (2026-12-15): the depth of an item

**The model** (`text/src/domain/api/Doc.res`)
- A block takes `depth?: int`, beside `inCallout`. Absent is the first
  step. Refused: the depth inside `Item`, `Task` and `Numbered`, since each
  match on a form would then carry it.
- `Nesting.res` is new. `Nesting.settle` reads the depths as indents, with
  a stack: an item deeper than the one above is one step under it, and two
  items of one depth stay at one step. A block that is no item has no
  depth, and it ends the list. So does the edge of a callout.
- `Edit.settle` and `Storage.read` call it before `Numbering.renumber`.
- `Numbering` counts at each step. A deeper item does not end a list. An
  item of another kind at the same step does, and so does a shallower one.
  `Notation.read` checks its numbers with the same count.

**The row and the notation** (`Form.res`, `Storage.res`, `Notation.res`)
- Two spaces for each step stand before the marker, after the `> ` of a
  callout.
- A paragraph whose text starts with spaces and a marker takes a
  backslash, or it would read as a nested item.

**The acts** (`Edit.res`)
- `Edit.nest` moves each item the selection holds, and the items under it,
  by one step. `Edit.tab` and `Edit.shiftTab` call it on an item.
- A numbered item that starts a list at its new step takes the number 1.
- Enter on an empty item and Backspace at the start of an item call it
  when the item has a depth. At the first step they do what they do today.
- `Edit.form` keeps the depth from one kind of item to another.

**The file** (`Page.res`)
- `items` keeps the indent of each marker and the column of its text. An
  indent at or past the text of an open item is under that item.
- The writer keeps the same stack for the lines it writes. A new or moved
  item takes the indent of the item before it at its step, or else the
  column of its parent's text.
- A kept item is written again when its indent no longer reads at its
  step: the parent went from 9 to 10, for example.
- No blank line parts two items of one nested list.
- In a file, a nested `*`, `+` or `1)` keeps the list opaque, as at the
  first step. A paste reads a nested `*` as a dash.

**The view** (`editor/src/view/View.res`)
- `grouped` parts the items by their depth too. The `ul` or the `ol` takes
  `data-depth` from the second step on.
- In a list, Tab and Shift-Tab belong to the editor, even when they change
  nothing: the focus must not jump out of a list.
- `editor/docs/assets/style.css` and `DevPage.res` indent `data-depth`.

**Limits**
- A move and a drop take only the blocks they take today. The items under
  a moved item stay, and `settle` gives them their step.
- Pasted items keep their own steps, counted from the step of the item that
  holds the caret. They do not go under it.

## Intention (2026-12-15): a heading of level four

Anna asks for h4. Today `#### ` stays text when typed, and a `####` title
of a file is an opaque block.

- `#### ` at the start of a paragraph makes a heading of level four.
- A `####` title of a file is a heading, and an edit keeps its hashes.
- The view draws it as `h4`. The host's CSS gives it its size.
- `#####` and `######` stay as today: text when typed, opaque in a file.
- The `tag` of a block editor stays `span`, `p`, `li` or `h3`.

- h4 has no key. The display keeps Cmd+Alt+4. Refused by Anna on
  2026-12-15: h4 on Cmd+Alt+4, with the display on Cmd+Alt+5.

**The fixture:**
- `text/src/design/operations/heading.yaml`: 1 scenario more.
- `text/src/design/operations/markdown.yaml`: four hashes make a heading,
  five stay text.
- `text/src/design/storage/Page.yaml`: 3 scenarios in place of "a title of
  level four is opaque".
- `editor/src/design/render/Heading.yaml` (1 scenario).

### Technical (2026-12-15)

- `Form.prefix`, `Page.titleLine` and `Page.leadMarked` read one to four
  hashes. `Shortcut.heading` takes the level 4.
- `View.res` draws `Heading(4)` as `h4`. The key map stays.
- `operations.spec.mjs` turns `heading(n)` into Cmd+Alt and the digit. It
  skips `heading(4)`, which would press the key of the display.
- A stored paragraph that starts with `#### ` and no backslash now reads as
  a heading. The old writer put no backslash there. The same holds for a
  stored paragraph that starts with spaces and a dash.

## Steps (2026-12-15): h4, then the nested lists

1. h4: run its scenarios, which fail. Then `Form`, `Page`, `Shortcut` and
   `View`.
2. `depth`, `Nesting.res`, `Numbering`, `Form`, `Storage`, `Notation`: the
   notation of `nest.yaml` reads and writes.
3. `Edit`: Tab, Shift-Tab, Enter, Backspace, the forms. `nest.yaml` passes.
4. `Page`: the reader, then the writer. `Page.yaml` passes.
5. `View`: the groups, `data-depth`, Tab. `Nest.yaml` passes.
6. The site: a section "Nested items" with `{{nestOps}}` on the Operations
   page and in `config.yaml`, the Markdown and Editor pages, the CSS.
7. `index.d.ts`, `llms.txt` and the changelogs of `text` and `editor`.
8. All the tests of `text` and `editor`, the browser tests, the docs check.

## Intention (2026-12-15): the caret stays in a shadow root

In a block editor inside a shadow root, the caret jumps to the start of the
block. "abcd" typed in an empty block gives "cdab". Seen on the dev page
(`/?block&shadow`), in Chromium 140 to 159. Not tested in maia.

**The fixture:** in the browser suite, inside and outside a shadow root:
- "abcd" typed letter by letter in an empty block gives "abcd", with the
  caret at the end.
- "abcd" typed letter by letter at the end of a text goes at its end.
- After Enter in the address of a link, a letter goes where the caret was.

### Technical (2026-12-15)

- In a shadow root, `selectionchange` comes after `readBack` and before the
  redraw. `read` sets `lastRead` to the model's selection. The redraw then
  replaces the text node, the DOM caret falls to 0, and `reveal` places
  nothing, since `lastRead` equals the model's selection.
- A block that is rebuilt lost the caret that the DOM showed. `rebuilt`
  counts the rebuilt blocks, and the layout effect clears `lastRead` when the
  count changed. `reveal` then places the caret, unless the DOM shows it.
- Refused at the build: to ignore the `selectionchange` before the redraw.
  After a new address, `lastRead` is right before the redraw, and the caret
  was lost all the same.
- The check `shows` stays: it guards the text, and not the time.
- No jsdom scenario: jsdom holds no selection inside a shadow root.

## Intention (2026-12-15): a person makes a link

Today a person can change a link and remove it, but cannot make one.
Accepted on 2026-12-15 (maia note "How a person makes a link").

- Cmd+K on a selection opens the link card with an empty address. Enter
  makes the link. In a link, Cmd+K opens its address.
- An address pasted over a selection links the words.
- A typed `[compactness](/compactness)` becomes a link at the parenthesis
  that closes it. A backspace right after gives back the text.

**The fixture:**
- `editor/src/design/Links.feature`: 8 scenarios more, under "Cmd+K".
- `text/src/design/operations/clipboard.yaml`: 6 scenarios more.
- `text/src/design/operations/markdown.yaml`: 8 scenarios more.

### Technical (2026-12-15)

**The typed link** (`text/src/domain/feature/Shortcut.res`)
- `Shortcut.link` answers when the insertion ends with `)`. It is in the
  lists `markdown` and `block`.
- The address holds no space, and its parentheses pair. So the first `)` of
  `compact(topology)` fires nothing.
- The words are not empty, hold no link, and keep their marks. Nothing
  fires in a code span, or after a `!`, which starts an image.
- The caret lands after the link, with no link pending.

**The paste** (`text/src/domain/feature/Clipboard.res`)
- `Clipboard.paste` makes a link when the text, trimmed, is one address that
  starts with `http://`, `https://` or `mailto:`, and the selection is a
  range inside one block that holds marks.
- It calls `Edit.link`, then puts the caret after the words.
- Selected words that are an address themselves are replaced, as today. So
  are selected cells and a range across blocks. A caret takes the address
  as text.
- `/compactness` pasted over words replaces them: it can be plain text.

**Cmd+K** (`editor/src/view/View.res`)
- The state takes `linking`: the block and the span that the card is for.
  It is the view's, as `dismissed` is, and the document does not change.
- `LinkCard` opens on its field when `linking` is set. For a new link it
  shows the field alone, with no Open, Edit or Remove.
- The card stands under the selection. `Floater` then takes the box of a
  range, and not only of an element.
- Enter calls `Edit.link` on the span, or `Edit.relink` in a link. The
  selection stays on the words. Escape, a blur and an empty address clear
  `linking`.
- The editor prevents the browser's Cmd+K and stops the event only when it
  opens the card. Else the host can use the key.
- The browser does not draw the selection while the field has the focus. The
  card under the words shows where the link goes.

## Steps (2026-12-15): all four

1. The caret in a shadow root: the browser scenarios fail, then the fix.
2. h4.
3. The links: the typed link, the paste, then Cmd+K and its steps.
4. The nested lists, in the order of the steps above.
5. The docs: the Editor page ("Marks", the link card), the Operations page,
   `llms.txt` and the changelogs of `text` and `editor`.
6. All the tests of `text` and `editor`, the browser suite, the docs check.

### Built (2026-12-15)

All six steps are built. Found at the build, and changed:
- `Page.write` kept a gap of no line when a block changed its form: an item
  that became a paragraph then read as text of the item above. This is older
  than nested lists. Such a block now takes a blank line.
- A nested number that is not one, or an empty one, right under an item is
  text of that item in CommonMark. The reader keeps such a list whole. The
  writer puts a blank line before it.
- `editor/src/design/render/` has no runner. `render.spec.mjs` runs
  `Heading.yaml` and `Nest.yaml` in the browser suite. `Mark.yaml` and
  `Footnote.yaml` still do not run.
- The page of block editors gives a loaded document a caret alone, so the
  browser suite selects the range itself (`browser.mjs`).

Known and older: three scenarios of `callout.yaml` fail in the browser suite,
since the dev page does not declare the host's block `tikz`.

## Intention (2026-12-15): a default stylesheet for the editor

In vs/admin, a drag shows nothing: no line, no ghost, no faded block. The
editor ships no stylesheet, and its look is only in the docs site, under
`.prose`. Accepted on 2026-12-15 (maia note "A default stylesheet for the
editor").

**What changes, and for whom.** The developer who puts the editor in an app
imports one file, and each operation shows.

- The package ships `editor.css`. The host writes
  `import "@epure/editor/editor.css"` once.
- All its rules are in `@layer epure.editor`. A host rule in no layer wins.
- It holds the gutter, the grip, the edit button, the column grip, the line,
  the ghost, the carried block, the menu, the pane and the placement of an
  image. It sets no font of the text.
- Added by Anna on 2026-12-15: the card of a link, the box, what is selected
  and the indent of a nested list.
- Two variables give the colors: `--editor-accent`, else `currentColor`, and
  `--editor-surface`, else `Canvas`.
- In development, an editor that finds no stylesheet warns once.

**The fixture:**
- `src/design/render/Style.yaml` (20 scenarios), in the browser suite.
- `src/design/Style.feature` (5 scenarios): the warning.

### Technical (2026-12-15)

**The file** (`editor/editor.css`)
- It stands at the root of the package, and `files` names it. The package
  has no `exports`, so the path resolves as it is. Changed from the note: no
  copy in `esbuild.js`, and a linked host needs no build.
- `.editor { --epure-editor: 1 }` is the mark that the warning reads.
- The grip stays in the left margin, at `right: 100%`. The host gives the
  margin: 1.5rem for the grip, 3.25rem with the edit button. Refused: a
  padding on `editor__frame`, which would move the text of each host.
- `Canvas` follows the host's `color-scheme`. A dark host with no
  `color-scheme` sets `--editor-surface`.

**The ghost** (`src/view/View.res`, `src/view/Browser.res`)
- Anna saw on 2026-12-15 that the ghost is too high. On the try page it is
  420px for a task of 26px: the ghost has the class `editor`, and the page
  gives `.editor` a `min-height`, which wins over the `max-height`.
- The ghost shows three lines at most, as they wrap. Agreed by Anna on
  2026-12-15. Refused: one line for each block, cut with an ellipsis.
- `min-height: 0` and `box-sizing: content-box` are styles of the element, as
  `position` is, since a host rule wins over the layer. `Browser.copyInto`
  gets three blocks at most, and sets `margin-block: 0` on each copy.
- The room above and below the text is a border of the color of the surface.
  In a padding, the fourth line would show.
- The ghost keeps the class `editor`, so the host's text styles reach it.

**The limits of a layer**
- A host whose own rules are in layers, as with Tailwind, gives the order:
  `@layer base, epure, components, utilities;`. Else the later layer wins.

**The warning** (`src/view/View.res`)
- The layout effect that sets `data-editor` reads `--epure-editor` with
  `getComputedStyle`, when the view is a section and `editable`.
- It runs only when `process.env.NODE_ENV` is `"development"`. React's own
  build reads the same variable, so each bundler of a host replaces it. In
  the tests it is `"test"`, and the other features stay silent.
- A flag of the module keeps it to one warning for each page.
- A block editor does not warn: its root is the host's element, with no
  class `editor`.

**The runners**
- jsdom reads no `@layer` (tested with the version here: a rule in a layer
  gives no value). So the looks run in Playwright, and only the warning runs
  in vitest, with `.editor { --epure-editor: 1 }` as the stylesheet.
  Changed from the note, which put the drag in `Style.feature`.
- `style.spec.mjs` is new. It opens `/?bare`: the dev page with `editor.css`
  and without its own styles, and a body margin of 4rem for the grips. The
  bare page declares a rule for the format `image`.
- `host` is a `<style>` put before `editor.css`. `looks` is the computed
  style of each selector after the acts.
- The acts: `hover(b)`, `hover(column 1)`, `menu(row 1)`, `click(id)`, and
  `drag(c, above b)`, which holds the pointer down and drops nothing.
- One more test: each class `editor__*` in `View.res` and `Browser.res`,
  except `editor__frame`, has a rule in `editor.css`.

**The hosts**
- The docs site copies `editor.css` beside `style.css`, in the shell and in
  the try page. `style.css` sets the two variables, and keeps its greys and
  its 900 px layout. The duplicates go away.
- `DevPage.res` imports `editor.css` and drops its duplicates too.
- vs/admin imports it in `src/notes.tsx`. It is another repository, so this
  is the last step.

## Steps (2026-12-15): the stylesheet

1. `/?bare`, `style.spec.mjs` and `StyleSteps.res`: the scenarios fail for
   the right reason.
2. `editor.css`, `files` and the ghost. `Style.yaml` passes.
3. The warning. `Style.feature` passes.
4. `DevPage.res` and the docs site load the file and drop the duplicates.
5. README, `START.md`, `EDITOR.md`, `llms.txt` and the changelog say:
   import it once.
6. All the tests, the browser suite and the docs check.
7. vs/admin imports it, and a drag there shows the line and the ghost.

### Built (2026-12-15)

Found at the build:
- esbuild writes its own `NODE_ENV` in a browser bundle, so `dist` would warn
  in production. `esbuild.js` keeps the variable for the host's bundler.
- A host's `.editor { outline: none }` also hits the ghost, so its edge is a
  shadow.
- A host that sets the margins of `ul` loses the indent of a nested list. The
  docs site keeps its own rules for `[data-depth]`. vs/admin has its own
  too.
- vs/admin imports the file. A drag there shows the line, the ghost and the
  faded block, tested on a page with a note of its own.
