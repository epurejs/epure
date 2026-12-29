# The kind field and the quotes of the editor

This card comes from the old board of `editor/`, merged on 2026-12-29.

## Plan

- [ ] The kind field of a callout
- [ ] The `> ` quotes as the quote callout
- [ ] The runner of the Mark and Footnote cards

## The kind field of a callout

Any word is a kind, and a typo makes a kind (settled in EDITOR.md, Callouts).

**Flow (accepted on 2026-12-18)**
- Only `::: note` starts a callout as it is typed. No shortcut for another kind, such as `::: settled`.
- Space puts the caret in the kind field, at the top right of the frame, with `note` selected. Typing replaces it: `ready` gives a `ready` callout.
- Enter leaves a plain note, with the caret in its body.
- Tab goes to the author, then the date. Shift-Tab goes back.
- A `:::` key of the host, such as `tikz`, still makes its block.
- A file still reads `::: settled "Anna"` as a callout of the kind `settled`.

**Technical decisions**
- The kind becomes the first field of the start's text, before the author and the date.
- The host's kinds give labels and `removable` only.

**Steps**
1. Fixtures: `callout.yaml` and the notation of a start with its kind field.
2. `Shortcut.callout` without `~kinds`.
3. The fields of the start: kind, author, date.
4. The view draws the kind field in the frame's head.

## The quotes as the quote callout

`> ` rows with no start above them are the `::: quote` callout (accepted on 2026-12-18).

```text
> Every open cover has a finite subcover,
> he said - "so the circle is compact."
> — "Bob Morane" 24.12.2026
```

- Only a last row that starts with `— ` or `-- ` is the author line. Every other row is prose, quotes included.
- The author goes in double quotes. The date is optional and stays as written.
- A file and a paste read `> ` rows as a quote callout. Typing `> ` at a line start makes one.
- Typing `— ` or `-- ` at the start of a quote's row puts the caret in the author field.
- A quote with no source, name or `annexe` writes back as `> ` rows, the author line last.
- A pasted `<blockquote>` gives a quote callout (`html.yaml`).

**Changes**
- Today a `> ` row with no start above it is an ordinary block (EDITOR.md, Callouts), and an outside row that starts with `>` takes a backslash. Both rules change.
- MARKDOWN.md: "Quotes as blocks the editor edits" leaves "Not yet".

**Steps**
1. Fixtures: `callout.yaml`, `Page.yaml` (read and write), `markdown.yaml` (typing `> `).
2. `Page` reads and writes `> ` rows and the author line.
3. The shortcuts for `> ` and the author line.

## The Mark and Footnote cards

`src/design/render/Mark.yaml` (15 scenarios) and `Footnote.yaml` (9) were agreed on 2026-11-29. They have no runner.

- Run them as `render.spec.mjs` runs `Heading.yaml` and `Nest.yaml`.
- Draw them as cards on the Operations page.
- Then `Mark.feature`, `Footnote.feature` and their steps go away.

The design, and the list of the other `.feature` files that can move to YAML, are in `editor/SESSION.md` of commit `522ed91`.
