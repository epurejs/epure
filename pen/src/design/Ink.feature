Feature: Ink

  I write with the pencil. While the pen writes, the line goes exactly
  where the pen goes: a part already drawn never moves. When the pen
  lifts, the stroke is fitted to its size. The fit finds the corners and
  keeps them sharp, then fits smooth curves between them. Every raw point
  stays near the curve: within the tolerance, which is "smoothing" times
  the stroke's diagonal, between 0.3 and 3 pixels. So a small "2" keeps
  its detail, and a large Σ loses its tremor.
  The tolerances are in pixels of the screen, at the zoom where the stroke
  starts, so the line keeps as close to the pen at every zoom. Refused: a
  tolerance in pad units, which let the fitted line jump away from the pen
  at a high zoom.
  The pen draws only the points the pencil wrote. Refused: drawing the
  points that Safari predicts after the pencil, three or four of them or
  more. A stable, controlled line is better than a line that reaches
  further and overshoots in small scribbles.

  A file keeps the strokes in bands of 2000 pad units, by where they
  start. The table at the start of the file gives each band its place and
  the box of its ink, with the width. So a reader can decompress only the
  bands that meet the view. A reader that does not know the boxes skips
  them.
  A stroke's flags say that its width follows the pressure. Refused:
  reading that from the pressures of an older file, so only a stroke saved
  with the flag follows its pressure.

  The width is in pad units, so a text keeps one width at any zoom. With
  the setting "screenWidth", the switch "zoom" of the settings row, a line
  keeps its width on the screen at any zoom, for the finger and the pencil:
  a new stroke takes the width divided by the zoom at its start. So a zoom
  in gives finer lines, and a zoom out wider ones. It is off at the start,
  and the device keeps it. Refused: the width on the screen for everyone,
  since a text written at two zooms had lines of two widths.

  The setting "gravity" gives a finger's line the width of the tilt of the
  phone. With its top up by 50°, the line is 5 times the width. Flat, it is
  the width. With its top down by 50°, it is a twelfth of the width.
  Between, the factor is a power of the tilt, and past 50° it stops. The
  gravity has its own cap of 5 times, and the pressure keeps its cap of 4
  times. Each point keeps its width, so a file keeps the line. Only a
  finger has the tilt: a pencil keeps its pressure. The gravity belongs to
  the device, as the sensor does, so a reload keeps it, and a host that
  syncs the settings does not send it.
  Refused: one cap for the gravity and the pressure. Refused: 30°, and 2.5
  times up or down, which were too little.

  A list of points is written "x,y x,y …", in pad units. The settings are
  sliders and words, so I need no keyboard.

  Background:
    Given a blank pad

  Scenario: A pen stroke becomes one stroke with its raw points
    When the pen draws through "0,0 10,0 20,0"
    Then the pad has 1 stroke
    And the stroke keeps the raw points "0,0 10,0 20,0"

  Scenario: While the pen writes, a drawn part never moves
    When the pen writes through "0,0 10,5 20,0 30,5 40,0 50,5" without lifting
    Then each new point leaves the line drawn before it as it was
    And the live line ends at (50,5)

  Scenario: A small stroke keeps a small bump
    Given the setting "smoothing" is 0.02
    When the pen draws a line 10 long with a bump of 0.5 in its middle
    Then the fitted line rises at least 0.2 at the bump

  Scenario: A large stroke loses a bump of the same kind
    Given the setting "smoothing" is 0.02
    When the pen draws a line 200 long with a bump of 2 in its middle
    Then the fitted line rises less than 1 at the bump

  Scenario: Every raw point stays near the fitted line
    Given the setting "smoothing" is 0.02
    When the pen draws a wave 200 long with a tremor of 1
    Then every raw point is within 1.5 times the tolerance of the fitted line

  Scenario: Under a zoom, the line stays as close to the pen on the screen
    Given the view is at (0,0) with zoom 8
    When the pen draws a wave 200 px long on the screen with a tremor of 4 px
    Then every raw point is within 1.5 px of the fitted line on the screen

  Scenario: A corner stays sharp
    When the pen draws a V from (0,0) down to (50,100) and up to (100,0)
    Then the fitted line has a corner within 2 of (50,100)

  Scenario: A smooth curve has no corner
    When the pen draws a circle of radius 50
    Then the fitted line has no corner

  Scenario: A dot stays a dot
    When the pen taps at (5,5)
    Then the fitted line is a dot at (5,5)

  Scenario: Pressure sets the width
    Given the setting "pressure" is on
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.1 and (10,0) at pressure 0.1503
    Then the stroke is 2 wide at (0,0) and 4 wide at (10,0)

  Scenario: The normal pressure is a setting
    Given the setting "pressure" is on
    And the setting "width" is 2
    And the setting "normal" is 0.05
    When the pen draws through (0,0) at pressure 0.05 and (10,0) at pressure 0.0752
    Then the stroke is 2 wide at (0,0) and 4 wide at (10,0)

  Scenario: A stroke keeps its pressure through a file
    Given the setting "pressure" is on
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.01 and (10,0) at pressure 0.5
    And the strokes are written to a file and read
    Then the stroke paints 0.125 wide at (0,0) and 8 wide at (10,0)

  Scenario: A stroke without pressure keeps one width through a file
    Given the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.01 and (10,0) at pressure 0.5
    And the strokes are written to a file and read
    Then the stroke paints 2 wide at (0,0) and 2 wide at (10,0)

  Scenario: The file gives each band the box of its ink
    Given the setting "width" is 2
    When the pen draws through "100,100 300,200"
    And the strokes are written to a file
    Then the file's band 0 has the box from (99,99) to (301,201)

  Scenario: A band's box holds a stroke that goes down into the next band
    Given the setting "width" is 2
    When the pen draws through "100,100 200,100"
    And the pen draws through "500,1900 500,2600"
    And the strokes are written to a file
    Then the file's band 0 has the box from (99,99) to (501,2601)

  Scenario: A file with no boxes still gives its strokes
    Given a file with no band boxes and a stroke through "100,100 200,100"
    When the file is read
    Then the pad has 1 stroke
    And the file's band 0 has no box

  Scenario: A light touch draws a sixteenth of the width
    Given the setting "pressure" is on
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0 and (10,0) at pressure 0.01
    Then the stroke is 0.125 wide at (0,0) and 0.125 wide at (10,0)

  Scenario: A hard press draws four times the width at most
    Given the setting "pressure" is on
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.5 and (10,0) at pressure 1
    Then the stroke is 8 wide at (0,0) and 8 wide at (10,0)

  Scenario: The pressure follows the pen in 120 ms
    When the pen draws through (0,0) at pressure 0.163 at 0 ms and (2,0) at pressure 0.326 at 120 ms
    Then the pressure is 0.266 at (2,0)

  Scenario: The first pressure is the one where the pen starts to move
    When the pen draws through "0,0 1,0 2,0 6,0 10,0" at pressure "0.9 0.9 0.9 0.2 0.2", 10 ms apart
    Then the pressure is 0.2 at (0,0)

  Scenario: A pen that stays decides its first pressure after 150 ms
    When the pen draws through "0,0 1,0 2,0" at pressure "0.9 0.3 0.3", 100 ms apart
    Then the pressure is 0.3 at (0,0)

  Scenario: The first pressure waits until the pressure settles after the first value
    Anna's case 6 (2026-12-23): the pen moved 3.6 units while Safari's first
    value held, then the pressure fell over a few events to the hand's 0.02.
    When the pen draws through "0,0 0.5,0 1.6,0 2.2,0 3.6,0 4,0 4.7,0 5.8,0 6.5,0 7.6,0 8.3,0 9.4,0 10.1,0 11.2,0 11.9,0 12.8,0" at pressure "0.08 0.08 0.08 0.08 0.08 0.08 0.05 0.03 0.03 0.02 0.02 0.03 0.03 0.03 0.03 0.03", 4 ms apart
    Then the pressure is 0.02 at (0,0)

  Scenario: The first value of a contact waits for the next one
    When the pen draws through "0,0 5,0 10,0" at pressure "0.08 0.08 0.163", 10 ms apart
    Then the pressure is 0.163 at (0,0)

  Scenario: Without pressure the width stays the same
    Given the setting "pressure" is off
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.5 and (10,0) at pressure 1
    Then the stroke is 2 wide at (0,0) and 2 wide at (10,0)

  # A line and the zoom

  Scenario: A line at zoom 2 keeps its width on the pad
    Given the setting "width" is 2
    And the view is at (0,0) with zoom 2
    When the pen draws through "0,0 10,0"
    Then the stroke paints 2 wide at (0,0) and 2 wide at (5,0)

  Scenario: With the screen width, a line at zoom 2 is half as wide on the pad
    Given the setting "screenWidth" is on
    And the setting "width" is 2
    And the view is at (0,0) with zoom 2
    When the pen draws through "0,0 10,0"
    Then the stroke paints 1 wide at (0,0) and 1 wide at (5,0)

  Scenario: With the screen width, a line at zoom 0.5 is twice as wide on the pad
    Given the setting "screenWidth" is on
    And the setting "width" is 2
    And the view is at (0,0) with zoom 0.5
    When the pen draws through "0,0 10,0"
    Then the stroke paints 4 wide at (0,0) and 4 wide at (20,0)

  Scenario: With the screen width, a line keeps its width on the pad after a zoom
    Given the setting "screenWidth" is on
    And the setting "width" is 2
    And the view is at (0,0) with zoom 2
    And the pen drew through "0,0 10,0"
    When the view is at (0,0) with zoom 1
    Then the stroke paints 1 wide at (0,0) and 1 wide at (5,0)

  # The gravity

  Scenario: With the gravity, the top up by 50° draws 5 times the width
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone 50° up
    Then the stroke paints 10 wide at (0,0) and 10 wide at (10,0)

  Scenario: With the gravity, the top down by 50° draws a twelfth of the width
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone 50° down
    Then the stroke paints 0.1667 wide at (0,0) and 0.1667 wide at (10,0)

  Scenario: With the gravity, a flat phone keeps the width
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone flat
    Then the stroke paints 2 wide at (0,0) and 2 wide at (10,0)

  Scenario: With the gravity, 25° up draws the square root of 5 times the width
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone 25° up
    Then the stroke paints 4.472 wide at (0,0) and 4.472 wide at (10,0)

  Scenario: Past 50°, the gravity stops at 5 times the width
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone 70° up
    Then the stroke paints 10 wide at (0,0) and 10 wide at (10,0)

  Scenario: The gravity keeps its widths through a file
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 2
    When the finger draws through "0,0 10,0" with the phone 50° up
    And the strokes are written to a file and read
    Then the stroke paints 10 wide at (0,0) and 10 wide at (10,0)

  Scenario: With the gravity, the pencil keeps its pressure and its cap of 4 times
    Given the setting "gravity" is on
    And the setting "pressure" is on
    And the setting "width" is 2
    When the pen draws through (0,0) at pressure 0.5 and (10,0) at pressure 1
    Then the stroke is 8 wide at (0,0) and 8 wide at (10,0)

  # What a reload keeps

  Scenario: The settings stay after a reload
    Given the setting "smoothing" is 0.05
    When the pad reloads
    Then the setting "smoothing" reads 0.05

  Scenario: A reload keeps the gravity
    Given the setting "gravity" is on
    When the pad reloads
    Then the setting "gravity" reads "on"

  Scenario: The gravity stays on the device
    Given the setting "gravity" is on
    Then the shared part of the settings has no gravity

  Scenario: A reload starts a blank page
    Given the pen drew through "0,0 10,0 20,0"
    When the pad reloads
    Then the pad has 0 strokes
