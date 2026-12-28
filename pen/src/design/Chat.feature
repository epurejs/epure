Feature: Chat

  The chat of the playground tries the pen as a host uses it. [+] opens the
  pen, its check asks for the region of the preview, on the drawing, then for a
  name, and a send keeps the drawing on the server as a pen file. The chat shows the preview in that file. A tap on
  it opens the drawing itself, not its picture, to move it and zoom it.

  The server also keeps a sample, to test the pen file with: the strokes and
  the raw bytes of the tiles. Refused: the pointer events, as the cases keep
  them, since a change of a brush would change the drawing.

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

  Scenario: The preview takes the region that I chose
    When I tap [+] and draw a line
    And I tap the check and take the region "(20,30) (220,180)"
    And I send the drawing with the name "Leaf"
    Then its preview has the region "(20,30) (220,180)"

  Scenario: From the region, I go back to the drawing
    When I tap [+] and draw a line
    And I go back from the region of the preview
    Then the chat still shows the pen
    And the pen still has the line

  Scenario: The same drawing on another device
    Given a drawing "Leaf" with a line, paint and a picture of ink, sent from the iPad
    When I open the chat on the iPhone and tap "Leaf"
    Then the drawing has the same line
    And no byte of its paint moved by more than 1
    And the frame of the preview fills the iPhone's screen, in the middle

  Scenario: A raw sample is exact
    Given a drawing "Leaf" with a line, paint and a picture of ink, sent from the iPad
    Then each cell and each pixel of its raw sample is the same

  # The pen did not know its engine again through the store of the pad, and
  # sent each tile in each frame: the slide of a drawing had glitches (Anna,
  # 2026-12-28).
  Scenario: A drawing that shows sends each tile to the GPU once
    Given a drawing "Leaf" with a line, paint and a picture of ink, sent from the iPad
    When I open the chat on the iPhone and tap "Leaf"
    And the drawing shows for 3 frames
    Then each of its tiles went to the GPU once
