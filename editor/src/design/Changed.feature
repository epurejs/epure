Feature: Changed blocks

  For a person who opens a page and wants to see what is new in it: what
  changed since the last commit, the last save or the published version.

  The host gives an earlier text. Each block of the page that the earlier
  text does not hold draws with the class `editor__changed`, and
  `editor.css` gives it a bar in the margin on its right. The bar of a
  row is at the right edge of its table. A block is the same when it has the
  same form, words, marks and atoms, so a block that only moved has no mark. The
  marks follow the typing: a block that gets its earlier words back loses
  its mark. They never change the text that the host receives. With no
  earlier text, no block is marked.

  A drawing can show a file that the text only names. The host knows when
  such a file changed, and says which atoms have changed.

  A deleted block has no mark, since no block is left to hold it.

  Refused: a comparison by lines, since a line of a file is not a block.
  Refused: a comparison by ids, since a text read from a file holds none. A
  store that keeps ids compares with `Typed.changes`. Refused: a class with
  no prefix, such as `changed`, which a host can have for its own use.
  Refused: a tint behind each block, which disturbs the reading, and behind
  each row, which makes a new table all green. Refused: a dot in each changed
  cell, since a new table is full of dots, and a colored line under each row.
  Refused: the bar of a row in the margin, since the editor must measure it.
  Cost: of two equal blocks where the earlier text held one, the second has
  the mark, even when the person added the first. In a table wider than the
  page, the bar shows only after a scroll.

  # ── What has a mark ────────────────────────────────────────────────────

  Scenario: A modified block is marked
    Given a markdown field "The circle is compact.\n\nThe real line is not compact.\n"
    And its earlier text "The circle is compact.\n\nThe real line is not.\n"
    Then the marked blocks are "The real line is not compact."

  Scenario: A new block is marked, and its neighbours are not
    Given a markdown field "The circle is compact.\n\nAny union of open sets is open.\n\nThe real line is not.\n"
    And its earlier text "The circle is compact.\n\nThe real line is not.\n"
    Then the marked blocks are "Any union of open sets is open."

  Scenario: A paragraph that became a heading is marked
    Given a markdown field "## Compactness\n\nThe circle is compact.\n"
    And its earlier text "Compactness\n\nThe circle is compact.\n"
    Then the marked blocks are "Compactness"

  Scenario: Only the modified item of a list is marked
    Given a markdown field "- The circle is compact.\n- The real line is not compact.\n"
    And its earlier text "- The circle is compact.\n- The real line is not.\n"
    Then the marked blocks are "The real line is not compact."

  Scenario: A task that was ticked is marked
    Given a markdown field "- [x] Prove that the circle is compact.\n- [ ] Read about covers.\n"
    And its earlier text "- [ ] Prove that the circle is compact.\n- [ ] Read about covers.\n"
    Then the marked blocks are "Prove that the circle is compact."

  Scenario: Only the modified row of a table is marked
    Given a markdown field "| Space | Compact |\n| --- | --- |\n| Circle | yes |\n| Real line | no |\n"
    And its earlier text "| Space | Compact |\n| --- | --- |\n| Circle | yes |\n| Real line | yes |\n"
    Then 1 row of a table is marked

  Scenario: A modified code block is marked
    Given a markdown field "```js\ncover(circle)\n```\n"
    And its earlier text "```js\ncover(line)\n```\n"
    Then the code block is marked

  Scenario: A drawing whose source changed is marked
    Given a markdown field "The circle is compact.\n\n$$\nS^1\n$$\n"
    And its earlier text "The circle is compact.\n\n$$\nS^2\n$$\n"
    Then the drawing is marked

  Scenario: A drawing that the host says has changed is marked
    Given a markdown field "The circle is compact.\n\n$$\nS^1\n$$\n"
    And its earlier text is the same
    When the host says that the drawing "S^1" changed
    Then the drawing is marked
    And the host receives nothing

  Scenario: An empty earlier text marks every block
    Given a markdown field "# Compactness\n\nThe circle is compact.\n"
    And its earlier text ""
    Then the marked blocks are "Compactness | The circle is compact."

  # ── What has none ──────────────────────────────────────────────────────

  Scenario: An equal text has no mark
    Given a markdown field "The circle is compact.\n"
    And its earlier text is the same
    Then no block is marked

  Scenario: A field with no earlier text has no mark
    Given a markdown field "The circle is compact.\n"
    Then no block is marked

  Scenario: A block that moved has no mark
    Given a markdown field "The real line is not.\n\nThe circle is compact.\n"
    And its earlier text "The circle is compact.\n\nThe real line is not.\n"
    Then no block is marked

  Scenario: A block written with other markdown and the same words has no mark
    Given a markdown field "The *unit* circle\nis compact.\n"
    And its earlier text "The _unit_ circle is compact.\n"
    Then no block is marked

  Scenario: A modified frontmatter marks no block
    Given a markdown field "---\ntitle: Compactness\n---\n\nThe circle is compact.\n"
    And its earlier text "---\ntitle: Covers\n---\n\nThe circle is compact.\n"
    Then no block is marked

  # ── While the person types ─────────────────────────────────────────────

  Scenario: A typed word marks its block
    Given a markdown field "The circle is compact.\n\nThe real line is not.\n"
    And its earlier text is the same
    When the person types " unit" after "The"
    Then the marked blocks are "The unit circle is compact."

  Scenario: An undo removes the mark
    Given a markdown field "The circle is compact.\n"
    And its earlier text is the same
    When the person types " unit" after "The"
    And the person undoes
    Then no block is marked

  Scenario: A new earlier text removes the marks
    Given a markdown field "The unit circle is compact.\n"
    And its earlier text "The circle is compact.\n"
    When the host gives the earlier text "The unit circle is compact.\n"
    Then no block is marked
    And the host receives nothing

  Scenario: A new text from the host marks the blocks it changed
    Given a markdown field "The circle is compact.\n\nThe real line is not.\n"
    And its earlier text is the same
    When the host gives the field "The circle is compact.\n\nThe real line is not compact.\n"
    Then the marked blocks are "The real line is not compact."

  Scenario: A reader sees the marks
    Given a markdown field "The unit circle is compact.\n" that a reader opens
    And its earlier text "The circle is compact.\n"
    Then the marked blocks are "The unit circle is compact."
