Feature: Viewer

  A host shows a drawing with the viewer: the drawing itself, not its picture. A
  finger moves it, and after a quick one it glides on, as a page does, in all
  directions. Two fingers zoom it and turn it, and each angle stays. Nothing
  draws on it. The viewer is a part of the package: in the chat of the
  playground alone, no host had it (Anna, 2026-12-28).

  Background:
    Given a drawing in the viewer

  Scenario: One finger moves the drawing
    Given the drawing shows (0,0) at zoom 1
    When a finger goes from "(100,100)" to "(150,120)"
    Then the drawing shows (-50,-20) at zoom 1

  Scenario: A drawing glides on in all directions after a quick finger
    Given the drawing shows (0,0) at zoom 1
    When a finger moves 10 px right and 5 px down in each 10 ms, 6 times, and lifts
    Then the drawing glides about 325 px right and 163 px down

  Scenario: An irregular last event does not change the speed of the glide
    Given the drawing shows (0,0) at zoom 1
    When a finger moves 10 px right and 5 px down in each 10 ms, 6 times, then 1 px right in 5 ms, and lifts
    Then the drawing glides about 305 px right and 150 px down

  Scenario: At zoom 2, the glide has the same length on the screen
    Given the drawing shows (0,0) at zoom 2
    When a finger moves 10 px right and 5 px down in each 10 ms, 6 times, and lifts
    Then the drawing glides about 325 px right and 163 px down

  Scenario: A finger that rests before it lifts leaves the drawing in place
    Given the drawing shows (0,0) at zoom 1
    When a finger moves 10 px right and 5 px down in each 10 ms, 6 times, and lifts after a rest of 100 ms
    Then the drawing does not glide

  Scenario: A slow finger leaves the drawing in place
    Given the drawing shows (0,0) at zoom 1
    When a finger moves 1 px right and 1 px down in each 10 ms, 6 times, and lifts
    Then the drawing does not glide

  Scenario: Two fingers turn the drawing, and the paper stays under them
    Given the drawing shows (0,0) at zoom 1
    When the fingers go from "(100,100) (200,100)" to "(150,50) (150,150)"
    Then the drawing is turned by 90°
    And the paper that was at (200,100) is at (150,150)

  Scenario: Two fingers zoom the drawing, and the paper stays under them
    Given the drawing shows (0,0) at zoom 1
    When the fingers go from "(100,100) (200,100)" to "(50,100) (250,100)"
    Then the drawing shows (75,50) at zoom 2
