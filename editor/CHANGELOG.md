# Changelog

@epure/editor.

- Unreleased
  - Add `data-caret` on the code block that holds the caret, so a host can hide the empty language of the others. The CSS is in the page of the editor.
  - Add the task states doing `[/]` and cancelled `[-]`, and the keys of a task's box: Left arrow at the start of the text enters it, `x`, `/`, `-` and `o` set the state, Space cycles, Enter toggles, Backspace or Delete removes the box, Tab leaves.
  - Add the number of a numbered list that starts with a task: Left arrow in the box enters it, and digits change it.
  - Fix Left arrow in the box of a task, which stayed in the box: it goes to the block above.
  - Fix `editor.css`: it styled no task. The box is drawn in its four states, and a cancelled task is struck through and half opaque. The box of a task in work is half full, in orange: `--editor-doing` sets the color.
- 2026-12-15 **0.2.0**
  - Add `editor.css`, the default look of the grips, the drag, the menus and the cards. Import it once: `import "@epure/editor/editor.css"`. An editor that finds no stylesheet warns in development.
  - Add `since`, an earlier text such as the last commit: each block that changed since has the class `editor__changed`, with a bar on its right in `editor.css`.
  - Change the mark of a selected display: a thin frame around it, in place of a bar on its left.
  - Add rich paste: html from another app pastes as markdown, with its marks, headings, lists, tasks, code, tables, rules and quotes. A copy of the editor marks its html, so a paste here reads its markdown.
  - Change the ghost of a drag: it shows three lines at most, whatever height the host gives the editor.
  - Add nested lists: Tab and Shift-Tab change the step of an item. Each step draws as a list of its own, with `data-depth`, which `editor.css` indents by `--editor-step`, whatever the host's margins on its lists.
  - Add Cmd+K, which makes a link of the selected words or opens the address of a link.
  - Add headings of level four, drawn as `h4`.
  - Fix the caret inside a shadow root, which went to the start of the block after a letter.
- 2026-12-06 **0.1.2**
  - Change a click on a display: it selects it, and its edit button opens it.
  - Change the peers to tilia 6.0.5, which fixes lost clicks.
  - Fix a selection that jumped back during a drag.
- 2026-12-03 **0.1.1**
  - Remove `katex` from the dependencies.
- 2026-12-03 **0.1.0**
  - Add the first release.
  - Add `llms.txt`.
