Feature: Wet paper

  The option wet of the paint options makes the whole page wet, and a
  second tap makes it dry. A well keeps no drop, and a tap on a well
  leaves the paper as it is. Refused: a drop in a well, which made the
  paper wet or dry at each tap on a well: wet paper is the whole page's,
  or none. On wet paper,
  the pen lays paint, not strokes. The paint lies under the ink, in square
  cells of one pad unit. At zoom 1 a cell is about one pixel of the
  screen, and a zoom shows the cells as larger squares. The cells come in
  tiles of 256 by 256, made where the brush first lays paint.

  The brush has a color and a load. It is one brush with the board: a
  stroke on the board spends the load that the paper gets, and the other
  way. A tap on a well fills the brush with the color of the well. The
  paper takes the paint rules of the board. Each touch lays paint from the
  load and mixes it into the paint that is there. A brush with a load of a
  half or more keeps its pure color: it takes none of the paint under it.
  Under a half, it takes more and more of that paint. A full brush is
  empty after 1500 pad units of strokes. An empty brush lays nothing on
  bare paper and only mixes the paint that it crosses. The pressure sets
  the width of the brush, as it sets the width of the ink, with the same
  rule for the start of a contact: the brush waits for the pen's first
  true pressure, at most 50 ms, before it lays paint.

  The brush is at most 96 units wide. A wider width lays paint 96 units
  wide, and the width itself keeps no limit, so a line of ink keeps it.
  Refused: a wider brush, which froze the phone; an iPad does the same work
  for each cell. Refused: 48 units, too thin.

  The drop of the brush options says how the brush refills. Empty: never.
  The choice of the empty drop empties the brush at once, and a tap on a
  color fills it. Half: at each pen
  up, with the pen's color and a full load. Full: the load never runs out,
  and the pen up refills the color as with half. Half is the default.

  The eraser takes the paint off its band. Undo and redo bring the paint
  back. When the paper dries, the paint stays, and new ink lies above it.
  The play page allows wet paper, and keeps the paint in the browser.

  Undo keeps at most 64 MB of paint. The newest moments keep the paper
  under them, in whole tiles. Past 64 MB, the oldest moments lose that
  paper and keep only the points of their strokes, which are small. The
  undo of such a moment lays all the paint again from the base, with those
  points: the bare paper, or the paint that the host gave back last.
  Refused: a fixed count of moments of paint, whatever their size, since
  200 moments of whole tiles reach hundreds of MB on any device.

  With the pencil, the switch to wet keeps the strokes as ink.
  Refused for the pencil: a switch to wet that turns every stroke into
  paint, since a pen file keeps strokes and cannot keep paint, and one
  switch would lose them. Refused for now: the paint in the pen file,
  since the format would need a section of tiles. A pen file saved from
  the play page has no paint.

  With the option `finger`, the switch to wet turns all the ink into
  paint, with no visible change: a small drawing for a chat is an image,
  not a pen file. The ink becomes pixels at the sharpness of the screen,
  and a brush mixes only the cells it touches. The switch is one moment
  of undo: its undo gives the strokes back, and the paper is dry.
  Refused: a brush that soaks the ink only where it passes, for the
  phone, since the ink painted again by a wet brush changed the image.

  With the option `finger`, the drop is empty. A tap of a finger lays a
  dot of paint. A finger that rests loads the brush, the longer the more,
  until it moves: the load starts after 180 ms and is full 400 ms later.
  On paint, the brush takes that paint alone. On bare paper, it takes the
  color of the pen. A drop above the finger shows the paint of the brush.
  Refused: a tap on the page that picks a color. Refused: a full brush at
  each stroke.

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
    When the pen makes the paper wet with the drop "half"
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

  Scenario: A brush under half a load through another paint mixes them
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(1000,40) (100,40) (35,10) (90,10)"
    Then the paper at (50,10) holds a mix of the "red" and the "blue" wells

  Scenario: A full brush keeps its pure color across another paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(35,10) (60,10)" without lifting
    Then the brush holds the color of the "blue" well

  Scenario: A brush under half a load takes some of the paint it crosses
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(1000,40) (100,40) (35,10) (60,10)" without lifting
    Then the brush holds a mix of the "red" and the "blue" wells

  Scenario: A stroke on the board spends the brush of the wet paper
    Given the drop is "empty"
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,50)"
    Then the brush has a load of about 0.5

  Scenario: A brush 200 wide lays paint 96 wide
    Given the setting "width" is 200
    And the pen tapped the "red" well
    When the pen draws through "(0,200) (300,200)"
    Then the paper holds the color of the "red" well at (150,240)
    And the paper is bare at (150,250)
    And the setting "width" reads 200

  # The drop: how the brush refills

  Scenario: The drop is half at the start
    Then the brush drops "half" after a stroke

  Scenario: The choice of the empty drop empties the brush at once
    Given the drop is "full"
    And the pen tapped the "red" well
    When the pen chooses the drop "empty"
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

  # Undo keeps 64 MB of paint

  Scenario: Undo keeps the paper of 64 MB at most
    Given the pen tapped the "red" well
    When the pen draws 60 lines of paint, 256 units apart, from (10,300) down
    Then the moments of undo keep 64 MB of paper at most
    And the first moment keeps the points of its stroke and no paper

  Scenario: Undo of an old stroke of paint lays the paper again from its points
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the pen drew through "(35,10) (90,10)"
    And the pen drew 60 lines of paint, 256 units apart, from (10,300) down
    When the pen taps the tool "undo" 61 times
    Then the paper holds the color of the "red" well at (50,10)
    And the paper is bare at (80,10)

  # Dry paper

  Scenario: Dry paper keeps the paint, and new ink lies above it
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the paper is dry
    And the pen draws through "(10,10) (60,10)"
    Then the pad has 1 stroke
    And the paper holds the color of the "red" well at (35,10)

  # What a reload keeps

  Scenario: A reload keeps the paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the host loads the pad again with its paint
    Then the paper holds the color of the "red" well at (35,10)

  # With the finger, the switch to wet turns the ink into paint

  Scenario: With the finger, the switch to wet turns the ink into paint
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    When the pen makes the paper wet with the drop "half"
    Then the paper is "wet"
    And the pad has 0 strokes
    And the paper holds the color of the "red" well at (35,30)

  Scenario: With the finger, the switch to wet changes no pixel
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen makes the paper wet with the drop "half"
    Then the screen shows the same pixels as before the switch

  Scenario: With the finger, a brush mixes only the cells it touches
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    And the pen tapped the "blue" well
    When the pen draws through "(35,0) (35,60)"
    Then the paper holds the color of the "blue" well at (35,30)
    And the paper holds the color of the "red" well at (15,30)

  Scenario: With the finger, undo of the switch gives the strokes back
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    When the pen taps the tool "undo"
    Then the pad has 1 stroke
    And the paper is "strokes"
    And the paper is bare at (35,30)

  # With the finger, a tap paints and a rest loads the brush

  Scenario: With the finger, the drop is empty
    Given a pad where the finger draws
    Then the brush drops "empty" after a stroke

  Scenario: With the finger, a tap of a finger on paint lays a dot and picks nothing
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When one finger taps (35,10)
    Then the paper holds the color of the "blue" well at (35,10)
    And the brush holds the color of the "blue" well

  Scenario: With the finger, a rest of 580 ms on paint loads a full brush of it
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen made the paper wet with the drop "empty"
    When one finger stays 580 ms at (35,10)
    Then the brush holds the color of the "red" well with a full load
    And a drop above the finger shows the color of the "red" well

  Scenario: With the finger, a rest of 380 ms loads half the brush
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen made the paper wet with the drop "empty"
    When one finger stays 380 ms at (35,10)
    Then the brush has a load of about 0.5

  Scenario: With the finger, a rest on bare paper loads the color of the pen
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 580 ms at (200,200)
    Then the brush holds the color of the "blue" well with a full load
    And the paper is bare at (200,200)
