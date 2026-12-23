Feature: Board

  The board opens with its handle, in every kind of palette, the ring, the
  Teacher colors and the hexagons, and opening it changes nothing else.
  Refused: a board mode, and a board that excluded the Teacher colors. A
  drag on the handle gives the board
  its exact size: its edge follows the handle, row by row, from nothing to
  all its 48 rows, and under 6 rows the board closes. A tap on the handle
  opens the board at its last size, or closes it. It opens first with 32
  rows. The pen drags the handle, and a finger in finger mode. The tray
  stays in place: the bar moves it. The size is the device's, and a reload
  shows the first size again.
  Refused: a drag on the handle that moved the tray. On the iPad the handle
  was taken to size the board, and neither a tap nor a drag seemed to do
  it: the drag moved the tray. Refused: a tap that cycles fixed sizes, and a
  drag that snaps to them: the board takes the size the person wants.
  While it is open, a board of paint shows under the rows of the tray, as
  wide as the tray. It moves, hides and stays in the window with the tray.
  Shut, it keeps its paint and its size. Docked, with the host's option `mobile`, the board
  lies under the tray at the bottom of the phone, open at the start, and
  the handle has its strip over it, between it and the panel, so the board
  reaches the bottom of the window: a drag up makes it larger, down
  smaller. The handle lies at the right edge, at the left for
  a left hand. Refused: a handle in the middle, too visible. Refused: the
  pill alone over the top edge of the board, which a finger could not drag
  on the phone.
  Refused: a strip across the window for the handle, quite ugly.
  Refused: the board above the wells: the rows of options open between
  them, and the board would move.

  The board paints with the brush of the pen. It is one brush with the wet
  paper: a color and a load, from full to empty. A tap on a well fills it
  with the color of the well. A brush with a load of a half or more lays
  its pure paint: it covers the paint under it, and takes none. Under a
  half, it lays less and takes more of the paint under it, so it mixes more
  and more. A full brush is empty after 600 px of the board, twice the
  width of the board. At its end, the paint gets narrow on an empty place.
  An empty brush lays nothing on an empty place. It takes the paint under
  it, and only moves and mixes it. This holds for the pencil and the
  finger, on the board and on wet paper.
  Refused: a full brush that mixes at once. Refused: the rule of the load
  for the finger only.

  On the board, only a tap fills the brush, whatever the drop: the lift
  keeps the load, and the brush always runs out. A tap on paint fills it
  with that paint, and a tap on an empty place with the pen's color.
  Refused: a lift that fills the brush again with the drop "half", since
  a stroke then never ran out.

  A tap on paint takes its color for the pen, and fills the brush with it.
  Only a tap picks a color, for the pencil and the finger. The lift of a
  stroke takes no color: a drag only mixes.
  Refused: the lift that takes the color under the pen, since a drag then
  changed the pen's color.

  The eraser removes paint. In pen mode, a finger on the board drags the
  tray. A hold
  of the pen on a well opens its options, as on the tray. The host saves the
  paint with the tray, so a reload keeps it.

  In finger mode, with the option `finger` or the switch of the brush
  options, a finger paints the board, as the pen does: a
  tap takes the color, and a drag mixes. The pen or a finger drags only one
  width of the brush from its touch, 20 px on a board of 288: most touches
  pick a color, and only a clear move mixes or lays paint (Anna,
  2026-12-23; refused: 6 px, then 16 px for a finger, then 24 px, which
  locked the pick too much). A tap on the board
  puts the refill of the brush on. A finger that rests on the board
  loads an empty brush, the longer the more, until it moves, and empties a
  brush with paint at the same speed. The load starts after 330 ms and is
  full 1000 ms later (Anna, 2026-12-22: 180 and 400 ms, then 600 ms, were
  too fast). The new paint mixes with the
  paint that the brush still has, each by its amount. On paint, the brush
  takes that paint. On an empty place, it takes the color of the pen.
  After the first move, nothing loads until the lift.
  Refused before: 250 ms and 1200 ms, too slow.

  The scenarios place a point of the board from its top left corner, in
  pixels of the board. Floating, the board is 288 px wide, as the tray, and
  3 px for each row: 96 px high when it first opens, which shows its first
  32 rows, and 144 px with all its 48 rows. The scenarios show the whole
  board, so every point of it shows.

  Background:
    Given a blank pad with a board of paint
    And the pen dragged the handle to show the whole board

  # The board in every kind of palette

  Scenario: Under the Teacher colors, the handle opens the board
    Given the picker shows the Teacher colors
    And the pen tapped the handle
    And the pen tapped the handle
    Then the board shows
    And the picker shows "T"

  # The handle gives the board its size

  Scenario: A tap on the handle closes the open board
    When the pen taps the handle
    Then the board is hidden
    And the picker is "R"

  Scenario: A tap on the handle opens the board at its last size
    Given the pen dragged the handle by (0,-30)
    And the pen tapped the handle
    When the pen taps the handle
    Then the board is 288 by 114 px, under the wells

  Scenario: A drag up on the handle gives the board its exact size
    When the pen drags from the handle by (0,-30)
    Then the board is 288 by 114 px, under the wells

  Scenario: A reload keeps the size of the board
    Given the pen dragged the handle by (0,-30)
    When the host loads the pad again from its settings
    Then the board is 288 by 114 px, under the wells

  Scenario: A drag down from the closed handle opens the board at the size of the drag
    Given the pen tapped the handle
    When the pen drags from the handle by (0,60)
    Then the board is 288 by 60 px, under the wells

  Scenario: A drag up to nothing closes the board
    When the pen drags from the handle by (0,-150)
    Then the board is hidden
    And the picker is "R"

  Scenario: A drag under 6 rows leaves the board closed
    Given the pen tapped the handle
    When the pen drags from the handle by (0,15)
    Then the board is hidden

  Scenario: A drag past all the rows stops at all of them
    When the pen drags from the handle by (0,100)
    Then the board is 288 by 144 px, under the wells

  Scenario: A drag on the handle keeps the tray in place
    Given the tray is at (700,300) in a window of 1024 by 768
    When the pen drags from the handle by (-200,0)
    Then the tray is at (700,300)
    And the board is 288 by 144 px, under the wells

  Scenario: In finger mode, a finger sizes the board by the handle
    Given the finger mode is turned on
    When a finger drags from the handle by (0,-150)
    Then the board is hidden

  Scenario: The palettes open the board at its last size
    Given the pen dragged the handle by (0,-30)
    And the pen chose the palette "ring"
    When the pen chooses the palette "palette"
    Then the board is 288 by 114 px, under the wells

  # The board goes with the tray

  Scenario: The board lies under the wells, as wide as the tray
    Then the board is 288 by 144 px, under the wells

  Scenario: The board stays in the window
    Given the tray is at (700,300) in a window of 1024 by 768
    When a finger drags from the "red" well by (0,-300)
    Then the tray is at (700,0)

  Scenario: A finger drags the tray from the board
    Given the tray is at (700,300) in a window of 1024 by 768
    When a finger drags from the board by (-200,100)
    Then the tray is at (500,400)

  Scenario: A finger tap on the page hides the board
    When one finger taps the page
    Then the board is hidden

  # The pen paints

  Scenario: A tap of the pen lays its color on an empty place
    Given the pen tapped the "red" well
    When the pen taps the board at (60,60)
    Then the board holds the color of the "red" well at (60,60)

  Scenario: An empty brush from one paint through another mixes them
    Given the pen laid the "red" well at (60,72) on the board
    And the pen laid the "blue" well at (140,72) on the board
    And the brush was emptied
    When the pen strokes the board from (60,72) to (140,72)
    Then the board at (140,72) holds a mix of the "red" and the "blue" wells

  Scenario: A tap on paint takes its color
    Given the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When the pen taps the board at (60,60)
    Then the pen has the color of the "red" well

  Scenario: A tap on paint fills the brush with it
    Given the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When the pen taps the board at (60,60)
    Then the brush holds the color of the "red" well with a full load

  Scenario: The lift of a stroke takes no color
    Given the pen laid the "red" well at (60,72) on the board
    And the pen laid the "blue" well at (140,72) on the board
    And the pen tapped the "amber" well
    When the pen strokes the board from (60,72) to (140,72)
    Then the pen has the color of the "amber" well

  # The brush has a load

  Scenario: A full brush covers the paint with its pure color
    Given the pen laid the "red" well at (60,72) on the board
    And the pen tapped the "blue" well
    When the pen strokes the board from (20,72) to (100,72)
    Then the board holds the color of the "blue" well at (60,72)

  Scenario: A brush under half a load takes some of the paint under it
    Given the drop is "empty"
    And the pen laid the "blue" well at (140,120) on the board
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,120) (140,120)"
    Then the brush holds a mix of the "red" and the "blue" wells

  Scenario: A full brush is empty after 600 px
    Given the drop is "empty"
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,120) (10,120)"
    Then the brush is empty
    And the board is empty at (20,120)

  Scenario: An empty brush lays nothing on an empty place
    Given the brush was emptied
    When the pen strokes the board from (40,60) to (120,60)
    Then the board is empty at (78,60)

  Scenario: With the drop half, the lift keeps the load
    Given the drop is "half"
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,50)"
    Then the brush has a load of about 0.5

  Scenario: With the refill on, the brush runs out on the board
    Given the drop is "half"
    And the pen tapped the "red" well
    When the pen strokes the board through "(10,20) (280,20) (280,120) (10,120)"
    Then the brush is empty

  Scenario: The eraser removes paint
    Given the pen laid the "red" well at (60,60) on the board
    And the pen tapped the tool "eraser"
    When the pen strokes the board from (40,60) to (80,60)
    Then the board is empty at (60,60)

  Scenario: A stroke on the board leaves the page blank
    When the pen strokes the board from (40,60) to (120,60)
    Then the page is blank

  Scenario: A touch of the pen that moves 18 px takes the color and lays no paint
    Given the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When the pen strokes the board from (60,60) to (78,60)
    Then the pen has the color of the "red" well
    And the board is empty at (78,60)

  # With the finger

  Scenario: With the finger, a finger paints the board and leaves the tray in place
    Given a pad where the finger draws
    And the tray is at (700,300) in a window of 1024 by 768
    And the pen tapped the "red" well
    When a finger strokes the board from (40,60) to (120,60)
    Then the board holds the color of the "red" well at (80,60)
    And the tray is at (700,300)

  Scenario: With the finger, a finger tap on paint takes its color
    Given a pad where the finger draws
    And the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When a finger taps the board at (60,60)
    Then the pen has the color of the "red" well
    And the brush holds the color of the "red" well with a full load

  Scenario: With the finger, a touch that moves 18 px takes the color and lays no paint
    Given a pad where the finger draws
    And the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When a finger strokes the board from (60,60) to (78,60)
    Then the pen has the color of the "red" well
    And the board is empty at (78,60)

  Scenario: With the finger, a touch that moves 24 px lays paint
    Given a pad where the finger draws
    And the pen tapped the "red" well
    When a finger strokes the board from (60,60) to (84,60)
    Then the board holds the color of the "red" well at (72,60)

  Scenario: With the finger, a finger tap on an empty place lays no dot
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    When a finger taps the board at (60,60)
    Then the board is empty at (60,60)
    And the brush holds the color of the "blue" well with a full load

  Scenario: With the finger, a rest of 1330 ms on paint fills an empty brush with it
    Given a pad where the finger draws
    And the pen laid the "red" well at (60,60) on the board
    And the brush was emptied
    When a finger stays 1330 ms on the board at (60,60)
    Then the brush holds the color of the "red" well with a full load

  Scenario: With the finger, a rest of 830 ms gives half a load
    Given a pad where the finger draws
    And the pen laid the "red" well at (60,60) on the board
    And the brush was emptied
    When a finger stays 830 ms on the board at (60,60)
    Then the brush has a load of about 0.5

  Scenario: With the finger, a rest on an empty place loads the color of the pen
    Given a pad where the finger draws
    And the pen tapped the "blue" well
    And the brush was emptied
    When a finger stays 1330 ms on the board at (200,100)
    Then the brush holds the color of the "blue" well with a full load
    And the board is empty at (200,100)

  Scenario: With the finger, a rest with paint in the brush empties it
    Given a pad where the finger draws
    And the pen laid the "red" well at (60,60) on the board
    And the pen tapped the "blue" well
    When a finger stays 830 ms on the board at (60,60)
    Then the brush has a load of about 0.5

  # The wells under the Board

  Scenario: A hold on a well opens its options
    When the pen holds the "red" well
    Then the well options of the "red" well are open
    And no ring is open

  # What a reload keeps

  Scenario: A reload keeps the paint
    Given the pen laid the "red" well at (60,60) on the board
    When the host loads the pad again from its settings
    Then the board holds the color of the "red" well at (60,60)

  # What draws again

  Scenario: A stroke on the board draws no well again
    Given the wells are watched
    When the pen strokes the board from (40,60) to (120,60)
    Then no well drew again

  Scenario: A drag of the tray does not draw the board again
    Given the tray is at (700,300) in a window of 1024 by 768
    And the pen laid the "red" well at (60,60) on the board
    And the board is watched
    When a finger drags from the "red" well by (-200,100)
    Then the board did not draw again
