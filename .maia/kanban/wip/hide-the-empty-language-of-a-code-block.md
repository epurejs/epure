# Hide the empty language of a code block

Asked by the project maia, for Anna (2026-12-31). Anna: "you can build".

## Intention

- A code block with no language shows the word "language" only while the caret is in it.
- A click, a double click and an arrow key put the caret at the correct place, though the code moves down one line.
- The caret still goes from the code to the empty language field.

## Technical approach

- The editor sets `data-caret` on the `pre.code` that holds the caret, straight on the element, so no block draws again. It goes when another element takes the focus. Another window in front keeps it.
- Each host hides the line with CSS: the field, its separator, and the hidden line of the layer.
- The mark waits while the pointer is down and 400 ms after its lift. Else the page moves under a double click, or under a click on a button below.
- While the line is hidden, a click at the left of the code lands before the line break. The editor moves that caret into the code (`enterCode`).

## Plan

- [x] The mark, with its scenarios
- [x] The styles of the docs and of the dev page
- [x] Chrome: click, double click, arrows, layer
- [x] The docs
- [x] Tell maia the name of the attribute
- [x] Commit
