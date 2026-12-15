# Changelog

@epure/editor.

- Unreleased
  - Add nested lists: Tab and Shift-Tab change the step of an item. Each step draws as a list of its own, with `data-depth` for the host's CSS.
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
