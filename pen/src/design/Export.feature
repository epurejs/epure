Feature: Export

  The play page exports the drawing as a picture, in SVG or in PNG. The
  picture holds the ink and a margin of 16 pad units around it, over the
  background color. One pad unit is one pixel of the SVG. A line keeps its
  color, its width and its opacity. The paint areas lie behind every line,
  as the painter draws them. A stroke with no color takes the text color of
  the theme. A blank pad gives no picture.

  Background:
    Given a blank pad to export
    And I set the width to 10

  Scenario: The picture holds the ink and a margin
    When the pen draws through "100,100 200,100"
    Then the picture spans from (79,79) to (221,121)

  Scenario: A blank pad gives no picture
    Then there is no picture

  Scenario: The background lies under the ink
    When the pen draws through "100,100 200,100"
    Then the picture lays "#f6f1e3" over its whole box

  Scenario: A line keeps its color and its opacity
    Given the pen color is "#b03a2eff" at opacity 0.5
    When the pen draws through "100,100 200,100"
    Then the line has the color "#b03a2e", the width 10 and the opacity 0.5

  Scenario: A line with no color takes the light text color on a dark theme
    Given the theme is dark
    When the pen draws through "100,100 200,100"
    Then the line has the color "#e8e8e8", the width 10 and the opacity 1

  Scenario: A paint area lies behind a line drawn before it
    When the pen draws through "100,100 200,100"
    And the paint tool draws through "80,80 220,80 220,120 80,120 80,80"
    Then the paint area comes before the line

  Scenario: A line drawn with the pressure is cut into pieces with their own outline
    Each side of a piece touches the round ends, as on the screen. Refused: pieces
    of one width each, which left steps at the edge.
    Given the width follows the pressure
    When the pen draws through "100,100 200,100"
    Then the line is a group of filled pieces

  Scenario: The PDF has one A4 page for each page with ink
    When the pen draws through "100,100 200,100"
    And the pen draws through "100,1300 200,1300"
    Then the PDF has 2 pages of 595.28 by 841.89 points

  Scenario: The PDF leaves out the blank page at the end
    When the pen draws through "100,100 200,100"
    Then the PDF has 1 page of 595.28 by 841.89 points

  Scenario: The PDF leaves out a page with no ink between two pages
    When the pen draws through "100,100 200,100"
    And the pen draws through "100,2500 200,2500"
    Then the PDF has 2 pages of 595.28 by 841.89 points

  Scenario: The ink keeps its place on its page
    When the pen draws through "124,1279.43 224,1279.43"
    Then the ink of PDF page 1 starts 74.41 pt right and 74.41 pt down from its corner

  Scenario: A PDF page has the page color under its ink
    When the pen draws through "100,100 200,100"
    Then PDF page 1 is filled with "1 1 1" before its ink

  Scenario: A line on a page keeps the light colors in a dark theme
    Given the pages are on
    And the theme is dark
    When the pen draws through "100,100 200,100"
    Then the line of PDF page 1 has the color "0.071 0.071 0.071"

  Scenario: With a canvas, the PDF has one page of its size
    Given the drawing has a canvas of 400 by 300
    When the pen draws through "100,100 200,100"
    Then the PDF has 1 page of 297.64 by 223.23 points
    And the ink of PDF page 1 starts 74.41 pt right and 74.41 pt down from its corner

  Scenario: A sketch around the canvas is not in the PDF
    Given the drawing has a canvas of 400 by 300
    When the pen draws through "500,100 600,100"
    Then there is no PDF

  # The modes of a line. SVG has no subtract, pigment and grain, and PDF has no add
  # either: the line then covers, as "over". The ink is a group of its own, since a
  # line does not mix with the paper.

  Scenario: A line that mixes keeps its mode in SVG and in PDF
    Given the pen has the mode "multiply"
    When the pen draws through "100,100 200,100"
    Then the picture has the blend mode "multiply"
    And the PDF has the blend mode "Multiply"

  Scenario: A mode that SVG and PDF do not have covers
    Given the pen has the mode "pigment"
    When the pen draws through "100,100 200,100"
    Then the picture has no blend mode
    And the PDF has no blend mode

  Scenario: The PDF has no mode that adds
    Given the pen has the mode "add"
    When the pen draws through "100,100 200,100"
    Then the picture has the blend mode "plus-lighter"
    And the PDF has no blend mode

  Scenario: A blank pad gives no PDF
    Then there is no PDF
