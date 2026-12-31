Feature: Rub

  What the eraser does to the lines of the pad. The eraser hides ink, and the line under it
  stays as it was (Anna, 2026-12-31): it keeps its curves, its pressure and its file.

  Background:
    Given a pad with a bumpy line, drawn with the pressure

  Scenario: The eraser along an edge leaves the line as it was drawn
    When the eraser goes along the top edge of the line
    Then the pad has 1 line
    And the line has its first points, curves and pressure
    And the line has cuts

  Scenario: One stroke of the eraser is one step of undo
    When a wide eraser goes across the line
    Then the pad has 2 lines
    When the person undoes
    Then the pad has 1 line
    And the line has no cuts

  Scenario: The eraser on the whole line takes it away
    When a wide eraser goes along the line
    Then the pad has 0 lines

  Scenario: The moves of a straight stroke of the eraser join in a few cuts
    When the eraser goes along the top edge of the line
    Then the line has less than 5 cuts

  Scenario: The file keeps the cuts
    When the eraser goes along the top edge of the line
    And another pad loads the file
    Then its line has as many cuts, at the same places

  Scenario: A moved line takes its cuts along
    When the eraser goes along the top edge of the line
    And the selected line moves by (30,40)
    Then its cuts moved by (30,40)

  Scenario: The eyedropper finds no line where the eraser took the ink
    When a wide eraser goes across the line
    Then no line is where the eraser went

  Scenario: The drawing for the web and for the print leaves out the cuts
    When the eraser goes along the top edge of the line
    Then the svg masks the line
    And the pdf clips the line
