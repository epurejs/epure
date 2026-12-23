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
  load and mixes it into the paint that is there: a full brush covers it,
  and a brush with less paint mixes into it, the less the farther from its
  center. A cell holds one layer of paint, with its amount. Refused (Anna,
  2026-12-22): a touch that laid at most 70% over paint, so the paint under
  it showed through each new stroke, as layers. A brush with a load of a
  half or more keeps its pure color: it takes none of the paint under it.
  Under a half, it takes more and more of that paint. A full brush is
  empty after 600 pad units of strokes, as
  the board (Anna, 2026-12-22; 1500 before). An empty brush lays nothing on
  bare paper and only mixes the paint that it crosses. The pressure sets
  the width of the brush, as it sets the width of the ink, with the same
  rule for the start of a contact: the brush lays nothing until the pen
  moves 3 units or stays 150 ms, and the start takes the pressure of that
  moment (Anna, 2026-12-22: the first ms press hard, so a line started with
  a dot). The fill paints the shape it draws with the brush, as wet paint.

  The brush is as wide as the width, with no limit. Refused: a brush that
  stopped at 96 units, which froze a phone on the CPU: the GPU mixes a
  wide brush.

  The drop of the brush options says how the brush refills. Empty: never,
  and the lift of a line empties the brush. The choice of the empty drop
  empties the brush at once, and a tap on a color fills it. Half: at each pen
  up, with the pen's color and a full load. Refused (Anna, 2026-12-23): a
  refill with the color the brush held at the lift. Full: the load never runs out,
  and the pen up refills the color as with half. Half is the default.

  The eraser takes the paint off its band. A tile that it leaves bare goes,
  its picture of ink too, so it no longer counts in the budget (Anna,
  2026-12-23). With the eraser on, a touch on the color or the line button
  turns it off, then opens the ring or dials the line. Undo and redo bring the paint
  back. When the paper dries, the paint stays, and new ink lies above it.
  The play page allows wet paper, and keeps the paint in the browser.

  The view runs these rules on the GPU when it can draw into float
  textures (`EXT_color_buffer_float`): each tile is a texture, and the brush
  stays there during a stroke and comes back at the lift. The cells come
  back to the CPU only when something reads them: the eyedropper, a rest of
  the finger, the save. The scenarios run the rules on the CPU, and the
  page `wet.html` paints the same strokes both ways and compares them.
  Refused: the mix on the CPU, which froze a phone under a wide brush.
  A lost GPU context loses the paint that only the GPU held.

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

  With the option `finger`, the switch to wet turns the ink into paint: the
  selection, or all the ink when nothing is selected. The ink becomes
  pixels in the tiles that it meets, and only there, at the sharpness of
  the screen at zoom 1, whatever the zoom: a zoom past it shows the pixels.
  A brush mixes only the cells it touches. New ink on dry paper is vector
  again, above the paint, until the next switch soaks it (Anna,
  2026-12-23).

  A tile with a picture costs about 2.75 MiB of the GPU at 3 pixels for a
  pad unit, and the paper holds 100 of them at most. A line whose tiles are
  all wet already costs nothing: it always soaks (Anna, 2026-12-23). The
  other lines soak while the budget has room, the nearest the middle of the
  screen first; the rest stay ink, and the pad says how many: "The phone
  holds no more wet paper. 3 lines stay ink." The paper turns wet all the
  same. Refused (Anna, 2026-12-23): a zone of the budget's size that a
  finger moved, with a check and a cross. The switch is one moment
  of undo: its undo gives the strokes back, and the paper is dry.
  Refused: a brush that soaks the ink only where it passes, for the
  phone, since the ink painted again by a wet brush changed the image.

  With the option `finger`, the drop is half, as without it (Anna,
  2026-12-22: it was empty). With the drop empty, the lift of a gesture that
  laid paint empties the brush (Anna, 2026-12-23); a rest that loaded the
  brush keeps its paint. Refused (Anna, 2026-12-23): an empty drop where
  the brush kept its paint at the lift, as on the board. A tap of a finger lays a dot, on paint too; on the board, a tap
  loads the brush. Refused: a tap on the paper that filled the brush. A finger that rests loads the brush, the longer the more,
  until it moves: the load starts after 330 ms, the hold of a ring, and is
  full 1000 ms later. The brush at the start of the rest decides (Anna,
  2026-12-22): under 30% of paint it fills, over 70% it empties at the same
  speed, and between it stays as it is (Anna, 2026-12-22: 180 and 400 ms, then 600 ms, were too fast).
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

  Scenario: A full brush is empty after 600 units of strokes
    Given the pen tapped the "red" well
    When the pen writes through "(0,10) (600,10)" without lifting
    Then the brush is empty

  Scenario: With the board's curve, a brush with 60% of paint covers at its center
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the brush holds the color of the "blue" well with a load of 0.6
    When the pen draws through "(35,0) (35,20)"
    Then the paper holds the color of the "blue" well at (35,10)

  Scenario: A brush under half a load through another paint mixes them
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(400,40) (100,40) (35,10) (90,10)"
    Then the paper at (50,10) holds a mix of the "red" and the "blue" wells

  Scenario: A full brush keeps its pure color across another paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(35,10) (60,10)" without lifting
    Then the brush holds the color of the "blue" well

  Scenario: A full brush covers the paint under it, as on the board
    Given the pen tapped the "red" well
    And the pen drew through "(10,10.5) (60,10.5)"
    And the pen tapped the "blue" well
    When the pen draws through "(35.5,0) (35.5,20)"
    Then the paper holds the color of the "blue" well at (35,10)

  Scenario: A brush under half a load takes some of the paint it crosses
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(400,40) (100,40) (35,10) (60,10)" without lifting
    Then the brush holds a mix of the "red" and the "blue" wells

  Scenario: A stroke on the board spends the brush of the wet paper
    Given the drop is "empty"
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,50)"
    Then the brush has a load of about 0.5

  Scenario: A brush 200 wide lays paint 200 wide
    Given the setting "width" is 200
    And the pen tapped the "red" well
    When the pen draws through "(0,200) (300,200)"
    Then the paper holds the color of the "red" well at (150,290)
    And the paper is bare at (150,305)
    And the setting "width" reads 200

  # The fill

  Scenario: The fill paints the shape with the brush, as wet paint
    Given the pen tapped the "red" well
    And the pen takes the fill
    When the pen draws through "(10,10) (60,10) (60,60) (10,60) (10,10)"
    Then the paper holds the color of the "red" well at (35,35)
    And the paper is bare at (80,35)
    And the pad has 0 strokes

  Scenario: Over paint, a brush with less paint mixes the fill
    Given the pen tapped the "red" well
    And the pen drew through "(0,35) (100,35)"
    And the pen tapped the "blue" well
    And the brush holds the color of the "blue" well with a load of 0.2
    And the pen takes the fill
    When the pen draws through "(10,10) (60,10) (60,60) (10,60) (10,10)"
    Then the paper at (35,35) holds a mix of the "red" and the "blue" wells

  Scenario: Undo takes the fill away, and redo lays it again
    Given the pen tapped the "red" well
    And the pen takes the fill
    And the pen drew through "(10,10) (60,10) (60,60) (10,60) (10,10)"
    When the pen taps the tool "undo"
    Then the paper is bare at (35,35)
    When the pen taps the tool "redo"
    Then the paper holds the color of the "red" well at (35,35)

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

  Scenario: Empty does not refill the brush along a line
    Given the drop is "empty"
    And the pen tapped the "red" well
    When the pen writes through "(0,10) (100,10) (200,10) (300,10)" without lifting
    Then the brush has a load of about 0.5
  Scenario: With the drop empty, the lift of a line on paint empties the brush
    Given the pen tapped the "red" well
    And the pen drew through "(0,10) (300,10)"
    And the drop is "empty"
    And the pen tapped the "blue" well
    When the pen draws through "(0,10) (300,10)"
    Then the brush is empty

  Scenario: An empty brush lays nothing on bare paper
    Given the drop is "empty"
    And the pen tapped the "red" well
    And the pen drew through "(0,10) (600,10)"
    When the pen draws through "(10,40) (60,40)"
    Then the paper is bare at (35,40)

  Scenario: A tap on a well fills an empty brush
    Given the drop is "empty"
    And the pen tapped the "red" well
    And the pen drew through "(0,10) (600,10)"
    When the pen taps the "red" well
    Then the brush holds the color of the "red" well with a full load

  Scenario: Half gives the brush the pen's color with a full load at the pen up
    Given the drop is "half"
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(35,10) (60,10)"
    Then the brush holds the color of the "blue" well with a full load

  Scenario: Half fills the brush again with the pen's color, not with the mix it took
    Given the drop is "half"
    And the pen tapped the "blue" well
    And the pen drew through "(10,10.5) (60,10.5)"
    And the pen tapped the "red" well
    And the brush holds the color of the "red" well with a load of 0.4
    When the pen draws through "(35.5,10.5) (42,10.5)"
    Then the brush holds the color of the "red" well with a full load

  Scenario: Full never runs out along a stroke
    Given the drop is "full"
    And the pen tapped the "red" well
    When the pen writes through "(0,10) (3000,10)" without lifting
    Then the brush has a load of about 1
    And the paper holds the color of the "red" well at (2990,10)

  # The mixing modes: each touch mixes the cell toward what the mode makes
  # of the paint and of the cell as it was before the stroke. The paper
  # keeps one layer. Refused (Anna, 2026-12-22): the modes of the edges,
  # which needed a second layer for the stroke, too slow live.

  Scenario: Over is the mode at the start
    Then the setting "mix" reads "over"

  Scenario: Multiply darkens the paint under the stroke
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the mixing mode is "multiply"
    When the pen draws through "(35,0) (35,20)"
    Then the paper at (35,10) is darker than the "blue" well
    And the paper holds the color of the "blue" well at (35,18)

  Scenario: Undo and redo lay the mode again
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the mixing mode is "multiply"
    And the pen drew through "(35,0) (35,20)"
    When the pen taps the tool "undo"
    And the pen taps the tool "redo"
    Then the paper at (35,10) is darker than the "blue" well

  # The eraser, undo and redo

  Scenario: The eraser takes the paint off
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the tool "eraser"
    When the pen draws through "(30,0) (30,20)"
    Then the paper is bare at (30,10)

  Scenario: The eraser takes away a tile it leaves bare
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the tool "eraser"
    When the pen draws through "(0,10) (70,10)"
    Then the paper has no tile

  Scenario: The eraser keeps a tile that still holds paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen drew through "(10,50) (60,50)"
    And the pen tapped the tool "eraser"
    When the pen draws through "(0,10) (70,10)"
    Then the paper has 1 tile

  Scenario: Undo gives back a tile that the eraser took away
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the tool "eraser"
    And the pen drew through "(0,10) (70,10)"
    When the pen taps the tool "undo"
    Then the paper has 1 tile
    And the paper holds the color of the "red" well at (35,10)

  Scenario: With the finger, the eraser frees a wet tile it empties
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    And the pen tapped the tool "eraser"
    When the pen draws through "(0,30) (70,30)"
    Then the paper has 0 tiles with a picture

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
    When the pen draws 70 lines of paint, 256 units apart, from (10,300) down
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
    And the pen drew through "(10,30.5) (60,30.5)"
    And the pen made the paper wet with the drop "half"
    And the pen tapped the "blue" well
    When the pen draws through "(35.5,0) (35.5,60)"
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

  # With the finger, the switch to wet soaks the ink into tiles

  Scenario: With the finger, the switch to wet soaks only the tiles that hold ink
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(3000,30) (3050,30)"
    When the pen makes the paper wet with the drop "half"
    Then the pad has 0 strokes
    And the paper has 2 tiles with a picture
    And the paper holds the color of the "red" well at (3025,30)
    And the paper is bare at (1500,30)

  Scenario: With the finger, the switch to wet soaks the selection alone
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(10,60) (60,60)"
    And the stroke through (35,30) is selected
    When the pen makes the paper wet with the drop "half"
    Then the pad has 1 stroke
    And the paper holds the color of the "red" well at (35,30)
    And the paper is bare at (35,60)

  Scenario: With the finger, a second switch to wet soaks the new ink
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    And the paper is dry
    And the pen tapped the "blue" well
    And the pen drew through "(10,60) (60,60)"
    When the pen makes the paper wet with the drop "half"
    Then the pad has 0 strokes
    And the paper holds the color of the "red" well at (35,30)
    And the paper holds the color of the "blue" well at (35,60)

  # Over the budget of tiles, wet what fits

  Scenario: Over the budget, the switch soaks what fits and the rest stays ink
    Given a pad where the finger draws
    And the paper is dry
    And the budget of the switch is 4 tiles
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(300,30) (350,30)"
    And the pen drew through "(600,30) (650,30)"
    And the pen drew through "(900,30) (950,30)"
    And the pen drew through "(1200,30) (1250,30)"
    When the pen makes the paper wet with the drop "half"
    Then the paper is "wet"
    And the pad has 1 stroke
    And the paper has 4 tiles with a picture
    And the paper is bare at (1225,30)
    And the pad says "The phone holds no more wet paper. 1 line stays ink."

  Scenario: A line in tiles already wet soaks again for free
    Given a pad where the finger draws
    And the paper is dry
    And the budget of the switch is 1 tiles
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    And the paper is dry
    And the pen tapped the "blue" well
    And the pen drew through "(10,60) (60,60)"
    And the pen drew through "(300,30) (350,30)"
    When the pen makes the paper wet with the drop "half"
    Then the pad has 1 stroke
    And the paper holds the color of the "blue" well at (35,60)
    And the paper has 1 tiles with a picture
    And the pad says "The phone holds no more wet paper. 1 line stays ink."

  Scenario: Within the budget, the switch says nothing
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen makes the paper wet with the drop "half"
    Then the pad has 0 strokes
    And the pad says nothing

  # Opacity: a stroke covers at most its opacity over the paint it had
  # before, as the preview of the width shows it. A second stroke adds
  # more (Anna, 2026-12-21).

  Scenario: A tap at 40% covers 40% of bare paper
    Given the pen tapped the "red" well
    And the setting "opacity" is 0.4
    When the pen taps at (40,40)
    Then the paper at (40,40) holds 0.4 of paint

  Scenario: A finger that stays 300 ms at 40% covers no more than a tap
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the setting "opacity" is 0.4
    When one finger stays 300 ms at (40,40) and lifts
    Then the paper at (40,40) holds 0.4 of paint

  Scenario: A second tap at 40% covers 64%
    Given the pen tapped the "red" well
    And the setting "opacity" is 0.4
    And the pen tapped at (40,40)
    When the pen taps at (40,40)
    Then the paper at (40,40) holds 0.64 of paint

  Scenario: A line at 40% over paint moves its color by 40% at most
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the setting "opacity" is 0.4
    When the pen draws through "(35,0) (35,20)"
    Then the paper at (35,10) holds a color at most 0.4 of the way from the "red" to the "blue" well

  # With the finger, a tap paints and a rest loads the brush. On the paper,
  # only an empty brush loads: a brush with paint lays it (Anna,
  # 2026-12-21).

  Scenario: With the finger and the gravity, the tilt gives the brush its width, as the preview
    Given a pad where the finger draws
    And the setting "gravity" is on
    And the setting "width" is 4
    And the pen tapped the "red" well
    When the finger draws through "(10,40) (100,40)" with the phone 50° up
    Then the paper holds the color of the "red" well at (50,48)
    And the paper is bare at (50,52)

  Scenario: With the finger, the drop is half, as without it
    Given a pad where the finger draws
    Then the brush drops "half" after a stroke

  Scenario: With the finger, a tap of a finger on paint lays a dot
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When one finger taps (35,10)
    Then the paper holds the color of the "blue" well at (35,10)

  Scenario: With the finger, a tap of a finger on bare paper lays a dot
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger taps (35,40)
    Then the paper holds the color of the "blue" well at (35,40)

  Scenario: With the finger and the drop empty, the lift of a line on paint empties the brush
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the drop is "empty"
    And the pen tapped the "blue" well
    When the pen draws through "(10,10) (60,10)"
    Then the brush is empty

  Scenario: With the finger and the drop empty, a rest that loads keeps its paint at the lift
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (35,10) and lifts
    Then the brush holds the color of the "red" well with a full load

  Scenario: With the finger, a rest of 1330 ms on paint loads a full brush of it
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (35,10)
    Then the brush holds the color of the "red" well with a full load
    And a drop above the finger shows the color of the "red" well

  Scenario: With the finger, a rest with paint in the brush empties it
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger stays 1330 ms at (200,200) and lifts
    Then the brush has a load of about 0
    And the paper is bare at (200,200)

  Scenario: With the finger, a rest fills a brush under 30% of paint
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the brush holds the color of the "blue" well with a load of 0.2
    When one finger stays 1330 ms at (35,10)
    Then the brush has a load of about 1

  Scenario: With the finger, a rest between 30% and 70% of paint leaves the brush
    Given a pad where the finger draws
    And the brush holds the color of the "blue" well with a load of 0.5
    When one finger stays 1330 ms at (200,200)
    Then the brush has a load of about 0.5

  Scenario: With the finger, a rest empties the brush as fast as a rest fills it
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger stays 830 ms at (200,200)
    Then the brush has a load of about 0.5

  Scenario: With the finger, a rest of 830 ms loads half the brush
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen made the paper wet with the drop "empty"
    When one finger stays 830 ms at (35,10)
    Then the brush has a load of about 0.5

  Scenario: With the finger, the color and line buttons show the paint of the brush
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (35,10)
    Then the color button shows the color of the "red" well

  Scenario: With the finger, a rest on bare paper loads the color of the pen
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (200,200)
    Then the brush holds the color of the "blue" well with a full load
    And the paper is bare at (200,200)
