Feature: Chat

  The chat of the playground tries the pen as a host uses it. [+] opens the
  pen, its check asks for a name, and a send keeps the drawing on the server
  as a sample. A tap on a picture opens the drawing itself, not its picture,
  to move it and zoom it. The samples test the storage and the preview of the
  pen file.

  A sample is the state of the drawing: its strokes and the raw bytes of its
  tiles. Refused: the pointer events, as the cases keep them, since a change
  of a brush would change the drawing. Refused: a pen file, since an error of
  the format would hide in it.

  Background:
    Given an empty chat

  Scenario: Send a drawing
    When I tap [+] and draw a line
    And I tap the check
    And I send the drawing with the name "Leaf"
    Then the chat shows one drawing, "Leaf"
    And the server keeps 1 sample
    And the pen has a blank page

  Scenario: Drop a drawing
    When I tap [+] and draw a line
    And I tap the check
    And I drop the drawing
    Then the chat shows no drawing
    And the server keeps 0 samples

  Scenario: Go on with a drawing after the check
    When I tap [+] and draw a line
    And I tap the check
    And I tap the picture of the drawing
    Then the pen still has the line

  Scenario: An empty drawing asks for no name
    When I tap [+]
    And I tap the check
    Then the chat asks for no name

  Scenario: A drawing needs a name
    When I tap [+] and draw a line
    And I tap the check
    And I send the drawing with the name " "
    Then the server keeps 0 samples

  Scenario: The drawing stays when the server does not answer
    Given the server does not answer
    When I tap [+] and draw a line
    And I tap the check
    And I send the drawing with the name "Leaf"
    Then the chat says why
    And the pen still has the line

  Scenario: The same drawing on another device
    Given a drawing "Leaf" with a line, paint and a picture of ink, sent from the iPad
    When I open the chat on the iPhone and tap "Leaf"
    Then the drawing has the same line
    And each cell and each pixel of its tiles is the same
    And the middle of the iPad's screen is in the middle of the iPhone's

  Scenario: One finger moves the drawing
    Given the drawing shows (0,0) at zoom 1
    When a finger goes from "(100,100)" to "(150,120)"
    Then the drawing shows (-50,-20) at zoom 1

  Scenario: Two fingers zoom the drawing, and the paper stays under them
    Given the drawing shows (0,0) at zoom 1
    When the fingers go from "(100,100) (200,100)" to "(50,100) (250,100)"
    Then the drawing shows (75,50) at zoom 2
