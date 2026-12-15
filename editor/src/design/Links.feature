Feature: Links

  For an author of the course who edits a page and follows its links.

  In a section the person may edit, a click places the caret, so a click
  cannot open a link. A caret in a link shows the link's card under it:
  the address, and three buttons, Open, Edit and Remove. A command click
  is a click, and opens nothing.

  Open follows the link. A host that follows links receives the address.
  With no such host, an address on the same site opens in the same tab,
  and an address on another site opens in a new tab. The caret stays.

  Edit turns the address into a field. Enter writes the new address, and
  Escape keeps the old one. An empty address removes the link. Remove
  keeps the words of the link and removes the link around them.

  Escape closes the card, and so does a caret that leaves the link.

  Cmd+K on a selection inside one block opens the card with an empty
  address. Enter makes the words a link, and Escape or an empty address
  changes nothing. In a link, with a caret or a selection, Cmd+K opens the
  address of that link. With no selection and no link, Cmd+K is the host's.

  In a section the person may only read, a click follows the link, as on
  any page, and no card shows.

  Refused: a command click that opens the link, since it opened a new tab
  that the host never saw. Refused: `location.assign` for the same tab,
  which jsdom does not implement, so no scenario could see it. Refused: a
  card held in the document, since the card is the view's, and opening it
  should not change the document. Refused: a card for a range with no
  Cmd+K, since a selection over a link is for marking text.

  # ── The card ───────────────────────────────────────────────────────────

  Scenario: A caret in a link shows its card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    Then the card shows "/compactness"

  Scenario: A caret outside a link shows no card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [compact](/compactness) space is compact.║ |
    Then no card shows

  Scenario: A click on a link shows its card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [compact](/compactness) space is compact.║ |
    When the person clicks the link "compact"
    Then the card shows "/compactness"

  Scenario: A click on a link opens nothing
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [compact](/compactness) space is compact.║ |
    When the person clicks the link "compact"
    Then the browser opens nothing

  Scenario: A command click on a link opens nothing
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [compact](/compactness) space is compact.║ |
    When the person command-clicks the link "compact"
    Then the browser opens nothing

  Scenario: A link the person may edit shows no hint
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [compact](/compactness) space is compact.║ |
    Then the link "compact" has no hint

  # ── Open ───────────────────────────────────────────────────────────────

  Scenario: Open gives the address to a host that follows links
    Given a section with a host that follows links
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Open" in the card
    Then the host follows "/compactness"

  Scenario: Open keeps the caret in the link
    Given a section with a host that follows links
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Open" in the card
    Then the caret reads "A closed subset of a comp║act space is compact."

  Scenario: Open goes to an address on the same site in the same tab
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Open" in the card
    Then the browser goes to "/compactness" in the same tab

  Scenario: Open opens an address on another site in a new tab
    Given a section
      | block | text                                                                                  |
      | a     | The proof follows [Mun║kres](https://example.org/topology/compactness), chapter 3. |
    When the person presses "Open" in the card
    Then the browser opens "https://example.org/topology/compactness" in a new tab

  # ── Edit and Remove ────────────────────────────────────────────────────

  Scenario: Edit writes a new address
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Edit" in the card
    And the person writes "/compact-spaces" in the address and presses Enter
    Then block "a" reads "A closed subset of a [compact](/compact-spaces) space is compact."

  Scenario: Escape in the address keeps the old address
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Edit" in the card
    And the person writes "/compact-spaces" in the address and presses Escape
    Then block "a" reads "A closed subset of a [compact](/compactness) space is compact."

  Scenario: An empty address removes the link
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Edit" in the card
    And the person writes "" in the address and presses Enter
    Then block "a" reads "A closed subset of a compact space is compact."

  Scenario: Remove keeps the words of the link
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses "Remove" in the card
    Then block "a" reads "A closed subset of a compact space is compact."

  # ── Cmd+K ──────────────────────────────────────────────────────────────

  Scenario: Cmd+K on a selection opens an empty address
    Given a section
      | block | text                                              |
      | a     | A closed subset of a {compact} space is compact. |
    When the person presses Cmd+K
    Then the address to write is ""

  Scenario: Enter makes the selected words a link
    Given a section
      | block | text                                              |
      | a     | A closed subset of a {compact} space is compact. |
    When the person presses Cmd+K
    And the person writes "/compactness" in the address and presses Enter
    Then block "a" reads "A closed subset of a [compact](/compactness) space is compact."

  Scenario: Escape in the address makes no link
    Given a section
      | block | text                                              |
      | a     | A closed subset of a {compact} space is compact. |
    When the person presses Cmd+K
    And the person writes "/compactness" in the address and presses Escape
    Then block "a" reads "A closed subset of a compact space is compact."
    And no card shows

  Scenario: An empty address makes no link
    Given a section
      | block | text                                              |
      | a     | A closed subset of a {compact} space is compact. |
    When the person presses Cmd+K
    And the person writes "" in the address and presses Enter
    Then block "a" reads "A closed subset of a compact space is compact."
    And no card shows

  Scenario: Cmd+K with the caret in a link opens its address
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses Cmd+K
    Then the address to write is "/compactness"

  Scenario: Cmd+K on a selection inside a link opens its address
    Given a section
      | block | text                                                              |
      | a     | A closed subset of a {[compact](/compactness)} space is compact. |
    When the person presses Cmd+K
    Then the address to write is "/compactness"

  Scenario: Cmd+K with no selection and no link opens nothing
    Given a section
      | block | text                                             |
      | a     | A closed subset of a compact space is compact.║ |
    When the person presses Cmd+K
    Then no card shows

  Scenario: Cmd+K on a selection across blocks opens nothing
    Given a section
      | block | text                                  |
      | a     | Every {compact subset is closed.     |
      | b     | Every finite} subset is compact.     |
    When the person presses Cmd+K
    Then no card shows

  # ── Closing the card ───────────────────────────────────────────────────

  Scenario: Escape closes the card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person presses Escape
    Then no card shows

  Scenario: A caret that leaves the link closes the card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    When the person moves the caret to the end of block "a"
    Then no card shows

  # ── A reader ───────────────────────────────────────────────────────────

  Scenario: A link the person may only read shows no card
    Given a section
      | block | text                                                            |
      | a     | A closed subset of a [comp║act](/compactness) space is compact. |
    And the person may only read the section
    Then no card shows
