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
