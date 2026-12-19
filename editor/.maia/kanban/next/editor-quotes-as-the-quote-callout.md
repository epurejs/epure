---
title: "Editor: > quotes as the quote callout"
tags: editor
order: 1
---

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
