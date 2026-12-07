Feature: Follow

  The host gives its items with its backdrop: the parts of its content, each
  with a stable id. The ink follows them. The rules of the tiles are in
  `@epure/surface` (`Tiles.feature`). The pen makes true strokes of the parts
  that the surface gives, so the eraser, the loop, the tray and the file work
  on them as on any stroke.

  A stroke keeps its points as they were written, and its tile moves it on
  the GPU. `Pad.shown` gives the strokes where they are now. After the first
  layout, the host gives only the items that changed. Refused: the place of
  the ink written into the strokes at each layout, since it builds all the
  curves again. Refused: a drag of ink that is not selected. A loop selects,
  then a drag moves, as without items.

  The host lays three classes in a row, 200 wide and 100 high, from (0,0).
  The follow tile of a class is its box and a margin of 12. It is 40 inside
  the item on each side, and 20 above and below. Beside another class, it goes
  to the middle of the gap: the follow tiles of a row touch.

  Background:
    Given a pad with three classes

  Scenario: The pad holds one stroke for each part of a line
    When the pen draws from (100,50) to (300,50)
    Then the pad has 2 strokes

  Scenario: The parts of a line meet
    When the pen draws from (100,50) to (300,70)
    Then each stroke starts where the stroke before it ends

  Scenario: Each part keeps the width of its line
    Given the pen draws with the pressure
    When the pen draws from (100,50) at pressure 0.2 to (300,50) at pressure 0.8
    Then the width is the same on the two sides of each cut

  Scenario: Ink in a class moves with it
    Given the pen drew from (80,50) to (90,55)
    When the class 1 moves by (0,300)
    Then the ink covers (80,350)
    And the ink does not cover (80,50)

  Scenario: Ink in a class stretches with its box
    Given the pen drew from (50,50) to (150,50)
    When the class 1 gets 400 wide
    Then the ink goes from x 50 to x 350

  Scenario: A cut stays on the edge of the follow tile
    Given the pen drew from (100,50) to (300,50)
    When the class 1 gets 400 wide
    Then the first stroke ends at the edge of the follow tile, at x 400

  Scenario: A word beside a class moves with it
    Given the pen wrote a word at (60,104)
    When the class 1 moves by (0,300)
    Then the ink covers (60,404)

  Scenario: A new layout changes no stroke
    Given the pen wrote a word at (60,104)
    When the class 1 moves by (0,300)
    Then the pad has the same strokes
    And the buffer was not built again

  Scenario: A moved class writes one row for each tile
    Given the pen drew from (80,50) to (90,55)
    And 60 s passed
    And the pen wrote a word at (60,104)
    When the class 1 moves by (0,300)
    Then the GPU gets 2 rows and no curve

  Scenario: The ink of a class that went stays, faded
    Given the pen drew from (80,50) to (90,55)
    When the class 1 goes
    Then the ink covers (80,50)
    And the GPU fades it

  Scenario: A moved word follows the class at its new place
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    When a finger drags the selection by (400,0)
    And the class 3 moves by (0,300)
    Then the ink covers (460,404)

  Scenario: The frame of a selection follows its class
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    When the class 1 moves by (0,300)
    Then the frame of the selection starts at y 404

  Scenario: A moved word is still one tile
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    When a finger drags the selection by (400,0)
    Then there is 1 made tile
    And 4 strokes are selected

  # The lines to the items. The host sets when they show: never, while the ink
  # is selected (the default), or always. Marks have none: they are on their
  # item. Refused: boxes around the ink and the items.

  Scenario: A selected word shows the class that it follows
    Given the pen wrote a word at (60,104)
    And no line shows
    When a loop goes around (50,94) to (120,124)
    Then a line goes to the class "1"

  Scenario: The lines can always show
    Given the pen wrote a word at (60,104)
    And 60 s passed
    And the pen wrote a word at (460,104)
    When the host shows the lines always
    Then a line goes to the class "1 3"

  Scenario: The lines can never show
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    When the host shows the lines never
    Then no line shows

  Scenario: A selected mark has no line
    Given the pen drew from (60,50) to (140,50)
    When a loop goes around (50,40) to (150,60)
    Then 1 stroke is selected
    And no line shows

  Scenario: During a drag, the line shows the class that the word would follow
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    When a finger holds the selection at (400,0) from its place
    Then a line goes to the class "3"
    And the made tiles follow "1"

  Scenario: A mark dragged to the empty paper shows its line before the lift
    Given the pen drew from (60,50) to (140,50)
    And a loop went around (50,40) to (150,60)
    When a finger holds the selection at (0,70) from its place
    Then a line goes to the class "1"
    And the classes "1" hold ink

  Scenario: Undo after a drag with lines
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    And the host shows the lines always
    And a finger drags the selection by (400,0)
    And a line goes to the class "3"
    When I undo
    Then a line goes to the class "1"
    And the ink covers (60,104)

  Scenario: A loop takes the parts of a line together
    Given the pen drew from (100,50) to (300,50)
    When a loop goes around (90,30) to (270,70)
    Then 2 strokes are selected

  Scenario: A line that moved whole is cut again at its new place
    Given the pen drew from (100,50) to (300,50)
    And a loop went around (90,30) to (310,70)
    When a finger drags the selection by (200,0)
    Then the pad has 2 strokes
    And the classes "2 3" hold ink

  Scenario: The pieces of an erased stroke stay in its tile
    Given the pen wrote a word at (60,104)
    And the eraser cut the first letter
    When the class 1 moves by (0,300)
    Then all the ink moved by (0,300)

  Scenario: The eraser cuts ink where it is now
    Given the pen drew from (50,50) to (150,50)
    And the class 1 moved by (0,300)
    When the eraser goes from (100,340) to (100,360)
    Then the pad has 2 strokes
    And the ink covers (55,350)
    And the ink does not cover (100,350)

  Scenario: Undo after a new layout
    Given the pen wrote a word at (60,104)
    And a loop selected the word at (60,104)
    And the selection was deleted
    And the class 1 moved by (0,50)
    When I undo
    Then the pad has 4 strokes
    And the ink covers (60,154)

  Scenario: Redo after undo
    Given the pen drew from (100,50) to (300,50)
    When I undo
    And I redo
    Then the pad has 2 strokes
    And the classes "1 2" hold ink

  Scenario: The file gets the ink where it is now
    Given the pen drew from (80,50) to (90,55)
    When the class 1 moves by (0,300)
    Then the first point for the file is (80,350)

  Scenario: Paint goes whole to its class
    Given the paint tool drew a square from (60,30) to (130,70)
    When the class 1 moves by (0,300)
    Then the pad has 1 stroke
    And the ink covers (100,350)
    And the ink does not cover (100,50)

  Scenario: The host can still give a new list of strokes
    Given the pen wrote a word at (60,104)
    When the host keeps only the first stroke
    And I undo
    Then the pad has 3 strokes
