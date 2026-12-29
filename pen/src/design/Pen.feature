Feature: Pen

  The simple work of a host has six names: `Pen.make`, `Pen.save`, `Pen.load`,
  `Pen.clear`, `<Pen.Draw>` and `<Pen.View>` (Anna, 2026-12-29: "Can we have an api
  on Pen for simple operations?"). The other modules stay for special work. `save`
  asks for the preview on the screen, so the scenarios of `Chat.feature` and of
  `Region.feature` hold its steps.

  The file of these scenarios was saved at 40°.

  Background:
    Given a file with a line, a spot of paint and red paper

  Scenario: A pad opens a file to go on with it
    When a new pad loads the file
    Then the pad has the line, the paint and the red paper
    And the pad is turned by 40°
    And the preview's part of the drawing is in the middle of the pad

  Scenario: A small drawing does not open larger than a new one
    When a new pad loads the file
    Then the zoom is the one of a new pad

  Scenario: A large drawing shows whole
    Given the preview shows 4000 by 1000 units
    When a new pad loads the file
    Then the zoom is 0.25

  Scenario: Undo does not take the drawing of the file away
    When a new pad loads the file
    And the person takes back a step
    Then the pad has the line, the paint and the red paper

  Scenario: A file that does not read leaves the pad as it is
    Given a pad that loaded the file
    When it loads 10 bytes that are no file
    Then it says that it cannot
    And the pad has the line, the paint and the red paper

  Scenario: Clear gives a blank page, straight
    Given a pad that loaded the file
    When the host clears the pad
    Then the pad is empty
    And the pad is turned by 0°

  Scenario: An empty drawing gives no file
    When the host saves a new pad
    Then there is no file
