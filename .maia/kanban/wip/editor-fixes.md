## Text

1. [x] Issue with changing the initial "1." of a list:

```
1. [ |] + LEFT => 1.| [ ] and I can delete + type 2. => 2. [ ] |
```

## Fixtures (`editor/src/design/task.spec.mjs`)

- Left arrow in the box of the first numbered task enters its number. Backspace, `2` and `.` make it `2.`, with the caret in the text.
- A digit replaces the number without a delete, and the tasks under it count on.
- An empty number stays as it was. Right arrow goes back to the box.
- Left arrow in the box of any other task goes to the block above.

## Plan

- [x] `Edit.numberAt` and `Edit.setNumber` in `text`.
- [x] The caret enters, changes and leaves the number (`state.numbering` in `View.res`).
- [x] `TaskBox` draws the number while the caret is in it.
- [x] Docs: OPERATIONS.md, CHANGELOG.
- [x] The scenarios of `task.spec.mjs` and the `text` and `editor` suites pass.
- [x] The five other browser scenarios pass.

## Settled

- Only the first item of a list has a number to edit: the others count from it.
- Backspace clears the whole number, so one press and `2.` is enough.
- Each digit changes the document at once, so a click elsewhere loses nothing.
- The dev page declares the `::: tikz` block, as the model's harness does. Without it, three Callout scenarios failed in the browser.
- `render/Nest.yaml` expects `task--open`, the class of an open task since 656945f.
