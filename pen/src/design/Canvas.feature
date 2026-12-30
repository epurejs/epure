Feature: Canvas

  A host can give a drawing a canvas: a sheet with a thin limit around it
  (Anna, 2026-12-29: "The canvas is shown as a thin limit while painting").
  A margin of 24 units around it stays bare, so its edges are clean. Farther out, the
  person draws sketches and experiments (Anna, 2026-12-29). A line crosses the margin
  and continues on the other side. Refused: no paint out of the canvas, and a line that
  stays on the side where it starts. At a save, the canvas is the preview, and
  the pen asks for no region.

  The host proposes the canvas before the drawing starts: pen.midasum.com has
  the choice, with the defaults of the tray. Refused: a button in the paper
  options, since the choice comes once, before the drawing.

  The canvas turns with the paper. It is saved straight, to the nearest quarter
  turn (Anna, 2026-12-29). Refused: a picture at the free angle, with four empty
  corners. No test here draws the lines on a screen: `check/canvas.mjs`
  looks at the pixels.

  The pane is 1000 by 800, and the canvas 300 by 400.

  Background:
    Given a pad with a portrait canvas

  # The painting

  Scenario: The paint leaves the margin bare, and continues outside
    Given the pen paints with gouache, 40 wide
    When the pen draws on the paper through "(150,200) (290,200) (360,200)"
    Then there is paint at (299,200)
    And there is paint at (330,200)
    And no paint lies in the margin

  Scenario: A sketch lies around the canvas
    Given the pen paints with gouache, 40 wide
    When the pen draws on the paper through "(400,100) (500,100)"
    Then there is paint at (450,100)

  Scenario: A fill leaves the margin bare
    Given the pen fills with gouache
    When the pen draws on the paper through "(200,100) (500,100) (500,300) (200,300)"
    Then there is paint at (298,200)
    And there is paint at (400,200)
    And no paint lies in the margin

  Scenario: Undo and redo keep the margin bare
    Given the pen paints with gouache, 40 wide
    And the pen drew on the paper through "(150,200) (290,200) (360,200)"
    When the person takes the step back, and gives it again
    Then there is paint at (299,200)
    And no paint lies in the margin

  Scenario: A smudge that comes back in brings no bare paper
    Given the edge of the canvas at the right is full of paint
    And the pen smudges, 40 wide
    When the pen draws on the paper through "(380,200) (340,200) (250,200)"
    Then the paint at (290,200) is still full
    And no paint lies in the margin

  Scenario: A line in the margin alone leaves nothing
    Given the pen draws lines, 4 wide
    When the pen draws on the paper through "(312,100) (312,200) (312,300)"
    Then the drawing is empty

  Scenario: A line around the canvas stays
    When the pen draws on the paper through "(400,100) (450,200) (500,300)"
    Then the pad has 1 line

  Scenario: A sketch has the theme of the color around the canvas
    Given the host gives the paper "#262433ff", and "#f8f0dfff" around it
    When the pen draws on the paper through "(400,100) (450,200) (500,300)"
    And the pen draws on the paper through "(100,100) (150,200) (200,300)"
    Then the lines have the themes "light dark"

  Scenario: The file keeps the sketches
    Given the pen drew on the paper through "(400,100) (450,200) (500,300)"
    When a new pad loads the file of the drawing, with its lines
    Then the new pad has 1 line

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

  # The color around the canvas. The host gives it, as the paper's color. Refused: the
  # paper's color on both sides, since the canvas then does not stand out. A picture
  # never holds the color around: `check/canvas.mjs` looks at it.

  Scenario: The host gives a color around the canvas
    When the host gives the paper "#f8f0dfff", and "#d9ccb4ff" around it
    Then the color in the canvas is "#f8f0dfff"
    And the color around the canvas is "#d9ccb4ff"

  Scenario: With no color around it, the canvas and what is around it have the paper's color
    When the host gives the paper "#f8f0dfff", and no color around it
    Then the color around the canvas is "#f8f0dfff"

  Scenario: A new paper color leaves the color around the canvas
    Given the host gives the paper "#f8f0dfff", and "#d9ccb4ff" around it
    When the pen gives the paper the color "#ffffffff"
    Then the color in the canvas is "#ffffffff"
    And the color around the canvas is "#d9ccb4ff"

  Scenario: The file gives the two colors back
    Given the host gives the paper "#f8f0dfff", and "#d9ccb4ff" around it
    When a new pad loads the file of the drawing, with its page
    Then the new pad has "#f8f0dfff" in the canvas, and "#d9ccb4ff" around it

  Scenario: Who looks at the drawing sees only its paper
    When the host gives the paper "#f8f0dfff", and "#d9ccb4ff" around it
    Then a viewer of the file has "#f8f0dfff" in the canvas and around it

  Scenario: The limit shows on a light paper in a dark theme
    Given the theme is "dark"
    When the host gives the paper "#fdfaf0ff", and "#dddaceff" around it
    Then the limit is drawn for a "light" paper

  Scenario: The limit shows on a dark paper in a light theme
    Given the theme is "light"
    When the host gives the paper "#262433ff", and no color around it
    Then the limit is drawn for a "dark" paper

  # The pages. With a canvas, the canvas is the one page (Anna, 2026-12-29). Refused:
  # the pages in the canvas, with an empty frame around the lines.

  Scenario: The lines go from edge to edge of the canvas
    Given the host turns the pages on, with lines every 8 mm
    Then one page fills the canvas
    And each line of the page goes from one edge of the canvas to the other

  Scenario: An A4 canvas has the lines of an A4 page
    Given the host gives a canvas of 800 by 1131
    When the host turns the pages on, with lines every 8 mm
    Then the page has 37 lines
