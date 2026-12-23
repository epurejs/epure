Feature: Case

  A case is a recorded drawing: the pointer events as the pad took them,
  with their time. A replay gives the drawing again, to check a brush on the
  same strokes. It also plays the frames of the view, so a finger that rests
  picks a color or loads the brush, as it did live.

  Background:
    Given a phone pad on dry paper

  Scenario: A drag of the finger gives a line
    When a case plays a finger that draws a line in 300 ms
    Then the pad holds 1 stroke

  Scenario: A finger that rests draws nothing on dry paper
    When a case plays a finger that rests for 2000 ms
    Then the pad holds 0 strokes

  Scenario: A replay in pieces draws the same as a replay at once
    When a case plays a finger that draws a line in 300 ms
    Then the same case in pieces of 7 ms gives the same points

  Scenario: A case starts at the first touch
    When the pen hovers for 4000 ms before a line of 300 ms, on a phone tilted by 40 degrees
    Then the case kept starts with a tilt at 0 ms and a touch at 200 ms
    And the case kept lasts 501 ms and holds no hover

  Scenario: A color chosen in the tray between two lines comes back
    When a case plays a line, the color "#d6453dff", then a line
    Then the last stroke is "#d6453dff" and the first is not

  Scenario: A case plays with another opacity, also after a change in the tray
    When a case plays at opacity 0.4 a line, the color "#d6453dff", then a line
    Then each stroke has the opacity 0.4

  Scenario: The tilt of the phone comes back
    When a case plays a tilt of 40 degrees
    Then the tilt widens the line of a finger
