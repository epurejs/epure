---
title: "Editor: the kind field of a callout"
tags: editor
order: 0
wip: editor-the-kind-field-of-a-callout.md
---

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
