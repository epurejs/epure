Feature: Wet paper

  A tap on a well with a drop makes the paper wet, and the pen takes the
  drop. A tap on a brush with no drop makes the paper dry. On wet paper,
  the pen lays paint, not strokes. The paint lies under the ink, in square
  cells of one pad unit. At zoom 1 a cell is about one pixel of the
  screen, and a zoom shows the cells as larger squares. The cells come in
  tiles of 256 by 256, made where the brush first lays paint.

  The brush has a color and a load. A tap on a well fills the brush with the
  color of the well. Each touch lays paint from the load, mixes the brush
  into the paint that is there, and takes some of that paint. A full brush
  takes little paint, and an empty brush takes most. A full brush is empty
  after 1500 pad units of strokes. An empty brush lays nothing on bare
  paper and only mixes the paint that it crosses. The pressure sets the
  width of the brush, as it sets the width of the ink, with the same
  rule for the start of a contact: the brush waits for the pen's first
  true pressure, at most 50 ms, before it lays paint.

  The drop says how the brush refills. Empty: never. A tap on a well with
  the empty drop empties the brush at once, and a tap on a color fills it. Half: at each pen
  up, with the pen's color and a full load. Full: the load never runs out,
  and the pen up refills the color as with half. Half is the default.

  The eraser takes the paint off its band. Undo and redo bring the paint
  back. When the paper dries, the paint stays, and new ink lies above it.
  The play page allows wet paper, and keeps the paint in the browser.

  Refused: a switch to wet that turns every stroke into paint, since a
  pen file keeps strokes, and one switch would lose them. Refused for now:
  the paint in the pen file, since the format would need a section of
  tiles. A pen file saved from the play page has no paint.

  Background:
    Given a blank pad with wet paper

  # The pen lays paint

  Scenario: A line on wet paper lays paint and no stroke
    Given the pen tapped the "red" well
    When the pen draws through "(10,10) (60,10)"
    Then the pad has 0 strokes
    And the paper holds the color of the "red" well at (35,10)

  Scenario: The paint lies in cells of one pad unit
    Given the pen tapped the "red" well
    When the pen taps at (10.2,10.2)
    Then the paper at (10.8,10.8) holds the same paint as at (10.2,10.2)

  Scenario: Ink drawn on dry paper stays a stroke when the paper gets wet
    Given the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen taps a well with the drop "half"
    Then the paper is "wet"
    And the pad has 1 stroke

  Scenario: The first pressure of a contact lays no large dot
    Given the setting "pressure" is on
    And the pen tapped the "red" well
    When the pen draws through "(10,10) (20,10) (30,10)" at pressure "0.5 0.02 0.02", 5 ms apart
    Then the paper is bare at (10,12)

  # The brush has a load

  Scenario: A tap on a well fills the brush
    When the pen taps the "red" well
    Then the brush holds the color of the "red" well with a full load

  Scenario: A full brush is empty after 1500 units of strokes
    Given the pen tapped the "red" well
    When the pen writes through "(0,10) (1500,10)" without lifting
    Then the brush is empty

  Scenario: A brush through another paint mixes them
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(35,10) (90,10)"
    Then the paper at (50,10) holds a mix of the "red" and the "blue" wells

  Scenario: The brush takes some of the paint it crosses
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(35,10) (60,10)" without lifting
    Then the brush holds a mix of the "red" and the "blue" wells

  # The drop: how the brush refills

  Scenario: The drop is half at the start
    Then the brush drops "half" after a stroke

  Scenario: A tap on a well with the empty drop empties the brush at once
    Given the drop is "full"
    And the pen tapped the "red" well
    When the pen taps a well with the drop "empty"
    Then the brush drops "empty" after a stroke
    And the brush holds no paint
    And the brush is empty

  Scenario: Empty does not refill the brush at the pen up
    Given the drop is "empty"
    And the pen tapped the "red" well
    When the pen draws through "(0,10) (750,10)"
    Then the brush has a load of about 0.5

  Scenario: An empty brush lays nothing on bare paper
    Given the drop is "empty"
    And the pen tapped the "red" well
    And the pen drew through "(0,10) (1500,10)"
    When the pen draws through "(10,40) (60,40)"
    Then the paper is bare at (35,40)

  Scenario: A tap on a well fills an empty brush
    Given the drop is "empty"
    And the pen tapped the "red" well
    And the pen drew through "(0,10) (1500,10)"
    When the pen taps the "red" well
    Then the brush holds the color of the "red" well with a full load

  Scenario: Half gives the brush the pen's color with a full load at the pen up
    Given the drop is "half"
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(35,10) (60,10)"
    Then the brush holds the color of the "blue" well with a full load

  Scenario: Full never runs out along a stroke
    Given the drop is "full"
    And the pen tapped the "red" well
    When the pen writes through "(0,10) (3000,10)" without lifting
    Then the brush has a load of about 1
    And the paper holds the color of the "red" well at (2990,10)

  # The eraser, undo and redo

  Scenario: The eraser takes the paint off
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the tool "eraser"
    When the pen draws through "(30,0) (30,20)"
    Then the paper is bare at (30,10)

  Scenario: Undo takes back the paint of the last stroke
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the pen taps the tool "undo"
    Then the paper is bare at (35,10)

  Scenario: Redo lays the paint again
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the tool "undo"
    When the pen taps the tool "redo"
    Then the paper holds the color of the "red" well at (35,10)

  # Dry paper

  Scenario: Dry paper keeps the paint, and new ink lies above it
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the pen taps the "brush 3" well
    And the pen draws through "(10,10) (60,10)"
    Then the pad has 1 stroke
    And the paper holds the color of the "red" well at (35,10)

  # What a reload keeps

  Scenario: A reload keeps the paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the host loads the pad again with its paint
    Then the paper holds the color of the "red" well at (35,10)
