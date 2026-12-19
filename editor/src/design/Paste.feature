Feature: Rich paste in the view

  A paste from another app hands over `text/html` beside `text/plain`. The
  view parses the html into a tree with the browser's `DOMParser`, which
  runs no script of it, and `Clipboard.pasteHtml` in `@epure/text` reads
  the tree as markdown. The rules of that translation are the cards of
  `html.yaml`, among the operations of `@epure/text`.

  A copy of the editor writes its drawing in `text/html`, in a `div` marked
  `data-epure`. A paste that finds the mark reads `text/plain`, so a copy
  between two editors stays the same markdown as a copy into another app.
  A paste that holds a file the host takes embeds the file, and its html
  goes nowhere.

  Refused: a library such as turndown in the core. The core stays pure, and
  the view gives it a tree, not a document.

  Scenario: A paste with html from another app reads the html
    Given a section
      | line                                             |
      | Every \| subset of a Hausdorff space is closed. |
    When the person pastes
      | type       | data           |
      | text/plain | compact        |
      | text/html  | <b>compact</b> |
    Then the section reads
      | line                                                       |
      | Every **compact\|** subset of a Hausdorff space is closed. |

  Scenario: A paste with no html reads the plain text
    Given a section
      | line                                             |
      | Every \| subset of a Hausdorff space is closed. |
    When the person pastes
      | type       | data          |
      | text/plain | **compact**   |
    Then the section reads
      | line                                                       |
      | Every **compact\|** subset of a Hausdorff space is closed. |

  Scenario: A copy marks its html as the editor's
    Given a section
      | line                                  |
      | Every **{compact}** subset is closed. |
    When the person copies
    Then the copied html is in a div marked "data-epure"

  Scenario: A paste of html the editor marked reads the plain text
    Given a section
      | line                                             |
      | Every \| subset of a Hausdorff space is closed. |
    When the person pastes
      | type       | data                                     |
      | text/plain | _compact_                                |
      | text/html  | <div data-epure=""><b>compact</b></div> |
    Then the section reads
      | line                                                     |
      | Every _compact\|_ subset of a Hausdorff space is closed. |
