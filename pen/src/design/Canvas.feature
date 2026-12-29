Feature: Canvas

  A host can give a drawing a canvas: a sheet with a thin limit around it
  (Anna, 2026-12-29: "The canvas is shown as a thin limit while painting. No
  painting goes out of the canvas"). At a save, the canvas is the preview, and
  the pen asks for no region.

  The host proposes the canvas before the drawing starts: pen.midasum.com has
  the choice, with the defaults of the tray. Refused: a button in the paper
  options, since the choice comes once, and paint could then lie outside.

  The canvas turns with the paper. It is saved straight, to the nearest quarter
  turn (Anna, 2026-12-29). Refused: a picture at the free angle, with four empty
  corners. No test here draws the lines on a screen: `check/canvas.mjs`
  looks at the pixels.

  The pane is 1000 by 800, and the canvas 300 by 400.

  Background:
    Given a pad with a portrait canvas

  # The painting

  Scenario: The paint stops at the limit
    Given the pen paints with gouache, 40 wide
    When the pen draws on the paper through "(150,200) (290,200) (360,200)"
    Then there is paint at (299,200)
    And no paint lies out of the canvas

  Scenario: A fill stops at the limit
    Given the pen fills with gouache
    When the pen draws on the paper through "(200,100) (500,100) (500,300) (200,300)"
    Then there is paint at (298,200)
    And no paint lies out of the canvas

  Scenario: Undo and redo keep the paint in the canvas
    Given the pen paints with gouache, 40 wide
    And the pen drew on the paper through "(150,200) (290,200) (360,200)"
    When the person takes the step back, and gives it again
    Then there is paint at (299,200)
    And no paint lies out of the canvas

  Scenario: A smudge that comes back in brings no bare paper
    Given the edge of the canvas at the right is full of paint
    And the pen smudges, 40 wide
    When the pen draws on the paper through "(380,200) (340,200) (250,200)"
    Then the paint at (290,200) is still full
    And no paint lies out of the canvas

  Scenario: A line that never meets the canvas leaves nothing
    When the pen draws on the paper through "(400,100) (450,200) (500,300)"
    Then the drawing is empty

  Scenario: A line that goes out keeps its points
    When the pen draws on the paper through "(200,100) (300,200) (400,300)"
    Then the pad has 1 line

  # The view

  Scenario: The drawing starts with the whole canvas in the middle
    Then the canvas is whole in the pane, and in its middle

  Scenario: The canvas stays whole while the window changes
    When the pane takes the size 400 by 300
    Then the canvas is whole in the pane, and in its middle

  Scenario: A canvas that the person moved stays where it is
    Given the person moved the paper by (40,30)
    When the pane takes the size 900 by 700
    Then the view did not change

  # The file

  Scenario: The save asks for no region
    When the host asks for the region of the preview
    Then the region is the whole canvas, and the pad asks nothing

  Scenario: The picture of a canvas on its side is on its side
    Given the person turned the paper by 97°
    When the host asks for the region of the preview
    Then the region is 400 by 300, around the middle of the canvas
    And the drawing is saved at 90°

  Scenario: The picture of a canvas is upright
    Given the person turned the paper by 7°
    Then the drawing is saved at 0°

  Scenario: The file gives the canvas back
    When a new pad loads the file of the drawing
    Then the new pad has a canvas of 300 by 400, whole in its pane

  Scenario: A file with no canvas takes the canvas away
    When the pad loads a file with no canvas
    Then the pad has no canvas
