Feature: Carve

  The eraser hides the ink of a line under its band, and changes nothing else (Anna,
  2026-12-31: "Exact"). The line keeps its curves and its widths, and remembers the bands. It
  is split where nothing of it shows any more. "The ink that shows" is the ink of the parts
  less the bands, compared on a grid with the ink of the line before, less the bands.
  Refused: a cut across the middle of the line with one width for the whole line. It took
  too much where the pen pressed lightly.
  Refused: circles that fit in what remains, joined in a new path. They rounded the fast
  changes of the pressure beside the band.

  Background:
    Given a line and an eraser

  Scenario: A band across a thin line leaves two parts, and moves no ink
    Given the line goes through "0,0 100,0" with the radii "5 5"
    When the eraser of radius 6 goes from (50,-20) to (50,20)
    Then the line has 2 parts
    And the ink that shows is the same

  Scenario: Fast changes of the pressure beside the band stay
    Given the line goes through "0,0 10,0 14,0 18,0 30,0 34,0 38,0 60,0" with the radii "2 2 9 2 2 8 2 2"
    When the eraser of radius 4 goes from (0,-9) to (60,-9)
    Then the line holds together
    And the ink that shows is the same

  Scenario: Where the pen pressed lightly, the eraser that passes beside takes nothing
    Given the line goes through "0,0 100,0" with the radii "1 10"
    When the eraser of radius 4 goes from (5,-8) to (5,-20)
    Then the eraser touches no ink

  Scenario: Where the pen pressed hard, the eraser touches the edge
    Given the line goes through "0,0 100,0" with the radii "1 10"
    When the eraser of radius 4 goes from (95,-12) to (95,-20)
    Then the eraser touches the ink
    And the line holds together

  Scenario: An eraser thinner than the line leaves one line
    Given the line goes through "0,0 100,0" with the radii "15 15"
    When the eraser of radius 3 goes from (50,-30) to (50,30)
    Then the line holds together

  Scenario: A thin eraser that rubs a gap as long as the line is wide splits it
    Given the line goes through "0,0 200,0" with the radii "10 10"
    When the eraser of radius 4 rubs from (80,-20) to (120,20), up and down each 4 units
    Then the line has 2 parts
    And the ink that shows is the same

  Scenario: The far end of a long line stays as it was
    Given the line goes through "0,0 500,0 500,300" with the radii "3 3 3"
    When the eraser of radius 6 goes from (50,-20) to (50,20)
    Then a part goes through (500,0) and ends at (500,300)

  Scenario: The eraser over a whole short line leaves nothing
    Given the line goes through "0,0 10,0" with the radii "2 2"
    When the eraser of radius 12 goes from (0,0) to (10,0)
    Then the line has 0 parts

  Scenario: Beside the cut, a curve stays the same curve
    Given the line is a curve through "0,0 60,-60 140,60 200,0" with the radii "3 4"
    When the eraser of radius 9 goes from (100,-40) to (100,40)
    Then the line has 2 parts
    And the curves that stay lie on the first curve, with its widths
    And the ink that shows is the same
