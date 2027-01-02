Feature: Wet paper

  The option wet of the paint options makes the whole page wet, and a
  second tap makes it dry. A well keeps no drop, and a tap on a well
  leaves the paper as it is. Refused: a drop in a well, which made the
  paper wet or dry at each tap on a well: wet paper is the whole page's,
  or none. On wet paper,
  the pen lays paint, not strokes. The paint lies under the ink, in square
  cells, and a cell is one pixel of the screen at 100%: 3 by 3 cells for a pad
  unit on a phone, 2 by 2 on an iPad. All inks have this resolution, and a line
  turned into pixels too (Anna, 2026-12-29). A zoom shows the cells as squares.
  Refused, all by Anna on 2026-12-29: one cell for a unit, with a small picture in
  the cells of a line turned into pixels, so that gouache had half its pixels;
  an edge that the view smooths, which tore mixed paint at a large zoom; a
  blend of the cells. A drawing keeps its resolution on another device. The cells come in
  tiles of 256 by 256 units, made where the brush first lays paint.

  The brush has a color and a load. It is one brush with the board: a
  stroke on the board spends the load that the paper gets, and the other
  way. A tap on a well fills the brush with the color of the well. The
  paper takes the paint rules of the board. Each touch lays paint from the
  load and mixes it into the paint that is there: a full brush covers it,
  and a brush with less paint mixes into it, the less the farther from its
  center. A cell holds one layer of paint, with its amount. Refused (Anna,
  2026-12-22): a touch that laid at most 70% over paint, so the paint under
  it showed through each new stroke, as layers. A brush with a load of
  0.95 or more keeps its pure color: it takes none of the paint under it.
  Under 0.95, it takes more and more of that paint, the most from 0.72, so a
  full brush mixes after 5% of its length, the most after 28%. A full brush is empty
  after 1000 × (width / 100)^0.3 pad units of strokes: 265 at a width of 1.2, 760 at 40
  (Anna, 2026-12-26). Refused: 600 units for every width, where a wide line ended after
  its own width; 10 widths and at least 200 units, where a thin line was too
  short. On bare paper, the end of a line starts at a fifth of its length: it
  narrows to 40%, gets soft across by `1 - r^p`, with p from 10 to 1, and fades
  out. Refused: a hard point. An empty brush lays nothing of its own on
  bare paper: it mixes the paint that it crosses, and the smudge mixes it with
  the bare paper too. The paint that it
  crosses turns it into the smudge until the lift, so its line fades past the
  paint (Anna, 2026-12-26). Refused: a load of 35% from the paint, laid as a hard
  line that ends in a point. The pressure sets
  the width of the brush, as it sets the width of the ink, with the same
  rule for the start of a contact: the brush lays nothing until the pen
  moves 3 units or stays 150 ms, and the start takes the pressure of that
  moment (Anna, 2026-12-22: the first ms press hard, so a line started with
  a dot). The fill paints the shape it draws with the brush, as wet paint.

  The brush is as wide as the width, with no limit. Refused: a brush that
  stopped at 96 units, which froze a phone on the CPU: the GPU mixes a
  wide brush.

  The drop is the refill of the brush, a toggle (Anna, 2026-12-23). "Empty"
  is the smudge: each lift cleans the brush (Anna, 2026-12-26). Refused: a brush
  that stays dirty, which felt like dirty fingers. "Half" is
  the refill: the brush empties along the line, and each pen up fills it
  with the pen's color. A tap goes from one to the other. The refill fills
  the brush at once, and the smudge cleans it. The smudge spends its paint
  half as fast: a smudge from the ink goes twice as far on bare paper (Anna,
  2026-12-23). A hold cleans the brush, also
  a dirty one. The drop shows the color of the refill: the last one set, and
  not the one the brush took. A color chosen in the tray fills the brush and
  puts the refill on; a tap on the board does too. A long press that fills
  the brush keeps the drop: with the smudge, it does not refill (Anna,
  2026-12-23). The drop is half at the start. Refused (Anna, 2026-12-23):
  three levels, with "full" for paint without end; a lift that empties the
  brush; a refill with the color the brush held at the lift.

  The eraser takes the paint off its band. A tile that it leaves bare goes,
  so it no longer counts in the budget (Anna,
  2026-12-23). With the eraser on, a touch on the color button turns
  it off, then opens the ring, and the line button sets the eraser. Undo and redo bring the paint
  back. When the paper dries, the paint stays, and new ink lies above it.
  The play page allows wet paper, and keeps the paint in the pen file.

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
  paint, since one switch would lose the strokes.

  Vector lines become pixels only when the person
  asks (Anna, 2026-12-24): the switch to wet converts nothing, and the
  vector lines stay above the paint. On each pad, the
  rectangle of the mixing modes has a row above them that turns the selected lines into
  pixels, or all of them with no selection, whatever the brush (Anna, 2027-01-01). A slide
  there and a lift, or a tap, does it. Refused: a hold on the mix button that offered only the pixels. Refused (Anna, 2026-12-30): a tap that
  turned the selected lines into pixels, which hid their mixing mode. Refused (Anna, 2026-12-26): a hold that did it at
  once, which nothing showed. The pen then paints, with its last brush. Refused: a pen that
  still drew vector lines after it. Refused: a switch to wet that turned
  all the ink into paint. The ink becomes
  pixels in the tiles that it meets, and only there: each is a cell of
  paint, whatever the zoom, and a brush mixes it as it mixes gouache.

  A tile costs 2 MB of the GPU with 2 by 2 cells for a pad unit, and 4.5 MB
  with 3 by 3. Lines make tiles up to 100 on an iPad, and up to 60 on a phone,
  with the tiles of gouache among them. A line whose tiles are
  all wet already costs nothing: it always soaks (Anna, 2026-12-23). The
  other lines soak while the budget has room, the nearest the middle of the
  screen first; the rest stay ink, and the pad says how many: "The device
  holds no more wet paper. 3 lines stay ink." Refused (Anna, 2026-12-23): a zone of the budget's size that a
  finger moved, with a check and a cross. The change to pixels is one moment
  of undo: its undo gives the strokes back.
  Refused: a brush that soaks the ink only where it passes, for the
  phone, since the ink painted again by a wet brush changed the image.

  The pen rests as a finger does, with the option `finger` or without it
  (Anna, 2026-12-23): a pen that stays still on wet paper takes its dot
  back after 330 ms, and loads or empties the brush, by the same rule. The
  lift keeps the level, also with the refill on: a long press on bare paper
  spends the paint in excess, and the brush goes on half empty. A shorter
  touch lays its dot. On dry paper, the pen only writes. After a rest, the
  pen or the finger is a picker until it lifts (Anna, 2026-12-23): it
  roams and draws nothing, the brush keeps its level while it moves, and
  each new rest goes on loading or emptying it from there. On paint, it
  picks: the pen and the brush take the color, and the brush its level. Refused: a move after a rest that
  started a line again. The rest starts
  from the level the touch reached: a still pen spends paint, and the brush
  does not jump back to full (Anna, 2026-12-23).

  With the option `finger`, the refill is on, as without it. A tap of a finger lays a dot, on paint too; on the board, a tap
  loads the brush. Refused: a tap on the paper that filled the brush. A finger that rests loads the brush, the longer the more,
  until it moves: the load starts after 330 ms, the hold of a ring, and is
  full 1000 ms later. The brush at the start of the rest decides (Anna,
  2026-12-23): over 70% of paint it empties, and else it fills, at the same
  speed. Refused: a brush between 30%
  and 70% that stays as it is, as on the board (Anna, 2026-12-22: 180 and 400 ms, then 600 ms, were too fast).
  On paint, the brush takes that paint alone, and the pen takes its color:
  the refill then gives it again. On bare paper, it takes the color of the
  pen. A rest that fills keeps the drop. The lift of a rest keeps the
  level of the brush, also when the finger rolls and draws a small line as
  it lifts (Anna, 2026-12-23: the lift filled the brush). A drop above the finger shows the paint of the brush.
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

  Scenario: On an iPad, the paint lies in cells of half a unit
    Given a screen with 2 pixels for a unit
    And the pen tapped the "red" well
    And the setting "width" is 0.5
    When the pen draws through "(10.25,10.25) (40.25,10.25)"
    Then the paper is bare at (20.25,10.75)

  Scenario: The thinnest brush draws a line of one pixel, with 1 for a unit
    Given a screen with 1 pixels for a unit
    And the pen tapped the "red" well
    And the setting "width" is 1
    When the pen draws through "(10,10.5) (40,10.5)"
    Then the paint of the column 20 is 1 cells high

  Scenario: The thinnest brush draws a line of one pixel, with 2 for a unit
    Given a screen with 2 pixels for a unit
    And the pen tapped the "red" well
    And the setting "width" is 0.5
    When the pen draws through "(10,10.25) (40,10.25)"
    Then the paint of the column 20 is 1 cells high

  Scenario: The thinnest brush draws a line of one pixel, with 3 for a unit
    Given a screen with 3 pixels for a unit
    And the pen tapped the "red" well
    And the setting "width" is 0.33
    When the pen draws through "(10,10.16667) (40,10.16667)"
    Then the paint of the column 20 is 1 cells high

  Scenario: A line is as wide as its width, with 1 pixels for a unit
    Given a screen with 1 pixels for a unit
    And the setting "width" is 12
    And the pen tapped the "red" well
    When the pen draws through "(10,30) (40,30)"
    Then the paint of the column 20 is about 12 units high

  Scenario: A line is as wide as its width, with 2 pixels for a unit
    Given a screen with 2 pixels for a unit
    And the setting "width" is 12
    And the pen tapped the "red" well
    When the pen draws through "(10,30) (40,30)"
    Then the paint of the column 20 is about 12 units high

  Scenario: A line is as wide as its width, with 3 pixels for a unit
    Given a screen with 3 pixels for a unit
    And the setting "width" is 12
    And the pen tapped the "red" well
    When the pen draws through "(10,30) (40,30)"
    Then the paint of the column 20 is about 12 units high

  Scenario: The paint lies in cells of one unit, with one pixel for a unit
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

  # The length of a line is a power of its width. From a fifth of the length on, its
  # end gets narrow, soft and light (Anna, 2026-12-26). Refused: 600 units for
  # every width. Refused: a hard point. Refused: the smudge as the end of a line,
  # with a round front.

  Scenario: A brush 4 wide spends half its paint in 190 units
    Given the setting "width" is 4
    And the pen tapped the "red" well
    When the pen writes through "(0,200) (190,200)" without lifting
    Then the brush has a load of about 0.5

  Scenario: A brush 40 wide spends half its paint in 380 units
    Given the setting "width" is 40
    And the pen tapped the "red" well
    When the pen writes through "(0,200) (380,200)" without lifting
    Then the brush has a load of about 0.5

  Scenario: A brush 100 wide spends half its paint in 500 units
    Given the setting "width" is 100
    And the pen tapped the "red" well
    When the pen writes through "(0,200) (500,200)" without lifting
    Then the brush has a load of about 0.5

  Scenario: A thin line is 270 units long
    Given the pen tapped the "red" well
    When the pen writes through "(0,10) (270,10)" without lifting
    Then the brush is empty

  Scenario: The end of a line fades and gets narrow
    Given the setting "width" is 40
    And the pen tapped the "red" well
    When the pen draws through "(0,200) (760,200)"
    Then the paper at (60,200) holds 1 of paint
    And the paper at (60,215) holds between 0.9 and 1 of paint
    And the paper at (456,200) holds between 0.4 and 0.6 of paint
    And the paper is bare at (456,217)
    And the paper at (722,200) holds 0.05 of paint at most

  Scenario: The end of a line gets soft from its center to its edge
    Given the setting "width" is 40
    And the pen tapped the "red" well
    When the pen draws through "(0,200) (760,200)"
    Then the paper at (570,204) holds less paint than at (570,200)
    And the paper at (570,208) holds less paint than at (570,204)

  # The brush is an ellipse, with a flatness and an angle. Its outline is a little
  # irregular, and new at each touch. The
  # brush keeps its shape until the lift (Anna, 2026-12-26). Refused: an irregular
  # start that becomes a circle; an outline that changes slowly with the
  # clock. One value gives the
  # form: at 0 a circle, up to 30% more and more irregular, and from there to 100% flat.

  Scenario: A flat brush is thin along its long side
    Given the setting "width" is 40
    And the setting "form" is 1
    And the pen tapped the "red" well
    When the pen draws through "(40,200) (100,200)"
    Then the paper at (70,200) holds 1 of paint
    And the paper is bare at (70,208)

  Scenario: A flat brush is wide across its long side
    Given the setting "width" is 40
    And the setting "form" is 1
    And the pen tapped the "red" well
    When the pen draws through "(70,200) (70,260)"
    Then the paper at (84,230) holds between 0.9 and 1 of paint
    And the paper is bare at (93,230)

  Scenario: The angle turns the flat brush
    Given the setting "width" is 40
    And the setting "form" is 1
    And the setting "angle" is 90
    And the pen tapped the "red" well
    When the pen draws through "(70,200) (70,260)"
    Then the paper is bare at (78,230)

  Scenario: The brush has another outline at each touch
    Then two touches 100 ms apart have outlines at least 0.05 apart
    And two touches 0 ms apart have outlines at most 0.001 apart

  Scenario: At 0, the brush is a circle
    Then a brush with the form 0 is the same circle at each touch

  Scenario: Up to 30%, the brush gets irregular, and from there to 100% it gets flat
    Then a brush with the form 0.15 has a flatness of 0 and 0.5 of the irregularity
    And a brush with the form 0.3 has a flatness of 0 and 1 of the irregularity
    And a brush with the form 0.65 has a flatness of 0.5 and 1 of the irregularity
    And a brush with the form 1 has a flatness of 1 and 1 of the irregularity

  # The pen turns the brush along the line (Anna, 2026-12-26): its rotation, as the Apple
  # Pencil Pro gives it when a flag of Safari lets it out, else the direction of its
  # tilt. The angle of the shape adds to it. A pen that stands nearly straight has no
  # clear tilt, so the brush keeps the direction before.

  Scenario: The rotation of the pen turns the brush
    When the pen tells a rotation of 40, a tilt of 30 and a direction of 120 degrees
    Then the pen turns the brush by 40 degrees

  Scenario: Once the pen gave its rotation, a rotation of 0 counts
    Given the pen told a rotation of 40, a tilt of 30 and a direction of 120 degrees
    When the pen tells a rotation of 0, a tilt of 30 and a direction of 120 degrees
    Then the pen turns the brush by 0 degrees

  Scenario: With no rotation, the tilt of the pen turns the brush
    When the pen tells a rotation of 0, a tilt of 30 and a direction of 120 degrees
    Then the pen turns the brush by 120 degrees

  Scenario: A pen that stands straight keeps the direction before
    Given the pen told a rotation of 0, a tilt of 30 and a direction of 120 degrees
    When the pen tells a rotation of 0, a tilt of 5 and a direction of 300 degrees
    Then the pen turns the brush by 120 degrees

  Scenario: The brush turns the short way round
    Then a pen that turns from 350 to 10 degrees turns the brush by 20 degrees

  Scenario: A flat brush that the pen turns goes from thin to wide
    Given the setting "width" is 60
    And the setting "form" is 1
    And the pen tapped the "red" well
    When the pen draws from (40,200) to (160,200) while it turns from 0 to 90 degrees
    Then the paper is bare at (60,220)
    And the paper at (150,215) holds between 0.8 and 1 of paint

  Scenario: A brush with 97% of paint covers at its center
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the brush holds the color of the "blue" well with a load of 0.97
    When the pen draws through "(35,6) (35,14)"
    Then the paper holds the color of the "blue" well at (35,10)

  Scenario: A thin full brush mixes with the paint it crosses after 13 units
    Given the pen tapped the "red" well
    And the pen drew through "(100,10) (160,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(85,10) (118,10)" without lifting
    Then the brush holds a mix of the "red" and the "blue" wells

  Scenario: A brush under half a load through another paint mixes them
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen draws through "(133,40) (100,40) (49,10.5) (90,10.5)"
    Then the paper at (50,10) holds a mix of the "red" and the "blue" wells

  Scenario: A full brush keeps its pure color across another paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen writes through "(52,10) (60,10)" without lifting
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
    When the pen writes through "(163,40) (100,40) (57,10.5) (60,10.5)" without lifting
    Then the brush holds a mix of the "red" and the "blue" wells

  Scenario: A stroke on the board spends the brush of the wet paper
    Given the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (130,20)"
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

  Scenario: The refill is on at the start
    Then the brush drops "half" after a stroke

  Scenario: A tap on the paint button cleans the brush, and the refill goes off
    Given the pen tapped the "red" well
    When the pen taps the paint button
    Then the brush holds no paint
    And the brush drops "empty" after a stroke

  Scenario: A tap on the paint button of the smudge fills the brush with the last color set, and the refill goes on
    Given the pen tapped the "blue" well
    And the pen drew through "(10,10) (60,10)"
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 0.2
    When the pen taps the paint button
    Then the brush holds the color of the "blue" well with a full load
    And the brush drops "half" after a stroke

  Scenario: A color chosen with the smudge fills the brush and puts the refill on
    Given the drop is "empty"
    When the pen taps the "red" well
    Then the brush holds the color of the "red" well with a full load
    And the brush drops "half" after a stroke

  Scenario: A drop saved as "full" reads as the refill
    Given the drop is "full"
    And the pen tapped the "red" well
    When the pen writes through "(0,10) (300,10) (600,10)" without lifting
    Then the brush has a load of about 0

  Scenario: Empty does not refill the brush along a line, and spends half as fast
    Given the pen tapped the "red" well
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 1
    When the pen writes through "(0,10) (130,10) (265,10)" without lifting
    Then the brush has a load of about 0.5

  Scenario: With the smudge, the lift cleans the brush
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0.5
    When the pen draws through "(30,10.5) (33,10.5)"
    Then the brush holds no paint
    And the brush drops "empty" after a stroke

  Scenario: An empty brush lays nothing before it meets the ink
    Given the setting "width" is 20
    And the pen tapped the "red" well
    And the pen drew through "(60,0) (60,80)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(10,40) (100,40)"
    Then the paper is bare at (28,40)
    And the paper holds the color of the "red" well at (46,40)
    And the paper holds the color of the "red" well at (60,40)
    And the paper holds the color of the "red" well at (75,40)

  # A brush whose load goes from 72% down to 35% turns into the smudge at the first
  # paint it meets, until the lift (Anna, 2026-12-26). An earlier pass of the stroke
  # counts as paint. Refused: an empty brush that took a load from the paint and
  # laid it as a hard band, so an edge stayed sharp, and its line ended in a point.

  Scenario: An empty brush that leaves the paint fades as the smudge
    Given the setting "width" is 32
    And the drop is "half"
    And the pen tapped the "red" well
    And the pen drew through "(0,40) (60,40)"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(30,40) (300,40)"
    Then the paper at (80,40) holds between 0.5 and 0.95 of paint
    And the paper at (280,40) holds 0.15 of paint at most

  Scenario: In one stroke, a brush that comes back over its own line smudges its edge
    Given the setting "width" is 32
    And the drop is "half"
    And the pen tapped the "red" well
    When the pen draws through "(20,40) (400,40) (20,40) (100,40) (100,75)"
    Then the paper at (100,40) holds between 0.6 and 1 of paint
    And the paper at (100,66) holds between 0.1 and 0.9 of paint

  # A brush that mixes holds 24 lanes across its way, each with its own color and
  # amount (Anna, 2026-12-26). Refused: one color for the whole brush, so a wide
  # smudge along lines made one round blur. Refused: 8 lanes, where a thin line fell
  # between two.

  Scenario: A wide smudge along two lines keeps them apart
    Given the setting "width" is 8
    And the pen tapped the "red" well
    And the pen drew through "(40,0) (40,60)"
    And the pen tapped the "blue" well
    And the pen drew through "(70,0) (70,60)"
    And the setting "width" is 60
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(55,20) (55,110)"
    Then the paper at (40,75) holds between 0.05 and 0.95 of paint
    And the paper holds the color of the "red" well at (40,75)
    And the paper is bare at (55,75)
    And the paper holds the color of the "blue" well at (70,75)

  Scenario: The way back of a smudge keeps its lanes on their side
    Given the setting "width" is 8
    And the pen tapped the "red" well
    And the pen drew through "(40,40) (40,100)"
    And the setting "width" is 60
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(55,60) (55,130) (55,60) (55,130)"
    Then the paper at (40,115) holds between 0.05 and 0.95 of paint
    And the paper is bare at (70,115)

  # On a phone, the brush has 3 lanes: 24 were too slow there. Refused: one lane,
  # which mixed the two lines (Anna, 2026-12-29).

  Scenario: On a phone, a wide smudge along two lines keeps each on its side
    Given the paper is that of a phone
    And the setting "width" is 8
    And the pen tapped the "red" well
    And the pen drew through "(40,0) (40,60)"
    And the pen tapped the "blue" well
    And the pen drew through "(70,0) (70,60)"
    And the setting "width" is 60
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(55,20) (55,110)"
    Then the paper at (40,75) holds between 0.03 and 0.95 of paint
    And the paper holds the color of the "red" well at (40,75)
    And the paper at (70,75) holds between 0.03 and 0.95 of paint
    And the paper holds the color of the "blue" well at (70,75)

  # Transparent is a color for a brush that mixes (Anna, 2026-12-26): the smudge
  # always, and the refill once it met paint. Refused: a
  # smudge that drags each cell under it, since the smudge works well on ink.

  Scenario: The smudge out of the paint fades into bare paper
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(0,40) (60,40)"
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 0
    When the pen draws through "(40,40) (230,40)"
    Then the paper at (100,40) holds between 0.3 and 0.7 of paint
    And the paper at (140,40) holds less paint than at (100,40)
    And the paper at (225,40) holds 0.15 of paint at most
    And the paper holds the color of the "red" well at (100,40)

  # The smudge moves the paint: each lane holds the mean of what lies under it, bare
  # paper too, and the cells go toward this mean, up or down. So the edges get
  # soft on both sides, and the total paint stays (Anna, 2026-12-26). The lane also carries a
  # part of its paint farther. Refused: a cell that never loses paint: each shape kept its
  # hard outline under the smudge, as on glass. Refused: a brush that pulls the paint down
  # to its own amount, which erased the ink.

  Scenario: The smudge from bare paper softens both sides of an edge
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(40,40) (150,40)"
    Then the paper at (92,40) holds between 0.3 and 0.95 of paint
    And the paper at (78,40) holds between 0.05 and 0.7 of paint
    And the paper at (92,40) holds less paint than at (140,40)

  Scenario: Many smudges from bare paper keep the total paint
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    And the total paint is known
    When the pen draws 20 times through "(40,40) (120,40)"
    Then the total paint is at least 96% of it

  Scenario: Between two paints, the smudge leaves nothing transparent
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the pen tapped the "blue" well
    And the pen drew through "(200,40) (300,40)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    When the pen draws through "(150,40) (240,40) (160,40) (240,40)"
    Then the paper at (160,40) holds 1 of paint
    And the paper at (200,40) holds 1 of paint
    And the paper at (235,40) holds 1 of paint

  Scenario: At 30%, the smudge takes at most 30% of the paint of a cell
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    And the setting "opacity" is 0.3
    When the pen draws through "(40,40) (100,40) (40,40) (100,40)"
    Then the paper at (90,40) holds between 0.69 and 0.99 of paint

  Scenario: Undo gives back the edge that the smudge softened
    Given the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the drop is "empty"
    And the brush holds the color of the "blue" well with a load of 0
    And the pen drew through "(40,40) (150,40)"
    When the pen taps the tool "undo"
    Then the paper at (92,40) holds 1 of paint
    And the paper is bare at (70,40)

  # The pen draws and the finger smudges (Anna, 2026-12-30): with the finger mode on, and
  # after a pencil came. The finger smudges as gouache, whatever the pen paints with:
  # the paint of ink and of the pencil goes into the wet paper first. The brush of the pen
  # keeps its color, its load and its style. The first 6 px of the finger smudge nothing, so
  # a tap still shows and hides the tray. A finger that rests loads nothing. The lines of the
  # pencil are dry for the brush of the pen. The finger takes a part of them, spreads it and
  # leaves traces, as on graphite. Refused: lines that stay dry for the finger too, and lines
  # that blur as gouache.

  Scenario: The finger smudges while the pen paints, and the pen keeps its brush
    Given a pad where the finger draws
    And a pencil came to the pad
    And the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the pen tapped the "blue" well
    When one finger draws through "(40,40) (150,40)"
    Then the paper at (92,40) holds between 0.3 and 0.95 of paint
    And the paper holds the color of the "red" well at (180,40)
    And the brush holds the color of the "blue" well with a full load
    And the brush drops "half" after a stroke
    And the paint button shows "gouache"
    When the pen draws through "(40,120) (100,120)"
    Then the paper holds the color of the "blue" well at (70,120)

  Scenario: The finger smudges with its own size, whatever the width of the pen
    Given a pad where the finger draws
    And a pencil came to the pad
    And the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    And the setting "width" is 2
    When one finger draws through "(150,-40) (150,100)"
    Then the paper at (137,60) holds between 0.01 and 0.95 of paint
    And the paper is bare at (120,60)

  Scenario: Undo takes back what the finger smudged
    Given a pad where the finger draws
    And a pencil came to the pad
    And the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    When one finger draws through "(40,40) (150,40)"
    And the pen taps the tool "undo"
    Then the paper at (92,40) holds 1 of paint
    And the paper is bare at (70,40)

  Scenario: A finger tap smudges nothing, and shows or hides the tray
    Given a pad where the finger draws
    And a pencil came to the pad
    When one finger taps (60,60)
    Then the tray hides or shows
    And the pad can undo "nothing"

  Scenario: A palm smudges nothing while the pen writes
    Given a pad where the finger draws
    And a pencil came to the pad
    And the setting "width" is 32
    And the pen tapped the "red" well
    And the pen drew through "(100,40) (200,40)"
    When the pen writes at (300,200), and a palm slides through "(40,40) (150,40)"
    Then the paper at (92,40) holds 1 of paint

  Scenario: The finger smudges the line of the pencil, and the pen keeps the pencil
    Given a pad where the finger draws
    And a pencil came to the pad
    And the pen took the brush "pencil"
    And the pen drew through "(10,30) (60,30)"
    When one finger draws through "(30,10) (30,50)"
    Then the paint of the brush is bare at (15,30)
    And the dry line at (30,30) shows by 0.45
    And the paper at (30,30) holds between 0.05 and 0.95 of paint
    And the dry line at (57,30) shows by 1
    And the paint button shows "pencil"
    When the pen draws through "(10,60) (60,60)"
    Then the brush holds 1 line of "pencil"

  Scenario: The smudge of the pencil moves its dry line
    Given a pad where the finger draws
    And the pen took the brush "pencil"
    And the pen drew through "(10,30) (60,30)"
    And the pen taps the paint button
    When the pen draws through "(30,10) (30,50)"
    Then the dry line at (30,30) shows by 0.45
    And the dry line at (15,30) shows by 1
    When the pen taps the paint button
    And the pen draws through "(10,60) (60,60)"
    Then the brush holds 1 line of "pencil"

  Scenario: Undo gives back the dry line that the finger smudged
    Given a pad where the finger draws
    And a pencil came to the pad
    And the pen took the brush "pencil"
    And the pen drew through "(10,30) (60,30)"
    When one finger draws through "(30,10) (30,50)"
    And the pen taps the tool "undo"
    Then the dry line at (30,30) shows by 1

  Scenario: Two fingers leave the line of the pencil as it is
    Given a pad where the finger draws
    And a pencil came to the pad
    And the pen took the brush "pencil"
    And the pen drew through "(10,30) (60,30)"
    When one finger draws through "(30,10) (30,30) (30,50)", and a second one comes after 100 ms
    Then the brush holds 1 line of "pencil"
    And the paint of the brush shows at (30,30)

  # Over paint, a brush that mixes is wet at 100%: it takes the paint and lays it
  # farther on. It gets drier with the opacity, down to 50% (Anna, 2026-12-26).
  # Refused: a dry brush at each opacity.

  Scenario: Over paint, an empty brush is wet at 100%
    Then a touch of an empty brush at 100% lays 0.5 of its paint at its center and 0.375 halfway to its edge

  Scenario: Over paint, an empty brush is dry at 50% and under
    Then a touch of an empty brush at 50% lays 0.2 of its paint at its center and 0.1 halfway to its edge
    And a touch of an empty brush at 30% lays 0.2 of its paint at its center and 0.1 halfway to its edge

  Scenario: A full brush covers the paint at each opacity
    Then a touch of a full brush lays all its paint at 100% and at 50%

  Scenario: An empty brush lays nothing on bare paper
    Given the pen tapped the "red" well
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 1
    And the pen drew through "(0,10) (1200,10)"
    When the pen draws through "(10,40) (60,40)"
    Then the paper is bare at (35,40)

  Scenario: A tap on a well fills an empty brush
    Given the pen tapped the "red" well
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 1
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

  # A brush that multiplies gets dirty: it takes the dark paint that it just made, and carries it
  # past the crossing. Over red, a green ends brown. Kept (Anna, 2027-01-01): "this makes the
  # brush more interesting and ill behaving, exactly what most digital drawing applications
  # miss". With over, the brush takes its own color, and stays clean. Refused: a brush that
  # keeps its own color when it multiplies.

  Scenario: A brush that multiplies carries the dark paint past the crossing
    Given the setting "width" is 20
    And the pen tapped the "red" well
    And the pen drew through "(10,150) (100,150)"
    And the pen tapped the "blue" well
    And the mixing mode is "multiply"
    When the pen draws through "(55,40) (55,200)"
    Then the paper at (55,190) is darker than the "blue" well

  Scenario: In the flat mode, 50% on the same color at 50% changes nothing
    Given the setting "width" is 20
    And the setting "opacity" is 0.5
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (100,40)"
    And the mixing mode is "flat"
    When the pen draws through "(55,0) (55,80)"
    Then the paper at (55,40) holds between 0.49 and 0.51 of paint
    And the paper at (55,15) holds between 0.49 and 0.51 of paint

  # The grain limits the whole stroke, as the opacity does (Anna, 2027-01-01). Refused: a grain
  # in each touch: bare paper had none, and the touches that follow one another filled it.

  Scenario: In the grain mode, gouache shows its grain on bare paper
    Given the setting "width" is 20
    And the pen tapped the "red" well
    And the mixing mode is "grain"
    When the pen draws through "(10,40) (60,40)"
    Then the cells from (20,40) to (40,40) hold paint by their grain

  Scenario: A gouache line that crosses itself keeps its grain
    Given the setting "width" is 20
    And the pen tapped the "red" well
    And the mixing mode is "grain"
    When the pen draws through "(10,40) (60,40) (10,40)"
    Then the cells from (20,40) to (40,40) hold paint by their grain

  Scenario: In the grain mode, gouache shows its grain on paint
    Given the setting "width" is 20
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (60,40)"
    And the pen tapped the "blue" well
    And the mixing mode is "grain"
    When the pen draws through "(30,20) (30,60)"
    Then the cells from (26,40) to (34,40) took the "blue" well over the "red" one by their grain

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

  # One stroke of the eraser takes at most its opacity off, however often it comes
  # back: a second stroke takes more. Its edge is hard at 100%, softer as the
  # opacity goes down, and fades from the center at 30% and under (Anna, 2026-12-26).

  Scenario: At 30%, a stroke of the eraser takes 30% off at its center
    Given the setting "width" is 40
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (200,40)"
    And the pen tapped the tool "eraser"
    And the setting "eraser" is 20
    And the setting "eraserOpacity" is 0.3
    When the pen draws through "(100,0) (100,80) (100,0) (100,80)"
    Then the paper at (100,40) holds between 0.69 and 0.71 of paint
    And the paper at (105,40) holds between 0.8 and 0.9 of paint
    And the paper at (115,40) holds 1 of paint
    And the paper holds the color of the "red" well at (100,40)

  Scenario: At 30%, a second stroke of the eraser takes more
    Given the setting "width" is 40
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (200,40)"
    And the pen tapped the tool "eraser"
    And the setting "eraser" is 20
    And the setting "eraserOpacity" is 0.3
    And the pen drew through "(100,0) (100,80)"
    When the pen draws through "(100,0) (100,80)"
    Then the paper at (100,40) holds between 0.48 and 0.5 of paint

  Scenario: At 100%, the eraser has a hard edge
    Given the setting "width" is 40
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (200,40)"
    And the pen tapped the tool "eraser"
    And the setting "eraser" is 20
    When the pen draws through "(100,0) (100,80)"
    Then the paper is bare at (108,40)
    And the paper at (111,40) holds 1 of paint

  Scenario: Undo and redo of a soft stroke of the eraser
    Given the setting "width" is 40
    And the pen tapped the "red" well
    And the pen drew through "(10,40) (200,40)"
    And the pen tapped the tool "eraser"
    And the setting "eraser" is 20
    And the setting "eraserOpacity" is 0.3
    And the pen drew through "(100,0) (100,80)"
    When the pen taps the tool "undo"
    Then the paper at (100,40) holds 1 of paint
    When the pen taps the tool "redo"
    Then the paper at (100,40) holds between 0.69 and 0.71 of paint

  Scenario: A soft eraser fades a pencil line
    Given a pad where the finger draws
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the pen tapped the tool "eraser"
    And the setting "eraser" is 20
    And the setting "eraserOpacity" is 0.5
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0.5
    And the dry line at (20,40) shows by 1

  # The eraser took all the fresh ink at each opacity (Anna, 2027-01-02). `check/lift.mjs` checks
  # in Chrome that fresh ink, dry ink and the two together lose the same.
  Scenario: A soft eraser fades fresh ink, and lifts nothing into it
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,40) (110,40)"
    And the pen tapped the tool "eraser"
    And the setting "eraserOpacity" is 0.3
    When the pen draws through "(60,10) (60,70)"
    Then the eraser takes 0.3 of the fresh ink
    And the ink is fresh again

  # Anna, 2027-01-02: "Eraser in ink mode should only erase from the already Fresh ink. 100%
  # eraser should reveal what was dry. Gouache eraser erases everything."
  # Ink also lifts a share of the dry ink with the eraser, as with the brush: only on the GPU, so
  # `check/lift.mjs` checks it.
  Scenario: The eraser of ink reveals what was dry, and takes no vector line
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,40) (110,40)"
    And the pen took the brush "ink"
    And the pen drew through "(10,30) (110,30)"
    And the pen holds the mix button, slides to the dry icon and lifts
    And the pen tapped the tool "eraser"
    When the pen draws through "(35,10) (35,70)"
    Then the pad has 1 stroke
    And the paper holds paint at (35,30)

  Scenario: The eraser of gouache takes fresh ink, dry ink and the vector lines
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,40) (110,40)"
    And the pen took the brush "ink"
    And the pen drew through "(10,30) (110,30)"
    And the pen holds the mix button, slides to the dry icon and lifts
    And the pen drew through "(10,60) (110,60)"
    And the pen took the brush "gouache"
    And the pen tapped the tool "eraser"
    When the pen draws through "(35,10) (35,80)"
    Then the pad has 2 strokes
    And the paper is bare at (35,30)
    And the paint of the brush is bare at (35,60)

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
    Then the paper has 0 tiles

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
    Given the setting "width" is 26
    And the pen tapped the "red" well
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

  Scenario: Undo of paint on a cleared page gives no old stroke back
    Given the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the host clears the pad
    And the pen makes the paper wet with the drop "half"
    And the pen draws through "(10,10) (60,10)"
    And the pen taps the tool "undo"
    Then the pad has 0 strokes

  Scenario: A reload keeps the paint
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    When the host loads the pad again with its paint
    Then the paper holds the color of the "red" well at (35,10)

  # With the finger, vector lines become pixels when the person asks

  Scenario: With the finger, the switch to wet keeps the vector lines
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen makes the paper wet with the drop "half"
    Then the paper is "wet"
    And the pad has 1 stroke
    And the paper is bare at (35,30)

  Scenario: A hold on the mix button and a slide up turn the selected lines alone into paint
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(10,60) (60,60)"
    And the stroke through (35,30) is selected
    When the pen holds the mix button, slides to the pixels above the modes and lifts
    Then the pad has 1 stroke
    And the paper is "wet"
    And the paper holds the color of the "red" well at (35,30)
    And the paper is bare at (35,60)

  Scenario: On wet paper, the change to pixels leaves the paper wet
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    And the stroke through (35,30) is selected
    When the pen holds the mix button, slides to the pixels above the modes and lifts
    Then the pad has 0 strokes
    And the paper is "wet"

  Scenario: On the phone, a hold on the mix button and a slide up turn all the lines into paint
    Given a phone's pad
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(10,60) (60,60)"
    When the pen holds the mix button, slides to the pixels above the modes and lifts
    Then the pad has 0 strokes
    And the paper is "wet"
    And the paper holds the color of the "red" well at (35,30)
    And the paper holds the color of the "red" well at (35,60)

  Scenario: On the iPad, a hold on the mix button and a slide up turn all the lines into paint
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(10,60) (60,60)"
    When the pen holds the mix button, slides to the pixels above the modes and lifts
    Then the pad has 0 strokes
    And the paper is "wet"
    And the paper holds the color of the "red" well at (35,30)
    And the paper holds the color of the "red" well at (35,60)

  Scenario: On the phone, a hold on the mix button alone changes no line
    Given a phone's pad
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen holds the mix button
    Then the modes show with the pixels above them
    And the pad has 1 stroke
    And the paper is "strokes"

  Scenario: On the phone, a slide beside the pixels changes no line
    Given a phone's pad
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen holds the mix button, slides beside the pixels and lifts
    Then the pad has 1 stroke

  Scenario: On the phone, a hold on the mix button of wet paper shows the pixels too
    Given a phone's pad
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen made the paper wet with the drop "half"
    When the pen holds the mix button
    Then the pad has 1 stroke
    And the modes show with the pixels above them

  Scenario: The pixels change no pixel of the screen
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen turns all the lines into pixels
    Then the screen shows the same pixels as before the switch

  Scenario: With the finger, a brush mixes only the cells it touches
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30.5) (60,30.5)"
    And the pen turned all the lines into pixels
    And the pen made the paper wet with the drop "half"
    And the pen tapped the "blue" well
    When the pen draws through "(35.5,25) (35.5,50)"
    Then the paper holds the color of the "blue" well at (35,30)
    And the paper holds the color of the "red" well at (15,30)

  Scenario: Undo of the pixels gives the strokes back
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen turned all the lines into pixels
    When the pen taps the tool "undo"
    Then the pad has 1 stroke
    And the paper is bare at (35,30)

  Scenario: The pixels fill only the tiles that hold ink
    Given a pad where the finger draws
    And the paper is dry
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(3000,30) (3050,30)"
    When the pen turns all the lines into pixels
    Then the pad has 0 strokes
    And the paper has 2 tiles
    And the paper holds the color of the "red" well at (3025,30)
    And the paper is bare at (1500,30)

  # The brushes that paint: ink and the pencil
  #
  # Their paint lies in tiles, over the wet paper and under the vector lines. A
  # line is paint from its lift: the pad keeps no stroke of it, so the eraser
  # wipes it and no loop selects it, as on wet paper. Undo puts the paint back as
  # it was: no line is painted again (Anna, 2026-12-25: with 400 lines of ink,
  # each undo and each pan painted all of them again, 7 s on a Mac).

  Scenario: The paint of a brush soaks alone, and the vector lines stay
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    And the pen took the brush "ink"
    And the pen drew through "(10,60) (60,60)"
    And the pen took the brush "gouache"
    When the pen draws through "(10,120) (60,120)"
    Then the pad has 1 stroke
    And the paper is bare at (35,30)
    And the paper holds paint at (35,60)

  # The dry icon says when the ink dries, so a change of brush does not (Anna, 2027-01-02).
  Scenario: A change of brush keeps the ink fresh
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,30) (60,30)"
    When the pen takes the brush "gouache"
    Then the ink is fresh again
    When the pen takes the brush "pencil"
    Then the ink is fresh again
    When the pen takes the brush "ink"
    Then the ink is fresh again

  Scenario: The line of a brush is paint, not a stroke
    Given a pad where the finger draws
    And the pen took the brush "pencil"
    When the pen draws through "(10,60) (60,60)"
    Then the pad has 0 strokes
    And the brush holds 1 line of "pencil"
    And the paint of the brush shows at (35,60)

  Scenario: Undo and redo of a brush paint no line again
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(10,60) (60,60)"
    And the count of painted steps is known
    When the pen taps the tool "undo"
    Then the brush holds 1 line of "ink"
    And the paint of the brush is bare at (35,60)
    And no line is painted again
    When the pen taps the tool "redo"
    Then the paint of the brush shows at (35,60)
    And no line is painted again

  Scenario: The eraser wipes the paint of a brush, as one step
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,40) (110,40)"
    And the pen tapped the tool "eraser"
    When the pen draws through "(60,10) (60,70)"
    Then the paint of the brush is bare at (60,40)
    And the paint of the brush shows at (20,40)
    When the pen taps the tool "undo"
    Then the paint of the brush shows at (60,40)

  Scenario: Undo past a change of brush gives the paint back
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,40) (110,40)"
    And the pen took the brush "pencil"
    And the pen drew through "(10,60) (60,60)"
    And the pen tapped the tool "undo"
    When the pen taps the tool "undo"
    Then the brush holds 1 line of "ink"
    And the paper is bare at (60,40)
    # The tiles hold the paint of one brush: the ink goes into the paper.
    When the pen draws through "(10,60) (60,60)"
    Then the brush holds 1 line of "pencil"
    And the paper holds paint at (60,40)

  Scenario: A line that a second finger takes back leaves no paint
    Given a pad where the finger draws
    And the pen took the brush "ink"
    When a second finger takes the line back
    Then the paint of the brush is bare at (30,60)

  Scenario: The paper that a host keeps has the paint of the brush in hand
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,40) (110,40)"
    When the host loads the pad again with its paint
    Then the paper holds paint at (60,40)

  Scenario: On a full paper, ink paints only where the paper has room
    Given the host allows 2 wet tiles
    And the pen took the brush "ink"
    And the pen drew through "(100,100) (300,100)"
    When the pen draws through "(100,200) (100,400)"
    Then the paint of the brush shows at (100,220)
    And the paint of the brush is bare at (100,350)
    And a message says that the paper is full

  Scenario: On a full paper, the pencil goes over the wet tiles alone
    Given the host allows 2 wet tiles
    And the pen drew through "(100,100) (300,100)"
    And the pen took the brush "pencil"
    When the pen draws through "(100,200) (100,400)"
    Then the paint of the brush shows at (100,220)
    And the paint of the brush is bare at (100,350)

  Scenario: The paper of a file has the paint of the brush in hand, and the pad stays as it is
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,40) (110,40)"
    When a host saves the whole paper
    Then the saved paper holds paint at (60,40)
    And the paint of the brush shows at (60,40)
    And the paper is bare at (60,40)

  # The pencil is dry (Anna, 2026-12-24: the gouache took its color as if it
  # was paint). Its lines lie over the paint in a picture of their own. A brush
  # takes nothing from them, and its paint covers them.

  Scenario: Gouache covers a pencil line and takes none of its color
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the paper is bare at (60,40)
    And the dry line at (60,40) shows by 1
    And the pen tapped the "blue" well
    When the pen draws through "(60,10) (60,70)"
    Then the paper holds the color of the "blue" well at (60,40)
    And the paper holds the color of the "blue" well at (60,60)
    And the brush holds the color of the "blue" well
    And the dry line at (60,40) shows by 0
    And the dry line at (20,40) shows by 1

  Scenario: The edge of gouache on bare paper covers a pencil line as the paper
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the setting "width" is 40
    When the pen draws through "(60,10) (60,70)"
    Then where the paint is whole, no dry line shows along the row 40

  # Ink and the pencil have the shape of gouache (Anna, 2026-12-26). The smudge of ink
  # cleans its tip at the lift: the tip kept its paint, and laid it in the next line.

  Scenario: With ink, each lift of the smudge cleans the tip
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the drop is "empty"
    And the brush holds the color of the "red" well with a load of 0.5
    And the pen drew through "(10,30) (60,30)"
    When the pen draws through "(10,60) (60,60)"
    Then the tip of the last line started clean
    And the brush holds no paint

  # Ink saw only the lines drawn since the pen last took ink. Older paint did not move, and
  # nothing showed which was which (Anna, 2027-01-02). Now each pass of ink lifts a share of
  # the older paint into the fresh ink, and the tip moves it there. The pencil, which is dry,
  # and the vector lines stay. Refused: a lift of all the paint at the first touch. The
  # colors need the GPU: `check/lift.mjs` checks them in Chrome.

  Scenario: One pass of ink lifts a part of the old paint, and a second one takes more
    Given ink that lifts 50% of old paint
    Then 50% of it stays after one pass
    And 25% of it stays after 2 passes

  Scenario: A slow pass of ink lifts as much as a fast one
    Given ink that lifts 50% of old paint
    Then one long step leaves as much as 200 short ones

  # Fresh ink moves more than dry ink, so the person says when it dries (Anna, 2027-01-02): a
  # sun over a drop, at the right of the change into pixels above the modes. It shows only with
  # fresh ink. The pen keeps its brush, and undo makes the ink fresh again.

  Scenario: The ink dries from the mix button
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the pen drew through "(10,30) (60,30)"
    When the pen holds the mix button, slides to the dry icon and lifts
    Then no ink is fresh, and the paper holds the line
    And the pen holds the brush "ink"
    And the modes show no dry icon
    When the pen taps the tool "undo"
    Then the ink is fresh again

  Scenario: With no fresh ink, the modes show no dry icon
    Given a pad where the finger draws
    And the pen took the brush "ink"
    Then the modes show no dry icon

  Scenario: Ink has the shape of the brush
    Given a pad where the finger draws
    And the pen took the brush "ink"
    And the setting "form" is 0.65
    And the setting "angle" is 45
    When the pen draws through "(10,30) (60,30)"
    Then the tip of the last line has a flatness of 0.5 and an angle of 45

  Scenario: The pencil has the shape of the brush
    Given a pad where the finger draws
    And the pen took the brush "pencil"
    And the setting "form" is 0.65
    And the setting "angle" is 45
    When the pen draws through "(10,30) (60,30)"
    Then the tip of the last line has a flatness of 0.5 and an angle of 45

  Scenario: Gouache covers a pencil line in the mixing mode "multiply"
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the mixing mode is "multiply"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0

  Scenario: Gouache covers a pencil line in the mixing mode "lighten"
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the mixing mode is "lighten"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0

  Scenario: Gouache covers a pencil line in the mixing mode "difference"
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the mixing mode is "difference"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0

  Scenario: Gouache covers a pencil line in the mixing mode "pigment"
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the mixing mode is "pigment"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0

  Scenario: Gouache covers a pencil line in the mixing mode "hue"
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the mixing mode is "hue"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0

  Scenario: An empty brush takes nothing from a pencil line
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the pen made the paper wet with the drop "empty"
    When the pen draws through "(60,10) (60,70)"
    Then the brush holds no paint
    And the paper is bare at (60,60)
    And the dry line at (60,40) shows by 1

  Scenario: Gouache at half its opacity covers half of a pencil line
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the pen tapped the "blue" well
    And the setting "opacity" is 0.5
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0.5

  Scenario: Undo and redo of gouache over a pencil line
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the pen tapped the "blue" well
    And the pen drew through "(60,10) (60,70)"
    When the pen taps the tool "undo"
    Then the dry line at (60,40) shows by 1
    When the pen taps the tool "redo"
    Then the dry line at (60,40) shows by 0

  Scenario: Ink that soaks over a pencil line covers it
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the paper is dry
    And the pen tapped the "blue" well
    And the pen drew through "(60,10) (60,70)"
    When the pen turns all the lines into pixels
    Then the paper holds the color of the "blue" well at (60,40)
    And the dry line at (60,40) shows by 0
    And the dry line at (20,40) shows by 1

  Scenario: The eraser takes a pencil line off
    Given a pad where the finger draws
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    And the pen tapped the tool "eraser"
    When the pen draws through "(60,10) (60,70)"
    Then the dry line at (60,40) shows by 0
    And the dry line at (20,40) shows by 1

  Scenario: The paper that a host keeps has the pencil lines as paint
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And a pencil line soaked through "(10,40) (110,40)", and the pen takes gouache
    When the host loads the pad again with its paint
    Then the paper holds the color of the "red" well at (60,40)

  # Over the budget of tiles, what fits becomes pixels

  Scenario: Over the budget, what fits becomes pixels and the rest stays ink
    Given a pad where the finger draws
    And the paper is dry
    And the budget of the switch is 4 tiles
    And the pen drew through "(10,30) (60,30)"
    And the pen drew through "(300,30) (350,30)"
    And the pen drew through "(600,30) (650,30)"
    And the pen drew through "(900,30) (950,30)"
    And the pen drew through "(1200,30) (1250,30)"
    When the pen turns all the lines into pixels
    Then the pad has 1 stroke
    And the paper has 4 tiles
    And the paper is bare at (1225,30)
    And the pad says "The device holds no more wet paper. 1 line stays ink."

  Scenario: A line in tiles that hold pixels already is free
    Given a pad where the finger draws
    And the paper is dry
    And the budget of the switch is 1 tiles
    And the pen tapped the "red" well
    And the pen drew through "(10,30) (60,30)"
    And the pen turned all the lines into pixels
    And the paper is dry
    And the pen tapped the "blue" well
    And the pen drew through "(10,60) (60,60)"
    And the pen drew through "(300,30) (350,30)"
    When the pen turns all the lines into pixels
    Then the pad has 1 stroke
    And the paper holds the color of the "blue" well at (35,60)
    And the paper has 1 tiles
    And the pad says "The device holds no more wet paper. 1 line stays ink."

  Scenario: Within the budget, the pad says nothing
    Given a pad where the finger draws
    And the paper is dry
    And the pen drew through "(10,30) (60,30)"
    When the pen turns all the lines into pixels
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

  # Anna, 2026-12-24: the way back over a purple line on yellow erased it. The
  # brush took the yellow, and the cap of the opacity then went by the yellow.
  Scenario: A line at 70% over paint that goes back keeps what it laid
    Given the pen tapped the "red" well
    And the setting "width" is 30
    And the pen drew through "(10,10) (300,10)"
    And the pen drew through "(600,10) (300,10)"
    And the pen tapped the "blue" well
    And the setting "width" is 8
    And the setting "opacity" is 0.7
    When the pen draws through "(20,10) (400,10) (20,10)"
    Then the paper at (30,10) holds a color at least 0.6 of the way from the "red" to the "blue" well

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

  Scenario: With the finger, a rest fills a brush between 30% and 70% of paint
    Given a pad where the finger draws
    And the brush holds the color of the "blue" well with a load of 0.5
    When one finger stays 1330 ms at (200,200)
    Then the brush has a load of about 1

  Scenario: With the finger, a press that rolls 12 px still loads the brush
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger slides 12 px from (200,200) in 100 ms and stays 1330 ms
    Then the brush holds the color of the "blue" well with a full load

  Scenario: With the finger, a small slow line is no long press
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger slides 15 px from (200,200) in 600 ms and stays 0 ms
    Then the brush holds the color of the "blue" well
    And the paper holds the color of the "blue" well at (205,200)

  Scenario: With the finger, a short line that ends in a rest stays
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger slides 15 px from (200,200) in 300 ms and stays 1330 ms
    Then the paper holds the color of the "blue" well at (205,200)

  Scenario: With the finger, a move after a rest draws nothing and keeps the level
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (200,200), then draws to (240,200) and lifts
    Then the paper is bare at (235,200)
    And the brush holds the color of the "blue" well with a full load

  Scenario: With the refill on, a finger that rolls as it lifts from a rest keeps the level
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When one finger stays 830 ms at (200,200), then draws to (212,200) and lifts
    Then the brush has a load of about 0.5

  Scenario: With the finger and the smudge, a rest that fills from paint gives the pen that color and stays in the smudge
    Given a pad where the finger draws
    And the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 1330 ms at (35,10) and lifts
    Then the brush holds the color of the "red" well with a full load
    And the brush drops "empty" after a stroke

  Scenario: With the refill off, the release of a rest keeps the paint
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When one finger stays 530 ms at (200,200) and lifts
    Then the brush has a load of about 0.2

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

  # The pen rests

  Scenario: With the refill on, a rest of the pen empties the brush, and the lift keeps the level
    Given the pen tapped the "blue" well
    When the pen stays 830 ms at (200,200) and lifts
    Then the brush has a load of about 0.5
    And the paper is bare at (200,200)
    And the brush drops "half" after a stroke

  Scenario: A rest of the pen empties the brush from the level its touch reached
    Given the pen tapped the "blue" well
    When the pen stays 830 ms at (200,200) with its moves and lifts
    Then the brush has a load under 0.45
    And the paper is bare at (200,200)

  Scenario: With the smudge, a rest of the pen fills the empty brush and stays in the smudge
    Given the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When the pen stays 1330 ms at (200,200) and lifts
    Then the brush holds the color of the "blue" well with a full load
    And the brush drops "empty" after a stroke

  Scenario: A short touch of the pen lays its dot
    Given the pen tapped the "blue" well
    When the pen stays 200 ms at (200,200) and lifts
    Then the paper holds the color of the "blue" well at (200,200)

  Scenario: A move of the pen after a rest draws nothing and keeps the level
    Given the pen tapped the "blue" well
    When the pen stays 830 ms at (200,200), then draws to (240,200) and lifts
    Then the paper is bare at (235,200)
    And the brush has a load of about 0.5

  Scenario: After a rest, the pen that roams onto paint picks its color and keeps the level
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    When the pen stays 830 ms at (200,200), roams to (35,10) and stays 0 ms there
    Then the brush holds the color of the "red" well
    And the brush has a load of about 0.5
    And the pen has the color of the "red" well

  Scenario: After a rest, the pen roams to paint and its next rest fills the brush with it
    Given the pen tapped the "red" well
    And the pen drew through "(10,10) (60,10)"
    And the pen tapped the "blue" well
    And the pen made the paper wet with the drop "empty"
    When the pen stays 830 ms at (200,200), roams to (35,10) and stays 1000 ms there
    Then the brush holds the color of the "red" well with a full load
    And the paper is bare at (120,105)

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
