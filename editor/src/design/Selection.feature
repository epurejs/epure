Feature: A selection the pointer drags

  For a person who selects text in the course with the pen, a finger or
  the mouse, and wants the selection to stay under the pointer.

  The browser moves its selection while a pointer drags in the editor. The
  editor reads that selection, but it never writes it back while the
  pointer is down. While the pointer is down, the editor reads the
  selection at most once in each frame. At the lift, it reads the
  selection once more, and the model's rules apply one time: an end inside
  an atom moves out of it, and a display stays whole. Only then may the
  editor write the selection back.

  A key or an edit that moves the selection writes it to the browser, as
  before. The pen, a finger and the mouse behave the same.

  Scenario: A selection the pen drags is not written back
    Given a section
      | block | text                                                                 |
      | a     | A set is open when each of its points has a neighbourhood inside it. |
    When the pen goes down in block "a"
    And the browser selects "each of its points" in block "a"
    And the next frame comes
    Then the editor wrote no selection to the browser
    And the browser selection holds "each of its points"

  Scenario: The editor reads the selection once in a frame while the pen is down
    Given a section
      | block | text                                                                 |
      | a     | A set is open when each of its points has a neighbourhood inside it. |
    When the pen goes down in block "a"
    And the browser selects "each" in block "a"
    And the browser selects "each of its" in block "a"
    And the browser selects "each of its points" in block "a"
    Then the selection is empty in the model
    When the next frame comes
    Then the editor read the selection 1 time
    And the selection holds "each of its points"

  Scenario: The lift reads the last selection
    Given a section
      | block | text                                                                 |
      | a     | A set is open when each of its points has a neighbourhood inside it. |
    When the pen goes down in block "a"
    And the browser selects "each of its points" in block "a"
    And the pen lifts
    Then the selection holds "each of its points"
    And the editor wrote no selection to the browser

  Scenario: The lift moves an end inside an atom out of it
    Given a section
      | block | text                                    |
      | a     | The map {{m1}} is continuous on X.      |
    And its atoms
      | atom | format | value            | uses |
      | m1   | latex  | f \colon X \to Y |      |
    When the pen goes down in block "a"
    And the browser selects from the start of block "a" into atom "m1"
    And the next frame comes
    Then the editor wrote no selection to the browser
    When the pen lifts
    Then the selection runs from the start of block "a" to after atom "m1"
    And the editor wrote the selection to the browser 1 time

  Scenario: A selection the mouse drags is not written back
    Given a section
      | block | text                                                                 |
      | a     | A set is open when each of its points has a neighbourhood inside it. |
    When the mouse goes down in block "a"
    And the browser selects "a neighbourhood" in block "a"
    And the next frame comes
    Then the editor wrote no selection to the browser
    And the browser selection holds "a neighbourhood"

  Scenario: A caret that an edit moves is written to the browser
    Given a section
      | block | text                                                                |
      | a     | A set is open when each of its points has a neighbourhood inside it |
    When the person types "." at the end of block "a"
    Then the editor wrote the selection to the browser 1 time
    And the browser caret is at the end of block "a"
