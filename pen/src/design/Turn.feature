Feature: Turn

  A person who writes at an angle turns the paper under the hand (lea and
  Anna, 2026-12-28). The switch "rotate" of the paper options is off by
  default, and stays on the device. On, two fingers turn the pad while they
  pinch and pan it, at each angle, and each angle stays at the lift. Off, the
  pad goes back to 0° around the middle of the screen.

  The view holds the angle in `angle`, in radians, clockwise on the screen,
  around the top left corner of the pane. `View`, in the surface, is the only
  code that turns a point.
  Refused: a small angle that goes to 0° at the lift, tried at 10° and at
  20°: it came too soon (Anna, 2026-12-28).
  Refused: an angle in the pen file, which keeps no view.

  Points in parentheses are points of the screen, 1000 by 800.

  Background:
    Given a pad on a wide screen

  # The gesture

  Scenario: By default, two fingers do not turn the pad
    When two fingers turn by 40°
    Then the pad is turned by 0°

  Scenario: Two fingers turn the pad, and the paper stays under them
    Given "rotate" is on
    When two fingers turn by 40°
    Then the pad is turned by 40°
    And the paper stayed under the two fingers

  Scenario: The pad turns past a half turn
    Given "rotate" is on
    And the pad was turned by 170°
    When two fingers turn by 40°
    Then the pad is turned by -150°

  Scenario: At the lift, a small angle stays
    Given "rotate" is on
    When two fingers turn by 4° and lift
    Then the pad is turned by 4°

  Scenario: The switch puts the pad straight
    Given "rotate" is on
    And the pad was turned by 40°
    When the person turns "rotate" off
    Then the pad is turned by 0°
    And the paper in the middle of the screen stayed in its place

  Scenario: The device keeps the switch
    Given "rotate" is on
    Then "rotate" is in what the device saves, and not in what it shares

  # On a turned pad

  Scenario: The pen writes under its tip
    Given "rotate" is on
    And the pad was turned by 90°
    When the pen draws "(400,300) (500,300) (600,300)"
    Then the line shows at "(400,300) (500,300) (600,300)"
    And the line goes up the paper

  Scenario: The eraser cuts under its tip
    Given "rotate" is on
    And the pad was turned by 30°
    And the pen drew "(300,300) (400,300) (500,300) (600,300) (700,300)"
    When the eraser goes through "(500,250) (500,350)"
    Then the pad has 2 lines

  Scenario: A loop selects what it circles
    Given "rotate" is on
    And the pad was turned by 120°
    And the pen drew "(450,400) (550,400)"
    When one finger loops around (500,400)
    Then the line is selected
    And the delete cross is under the line and to its right

  Scenario: A drag moves the selection with the finger
    Given "rotate" is on
    And the pad was turned by 120°
    And the pen drew "(450,400) (550,400)"
    And one finger looped around (500,400)
    When one finger drags from (500,400) to (560,470)
    Then the line shows at "(510,470) (610,470)"

  # The first 20 px choose between a scroll and a loop, as on a straight pad.
  Scenario: One finger scrolls up and down the screen
    Given "rotate" is on
    And the pad was turned by 90°
    When one finger scrolls from (500,400) to (500,300)
    Then the paper went (0,-80) on the screen

  Scenario: The tilt of the pencil turns with the paper
    Given "rotate" is on
    And the pad was turned by 90°
    When the pencil leans to 120° on the screen
    Then it leans to 30° on the paper

  # What needs a straight pad

  Scenario: The region of the preview is straight, then the angle comes back
    Given "rotate" is on
    And the pad was turned by 40°
    When the region of the preview opens
    Then the pad is turned by 0°
    When the region of the preview closes
    Then the pad is turned by 40°

  Scenario: No other code of the pen places a point
    Then only `View` reads the corner of a view
