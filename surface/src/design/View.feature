Feature: View

  A pane looks on the plane from a place, at a zoom and at an angle. One
  module, `View`, turns every point: a gesture, a hit test, an overlay and
  the shaders use it, so the paper and the ink never go to two places.

  The angle turns the plane clockwise on the screen, around the top left
  corner of the pane.
  Refused: the middle of the pane as the center, which moves when the pane
  gets another size.

  Background:
    Given a pane on the plane

  Scenario: At a quarter turn, the right of the plane goes down the screen
    Given a view at (0,0), zoom 2 and 90°
    Then the plane point (10,0) is at (0,20) on the pane
    And the pane point (0,20) is at (10,0) on the plane

  Scenario: On a plane zoomed far out, a point goes to the screen and back
    Given a view at (30,-40), zoom 0.1 and 33°
    Then each point of the pane comes back to its place

  Scenario: On a plane straight, a point goes to the screen and back
    Given a view at (30,-40), zoom 1 and 0°
    Then each point of the pane comes back to its place

  Scenario: On a plane turned far, a point goes to the screen and back
    Given a view at (30,-40), zoom 2.5 and -120°
    Then each point of the pane comes back to its place

  Scenario: On a plane at the largest zoom, a point goes to the screen and back
    Given a view at (30,-40), zoom 32 and 179°
    Then each point of the pane comes back to its place

  Scenario: Another zoom and another angle keep the point that is held
    Given a view at (30,-40), zoom 2 and 20°
    When the view goes to zoom 5 and 75° around (200,300)
    Then the point that was at (200,300) is still there

  Scenario: The plane moves with the hand, at each angle
    Given a view at (30,-40), zoom 2 and 130°
    When the plane goes (50,-20) on the screen
    Then the point that was at (200,300) is at (250,280)

  Scenario: The box that the pane sees holds its four corners
    Given a view at (0,0), zoom 1 and 45°
    Then a pane of 100 by 100 sees a box 141.42 wide and 141.42 high

  Scenario: The shaders place a point as the module does
    Given a view at (30,-40), zoom 2 and 130°
    Then the shader puts the plane point (77,12) where the module does
