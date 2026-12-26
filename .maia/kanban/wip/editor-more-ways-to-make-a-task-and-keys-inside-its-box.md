# Editor: more ways to make a task, and keys inside its box

## Settled

- Four states: open `[ ]`, doing `[/]`, done `[x]`, cancelled `[-]`.
- Left arrow at the start of a task's text puts the caret in the box. In the box: `x` sets done, `/` doing, `-` cancelled, `o` open. Space cycles open, doing, done, and skips cancelled. Tab or an arrow leaves the box.
- Enter in the box toggles open and done. Enter elsewhere keeps its rule.
- Cancelled gives the `<li>` a line-through and 50% opacity.
- Bug: the task styles are only in `editor/docs/assets/style.css`. `editor.css` has none, so a host gets a bare box.

## Fixtures (`text/src/design/operations/task.yaml`)

- `-[]`, `- []`, `- [ ]`, `- [/]`, `- [x]`, `-[x]` and `- [-]` with a space make a task of that state.
- Left arrow at the start of a task puts the caret in the box.
- In the box, `x`, `/`, `-` and `o` set the state. Space cycles. Tab leaves.
- Enter in the box toggles open and done.
- Browser: a cancelled task is struck through and half opaque, with no host style.

## Plan

- [x] Fixtures: the scenarios above.
- [x] The state of a task becomes four values: `Task(done: bool)` changes in `text`.
- [x] `Shortcut.task` reads the six new forms.
- [x] The caret enters, sets and leaves the box.
- [x] `TaskBox` draws the four states. Move the task rules to `editor.css`.
- [x] Docs: OPERATIONS.md, EDITOR.md, CHANGELOG.

## State

- Model and shortcut fixtures pass (text 1110, editor 444). The browser scenarios are in `editor/src/design/task.spec.mjs`. They did not run: this machine has no Chrome.
- The box caret is the view's: `state.boxed` in `View.res`. The model knows no box caret.

## Open

- A `[/]` or `[-]` read from a file: round trip as typed. Check the Markdown writer.
