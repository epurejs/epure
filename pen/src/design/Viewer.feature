Feature: Viewer

  A host shows a drawing with the viewer: the drawing itself, not its picture. A
  finger moves it, and after a quick one it glides on, as a page does, in all
  directions. Two fingers zoom it and turn it, and each angle stays. Nothing
  draws on it. The viewer is a part of the package: in the chat of the
  playground alone, no host had it (Anna, 2026-12-28).

  To save and to view is one line each for a host (Anna, 2026-12-29: "Make sure save and
  view API is trivial"): `Saving.save(pad)` gives the file, and the viewer takes it.
  Refused: a host that reads the file, gives the cover and measures the box.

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

  # The box of the host

  Scenario: The frame of the preview shows whole in the box
    When a drawing with a preview of 200 by 100 opens in a box of 400 by 800
    Then its zoom is 2
    And the middle of its frame is in the middle of the box

  Scenario: A host fills the box with the frame
    When a drawing with a preview of 200 by 100 opens in a box of 400 by 800, and fills it
    Then its zoom is 8
    And the middle of its frame is in the middle of the box

  Scenario: The phone turns, and a drawing that nobody moved still fills the box
    Given a drawing with a preview of 200 by 100 opened in a box of 400 by 800, and fills it
    When the box takes the size 800 by 400
    Then its zoom is 4
    And the middle of its frame is in the middle of the box
    And its angle is still 30°

  Scenario: The phone turns, and a drawing that the person moved keeps its middle
    Given a drawing with a preview of 200 by 100 opened in a box of 400 by 800, and fills it
    And the person moved it by (50,-30) and zoomed it 2 times
    When the box takes the size 800 by 400
    Then its zoom is 8
    And the same point is in the middle of the box
    And its angle is still 30°

  Scenario: The viewer knows the start of a file from the whole file
    Then the first half of a file is not whole, and the file is
