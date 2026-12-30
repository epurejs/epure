Feature: Carried

  Lines that mix and cross cost a copy each, so a frame of many of them is slow on the iPad.
  While the fingers pan or zoom, the pen then moves a picture of the drawing (Anna,
  2026-12-30). The picture is a little soft in a zoom, and an edge of it can be bare. When
  the view rests, the drawing is sharp again. A drawing with few lines that mix, or none,
  is drawn at each frame.

  A ring around the screen keeps a margin (Anna, 2026-12-30: "so it does not blink so
  much"): a larger picture holds the screen and a quarter of it more on each side. It is
  drawn in parts, one in each frame. When the view comes near its edge, the next ring is
  drawn while this one still shows. In a pan, it copies what this one holds.

  `check/mix.mjs` compares the picture with the drawing in Chrome, and times it.

  The screen has 800 by 600 pixels. The picture was taken at (0,0) with the zoom 1.

  Background:
    Given a picture of the whole screen

  Scenario: A small pan moves the picture
    When the view goes to (80,0) with the zoom 1
    Then the picture stands for the drawing
    And the pixel (100,200) of the screen shows the pixel (180,200) of the picture
    And about 10% of the screen is bare

  Scenario: A long pan draws the drawing again
    When the view goes to (400,0) with the zoom 1
    Then the drawing is drawn again

  Scenario: A zoom in scales the picture
    When the view goes to (100,100) with the zoom 1.5
    Then the picture stands for the drawing
    And the pixel (150,300) of the screen shows the pixel (200,300) of the picture
    And about 0% of the screen is bare

  Scenario: A large zoom in draws the drawing again
    When the view goes to (100,100) with the zoom 2.5
    Then the drawing is drawn again

  Scenario: A zoom out that shows much more paper draws the drawing again
    When the view goes to (-200,-150) with the zoom 0.6
    Then the drawing is drawn again

  Scenario: A turn turns the picture
    When the view goes to (0,0) with the zoom 1 and the angle 0.1
    Then the picture stands for the drawing
    And the pixel (0,0) of the screen shows the pixel (0,0) of the picture

  Scenario: A drawing with few lines that mix stays sharp
    Given a drawing with 5 lines that mix, on 100% of the screen
    Then the drawing is light

  Scenario: A drawing with many lines that mix takes a picture
    Given a drawing with 40 lines that mix, on 100% of the screen
    Then the drawing is heavy

  Scenario: A tiny drawing far out is drawn at each frame, with all its lines
    Given a drawing with 200 lines that mix, on 1% of the screen
    Then the drawing is light

  # The box: nothing is done where there is no ink and no paint (Anna, 2026-12-30)

  Scenario: Only the pixels around the drawing are drawn
    Given a drawing from (100,100) to (180,150)
    Then the box of the drawing has 128 by 128 pixels at (64,64)
    And it holds the whole drawing

  Scenario: A drawing that goes past the screen
    Given a drawing from (700,100) to (900,150)
    Then the box of the drawing has 160 by 128 pixels at (640,64)
    And it does not hold the whole drawing

  Scenario: A picture of the whole drawing serves wherever the view goes
    When the view goes to (700,0) with the zoom 1
    Then the picture of the whole drawing stands for it

  # The ring around the screen

  Scenario: The ring holds a quarter of the screen more on each side
    Then the ring has 1200 by 900 pixels
    And the ring starts at (-200,-150)

  Scenario: The parts cover the ring with no gap
    Then the parts of the ring start at these points:
      | -200,-150 | 200,-150 | 600,-150 |
      | -200,150  | 200,150  | 600,150  |
      | -200,450  | 200,450  | 600,450  |

  Scenario: A pan to the right draws only a new column of the next ring
    When the view goes to (150,0) with the zoom 1
    Then the next ring lies 1 column and 0 rows farther
    And it draws 6 of its 36 tiles

  Scenario: A pan down and to the left draws a new column and a new row
    When the view goes to (-150,120) with the zoom 1
    Then the next ring lies -1 column and 1 rows farther
    And it draws 11 of its 36 tiles

  Scenario: A zoom draws the whole ring again
    When the view goes to (0,0) with the zoom 1.4
    Then the whole ring is drawn

  Scenario: A small pan stays in the ring
    When the view goes to (80,40) with the zoom 1
    Then the ring has room around the screen
    And about 0% of the screen is bare in the ring

  Scenario: Near the edge of the ring, the next one is drawn while no part of the screen is bare
    When the view goes to (150,0) with the zoom 1
    Then the ring has no room around the screen
    And about 0% of the screen is bare in the ring

  Scenario: A zoom out within the ring shows no bare edge
    When the view goes to (-100,-75) with the zoom 0.8
    Then about 0% of the screen is bare in the ring

  Scenario: A slow pan moves the picture by parts of a pixel, so a small drawing does not jump
    When the view goes to (80.3,0) with the zoom 1
    Then the pixel (100,200) of the screen shows the pixel (180.3,200) of the picture
