Feature: World

  The content of a surface can fall, break, bounce and wobble. A place is a
  rectangle with a key. The world moves its bodies, and gives the triangles
  that a painter draws with the picture of the place.

  The engine is Rapier. Anna tried it beside nape-js on the same game: "it's
  fast and stable". Only `Rapier.res` and `RapierWorld.res` know it. Refused:
  nape-js, which is much smaller, but slower, and its soft bodies are made of
  many small bodies. Refused: pieces that a shader computes, since they hit
  nothing.

  A soft body is a grid of triangles of an elastic material, and the picture
  bends with them. Refused: soft springs, since the body sank into the floor.
  Rapier cuts no hard body, so the pieces of a break are cut here. The lengths
  are in units, the same as those of the pad.

  The place "a" is 120 wide and 80 high, from (100,100). The
  walls go from (0,0) to (600,400).

  Background:
    Given a world with walls

  Scenario: The pieces of a break fill the place
    When "a" breaks into 30 pieces
    Then "a" has 30 pieces
    And the triangles of "a" cover an area of 9600

  Scenario: The same seed gives the same pieces at the same places
    When "a" breaks with the seed 7 for 1 s, two times
    Then the two times are the same

  Scenario: Another seed gives other pieces
    When "a" breaks with the seed 7 and with the seed 8
    Then the two times are not the same

  Scenario: A piece that shows nothing is left out
    Given the picture of "a" shows only its left half
    When "a" breaks into 30 pieces
    Then "a" has fewer than 25 pieces
    And each piece of "a" meets the left half

  Scenario: The pieces stay in the walls
    When "a" breaks into 30 pieces
    And 2 s pass
    Then "a" is between y 0 and y 402
    And "a" is between x -2 and x 602

  Scenario: The pieces fade, then they go
    When "a" breaks into 30 pieces that live 2 s
    And 3 s pass
    Then "a" has no body

  Scenario: A world keeps at most 400 pieces
    When 6 places break into 100 pieces each
    Then the world has 400 pieces

  Scenario: A place that is thrown falls whole
    When "a" is thrown
    And 3 s pass
    Then "a" has 1 piece
    And "a" is between y 300 and y 402

  Scenario: A place bounces on what stands
    Given a place stands from (0,250) to (600,300)
    When "a" is thrown
    And 3 s pass
    Then "a" is between y 160 and y 252

  Scenario: What stands no more lets the bodies fall
    Given a place stands from (0,250) to (600,300)
    And "a" was thrown 3 s ago
    When the place stands no more
    And 3 s pass
    Then "a" is between y 300 and y 402

  Scenario: A soft place gets flat when it hits the floor, then gets its shape back
    When "a" is thrown soft
    Then "a" gets less than 65 high
    And after 8 s "a" is about 80 high

  Scenario: A soft place lies on the floor, with no gap
    When "a" is thrown soft
    And 8 s pass
    Then the lowest point of "a" is at y 400, give or take 2

  Scenario: A very soft place does not sink into the floor
    When "a" is thrown very soft
    Then for 4 s "a" is never under y 406

  Scenario: A finger moves a body
    Given "a" was thrown 3 s ago
    When a finger takes "a" and goes to (300,150)
    And 1 s pass
    Then the finger holds "a" at (300,150), give or take 6

  Scenario: A finger moves a soft body
    Given "a" was thrown soft 3 s ago
    When a finger takes "a" and goes to (300,150)
    And 1 s pass
    Then the finger holds "a" at (300,150), give or take 25

  Scenario: A body falls when the finger lets it go
    Given "a" was thrown 3 s ago
    And a finger took "a" to (300,150)
    When the finger lets go
    And 3 s pass
    Then "a" is between y 300 and y 402

  Scenario: A finger does not pull a body through a wall
    Given "a" was thrown 3 s ago
    When a finger takes "a" and goes to (300,900)
    And 1 s pass
    Then "a" is between y 270 and y 412

  Scenario: A finger does not pull a body through what stands
    Given a place stands from (0,200) to (600,250)
    And "a" was thrown 3 s ago
    When a finger takes "a" and goes to (160,390)
    And 1 s pass
    Then "a" is between y 60 and y 215

  Scenario: A push makes a body jump
    Given "a" was thrown 3 s ago
    When "a" is pushed by (0,-500)
    And 0.3 s pass
    Then "a" is between y 150 and y 340

  Scenario: A body tells when it landed
    When "a" is thrown soft
    Then "a" has nothing under it
    When 3 s pass
    Then "a" has something under it
    When "a" is pushed by (0,-500)
    And 0.3 s pass
    Then "a" has nothing under it

  Scenario: A body with a weight under 0 rises
    Given "a" was thrown soft 3 s ago
    When "a" gets the weight -0.2
    And 1 s pass
    Then "a" has nothing under it
    And "a" is between y 150 and y 380

  Scenario: A body that is held stays in the air, then falls
    When "a" is thrown soft
    And 0.2 s pass
    And "a" is held
    And "a" is pushed by (0,-500)
    And 1 s pass
    Then "a" is between y 90 and y 220
    When "a" is held no more
    And 3 s pass
    Then "a" has something under it

  Scenario: A hard body lies on a line of ink
    Given a line of ink 3 wide goes from (20,250) to (500,250)
    When "a" is thrown
    And 3 s pass
    Then "a" is between y 160 and y 252

  Scenario: A soft body lies on a line of ink
    Given a line of ink 3 wide goes from (20,250) to (500,250)
    When "a" is thrown soft
    And 3 s pass
    Then "a" is between y 140 and y 254

  Scenario: A fast soft body does not go through a line of ink
    Given a line of ink 3 wide goes from (20,250) to (500,250)
    When "a" is thrown soft, down at 1500
    And 3 s pass
    Then "a" is between y 0 and y 254

  Scenario: A line of ink that goes lets the bodies fall
    Given a line of ink 3 wide goes from (20,250) to (500,250)
    And "a" was thrown 3 s ago
    When the line of ink goes
    And 3 s pass
    Then "a" is between y 300 and y 402

  Scenario: A finger beside all bodies takes none
    When "a" is thrown
    Then a finger at (500,350) takes nothing

  Scenario: A finger that holds a body that is gone does nothing
    Given "a" was thrown 3 s ago
    And a finger took "a" to (300,150)
    When "a" is dropped
    And 1 s pass
    Then "a" has no body

  Scenario: A poked place wobbles, then it is whole
    When "a" is poked
    Then "a" moves by at least 3
    And after 2 s "a" has no body

  Scenario: A poked place ends near its own place
    When "a" is poked
    And 1.5 s pass
    Then "a" is at most 2 from its own place

  Scenario: Without walls, a body that falls far is gone
    Given the world has no walls
    When "a" is thrown
    And 6 s pass
    Then "a" has no body
