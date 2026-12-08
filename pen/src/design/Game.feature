Feature: Game

  An app starts a game on the content and the ink that are on the pad, with
  one call: `let stop = pad.plays(game)`. The surface brings the content to
  life, and the rules of the game stay in the app. The surface calls the game
  before each frame, so the view, the ink and the places move together.

  A game gives looks to places. A place is an item, or a part of it. It can
  shift, grow, turn, crack and fade. It can break into pieces, fall whole,
  hard or soft, and wobble. The pad hides the place in the content, and the
  painter draws its picture, with the ink on it. The game never writes the
  ink or the items: after the stop, all is as before.

  During a game, the pencil and the fingers go to the game, and the tray does
  not show. The app has its own button to stop. Refused: a pencil that writes
  during a game, since a stroke can start just when the view jumps.

  The physics engine loads with the first game. Refused: an engine that is
  always loaded, since the first file of an app gets much larger. The pieces
  fall behind the content when the host tells what is its `ground`, and over
  it otherwise.

  The host lays three classes in a row, 200 apart. Each box is 96 wide and 36
  high, and the first is at (52,32). The ink is a line through the first box.

  Background:
    Given a game on three classes with a line of ink

  Scenario: The game gets the items and the ink that follows each item
    Then the game reads 3 items
    And the game reads 1 stroke on the class 1
    And the game reads 0 strokes on the class 2

  Scenario: A place is the box of its class
    Then the class 1 is at (52,32), 96 wide and 36 high

  Scenario: The view that the game sets is the view of that frame
    When the game shows the class 2 at once
    Then the class 2 is in the middle of the pane

  Scenario: The view goes to a place in some time
    When the game shows the class 2 in 1 s
    And 0.5 s pass
    Then the class 2 is not in the middle of the pane
    When 0.6 s pass
    Then the class 2 is in the middle of the pane

  Scenario: The stop gives the view back
    Given the game showed the class 2
    When the game stops
    Then the view is as before the game

  Scenario: A class that breaks is hidden in the content
    When the class 1 breaks
    Then the class 1 is hidden
    And the pad has 1 stroke

  Scenario: A class that broke stays hidden when its pieces are gone
    Given the class 1 broke
    When 6 s pass
    Then the class 1 is hidden

  Scenario: A class that mends shows again
    Given the class 1 broke
    When the class 1 mends
    Then no class is hidden

  Scenario: The stop shows all the content again
    Given the class 1 broke
    When the game stops
    Then the pad draws no game
    And the pad has 1 stroke

  Scenario: A crack goes away with the empty look
    Given the class 1 was cracked
    When the class 1 gets no look
    Then no class is hidden

  Scenario: A poked class wobbles, then shows again
    When the class 1 is poked
    Then the class 1 is hidden
    When 2 s pass
    Then no class is hidden

  Scenario: A cracked class that wobbled is still cracked
    Given the class 1 was cracked
    When the class 1 is poked
    And 2 s pass
    Then the class 1 is hidden

  Scenario: A finger takes a class that fell, and moves it
    Given the class 1 was thrown
    When a finger takes the class 1 and goes to (300,300)
    And 1 s pass
    Then a finger at (300,300) finds the class 1

  Scenario: A finger takes no class that is still in its place
    Then a finger at (100,50) finds no class

  Scenario: A copy jumps out, and the content stays
    When a copy of the class 1 is thrown
    Then no class is hidden
    And the pad moves 1 body

  Scenario: A copy is gone when its body is
    Given a copy of the class 1 was thrown for 1 s
    When 2 s pass
    Then the pad moves 0 bodies
    And the game has no actor

  Scenario: A class in another color is drawn by the game
    When the class 1 takes the color "#e5484d"
    Then the class 1 is hidden

  Scenario: A body bounces on the ink
    Given the ink stands
    And the pen wrote a line from (20,300) to (180,300) before the game
    When the class 1 is thrown hard
    And 3 s pass
    Then the class 1 lies over y 302

  Scenario: The ink on a class that fell does not stand
    Given the ink stands
    When the class 1 is thrown hard
    And 1 s pass
    Then the class 1 lies under y 300

  Scenario: A place moves with its item
    Given the class 1 was cracked
    When the class 1 moves by (0,300)
    And 0.1 s pass
    Then the hidden place is at (52,332)

  Scenario: An item that goes loses its look
    Given the class 1 was cracked
    When the class 1 goes
    And 0.1 s pass
    Then no class is hidden

  Scenario: The pieces of an item that goes still fall
    Given the class 1 broke
    When the class 1 goes
    And 0.1 s pass
    Then no class is hidden
    And the pieces still fall

  Scenario: An item that comes during a game can break
    Given the class 4 came
    When the class 4 breaks
    Then the class 4 is hidden

  Scenario: The pencil and the fingers go to the game
    When the pen draws, and a finger drags
    Then the pad has 1 stroke
    And the view is as before the game
    And the game heard the pen and the finger

  Scenario: The pen draws again after the stop
    When the game stops
    And the pen draws, and a finger drags
    Then the pad has 2 strokes

  Scenario: A game can let the pen write
    Given a game that lets the pen write
    When the pen draws, and a finger drags
    Then the pad has 2 strokes
    And the game heard only the finger
    And the tray shows

  Scenario: The tray shows in a game where the pen writes, also when it was hidden
    Given the tray was hidden
    And a game that lets the pen write
    Then the tray shows
    When the game stops
    Then the tray does not show

  Scenario: The tray does not show in another game
    Given the tray was shown
    Then the tray does not show

  Scenario: Ink on a moving class goes on the class
    Given a game that lets the pen write
    And the class 1 is 250 lower, in the air
    When the pen draws on the moving class
    Then the pad has 2 strokes
    And the new ink is in the box of the class 1
    And the new ink is hidden with the class 1

  Scenario: A class that the pen writes on waits in the air
    Given a game that lets the pen write
    And the class 1 is 250 lower, in the air
    When the pen draws on the moving class
    And 0.5 s pass
    Then the class 1 did not move
    When 1 s pass
    Then the class 1 moved

  Scenario: The ink that leaves a moving class stops at its edge
    Given a game that lets the pen write
    And the class 1 is 250 lower, in the air
    When the pen draws from the moving class to the page
    Then the new ink is in the box of the class 1

  Scenario: Ink beside a moving class stays on the page
    Given a game that lets the pen write
    And the class 1 is 250 lower, in the air
    When the pen draws beside it, from (300,500)
    Then the new ink starts at (300,500)

  Scenario: While the pen writes, the game loses the fingers
    Given a game that lets the pen write
    When a finger rests on the page, and the pen starts to write
    Then the game heard that the finger is gone

  Scenario: The stop tells the game once
    When the game stops
    And the game stops
    Then the game heard 1 stop

  Scenario: A second game stops the first
    When a second game starts
    Then the game heard 1 stop
    And the pad plays

  Scenario: A game that stops while it loads never starts
    When a second game starts and stops at once
    Then the second game never started
    And the pad does not play
