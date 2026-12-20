Feature: Phone

  The host option `finger` is for drawing with the finger on a phone, as
  in a chat. This one option holds every rule for a finger: a finger
  draws, two fingers pan and zoom, a still finger picks a color, a rest on
  wet paper or on the board loads the brush, the ring is larger, the
  switch to wet turns the ink into paint, the wet paper is one page, and
  the phone view takes the place of the tray. The gravity and the back
  guard are options of their own.
  Refused: one option for each finger rule.

  The color and the line are the first two cells of the second row of the
  tray, for the finger as for the pencil: the pen cell is the color button,
  and the line button follows it. Undo and the eraser are tools of the
  tray. A tap on the color opens the ring of the pen in the middle of the
  window, and a tap on the line opens the sheet. The sheet holds the tubes, the gravity,
  the wet paper, the paper, clean and close. The view has signs only, from
  the pen's icons, and no words.
  Refused: names on the buttons and lines of help, which distract.

  A check alone at the top right ends the drawing and gives the image of
  the page to the host. The host decides to send it or to drop it. The
  check is far from the thumb, so nobody ends by accident.
  Refused: the row at the bottom, full and beside undo. A home button
  shows at the top once the view moved, and a tap on it gives the first
  view back.

  The board lies under the drawing, with 34 of its 48 rows: 30% less
  high than the pen's board. Its low rows do not show. A finger paints it,
  as under Board.

  The line button sets the width and the opacity of the pen. A drag up
  widens the line and a drag down thins it: 80 px double the width, with
  no steps. The width has no upper limit and goes down to 0.0625. On wet
  paper it stops at 96, the widest brush. A drag right raises the opacity
  and a drag left lowers it: 10% for each 20 px, from 5% to 100%. The
  pencil uses it too, and the width of a ring is the same dial. The preview of the line moves with
  the finger, at its top left. It has the real width of a line drawn now,
  with the gravity, and the color and the opacity of the line. A tap on
  the line button opens the sheet.
  Refused: 36 px for each octave, as the pen's dial had, too fine for a
  finger and slow for the pencil. Refused: a drag left that makes the line thinner. Refused: a
  width from 1 to 40 px, and a slider.

  The tubes are the first row of wells, and only their color counts. A tap
  on a tube fills the brush with its color and gives the pen that color.
  The pen keeps its width and its opacity. A hold opens the ring of the
  well. An arc around the tube of the brush shows its load. The tubes open
  first while the board is empty. The close arrow of the tubes empties the
  brush on dry paper.
  Refused: a tap that lays a blob, and a tap that charges a third.

  The paper square of the sheet is the desk swatch: a tap gives it the
  color of the pen, and a hold opens its ring. Undo takes the change back.

  With the option `holdsBack`, a swipe to go back does not leave the
  drawing: the view puts a step in the history again after each swipe,
  and the browser asks before it leaves the page while a drawing is open.
  It is off by default. A scenario in node cannot check it: it is checked
  by hand on Android.
  Refused: the guard by default, since a library that pushes steps in the
  history breaks a host that routes, as lea in its pane.

  The scenarios name the tubes by the wells of the first tray: "text",
  "accent", "red", "blue" and "amber". Places are in px of the window.

  Background:
    Given a pad where the finger draws

  # The line button

  Scenario: A drag of 80 px up doubles the width
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-80)
    Then the pen has the width 8 at 100%

  Scenario: A drag of 40 px up widens the line with no step
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-40)
    Then the pen has a width of about 5.657

  Scenario: The width has no upper limit
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-800)
    Then the pen has the width 4096 at 100%

  Scenario: On wet paper, the width stops at 96
    Given the paper became wet
    And the pen is set to the width 64 at 100%
    When a finger drags the line button by (0,-80)
    Then the pen has the width 96 at 100%

  Scenario: A drag of 20 px right adds 10% of opacity
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (20,0)
    Then the pen has the width 4 at 60%

  Scenario: A drag left lowers the opacity and keeps the width
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (-40,0)
    Then the pen has the width 4 at 30%

  Scenario: The opacity stops at 5%
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (-400,0)
    Then the pen has the width 4 at 5%

  Scenario: The preview has the width of a line drawn now, with the gravity
    Given the setting "gravity" is on
    And the phone is 50° up
    And the pen is set to the width 4 at 100%
    When a finger touches the line button
    Then the preview of the line is 20 px wide, at the top left of the finger

  Scenario: A tap on the line button opens the sheet
    When a finger taps the line button
    Then the sheet is open

  # The bar, the sheet and the check

  Scenario: The bar holds undo, the color, the line and the eraser
    Then the bar holds "undo, color, line, eraser"

  Scenario: A tap on the color opens the sheet
    When a finger taps the color button
    Then the sheet holds "tubes, gravity, wet, paper, clean, close"

  Scenario: The phone view has no words
    When a finger taps the color button
    Then no button of the phone view holds a word

  Scenario: The check gives the image of the page to the host
    Given the finger drew through "(100,100) (200,100)"
    When a finger taps the check
    Then the host gets the image of the page

  Scenario: The home button shows once the view moved
    When two fingers move together by (-50,-20)
    Then the home button shows

  Scenario: A tap on the home button gives the first view back
    Given two fingers moved together by (-50,-20)
    When a finger taps the home button
    Then the view shows (0,0) at zoom 1

  Scenario: The board lies under the drawing with 34 of its rows
    Then the board is under the drawing
    And the board shows 34 of its 48 rows

  # The tubes

  Scenario: The tubes are the first row of wells, with their colors only
    Given the tubes are open
    Then the tubes show the colors of the first row of wells

  Scenario: A tap on a tube fills the brush and gives the pen its color
    Given the pen is set to the width 4 at 50%
    When a finger taps the "red" tube
    Then the brush holds the color of the "red" well with a full load
    And the pen has the color of the "red" well
    And the pen has the width 4 at 50%

  Scenario: An arc around the tube shows the load
    Given the paper became wet
    And a finger tapped the "red" tube
    When the finger draws through "(0,100) (750,100)"
    Then the "red" tube shows an arc of 50%

  Scenario: A hold on a tube opens the ring of its well
    When a finger stays 330 ms on the "red" tube
    Then the ring of the "red" well is open

  Scenario: The tubes open first while the board is empty
    When a finger taps the color button
    Then the tubes are open

  Scenario: On dry paper, the close arrow empties the brush
    Given a finger tapped the "red" tube
    When a finger taps the close arrow
    Then the brush is empty

  # The paper square

  Scenario: A tap on the paper square gives the desk the pen's color
    Given a finger tapped the "blue" tube
    When a finger taps the paper square
    Then the desk is the color of the "blue" well

  Scenario: A hold on the paper square opens its ring
    When a finger stays 330 ms on the paper square
    Then the ring of the "desk" swatch is open
