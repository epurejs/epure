Feature: Phone

  The phone page is the pen with the host option `mobile`:
  the mobile tray, docked at the bottom with the board under it, as on the
  iPad but in the sizes of the croquis, and a finger that draws. The
  option holds the rules of a finger on a phone: a finger draws,
  two fingers pan and zoom, a still finger picks a color, a rest on wet
  paper or on the board loads the brush, a hold on the mix button
  offers to turn the vector lines into pixels, and the canvas has no page. The gravity and the back
  guard are options of their own.
  Refused: one option for each finger rule.
  Refused: a second palette for the phone, the croquis's, with its tubes,
  its sheet, and a ring in the middle of the window at a tap on the color.
  The phone uses the mobile tray: one tray, one set of gestures. The
  croquis stays beside it, to compare them.

  A check alone at the top right ends the drawing and gives the image of
  what the screen shows to the host. The host decides to send it or to drop it. The
  check is far from the thumb, so nobody ends by accident, and far from the
  switch to the croquis at the top left. A home button shows under it once
  the view moved, and a tap on it gives the first view back.
  Refused: the row at the bottom, full and beside undo.

  The rings are the pen's, 1.5 times larger for a
  finger on a mobile pad: a thin dot 46 units of the ring above the finger
  selects, and a small drop at the top left of the ring shows the chosen
  color. A finger that rests on the board shows the paint of the brush
  above it.

  The line button sets the width and the opacity of the pen. A drag up
  widens the line and a drag down thins it: 28 px double the width, with
  no steps, since the phone starts with the width on the screen. The width
  has no upper limit, on wet paper too, and goes down to 0.0625. Refused: a
  wet brush that stopped at 96, which the CPU needed. A drag right raises the opacity and a drag left lowers
  it: 10% for each 20 px, from 5% to 100%. The preview of the line moves
  with the finger, at its top left. It has the real width of a line drawn
  now, with the gravity, and the color and the opacity of the line.
  Refused: 80 px for each octave, which was slow. Refused: a width
  from 1 to 40 px, and a slider.

  The page starts with the seven colors of the croquis in its first row of
  wells, the gravity on, and a blue pen 6 px wide. On an iPad, the gravity is off at
  first, since the pen has the pressure (Anna, 2026-12-31).

  With the option `holdsBack`, a swipe to go back does not leave the
  drawing: the view puts a step in the history again after each swipe,
  and the browser asks before it leaves the page while a drawing is open.
  It is off by default. A scenario in node cannot check it: it is checked
  by hand on Android.
  Refused: the guard by default, since a library that pushes steps in the
  history breaks a host that routes, as lea in its pane.

  The scenarios name the wells of the first tray: "text", "accent", "red",
  "blue" and "amber". Places are in px of a window of 390 by 844.

  Background:
    Given the phone page
    And the person chose dry paper and one row of wells

  # The tray

  Scenario: The phone page shows the mobile tray, docked, with the finger
    Then the tray lies at the bottom of the window, across its width
    And the finger mode is on
    And the board shows under the tray

  Scenario: The docked tray reaches the very bottom, over the safe area of the iPad
    Given the system covers 25 px at the bottom of the window
    Then the tray lies at the bottom of the window, across its width

  # The line button

  Scenario: A drag of 28 px up doubles the width
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-28)
    Then the pen has the width 8 at 100%

  Scenario: A drag of 14 px up widens the line with no step
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-14)
    Then the pen has a width of about 5.657

  Scenario: The width has no upper limit
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-280)
    Then the pen has the width 4096 at 100%

  Scenario: On wet paper, the width keeps no limit
    Given the paper became wet
    And the pen is set to the width 64 at 100%
    When a finger drags the line button by (0,-28)
    Then the pen has the width 128 at 100%

  Scenario: A drag up within a sixth of the tray to the side keeps the opacity: the safe zone
    Given the pen is set to the width 4 at 100%
    When a finger drags the line button by (-60,-28)
    Then the pen has the width 8 at 100%

  Scenario: Under 100%, the safe zone is half as wide
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (30,-28)
    Then the pen has the width 8 at 50%

  Scenario: Under 100%, a drag past the half of the safe zone changes the opacity
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (60,0)
    Then the pen has more than 50% of opacity

  Scenario: A drag right past the safe zone adds 10% of opacity for each 20 px
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (20,0) past the safe zone
    Then the pen has the width 4 at 60%

  Scenario: A drag left lowers the opacity and keeps the width
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (-40,0) past the safe zone
    Then the pen has the width 4 at 30%

  Scenario: The opacity stops at 1%
    Given the pen is set to the width 4 at 50%
    When a finger drags the line button by (-400,0)
    Then the pen has the width 4 at 1%

  Scenario: The preview has the width of a line drawn now, with the gravity
    Given the setting "gravity" is on
    And the phone is 50° up
    And the pen is set to the width 4 at 100%
    When a finger touches the line button
    Then the preview of the line is 20 px wide, at the top left of the finger

  Scenario: A tap on the line button opens the brush options
    When a finger taps the line button
    Then the brush options are open

  # The color

  # The curves of the brush: the bench, brush.html, tries them now

  Scenario: On wet paper, no row of curves shows
    Given the paper became wet
    Then no row of the curves of the brush shows

  Scenario: On wet paper, the color button fills with the paint of the brush
    Given the paper became wet
    And the drop is "empty"
    And a finger tapped the "red" well
    When the finger draws through "(0,100) (132,100)" without lifting
    Then the color button shows a load of 50%

  Scenario: A press on the color opens the ring of the pen, not in the middle of the window
    When a finger touches the color button
    Then the ring of the pen is open
    And the ring is not in the middle of the window

  Scenario: On a ring, the dot lies 46 units of the ring above the finger
    Given a finger tapped the "blue" well
    When a finger touches the color button
    Then the dot lies 46 units of the ring above the finger

  Scenario: A tap on a well gives the pen its color
    Given the pen is set to the width 4 at 50%
    When a finger taps the "red" well
    Then the pen has the color of the "red" well
    And the pen has the width 4 at 50%

  # The check and the home

  Scenario: The check gives the image of the screen to the host
    Given the finger drew through "(100,100) (200,100)"
    When a finger taps the check
    Then the host gets the image of the screen

  Scenario: The home button shows once the view moved
    When two fingers move together by (-50,-20)
    Then the home button shows

  Scenario: A tap on the home button gives the first view back
    Given two fingers moved together by (-50,-20)
    When a finger taps the home button
    Then the view shows (0,0) at zoom 1

  # The limits of the host

  # A chat sets a first zoom, a smallest zoom and a number of wet tiles. A
  # person who zoomed out by mistake drew across ten screens, and the phone
  # slowed down (morse, 2026-12-28). A wet tile is 256 by 256 units: it is
  # what costs memory. A line on dry paper uses no tile.
  # Refused: a surface with edges, that stops the pan.

  Scenario: The drawing starts at the first zoom of the host
    Given the host starts at zoom 2, with a zoom from 1 to 32
    Then the view shows (0,0) at zoom 2

  # Refused: a start at 100% at the smallest zoom, where a person could not zoom
  # out (Anna, 2026-12-29).

  Scenario: With no first zoom, the drawing starts at 3 times the smallest zoom of the host
    Given the host gives a zoom from 1 to 32
    Then the view shows (0,0) at zoom 3

  Scenario: With no first zoom and a small smallest zoom, the drawing starts at 100%
    Given the host gives a zoom from 0.1 to 32
    Then the view shows (0,0) at zoom 1

  Scenario: The first zoom stays in the limits of the host
    Given the host gives a zoom from 1 to 1.5
    Then the view shows (0,0) at zoom 1.5

  Scenario: A pinch stops at the smallest zoom of the host
    Given the host starts at zoom 2, with a zoom from 1 to 32
    When two fingers pinch together as far as they can
    Then the zoom is 1

  Scenario: The home button gives the first zoom of the host back
    Given the host starts at zoom 2, with a zoom from 1 to 32
    And two fingers pinched together as far as they can
    When a finger taps the home button
    Then the view shows (0,0) at zoom 2

  Scenario: Without a limit of the host, the zoom goes down to 0.1
    When two fingers pinch together as far as they can
    Then the zoom is 0.1

  Scenario: On a full paper, the brush paints only where the paper is wet
    Given the host allows 2 wet tiles
    And the finger painted through "(100,100) (300,100)"
    When the finger paints through "(100,200) (100,400)"
    Then the paper is wet at "(100,220)"
    And the paper is bare at "(100,350)"
    And a message says that the paper is full

  Scenario: Under the limit, no message shows
    Given the host allows 2 wet tiles
    When the finger paints through "(100,100) (300,100)"
    Then no message shows

  Scenario: Undo gives the tiles of a line back
    Given the host allows 2 wet tiles
    And the finger painted through "(100,100) (300,100)"
    And the person undid the last line
    When the finger paints through "(100,300) (100,400)"
    Then the paper is wet at "(100,350)"
    And no message shows

  Scenario: A line that has no room stays ink when the lines become pixels
    Given the host allows 2 wet tiles
    And the finger drew through "(100,350) (300,350)"
    And the finger drew through "(100,50) (100,150)"
    When the lines become pixels
    Then 1 line stays ink
    And the paper has 2 wet tiles

  # The board and the paper

  Scenario: A finger that rests on the board shows the brush above it
    Given a finger tapped the "red" well
    When a finger rests 400 ms on the board
    Then the paint of the brush shows above the finger

  Scenario: A tap on the paper gives the desk the pen's color
    Given a finger tapped the "blue" well
    And a finger tapped the color button
    And a finger tapped the option "paper"
    When a finger taps the option "paper color"
    Then the desk is the color of the "blue" well

  Scenario: A hold on the paper opens its ring
    Given a finger tapped the color button
    And a finger tapped the option "paper"
    When a finger holds the option "paper color"
    Then the ring of the paper is open
