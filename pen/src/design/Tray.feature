Feature: Tray

  The tray is the pen's palette. It floats over the page and holds fifteen
  wells in two rows, and one row of tools. The first row holds eight wells.
  The pen cell opens the second row, then the line button, before six
  wells: the last well of the row has no cell. The pen cell is 10% darker
  than the tray. Undo opens the row of tools. The Eraser, Redo, the
  Pressure and Paint follow it, then a free cell and the Picker. Settings
  is in the last column. The Pressure is a switch: a tap turns the pen's
  pressure on or off, and the cell is on while it is on. A saved tray of
  sixteen wells keeps its first fifteen. A well holds any of three things:
  a color, an opacity and a line. Each thing stands alone. A line is a width
  with its options: the pressure, and the drop when the host allows wet
  paper.

  A tap on a well gives the pen the things that the well holds, and the pen
  keeps the others. A tap on a color alone keeps the pen's opacity and its
  line. A line's pressure is on, or the line has none. A tap on a line with
  the pressure turns the pen's pressure on, and a tap on a line with none
  turns it off. A line holds a drop, empty, half or full, or none. A tap on
  a line with a drop makes the pen paint on wet paper with that drop. A tap
  on a line with no drop makes the pen draw ink. The pressure or a drop set
  on a well with no line gives the well the pen's width too. Without the
  host's wet paper, no drop shows and a drop changes nothing. Saved settings
  with wet paper and no drop in a well read as dry. A saved well with the
  pressure off reads as a well with no pressure, and so does one with the
  pressure and no width.
  Refused: a brush, a width and an opacity in one, since an opacity set on a
  color then gave it a width too. Refused: the pressure alone in a well,
  since it is an option of the line.
  The pressure belongs to the line of a well, and the Pressure tool also
  turns the pen's own on or off.
  Refused: the water and the drop in the row of Settings, since wet paper
  belongs to the line of a well, as the pressure.

  A hold of the pen on a well opens its ring. A hold of the pen on the pen
  cell opens the ring of the pen: its changes go to the pen, and to no
  well. The ring is one band of hues around a center. The angle of the pen
  around the center gives the hue, and the distance from the center changes nothing. The pen starts
  halfway between the center and the outer edge, on the well's hue. The
  circle goes down from the pen, or up when the window has no room below.
  The ring always stays in the window: in a corner, its center moves in,
  and the pen still starts in the band. The center is 36 px wide, and the
  band 56 px. A well with no color of its own opens its ring on a middle
  green. The well shows the color under the pen from the first move. A
  white or a grey shows its hues on the band at a lightness of 0.8 at
  most, so the ring of a white well is not all white.
  With the option `finger`, the ring is 1.4 times larger, since a finger
  hides what it touches and is wider than a tip. A drop above the finger
  shows the color under it.

  A crossing of the outer edge opens a square, and the ring goes away. Up in
  the square is lighter, and right is stronger. The square opens with the
  pen on the lightness and the strength that the pen reached. The values
  stop at the edges of the square. The strength is a share of the strongest
  one that fits the lightness and the hue: a new hue keeps that share, so a
  full color stays full.
  Refused: the rings of lightness and of strength, which opened at each
  crossing of an edge of the band. The square sets the two in one move.

  The center of the ring is cut on its diagonal. One half shows the color
  before the hold, and the other half shows the selected color. When the pen
  enters the center, the color goes back to the color before the hold, by
  whatever way the pen came. A hexagon then opens on the center of the ring,
  once the pen is inside it, with the palette, the picker, the width, the
  opacity, the options and the square glued around it. A left hand mirrors
  them. For a right hand, the options are at the top left, the place the pen
  reaches best, and the picker is at the bottom right. The palette opens six
  fixed colors around it, and a move into one of them opens six nearer
  colors around it. A lift on the picker starts the eyedropper for the well.
  The square is the lowest hexagon:
  it opens the square with the pen on the color before the hold, so a move
  up or down changes only the lightness. The options open the pressure
  around them, and the drop when the host allows wet paper. The drop opens
  empty, half and full. Pressure turns the well's pressure on, or removes
  it, and the pen takes the same. A drop goes to the well and to the pen. A
  lift on the drop that the well has removes it, and the pen draws ink. In
  the ring of the pen, Pressure turns the pen's pressure on or off, and a
  drop makes the pen paint on wet paper, or draw ink when it was that drop.
  A swatch of the page row opens only the palette, the picker and the
  square. A lift on the palette or the options changes nothing.
  Refused: the color hexagon that opened the ring again: the ring is already
  open at the hold.

  The width changes only the width of the well, and the opacity only its
  opacity. Each starts from the value that the well holds, or else from the
  pen's. In the width and in the opacity, the place where the pen enters is the
  start. A move up or right raises the value, and a move down or left
  lowers it. When the pen goes up and right, or down and left, the two
  moves add up. When it goes up and left, or down and right, only the
  height counts. A left hand mirrors it: there a move left raises the value.
  Up and right widen the line and raise the opacity. The width moves
  through four equal steps in each octave from 0.0625, and 36 px make an
  octave. The opacity moves 10% for each 9 px. Every dial goes down to 0:
  one step under the thinnest width, or under 10%. A width of 0 clears the
  line of the well: its width, its pressure and its drop. An opacity of 0
  clears the opacity of the well. The pen, the
  selected lines and the eraser need a line, so there the 0 shows in red:
  the number written, and the line in the box above the pen. A lift at that
  red 0 gives the thinnest width, or 10%, and the selected lines show that
  value while the pen is at 0. When the value reaches an end, the start
  slides with the pen, so a move back changes the value at once. A lift
  gives the value. The width of the eraser moves the same way.
  With the switch zoom, the width is the dial of the line button, under
  "With the buttons": it sets the width and the opacity of the well at
  once. 80 px double the width, with no steps, and right and left set the
  opacity, 10% for each 20 px, from 5% to 100%. The preview of the line
  shows at the top left of the pen, at its top right for a left hand. A
  well takes an opacity only when it holds one or when the move changed it.
  Under the thinnest width, the width is 0, as above.
  Page units keep the steps: a text keeps a few widths, so a selection
  falls back on widths that its lines share.
  Refused: with the switch zoom, 36 px for each octave in four steps, too
  fine for a finger. Refused: the steps with the switch zoom, where a width
  on the screen at any zoom has no common widths to fall back on.
  Refused: one fixed step for every width, which is too coarse for thin
  lines and too slow for wide ones.
  Refused: steps of 5% for the opacity, which made the way from 0% to 100%
  too long.
  Refused: a pen, a selection or an eraser that stopped at the thinnest width
  and at 10%: the dial stopped and did not say why.
  Refused: the double tap on a well, which opened its tools. The double tap
  was hard to do, and it hid the width and the opacity.

  The view's timer tells the tray that a press is held. Refused: a time on
  every pointer event, which the gestures would have to read. Refused: the
  squeeze of the Apple Pencil, which Safari does not give a web page.
  Every choice of the tray has this one form: a hexagon under the pen, and
  up to six hexagons glued around it. A black disc at 50% lies behind
  them, except behind hexagons of colors, and under the ring up to its outer edge, so the page and the tray
  around them do not distract. The gaps in the ring and in its center show
  that disc. The ring and
  the square are the only other forms.

  The pen cell shows what the pen holds: its color at its opacity in the
  top half, and its width written in the bottom half. With the eraser, it
  shows the ink that the pen gets back. While lines are selected, it shows the pen. The pen cell
  is a well that holds the pen, and it follows whatever the pen takes. A
  hold of the pen on it opens the ring of the pen, as a hold on a well
  does, and the ring closes at the lift. The pen cell is also the color
  button: a tap on it opens the ring of the pen, as under "With the
  buttons". The picker of that ring starts the eyedropper for the pen. A well with a color
  and a line shows the same way. A color alone shows as a square, and a line
  alone as a grey line, each at the opacity of the well. An opacity alone
  shows its percent in the middle. A well that holds an opacity with a color
  or a line writes it small at the top left when it is under 100%. A well
  shows its
  pressure as a small triangle at 50% at the top right, and its drop at the bottom
  left, as empty, half or full. The pen cell shows the same signs for what
  the pen holds. While the paint shows, on wet paper or under the Board,
  the color half of the pen cell shows the load of the brush as a level:
  full, half or empty.
  Refused: a diagonal line in the color, which hid a thin or pale color.
  Refused: a white dot for an opacity under 100%, which did not say the
  opacity. Refused: 100 written at the top left, since most wells are opaque.
  Cost: "red" and "red at 100%" look the same, and only the second makes the
  pen opaque.

  A well has the outline only while the eyedropper picks for it.
  Refused: the outline on the pen's well. A tap on a well outlined it, and
  it was hard to see what had happened. The pen cell already shows what the
  pen holds.

  The eyedropper picks a color for the pen, from the picker of its ring, or
  for a well or a swatch, from a lift on its picker. Its cell is on while
  it waits. The next touch of the pen picks. On a well, it picks the color
  that the well holds, and the well picked from keeps what it holds. A well
  with no color gives no color: the well that picks loses its color, and
  the pen keeps its own. The pen cell, a swatch and a selection lose nothing. Refused: a dial that clears the color, since a dial
  then has two meanings. On the page, the lift reads what is under
  the pen. On a line, the topmost one, it reads the line's whole look: its
  color, its width, its opacity and its pressure, as a well with the three
  things gives them. Off the lines, it reads the color that the screen
  shows there: the paint of wet paper, the PDF or the page. With no color
  read, the lift changes nothing. On the board of paint, the lift reads the
  paint under the pen. An empty place of the board gives nothing. The pen
  takes what was picked. A well takes it too, and a swatch takes only the
  color. With a selection, the selected lines take it, and the well keeps
  its own. The eyedropper then ends. Its touch draws nothing on the page. It
  lays no paint on the board and mixes none. A second tap on the pen cell
  ends it with no change. A touch of the pen on a tool, a switch or the grip
  ends it and acts as usual. While it is on, a disc at the tip of the pen
  shows the color under it: over a line, the line's color. It follows the
  hover of the pencil over the page and the board. With no hover, as with a
  mouse, it shows from the touch and follows the pen while it touches. The
  view reads
  the color under a point of the window from what it draws, and the
  scenarios give the pad that color.

  The Picker cell offers the palettes: the Teacher colors, the ring and the
  Board. A saved All colors reads as the ring.
  Refused: All colors, a palette of the Picker cell. It opened hexagons, and
  the wells could not reach their width and opacity.

  The tray has a place in the window. A finger drags it, and the pen drags it
  by its grip. A hold of the pen on the page opens nothing. A new pad starts
  with the tray hidden. A finger tap on the page shows the tray, and the
  next one hides it. The tray shows two rows above the finger, with the
  pen cell over it, whatever the pen holds. A left hand mirrors the tray: the
  grip is on the left, and the pen cell and undo are on the right.
  The tray and the ring have one size unit. It is 1 px, but a phone that
  asks for the desktop site lays the page out at 980 px and shrinks it.
  There the unit is the width of the layout over the width of the glass,
  so each thing keeps its size on the glass. The unit is 1 with no touch,
  and when it is 1.15 or less. Safari gives the screen of an upright
  phone also on its side: there the glass is its longer side.
  Refused: the pen's well over the finger, since the tray then showed at
  another place after each new color. A reload keeps it hidden or shown. With a
  selection, the tap that shows the tray keeps the selection, and the next
  tap clears it and hides the tray. After a move, a tap only clears the
  selection. The tray stays inside the safe area of the window:
  on the iPad, below the status bar.

  While lines are selected, a change of color or width goes to the selected
  lines, and they show it while the pen moves. At the lift, the pen takes
  the new color too, so the pen cell shows the color just chosen. The pen
  keeps its width and its opacity, and the wells keep what they hold. The tray shows the look of the selected lines and starts
  each change from it. When the selected lines differ, it starts from the
  pen. The line of a width shows at the zoom of the page: a width of 3 at
  zoom 2 is 6 px wide. With the switch "zoom" of the settings row, a width
  stays on the screen at any zoom: a width of 3 is 3 px wide, as a new
  line is then on the screen. The eraser keeps its width on the screen
  too, so a zoom in erases finer, as it draws finer. The switch is off at
  the start: a pen that writes keeps one width across the zooms of its
  text, and a phone that draws turns it on.
  On wet paper, the width of the pen and its line stop at 96, the widest
  brush. The width stays at that limit, so a move back changes it at once.
  With the switch, the limit is that brush on the screen: 192 at zoom 2. The
  eraser and the selected lines keep no limit.
  Refused: with the switch, an eraser in units of the page, twice as wide
  at zoom 2. Refused: the switch on for everyone, since a text written at
  two zooms then had lines of two widths.
  Refused: a new width of the pen with the selection, since a width chosen
  for one line then became the width of the next line drawn. Refused: a pen
  that keeps its color, since the pen cell then showed another color than
  the one just chosen. Refused: the
  ring opened on the look of the selection, since the text color has no
  strength, and the band of hues would show only grey. Cost: each move
  that changes a step restyles every selected line, and the painter sends
  them to the GPU again.

  The first tray holds the text color, the accent, red, blue and amber, then
  three lines of width 1.5, 3 and 8 at 100%, and a highlighter: amber, 16 wide, at
  35%. The scenarios name these wells "text", "accent", "red", "blue",
  "amber", "brush 1.5", "brush 3", "brush 8" and "highlighter". "empty" is
  the first empty well.

  The tool and the pen's color are settings, so the host saves them with
  the rest, and a reload gives them back. The host gives the settings as
  JSON, and a wrong field reads as its default. Refused: fields of the pad
  beside the settings, which the host never hears. Refused: typed
  settings across the API, which would leave the host to check the colors.

  A host that syncs the settings sends only the shared part: the wells, the
  board, the picker and the hand. The device's part stays on the device:
  what the pen holds, its tool, the place of the tray and whether it shows.
  So a late message never changes the pen or moves the tray.

  Background:
    Given a blank pad with its first tray

  # A tap gives the pen what the well holds

  Scenario: A tap on a color gives the color and keeps the width and the opacity
    Given the pen is set to the width 3 at 100%
    When the pen taps the "red" well
    Then the pen has the color of the "red" well
    And the pen has the width 3 at 100%

  Scenario: A tap on a line gives the width and keeps the color
    Given the pen tapped the "red" well
    When the pen taps the "brush 8" well
    Then the pen has the width 8 at 100%
    And the pen has the color of the "red" well

  Scenario: A tap on a well with the three things gives them all
    When the pen taps the "highlighter" well
    Then the pen has the color of the "highlighter" well
    And the pen has the width 16 at 35%

  Scenario: A tap on a color with an opacity gives the two and keeps the pen's width
    Given the pen is set to the width 3 at 100%
    And the "red" well is given the opacity 40%
    When the pen taps the "red" well
    Then the pen has the color of the "red" well
    And the pen has the width 3 at 40%

  Scenario: A tap on an opacity alone keeps the pen's color and width
    Given the pen tapped the "blue" well
    And the pen is set to the width 3 at 100%
    And the "empty" well is given the opacity 40%
    When the pen taps the "empty" well
    Then the pen has the color of the "blue" well
    And the pen has the width 3 at 40%

  Scenario: A tap on a line with no opacity keeps the pen's opacity
    Given the pen is set to the width 3 at 40%
    And the "empty" well is given the width 8
    When the pen taps the "empty" well
    Then the pen has the width 8 at 40%

  Scenario: A tap on an empty well puts the pen's color in it
    Given the pen tapped the "blue" well
    When the pen taps the "empty" well
    Then the "empty" well holds the color of the "blue" well
    And the "empty" well holds no line
    And the "empty" well holds no opacity

  Scenario: A tap on a line with no pressure turns the pen's pressure off
    Given the pen's pressure is set "on"
    When the pen taps the "brush 8" well
    Then the pen's pressure is "off"

  Scenario: A tap on a line with the pressure turns the pen's pressure on
    Given the pen's pressure is set "off"
    And the "brush 8" well is given the pressure
    When the pen taps the "brush 8" well
    Then the pen's pressure is "on"

  Scenario: A tap on a color alone keeps the pen's pressure
    Given the pen's pressure is set "on"
    When the pen taps the "red" well
    Then the pen's pressure is "on"

  Scenario: A tap on an opacity alone keeps the pen's pressure
    Given the pen's pressure is set "on"
    And the "empty" well is given the opacity 40%
    When the pen taps the "empty" well
    Then the pen's pressure is "on"

  Scenario: A tap on a well with a drop makes the pen paint on wet paper
    Given the host allows wet paper
    And the "brush 3" well is given the drop "full"
    When the pen taps the "brush 3" well
    Then the paper is "wet"
    And the pen's drop is "full"

  Scenario: A tap on a line with no drop makes the pen draw ink
    Given the host allows wet paper
    And the pen paints on wet paper
    When the pen taps the "brush 8" well
    Then the paper is "strokes"

  Scenario: A tap on a color alone keeps the wet paper
    Given the host allows wet paper
    And the pen paints on wet paper
    When the pen taps the "red" well
    Then the paper is "wet"

  Scenario: Without the host's wet paper, a tap on a well with a drop keeps the ink
    Given the "brush 3" well is given the drop "full"
    When the pen taps the "brush 3" well
    Then the paper is "strokes"

  Scenario: A tap on a color takes the pen back from the eraser
    Given the pen tapped the tool "eraser"
    When the pen taps the "red" well
    Then the tool is "ink"

  Scenario: A stroke after a tap has the color, the width and the opacity of the pen
    When the pen taps the "highlighter" well
    And the pen draws a line on the page
    Then the line has the color of the "highlighter" well
    And the line has the width 16 at 35%

  # A tap on a well gives it no outline

  Scenario: A tap on a well gives it no outline
    When the pen taps the "red" well
    Then the "red" well has no outline

  Scenario: After a tap on a well, the pen cell shows its color
    When the pen taps the "red" well
    Then the pen cell shows the color of the "red" well at 100%

  # A hold of the pen opens the ring of the well

  Scenario: The ring opens after 150 ms
    When the pen stays 150 ms on the "red" well
    Then the ring of the "red" well is open

  Scenario: A touch shorter than 150 ms opens no ring
    When the pen stays 100 ms on the "red" well
    Then no ring is open

  Scenario: A finger opens the ring after 330 ms
    When a finger stays 200 ms on the "red" well
    Then no ring is open

  Scenario: The pen starts halfway between the center and the outer edge
    Given the tray is at (400,300) in a window of 1024 by 768
    When the pen holds the "red" well
    Then the pen is halfway between the center and the outer edge

  Scenario: The band shows the well's color under the pen
    When the pen holds the "red" well
    Then the band shows the color of the "red" well under the pen

  Scenario: The circle goes down from the pen
    Given the tray is at (700,16) in a window of 1024 by 768
    When the pen holds the "red" well
    Then the center of the circle is "under" the pen

  Scenario: The circle goes up when the window has no room below
    Given the tray is at (700,660) in a window of 1024 by 768
    When the pen holds the "red" well
    Then the center of the circle is "above" the pen

  Scenario: A ring in a corner stays in the window, with the pen in the band
    Given the tray is at (0,16) in a window of 1024 by 768
    When the pen holds the "text" well
    Then the ring is inside the window
    And the pen is in the band

  Scenario: The ring of a white well shows hues
    Given the "red" well is given the color "#ffffffff"
    And the pen holds the "red" well
    When the pen moves a quarter turn along the band
    Then the selected color has the lightness 0.8
    And the selected color is not a grey

  Scenario: At the hold, the ring of a white well shows the white
    Given the "red" well is given the color "#ffffffff"
    When the pen holds the "red" well
    Then the two halves of the center show the color of the "red" well

  Scenario: A lift with no move is a tap
    Given the pen tapped the "blue" well
    When the pen holds the "red" well
    And the pen lifts
    Then the pen has the color of the "red" well
    And the "red" well keeps what it held

  Scenario: A lift after a jitter is a tap
    Given the pen tapped the "blue" well
    When the pen holds the "text" well
    And the pen moves 3 px along the band
    And the pen lifts
    Then the pen has the color of the "text" well
    And the "text" well keeps what it held

  # The pen draws at the press

  Scenario: The dot shows at the press
    When the pen touches the page
    Then the page shows a dot under the pen

  Scenario: The line goes on from the dot
    Given the pen touched the page
    When the pen moves 40 px on the page and lifts
    Then the page has one line, from the place of the press

  Scenario: A touch with no move leaves one dot
    Given the pen touched the page
    When the pen lifts from the page
    Then the page has one dot

  # The angle of the pen around the center gives the hue

  Scenario: A move along the band changes the hue of the well and of the pen
    Given the pen holds the "red" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the "red" well holds another hue
    And the pen has the color of the "red" well

  Scenario: A small move along the band changes the hue
    Given the pen holds the "red" well
    When the pen moves 10 px along the band
    And the pen lifts
    Then the "red" well holds another hue

  Scenario: A move toward the center keeps the hue
    Given the pen holds the "red" well
    And the pen moved a quarter turn along the band
    When the pen moves 10 px toward the center
    Then the selected color is the same as before the move

  Scenario: A move toward the outer edge keeps the hue
    Given the pen holds the "red" well
    And the pen moved a quarter turn along the band
    When the pen moves 20 px away from the center
    Then the selected color is the same as before the move

  Scenario: The well shows the new color before the lift
    Given the pen holds the "red" well
    When the pen moves a quarter turn along the band
    Then the "red" well shows the color under the pen

  Scenario: A hold opens no hexagon
    When the pen holds the "red" well
    Then the hexagons of the center are closed

  Scenario: The ring of an empty well starts from a middle green
    Given the pen tapped the "blue" well
    When the pen holds the "empty" well
    Then the band shows a middle green under the pen

  Scenario: The ring of a well with only a line starts from a middle green
    When the pen holds the "brush 8" well
    Then the band shows a middle green under the pen

  Scenario: The center is 36 px wide and the band 56 px
    When the pen holds the "red" well
    Then the inner edge of the band is 18 px from the center of the circle
    And the outer edge of the band is 74 px from the center of the circle

  Scenario: With the finger, the ring is 1.4 times larger
    Given a pad where the finger draws
    When a finger stays 330 ms on the "red" well
    Then the inner edge of the band is 25.2 px from the center of the circle
    And the outer edge of the band is 103.6 px from the center of the circle

  Scenario: With the finger, a drop above the finger shows the color under it
    Given a pad where the finger draws
    And a finger stays 330 ms on the "red" well
    When the finger moves a quarter turn along the band
    Then a drop above the finger shows the selected color

  Scenario: A new color keeps the width and the opacity of the well
    Given the pen holds the "highlighter" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the "highlighter" well holds another hue
    And the "highlighter" well holds the width 16 at 35%

  Scenario: A new hue keeps its share of the strongest strength
    Given the pen holds the "blue" well
    When the pen moves a quarter turn along the band
    Then the selected color has the share of the strongest strength of the "blue" well

  # The center shows the color before the hold and the selected color

  Scenario: At the hold, both halves of the center show the well's color
    When the pen holds the "red" well
    Then the two halves of the center show the color of the "red" well

  Scenario: After a move, one half of the center shows the selected color
    Given the pen holds the "red" well
    When the pen moves a quarter turn along the band
    Then one half of the center shows the selected color

  Scenario: After a move, the other half of the center keeps the color before the hold
    Given the pen holds the "red" well
    When the pen moves a quarter turn along the band
    Then the other half of the center shows the color of the "red" well

  # A crossing of the outer edge opens a square

  Scenario: A move out of the band opens the square
    Given the pen holds the "red" well
    When the pen moves out of the band, away from the circle
    Then the square is open

  Scenario: The ring goes away when the square opens
    Given the pen holds the "red" well
    When the pen moves out of the band, away from the circle
    Then no ring is open

  Scenario: The square opens on the lightness of the well
    Given the pen holds the "blue" well
    And the pen moved a quarter turn along the band
    When the pen moves out of the band, away from the circle
    Then the selected color has the lightness of the "blue" well

  Scenario: The square opens on the strength of the well
    Given the pen holds the "blue" well
    And the pen moved a quarter turn along the band
    When the pen moves out of the band, away from the circle
    Then the selected color has the share of the strongest strength of the "blue" well

  Scenario: The square keeps the hue that the pen reached on the band
    Given the pen holds the "red" well
    And the pen moved a quarter turn along the band
    And the pen moved out of the band, away from the circle
    When the pen lifts
    Then the "red" well holds another hue

  Scenario: A move up in the square makes the color lighter
    Given the pen holds the "blue" well
    And the pen moved out of the band, away from the circle
    When the pen moves up 20 px
    Then the selected color is lighter than before the move

  Scenario: A move right in the square makes the color stronger
    Given the pen holds the "blue" well
    And the pen moved out of the band, away from the circle
    And the pen moved left 40 px
    When the pen moves right 20 px
    Then the selected color is stronger than before the move

  Scenario: A move up in the square keeps the hue
    Given the pen holds the "red" well
    And the pen moved out of the band, away from the circle
    When the pen moves up 20 px
    And the pen lifts
    Then the "red" well holds the same hue

  Scenario: A lift in the square gives the color to the well and to the pen
    Given the pen holds the "red" well
    And the pen moved out of the band, away from the circle
    When the pen moves up 20 px
    And the pen lifts
    Then the "red" well holds another lightness
    And the pen has the color of the "red" well

  Scenario: The top edge of the square gives white
    Given the pen holds the "blue" well
    And the pen moved out of the band, away from the circle
    When the pen moves up 400 px
    And the pen lifts
    Then the "blue" well holds "#ffffffff"

  Scenario: The bottom edge of the square gives black
    Given the pen holds the "blue" well
    And the pen moved out of the band, away from the circle
    When the pen moves down 400 px
    And the pen lifts
    Then the "blue" well holds "#000000ff"

  # The center gives back the color before the hold and opens the hexagons

  Scenario: The center gives back the color before the hold
    Given the pen holds the "red" well
    And the pen moved a quarter turn along the band
    When the pen moves into the center
    Then the "red" well shows what it held

  Scenario: A lift in the center keeps what the well held
    Given the pen holds the "red" well
    And the pen moved a quarter turn along the band
    And the pen moved into the center
    When the pen lifts
    Then the "red" well keeps what it held

  Scenario: The center opens the palette, the picker, the square, the width, the opacity and the options
    Given the pen holds the "red" well
    When the pen moves into the center
    Then the hexagons around the pen show "palette, picker, square, width, opacity, options"

  Scenario: The hexagon below the center opens the square
    Given the pen holds the "blue" well
    And the pen moved into the center
    When the pen moves to "square"
    Then the square is open

  Scenario: The square below the center opens on the color before the hold
    Given the pen holds the "blue" well
    And the pen moved a quarter turn along the band
    And the pen moved into the center
    When the pen moves to "square"
    Then the selected color has the lightness of the "blue" well
    And the selected color has the share of the strongest strength of the "blue" well

  Scenario: A move up from the square below the center keeps the strength
    Given the pen holds the "blue" well
    And the pen moved into the center
    And the pen moved to "square"
    When the pen moves up 20 px
    Then the selected color is lighter than before the move
    And the selected color has the share of the strongest strength of the "blue" well

  Scenario: The hexagons of the center are glued around the center of the ring
    Given the pen holds the "red" well
    When the pen moves into the center
    Then the hexagons of the center are glued around the center of the ring

  Scenario: A left hand mirrors the hexagons of the center
    Given a left hand
    And the pen holds the "red" well
    When the pen moves into the center
    Then the hexagons of the center are the mirror of those of a right hand

  Scenario: The options are at the top left of the center
    Given the pen holds the "red" well
    When the pen moves into the center
    Then "options" is at the top left of the pen

  Scenario: The picker is at the bottom right of the center
    Given the pen holds the "red" well
    When the pen moves into the center
    Then "picker" is at the bottom right of the pen

  Scenario: A left hand has the options at the top right of the center
    Given a left hand
    And the pen holds the "red" well
    When the pen moves into the center
    Then "options" is at the top right of the pen

  # The palette opens the fixed colors

  Scenario: The palette opens the six start colors around it
    Given the pen opened the hexagons of the "red" well
    When the pen moves to "palette"
    Then the six hexagons show "red, yellow, green, cyan, blue, magenta"

  Scenario: A stroke from the palette to a hexagon gives its color to the well
    Given the pen opened the hexagons of the "red" well
    And the pen moved to "palette"
    When the pen moves to the hexagon at the top
    And the pen lifts
    Then the "red" well holds the color of that hexagon

  Scenario: A lift on the palette changes nothing
    Given the pen opened the hexagons of the "red" well
    And the pen moved to "palette"
    When the pen lifts
    Then the "red" well keeps what it held

  # The picker copies a color into the well

  Scenario: A lift on the picker starts the eyedropper for the well
    Given the pen opened the hexagons of the "red" well
    And the pen moved to "picker"
    When the pen lifts
    Then the eyedropper is on for the "red" well

  Scenario: While the eyedropper is on for a well, the well is on
    Given the pen opened the hexagons of the "red" well
    And the pen moved to "picker"
    When the pen lifts
    Then the "red" well shows the eyedropper

  Scenario: A touch on another well copies its color into the well
    Given the pen chose the picker of the "red" well
    When the pen taps the "blue" well
    Then the "red" well holds the color of the "blue" well

  Scenario: The pen takes the color copied into the well
    Given the pen chose the picker of the "red" well
    When the pen taps the "blue" well
    Then the pen has the color of the "blue" well

  Scenario: The well picked from keeps its color
    Given the pen chose the picker of the "red" well
    When the pen taps the "blue" well
    Then the "blue" well keeps what it held

  Scenario: The copy of a color ends the eyedropper
    Given the pen chose the picker of the "red" well
    When the pen taps the "blue" well
    Then the eyedropper is off

  Scenario: A touch on a well with no color clears the color of the well
    Given the pen chose the picker of the "highlighter" well
    When the pen taps the "brush 8" well
    Then the "highlighter" well holds no color
    And the "highlighter" well holds the width 16 at 35%

  Scenario: After a touch on a well with no color, a well with only a color is empty
    Given the pen chose the picker of the "red" well
    When the pen taps the "empty" well
    Then the "red" well is empty

  Scenario: A touch on a well with no color keeps the pen's color
    Given the pen tapped the "blue" well
    And the pen chose the picker of the "red" well
    When the pen taps the "brush 8" well
    Then the pen has the color of the "blue" well

  Scenario: A touch on a well with no color ends the eyedropper
    Given the pen chose the picker of the "red" well
    When the pen taps the "brush 8" well
    Then the eyedropper is off

  Scenario: With a selection, a touch on a well with no color keeps the color of the well
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen chose the picker of the "red" well
    When the pen taps the "brush 8" well
    Then the "red" well keeps what it held

  Scenario: A touch on the page copies the color under the pen into the well
    Given the page shows "#2f6fdcff" under the pen
    And the pen chose the picker of the "red" well
    When the pen taps the page
    Then the "red" well holds "#2f6fdcff"

  Scenario: A tap on the pen cell ends the eyedropper of a well
    Given the pen chose the picker of the "red" well
    When the pen taps the pen cell
    Then the eyedropper is off

  Scenario: A tap on the pen cell leaves the well as it was
    Given the pen chose the picker of the "red" well
    When the pen taps the pen cell
    Then the "red" well keeps what it held

  Scenario: The picker of the desk copies a color into the desk
    Given the pen held the swatch "desk"
    And the pen moved into the center
    And the pen moved to "picker"
    And the pen lifted
    When the pen taps the "blue" well
    Then the "desk" swatch has the color of the "blue" well

  Scenario: The picker of the desk on a well with no color keeps the desk
    Given the pen tapped the "blue" well
    And the pen tapped the swatch "desk"
    And the pen held the swatch "desk"
    And the pen moved into the center
    And the pen moved to "picker"
    And the pen lifted
    When the pen taps the "brush 8" well
    Then the "desk" swatch has the color of the "blue" well

  Scenario: The eyedropper of the pen on a well with no color keeps the pen's color
    Given the pen tapped the "blue" well
    And the pen chose the picker of the pen
    When the pen taps the "brush 8" well
    Then the pen has the color of the "blue" well
    And the eyedropper is off

  # The options hold the pressure and the drop

  Scenario: The options open the pressure around them
    Given the pen opened the hexagons of the "red" well
    When the pen moves to "options"
    Then the hexagons around the pen show "pressure"

  Scenario: With wet paper, the options open the pressure and the drop
    Given the host allows wet paper
    And the pen opened the hexagons of the "red" well
    When the pen moves to "options"
    Then the hexagons around the pen show "pressure, drop"

  Scenario: The drop opens its choices around it
    Given the host allows wet paper
    And the pen opened the hexagons of the "red" well
    And the pen moved to "options"
    When the pen moves to "drop"
    Then the hexagons around the pen show "empty, half, full"

  Scenario: A lift on half gives a well with no line the drop and the pen's width
    Given the host allows wet paper
    And the pen is set to the width 3 at 100%
    And the pen opened the hexagons of the "red" well
    And the pen moved to "options"
    And the pen moved to "drop"
    When the pen moves to "half"
    And the pen lifts
    Then the "red" well has the drop "half"
    And the "red" well holds the width 3

  Scenario: A lift on half makes the pen paint on wet paper with half
    Given the host allows wet paper
    And the pen opened the hexagons of the "red" well
    And the pen moved to "options"
    And the pen moved to "drop"
    When the pen moves to "half"
    And the pen lifts
    Then the paper is "wet"
    And the pen's drop is "half"

  Scenario: A lift on the drop that the well has removes it
    Given the host allows wet paper
    And the "brush 3" well is given the drop "half"
    And the pen opened the hexagons of the "brush 3" well
    And the pen moved to "options"
    And the pen moved to "drop"
    When the pen moves to "half"
    And the pen lifts
    Then the "brush 3" well has no drop
    And the "brush 3" well holds the width 3 at 100%

  Scenario: Pressure turns on the pressure of a line that the pen draws without it
    Given the pen's pressure is set "off"
    And the pen opened the hexagons of the "brush 8" well
    And the pen moved to "options"
    When the pen moves to "pressure"
    And the pen lifts
    Then the "brush 8" well has the pressure
    And the pen's pressure is "on"

  Scenario: Pressure removes the pressure that the well has
    Given the "brush 8" well is given the pressure
    And the pen opened the hexagons of the "brush 8" well
    And the pen moved to "options"
    When the pen moves to "pressure"
    And the pen lifts
    Then the "brush 8" well has no pressure
    And the "brush 8" well holds the width 8 at 100%

  Scenario: Pressure on the ring of the pen turns the pen's pressure off
    Given the pen's pressure is set "on"
    And the pen opened the options of the pen
    When the pen moves to "pressure"
    And the pen lifts
    Then the pen's pressure is "off"

  Scenario: Pressure on the ring of the pen turns the pen's pressure on
    Given the pen's pressure is set "off"
    And the pen opened the options of the pen
    When the pen moves to "pressure"
    And the pen lifts
    Then the pen's pressure is "on"

  Scenario: A drop on the ring of the pen makes the pen paint on wet paper
    Given the host allows wet paper
    And the pen opened the options of the pen
    And the pen moved to "drop"
    When the pen moves to "full"
    And the pen lifts
    Then the paper is "wet"
    And the pen's drop is "full"

  Scenario: The drop of the pen on its ring makes the pen draw ink
    Given the host allows wet paper
    And the pen paints on wet paper with the drop "full"
    And the pen opened the options of the pen
    And the pen moved to "drop"
    When the pen moves to "full"
    And the pen lifts
    Then the paper is "strokes"

  Scenario: A lift on the options changes nothing
    Given the pen opened the hexagons of the "red" well
    And the pen moved to "options"
    When the pen lifts
    Then the "red" well has no pressure

  Scenario: Pressure gives a well with no line the pen's width
    Given the pen is set to the width 3 at 40%
    And the pen opened the hexagons of the "empty" well
    And the pen moved to "options"
    When the pen moves to "pressure"
    And the pen lifts
    Then the "empty" well has the pressure
    And the "empty" well holds the width 3
    And the "empty" well holds no opacity
    And the "empty" well holds no color

  # The width

  Scenario: The width of a well with no line starts from the pen's width
    Given the pen is set to the width 3 at 40%
    And the pen opened the width of the "red" well
    When the pen lifts
    Then the "red" well holds the width 3
    And the "red" well holds the color of the "red" well

  Scenario: A width set on a color gives it no opacity
    Given the pen is set to the width 3 at 40%
    And the pen opened the width of the "red" well
    When the pen moves up 36 px
    And the pen lifts
    Then the "red" well holds no opacity
    And the pen has the width 6 at 40%

  Scenario: The width of a well with a line starts from its width
    Given the pen is set to the width 3 at 100%
    And the pen opened the width of the "brush 8" well
    When the pen lifts
    Then the pen has the width 8 at 100%

  Scenario: The line shows above the pen
    Given the tray is at (700,660) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the line shows above the pen

  Scenario: The line follows the pen
    Given the tray is at (700,660) in a window of 1024 by 768
    And the pen opened the width of the "red" well
    When the pen moves up 48 px
    Then the line shows above the pen

  Scenario: With no room above, the line shows left of the pen
    Given the tray is at (700,16) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the line shows left of the pen

  Scenario: With no room above, a left hand sees the line right of the pen
    Given a left hand
    And the tray is at (700,16) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the line shows right of the pen

  Scenario: Four steps up double the width
    Given the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: Four steps down halve the width
    Given the pen opened the width of the "brush 8" well
    When the pen moves down 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 4 at 100%

  Scenario: Four steps right double the width
    Given the pen opened the width of the "brush 8" well
    When the pen moves right 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: Four steps left halve the width
    Given the pen opened the width of the "brush 8" well
    When the pen moves left 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 4 at 100%

  Scenario: Two steps up and two steps right double the width
    Given the pen opened the width of the "brush 8" well
    When the pen moves up 18 px
    And the pen moves right 18 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: Up and left, only the height counts
    Given the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen moves left 30 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: Down and right, only the height counts
    Given the pen opened the width of the "brush 8" well
    When the pen moves down 36 px
    And the pen moves right 30 px
    And the pen lifts
    Then the "brush 8" well holds the width 4 at 100%

  Scenario: A left hand widens the line with a move left
    Given a left hand
    And the pen opened the width of the "brush 8" well
    When the pen moves left 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: The width has no upper limit
    Given the pen opened the width of the "brush 8" well
    When the pen moves up 324 px
    And the pen lifts
    Then the "brush 8" well holds the width 4096 at 100%

  Scenario: The last step before 0 is 0.0625
    Given the pen opened the width of the "brush 8" well
    When the pen moves down 256 px
    And the pen lifts
    Then the "brush 8" well holds the width 0.0625 at 100%

  Scenario: A width of 0 clears the line of the well
    Given the pen opened the width of the "highlighter" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "highlighter" well holds no line

  Scenario: A width of 0 clears the pressure of the well
    Given the "brush 8" well is given the pressure
    And the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "brush 8" well has no pressure

  Scenario: A width of 0 clears the drop of the well
    Given the host allows wet paper
    And the "brush 8" well is given the drop "half"
    And the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "brush 8" well has no drop

  Scenario: A width of 0 keeps the opacity of the well
    Given the pen opened the width of the "highlighter" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "highlighter" well holds the opacity 35%

  Scenario: A width of 0 keeps the color of the well
    Given the pen opened the width of the "highlighter" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "highlighter" well holds the color of the "highlighter" well

  Scenario: After the width reaches 0, a move up widens the line at once
    Given the pen opened the width of the "brush 8" well
    And the pen moved down 400 px
    When the pen moves up 1 px
    And the pen lifts
    Then the "brush 8" well holds the width 0.0625 at 100%

  Scenario: A move in the width keeps the opacity
    Given the pen opened the width of the "highlighter" well
    When the pen moves up 36 px
    And the pen lifts
    Then the "highlighter" well holds the width 32 at 35%

  # With the switch zoom, the width of a ring has no steps
  #
  # With the switch zoom, the width of a ring is the dial of the line
  # button: 80 px double the width with no steps, and right and left set
  # the opacity at once.

  Scenario: With the switch zoom, the preview of the width shows at the top left of the pen
    Given the width stays on the screen at any zoom
    And the tray is at (700,660) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the preview of the line shows at the top left of the pen

  Scenario: With the switch zoom, the preview of the width follows the pen
    Given the width stays on the screen at any zoom
    And the tray is at (700,660) in a window of 1024 by 768
    And the pen opened the width of the "red" well
    When the pen moves up 48 px
    Then the preview of the line shows at the top left of the pen

  Scenario: With the switch zoom, with no room above, the preview stays in the window
    Given the width stays on the screen at any zoom
    And the tray is at (700,16) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the preview of the line is inside the window

  Scenario: With the switch zoom, a left hand sees the preview at the top right of the pen
    Given the width stays on the screen at any zoom
    And a left hand
    And the tray is at (700,660) in a window of 1024 by 768
    When the pen opens the width of the "red" well
    Then the preview of the line shows at the top right of the pen

  Scenario: With the switch zoom, 80 px up double the width
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves up 80 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: With the switch zoom, 80 px down halve the width
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves down 80 px
    And the pen lifts
    Then the "brush 8" well holds the width 4 at 100%

  Scenario: With the switch zoom, 20 px right raise the opacity by 10% and keep the width
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "highlighter" well
    When the pen moves right 20 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 45%

  Scenario: With the switch zoom, 20 px left lower the opacity by 10% and keep the width
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "highlighter" well
    When the pen moves left 20 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 25%

  Scenario: With the switch zoom, up and right set the width and the opacity at once
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "highlighter" well
    When the pen moves up 80 px
    And the pen moves right 20 px
    And the pen lifts
    Then the "highlighter" well holds the width 32 at 45%

  Scenario: With the switch zoom, up and left, the line widens and its opacity falls
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves up 80 px
    And the pen moves left 30 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 85%

  Scenario: With the switch zoom, down and right, the line thins and its opacity stops at 100%
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves down 80 px
    And the pen moves right 30 px
    And the pen lifts
    Then the "brush 8" well holds the width 4 at 100%

  Scenario: With the switch zoom, a left hand widens the line with a move up
    Given the width stays on the screen at any zoom
    And a left hand
    And the pen opened the width of the "brush 8" well
    When the pen moves up 80 px
    And the pen lifts
    Then the "brush 8" well holds the width 16 at 100%

  Scenario: With the switch zoom, the width has no upper limit
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves up 720 px
    And the pen lifts
    Then the "brush 8" well holds the width 4096 at 100%

  Scenario: With the switch zoom, the width before 0 is 0.0625
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    When the pen moves down 560 px
    And the pen lifts
    Then the "brush 8" well holds the width 0.0625 at 100%

  Scenario: With the switch zoom, 20 px up from 1 give about 1.189
    Given the width stays on the screen at any zoom
    And the pen is set to the width 1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves up 20 px
    And the pen lifts
    Then the "red" well holds a width of about 1.189

  Scenario: With the switch zoom, 20 px down from 1 give about 0.841
    Given the width stays on the screen at any zoom
    And the pen is set to the width 1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves down 20 px
    And the pen lifts
    Then the "red" well holds a width of about 0.841

  Scenario: With the switch zoom, a width starts from itself, with no step
    Given the width stays on the screen at any zoom
    And the pen is set to the width 1.1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves up 80 px
    And the pen lifts
    Then the "red" well holds a width of about 2.2

  Scenario: With the switch zoom, after the width reaches 0, a move up widens the line at once
    Given the width stays on the screen at any zoom
    And the pen opened the width of the "brush 8" well
    And the pen moved down 800 px
    When the pen moves up 1 px
    And the pen lifts
    Then the "brush 8" well holds a width of about 0.063

  # The opacity

  Scenario: The opacity of a well with none starts from the pen's opacity
    Given the pen is set to the width 3 at 40%
    And the pen opened the opacity of the "red" well
    When the pen lifts
    Then the "red" well holds the opacity 40%

  Scenario: An opacity set on a color gives it no width
    Given the pen is set to the width 3 at 100%
    And the pen opened the opacity of the "red" well
    When the pen moves down 10 px
    And the pen lifts
    Then the "red" well holds the opacity 90%
    And the "red" well holds no line
    And the pen has the width 3 at 90%

  Scenario: An opacity set on an empty well gives it only the opacity
    Given the pen is set to the width 3 at 100%
    And the pen opened the opacity of the "empty" well
    When the pen moves down 10 px
    And the pen lifts
    Then the "empty" well holds the opacity 90%
    And the "empty" well holds no color
    And the "empty" well holds no line

  Scenario: One step up raises the opacity by 10%
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves up 9 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 45%

  Scenario: One step down lowers the opacity by 10%
    Given the pen opened the opacity of the "brush 8" well
    When the pen moves down 9 px
    And the pen lifts
    Then the "brush 8" well holds the width 8 at 90%

  Scenario: One step right raises the opacity by 10%
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves right 9 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 45%

  Scenario: Down and right, only the height lowers the opacity
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves down 9 px
    And the pen moves right 30 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 25%

  Scenario: The opacity does not go over 100%
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves up 400 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 100%

  Scenario: After the opacity reaches 100%, a move down lowers it at once
    Given the pen opened the opacity of the "highlighter" well
    And the pen moved up 400 px
    When the pen moves down 1 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 90%

  Scenario: An opacity of 0 clears the opacity of the well
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "highlighter" well holds no opacity

  Scenario: An opacity of 0 keeps the color and the width of the well
    Given the pen opened the opacity of the "highlighter" well
    When the pen moves down 400 px
    And the pen lifts
    Then the "highlighter" well holds the color of the "highlighter" well
    And the "highlighter" well holds the width 16

  Scenario: After the opacity reaches 0, a move up raises it at once
    Given the pen opened the opacity of the "highlighter" well
    And the pen moved down 400 px
    When the pen moves up 1 px
    And the pen lifts
    Then the "highlighter" well holds the width 16 at 10%

  Scenario: A move from the opacity onto the picker still sets the opacity
    Given the pen opened the opacity of the "brush 8" well
    When the pen moves to the place of "picker"
    And the pen lifts
    Then the "brush 8" well holds the width 8 at less than 100%

  # A well shows what it holds

  Scenario: An empty well shows a dot
    Then the "empty" well shows "a dot"

  Scenario: A color shows a square
    Then the "red" well shows "a square"

  Scenario: A line shows a grey horizontal line
    Then the "brush 8" well shows "a horizontal line"

  Scenario: A color with a line shows its color over its width
    Then the "highlighter" well shows "a color over a width"

  Scenario: An opacity alone shows its percent
    Given the "empty" well is given the opacity 35%
    Then the "empty" well shows "35%"

  Scenario: A color with an opacity shows a square at that opacity
    Given the "red" well is given the opacity 35%
    Then the "red" well shows "a square"
    And the "red" well shows at 35%

  Scenario: A well with the pressure shows its sign at the top right
    Given the "brush 8" well is given the pressure
    Then the "brush 8" well shows the pressure at the top right

  Scenario: A well with a drop shows it at the bottom left
    Given the host allows wet paper
    And the "brush 3" well is given the drop "half"
    Then the "brush 3" well shows the drop "half" at the bottom left

  Scenario: A well with an opacity under 100% writes it at the top left
    Then the "highlighter" well writes "35" at the top left

  Scenario: A well with an opacity of 100% writes none
    Then the "brush 8" well writes nothing at the top left

  Scenario: An opacity of 100% alone shows its percent
    Given the "empty" well is given the opacity 100%
    Then the "empty" well shows "100%"

  Scenario: A well with no opacity writes none
    Then the "red" well writes nothing at the top left

  Scenario: An opacity alone is not written twice
    Given the "empty" well is given the opacity 35%
    Then the "empty" well writes nothing at the top left

  Scenario: Without the host's wet paper, a well shows no drop
    Given the "brush 3" well is given the drop "half"
    Then the "brush 3" well shows no drop

  Scenario: The pen cell writes the pen's opacity at the top left
    Given the pen is set to the width 8 at 35%
    Then the pen cell writes "35" at the top left

  Scenario: The pen cell writes no opacity for an opaque pen
    Given the pen is set to the width 8 at 100%
    Then the pen cell writes nothing at the top left

  Scenario: A pen with the pressure shows it in the pen cell
    Given the pen's pressure is set "on"
    Then the pen cell shows the pressure at the top right

  Scenario: A pen with no pressure shows no pressure in the pen cell
    Given the pen's pressure is set "off"
    Then the pen cell shows no pressure

  Scenario: A pen on wet paper shows its drop in the pen cell
    Given the host allows wet paper
    And the pen paints on wet paper with the drop "half"
    Then the pen cell shows the drop "half" at the bottom left

  Scenario: The thinnest line shows 1 px thick
    Then a width of 0.0625 shows a line 1 px thick

  Scenario: A width of 0.5 shows 1 px thick
    Then a width of 0.5 shows a line 1 px thick

  Scenario: A width of 1600 shows 14 px thick
    Then a width of 1600 shows a line 14 px thick

  Scenario: A wider line shows no thicker
    Then a width of 4096 shows a line 14 px thick

  Scenario: A thin width is written with no zero
    Then a width of 0.0625 is written ".0625"

  Scenario: A width is written as it is
    Then a width of 1.25 is written "1.25"

  Scenario: A width in the hundreds is written whole
    Then a width of 800 is written "800"

  Scenario: A width in the thousands is written with k
    Then a width of 1600 is written "1.6k"

  # The place of the cells

  Scenario: The pen cell opens the second row
    Then the pen cell is in column 1 of row 2

  Scenario: The second row holds its first well after the line button
    Then the "brush 1.5" well is in column 3 of row 2

  Scenario: The first row holds eight wells
    Then the well 8 is in column 8 of row 1

  Scenario: The tray holds fifteen wells
    Then the tray has 15 wells

  # The pen cell shows what the pen holds

  Scenario: The pen cell shows the color and the width of a well
    When the pen taps the "highlighter" well
    Then the pen cell shows the color of the "highlighter" well at 35%
    And the pen cell shows the width "16"

  Scenario: The pen cell shows a color and a line from two wells
    Given the pen tapped the "red" well
    When the pen taps the "brush 8" well
    Then the pen cell shows the color of the "red" well at 100%
    And the pen cell shows the width "8"

  Scenario: The pen cell follows a move in the width
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the pen cell shows the width "16"

  Scenario: With the eraser, the pen cell shows the ink
    Given the pen tapped the "red" well
    When the pen taps the tool "eraser"
    Then the pen cell shows the color of the "red" well at 100%

  Scenario: On wet paper, the pen cell shows half a load
    Given the host allows wet paper
    And the pen paints on wet paper with the drop "empty"
    And the pen tapped the "red" well
    When the pen draws a line 750 long on the page
    Then the pen cell shows a load of 50% in its color half

  Scenario: Under the Board, the pen cell shows a full load
    Given the picker shows the Board
    When the pen taps the "red" well
    Then the pen cell shows a load of 100% in its color half

  Scenario: On dry paper with no board, the pen cell shows no load
    When the pen taps the "red" well
    Then the pen cell shows no load

  Scenario: A hold on the pen cell opens the ring of the pen
    Given the pen tapped the "highlighter" well
    When the pen holds the pen cell
    Then the ring of the pen is open

  Scenario: The ring of the pen closes at the lift
    Given the pen held the pen cell
    When the pen lifts
    Then no ring is open

  Scenario: The ring of the pen starts on the pen's color
    Given the pen tapped the "red" well
    When the pen holds the pen cell
    Then the band shows the color of the "red" well under the pen

  Scenario: A move on the ring of the pen gives the pen the hue under it
    Given the pen tapped the "red" well
    And the pen held the pen cell
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the pen has another hue than the "red" well

  Scenario: A change on the ring of the pen goes to no well
    Given the pen tapped the "red" well
    And the pen held the pen cell
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the "red" well keeps what it held

  Scenario: A width set on the ring of the pen goes to the pen
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    When the pen moves up 36 px
    And the pen lifts
    Then the pen has the width 16 at 100%

  Scenario: A width set on the ring of the pen goes to no well
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    When the pen moves up 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 8 at 100%

  Scenario: The width of the pen goes down to 0
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    When the pen moves down 400 px
    Then the line shows the width 0

  Scenario: The width 0 of the pen shows in red
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    When the pen moves down 400 px
    Then the line shows in red

  Scenario: A lift at the width 0 gives the pen the width 0.0625
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    When the pen moves down 400 px
    And the pen lifts
    Then the pen has the width 0.0625 at 100%

  Scenario: One step down from 0.0625 gives the pen the width 0
    Given the pen is set to the width 0.0625 at 100%
    And the pen opened the width of the pen
    When the pen moves down 9 px
    Then the line shows the width 0

  Scenario: After the width of the pen reaches 0, a move up gives 0.0625 at once
    Given the pen tapped the "brush 8" well
    And the pen opened the width of the pen
    And the pen moved down 400 px
    When the pen moves up 1 px
    Then the line shows the width 0.0625

  Scenario: The opacity of the pen goes down to 0%
    Given the pen tapped the "brush 8" well
    And the pen opened the opacity of the pen
    When the pen moves down 400 px
    Then the line shows the opacity 0%

  Scenario: The opacity 0% of the pen shows in red
    Given the pen tapped the "brush 8" well
    And the pen opened the opacity of the pen
    When the pen moves down 400 px
    Then the line shows in red

  Scenario: A lift at the opacity 0% gives the pen 10%
    Given the pen tapped the "brush 8" well
    And the pen opened the opacity of the pen
    When the pen moves down 400 px
    And the pen lifts
    Then the pen has the width 8 at 10%

  Scenario: The width 0 of a well shows no red
    Given the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    Then the line shows no red

  # The picker of the pen picks a color from the page

  Scenario: The picker of the pen starts the eyedropper
    When the pen chooses the picker of the pen
    Then the eyedropper is on

  Scenario: While the eyedropper is on, the pen cell is on
    When the pen chooses the picker of the pen
    Then the pen cell shows the eyedropper

  Scenario: A second tap on the pen cell ends the eyedropper
    Given the pen chose the picker of the pen
    When the pen taps the pen cell
    Then the eyedropper is off

  Scenario: A second tap on the pen cell keeps the pen
    Given the pen tapped the "red" well
    And the pen chose the picker of the pen
    When the pen taps the pen cell
    Then the pen has the color of the "red" well

  Scenario: A finger tap on the pen cell starts no eyedropper
    When a finger taps the pen cell
    Then the eyedropper is off

  Scenario: The lift on the page gives the pen the color under it
    Given the page shows "#2f6fdcff" under the pen
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the pen has the color "#2f6fdcff"

  Scenario: The lift on the page ends the eyedropper
    Given the page shows "#2f6fdcff" under the pen
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the eyedropper is off

  Scenario: The touch of the eyedropper draws no line
    Given the pen chose the picker of the pen
    When the pen touches the page
    And the pen moves 40 px on the page and lifts
    Then the page is blank

  Scenario: With a selection, the eyedropper gives the color to the selected line
    Given the page shows "#2f6fdcff" under the pen
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the first line has the color "#2f6fdcff"

  Scenario: A touch of the pen on a tool ends the eyedropper
    Given the pen chose the picker of the pen
    When the pen taps the tool "eraser"
    Then the eyedropper is off

  Scenario: A touch of the pen on a tool still acts
    Given the pen chose the picker of the pen
    When the pen taps the tool "eraser"
    Then the tool is "eraser"

  Scenario: With no color under the pen, the lift keeps the pen's color
    Given the page shows no color under the pen
    And the pen tapped the "red" well
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the pen has the color of the "red" well

  Scenario: The disc follows the hover of the pen
    Given the pen chose the picker of the pen
    When the pen hovers over the page at (420,310)
    Then the disc is at (420,310)

  Scenario: The disc shows the color under the pen
    Given the page shows "#2f6fdcff" under the pen
    And the pen chose the picker of the pen
    When the pen hovers over the page at (420,310)
    Then the disc shows "#2f6fdcff"

  Scenario: A mouse with no button shows no disc
    Given the pen chose the picker of the pen
    When a mouse moves over the page at (420,310)
    Then no disc shows

  Scenario: Without hover, the disc shows at the touch
    Given the pen chose the picker of the pen
    When the pen touches the page
    Then the disc is at (300,400)

  Scenario: The disc follows the pen while it touches
    Given the pen chose the picker of the pen
    And the pen touched the page
    When the pen moves on the page to (420,310)
    Then the disc is at (420,310)

  # A line gives its whole look

  Scenario: A line gives the pen its width and its opacity
    Given the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen tapped the "brush 3" well
    And the pen chose the picker of the pen
    When the pen taps the first line
    Then the pen has the width 16 at 35%

  Scenario: A line gives the pen its color
    Given the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen tapped the "red" well
    And the pen chose the picker of the pen
    When the pen taps the first line
    Then the pen has the color of the "highlighter" well

  Scenario: A line gives the pen its pressure
    Given the pen's pressure is set "on"
    And the pen drew 1 lines on the page
    And the pen's pressure is set "off"
    And the pen chose the picker of the pen
    When the pen taps the first line
    Then the pen's pressure is "on"

  Scenario: The picker of a well on a line gives the well its width and its opacity
    Given the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen chose the picker of the "red" well
    When the pen taps the first line
    Then the "red" well holds the width 16 at 35%

  Scenario: The picker of a well on a line gives the well its color
    Given the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen chose the picker of the "red" well
    When the pen taps the first line
    Then the "red" well holds the color of the "highlighter" well

  Scenario: Off a line, the eyedropper keeps the pen's width and opacity
    Given the page shows "#2f6fdcff" under the pen
    And the pen tapped the "highlighter" well
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the pen has the width 16 at 35%

  Scenario: Over a line, the disc shows the color of the line
    Given the page shows "#2f6fdcff" under the pen
    And the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen chose the picker of the pen
    When the pen hovers over the first line
    Then the disc shows the color of the "highlighter" well

  # The eyedropper picks the paint of the board

  Scenario: A touch on the board copies its paint into the well
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen chose the picker of the "red" well
    When the pen taps the board at (60,60)
    Then the "red" well holds the paint of the board at (60,60)

  Scenario: The lift on the board gives the pen the paint under it
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen tapped the "red" well
    And the pen chose the picker of the pen
    When the pen taps the board at (60,60)
    Then the pen has the paint of the board at (60,60)

  Scenario: The eyedropper takes the paint under the pen at the lift
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen laid the "amber" well at (200,60) on the board
    And the pen chose the picker of the "red" well
    When the pen strokes the board from (60,60) to (200,60)
    Then the "red" well holds the paint of the board at (200,60)

  Scenario: The lift on the board ends the eyedropper
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen chose the picker of the pen
    When the pen taps the board at (60,60)
    Then the eyedropper is off

  Scenario: The touch of the eyedropper lays no paint on the board
    Given the picker shows the Board
    And the pen tapped the "blue" well
    And the pen chose the picker of the pen
    When the pen taps the board at (60,60)
    Then the board is empty at (60,60)

  Scenario: The stroke of the eyedropper mixes no paint
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen chose the picker of the pen
    When the pen strokes the board from (60,60) to (200,60)
    Then the board is empty at (130,60)

  Scenario: On an empty place of the board, the lift keeps the pen's color
    Given the picker shows the Board
    And the pen tapped the "red" well
    And the pen chose the picker of the pen
    When the pen taps the board at (60,60)
    Then the pen has the color of the "red" well

  Scenario: On an empty place of the board, the lift ends the eyedropper
    Given the picker shows the Board
    And the pen chose the picker of the pen
    When the pen taps the board at (60,60)
    Then the eyedropper is off

  Scenario: Over the board, the disc shows the paint under the pen
    Given the picker shows the Board
    And the pen laid the "blue" well at (60,60) on the board
    And the pen chose the picker of the pen
    When the pen hovers over the board at (60,60)
    Then the disc shows the paint of the board at (60,60)

  # The tools

  Scenario: The tools of the tray
    Then the tools are "undo, eraser, redo, pressure, paint, picker, settings"

  Scenario: Undo opens the row of tools
    Then the tool "undo" is in column 1 of the row of tools

  Scenario: The eraser sits between undo and redo
    Then the tool "eraser" is in column 2 of the row of tools
    And the tool "redo" is in column 3 of the row of tools

  Scenario: The pressure and paint follow redo
    Then the tool "pressure" is in column 4 of the row of tools
    And the tool "paint" is in column 5 of the row of tools

  Scenario: The picker is the seventh cell of the row of tools
    Then the tool "picker" is in column 7 of the row of tools

  Scenario: Settings is the last cell of the row
    Then the tool "settings" is in the last column of the tray

  Scenario: Settings shows a circle of six dots
    Then the sign of "settings" is a circle of 6 dots

  Scenario: A tap on the pressure turns the pressure on
    Given the pen's pressure is set "off"
    When the pen taps the tool "pressure"
    Then the pen's pressure is "on"

  Scenario: A second tap turns it off
    Given the pen's pressure is set "off"
    And the pen tapped the tool "pressure"
    When the pen taps the tool "pressure"
    Then the pen's pressure is "off"

  Scenario: A tap on the eraser chooses it
    When the pen taps the tool "eraser"
    Then the tool is "eraser"

  Scenario: A second tap on the eraser brings the pen back
    Given the pen tapped the tool "eraser"
    When the pen taps the tool "eraser"
    Then the tool is "ink"

  Scenario: A hold on the eraser shows its width
    When the pen holds the tool "eraser"
    Then the line shows the width 12

  Scenario: A hold on the eraser shows the line above the pen
    Given the tray is at (700,660) in a window of 1024 by 768
    When the pen holds the tool "eraser"
    Then the line shows above the pen

  Scenario: A move up from a hold on the eraser widens it
    Given the pen held the tool "eraser"
    When the pen moves up 36 px
    And the pen lifts
    Then the eraser has the width 24

  Scenario: A move down from a hold on the eraser thins it
    Given the pen held the tool "eraser"
    When the pen moves down 36 px
    And the pen lifts
    Then the eraser has the width 6

  Scenario: A lift after a hold on the eraser chooses it
    Given the pen held the tool "eraser"
    When the pen lifts
    Then the tool is "eraser"
    And the eraser has the width 12

  Scenario: A hold on the eraser keeps it chosen
    Given the pen tapped the tool "eraser"
    And the pen held the tool "eraser"
    When the pen lifts
    Then the tool is "eraser"

  Scenario: The width 0 of the eraser shows in red
    Given the pen held the tool "eraser"
    When the pen moves down 400 px
    Then the line shows in red

  Scenario: A lift at the width 0 gives the eraser the width 0.0625
    Given the pen held the tool "eraser"
    When the pen moves down 400 px
    And the pen lifts
    Then the eraser has the width 0.0625

  Scenario: The width of the eraser leaves the pen's width
    Given the pen is set to the width 3 at 100%
    And the pen held the tool "eraser"
    When the pen moves up 36 px
    And the pen lifts
    Then the pen has the width 3 at 100%

  Scenario: A line keeps the eraser
    Given the pen tapped the tool "eraser"
    When the pen taps the "brush 8" well
    Then the tool is "eraser"

  Scenario: The host hears the eraser as the pen
    Given the pen tapped the tool "eraser"
    When the pen taps the "brush 8" well
    Then the host heard the tool "ink"

  Scenario: A tap on paint chooses the filled area
    When the pen taps the tool "paint"
    Then the tool is "paint"

  Scenario: A tap on undo takes the last stroke away
    Given the pen drew 1 lines on the page
    When the pen taps the tool "undo"
    Then the page is blank

  Scenario: A hold on undo repeats it
    Given the pen drew 3 lines on the page
    When the pen stays 700 ms on the tool "undo"
    Then the page is blank

  # Settings opens a row of switches

  Scenario: The row is closed at the start
    Then the row of settings is closed

  Scenario: A tap on Settings opens the hand, the zoom and the page
    When the pen taps the tool "settings"
    Then the row of settings holds "hand, zoom, page"

  Scenario: The row holds the theme when the host gives its switch
    Given the host gives the theme switch
    When the pen taps the tool "settings"
    Then the row of settings holds "hand, zoom, theme, page"

  Scenario: With wet paper, the row holds no water and no drop
    Given the host allows wet paper
    When the pen taps the tool "settings"
    Then the row of settings holds "hand, zoom, page"

  Scenario: Over the images of a PDF, the row holds no page
    Given the host lays the images of a PDF
    When the pen taps the tool "settings"
    Then the row of settings holds "hand, zoom"

  Scenario: A tap on the hand changes the hand
    When the pen taps the switch "hand"
    Then the hand is "left"

  Scenario: A tap on the zoom keeps the width on the screen at any zoom
    When the pen taps the switch "zoom"
    Then a new width is on the screen

  Scenario: Wet paper is off at the start
    Given the host allows wet paper
    Then the paper is "strokes"

  # The page opens a row of the desk and the pages

  Scenario: A tap on the page opens the page row
    Given the pen tapped the tool "settings"
    When the pen taps the switch "page"
    Then the page row holds "desk, pages, page color, guides, spacing, margin, margin width"

  Scenario: The page row is under the row of settings
    Given the pen tapped the tool "settings"
    When the pen taps the switch "page"
    Then the tray has 5 rows

  Scenario: A tap on Settings closes the page row
    Given the pen tapped the tool "settings"
    And the pen tapped the switch "page"
    When the pen taps the tool "settings"
    Then the page row is closed

  Scenario: A tap on the pages turns them on
    When the pen taps the switch "pages"
    Then the pages are "on"

  Scenario: A tap on the guides shows lines
    When the pen taps the switch "guides"
    Then the guides are "lines"

  Scenario: A second tap on the guides shows squares
    Given the pen tapped the switch "guides"
    When the pen taps the switch "guides"
    Then the guides are "squares"

  Scenario: A third tap on the guides shows none
    Given the pen tapped the switch "guides"
    And the pen tapped the switch "guides"
    When the pen taps the switch "guides"
    Then the guides are "none"

  Scenario: A tap on the spacing keeps it
    When the pen taps the switch "spacing"
    Then the spacing is 8 mm

  Scenario: A move down from the spacing narrows it by one step for 36 px
    When the pen touches the switch "spacing"
    And the pen moves down 36 px
    Then the spacing is 7 mm

  Scenario: A move down of 72 px from the spacing makes it 5 mm
    When the pen touches the switch "spacing"
    And the pen moves down 72 px
    Then the spacing is 5 mm

  Scenario: A move up from the spacing widens it
    Given the spacing is set to 5 mm
    When the pen touches the switch "spacing"
    And the pen moves up 36 px
    Then the spacing is 7 mm

  Scenario: The spacing stops at 8 mm
    When the pen touches the switch "spacing"
    And the pen moves up 72 px
    Then the spacing is 8 mm

  Scenario: The spacing cell shows the value in mm during the move
    When the pen touches the switch "spacing"
    And the pen moves down 72 px
    Then the switch "spacing" shows "5"

  Scenario: The lift keeps the spacing
    When the pen touches the switch "spacing"
    And the pen moves down 36 px
    And the pen lifts
    Then the spacing is 7 mm

  Scenario: A tap on the margin turns it off
    When the pen taps the switch "margin"
    Then the margin is "off"

  Scenario: A tap on the margin width makes the margin wide
    When the pen taps the switch "margin width"
    Then the margin width is "wide"

  Scenario: The host hears a change of the page settings
    When the pen taps the switch "guides"
    Then the host heard the guides "lines"

  Scenario: A tap on the desk gives it the pen's color
    Given the pen tapped the "blue" well
    When the pen taps the swatch "desk"
    Then the "desk" swatch has the color of the "blue" well

  Scenario: A tap on the page color gives it a Teacher color as it shows
    Given the picker shows the Teacher colors
    And the pen tapped the "red" well
    When the pen taps the swatch "page color"
    Then the "page color" swatch has place 2 of Teacher as it shows

  Scenario: A hold on the desk opens its ring
    When the pen holds the swatch "desk"
    Then the ring of the "desk" swatch is open

  Scenario: A move on the ring of the page color gives it the color under the pen
    Given the pen held the swatch "page color"
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the "page color" swatch has the color under the pen

  Scenario: The ring of a swatch keeps the pen's color
    Given the pen held the swatch "page color"
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the pen has the color of the "text" well

  Scenario: The ring of a swatch leaves the selected lines alone
    Given the pen drew 1 lines on the page
    And a finger circled the first line
    And the pen held the swatch "desk"
    When the pen moves a quarter turn along the band
    Then the first line has the color of the "text" well

  Scenario: The center of a swatch opens only the palette, the picker and the square
    Given the pen held the swatch "desk"
    When the pen moves into the center
    Then the hexagons around the pen show "palette, picker, square"

  # The tray follows the page color

  Scenario: With no page and no desk color, the tray follows the theme
    Given the theme becomes dark
    Then the tray has the colors of the theme

  Scenario: A white page makes the tray light in a dark theme
    Given the theme becomes dark
    When the pen taps the switch "pages"
    Then the tray is "light"

  Scenario: A dark page color makes the tray dark
    Given the pen tapped the switch "pages"
    When the page color is set to "#2f353dff"
    Then the tray is "dark"

  Scenario: With the pages off, a dark desk makes the tray dark
    When the desk color is set to "#2f353dff"
    Then the tray is "dark"

  Scenario: With the pages on, the page color wins over the desk
    Given the desk color is set to "#2f353dff"
    When the pen taps the switch "pages"
    Then the tray is "light"

  Scenario: The tray changes at once when the pages turn off
    Given the desk color is set to "#2f353dff"
    And the pen tapped the switch "pages"
    When the pen taps the switch "pages"
    Then the tray is "dark"

  Scenario: A dark tray shows the text well in the light text color
    When the desk color is set to "#2f353dff"
    Then the "text" well shows the text color of the dark theme

  # The Picker cell opens the hexagons of the palettes

  Scenario: The Picker cell shows the sign of the ring at the start
    Then the Picker cell shows the sign "ring"

  Scenario: A tap on the Picker cell opens the hexagons of the palettes
    When the pen taps the tool "picker"
    Then the hexagons of the palettes show "teacher, ring, palette"

  Scenario: The hexagons stay open after the tap
    When the pen taps the tool "picker"
    Then the hexagons of the palettes are open

  Scenario: The hexagons of the palettes are around the pen
    When the pen taps the tool "picker"
    Then the hexagons of the palettes are glued around the hexagon under the pen

  Scenario: A tap on a hexagon chooses its palette
    Given the pen tapped the tool "picker"
    When the pen taps the palette "teacher"
    Then the picker is "T"

  Scenario: A tap on a hexagon closes the hexagons
    Given the pen tapped the tool "picker"
    When the pen taps the palette "teacher"
    Then the hexagons of the palettes are closed

  Scenario: The Picker cell shows the sign of the chosen palette
    Given the pen tapped the tool "picker"
    When the pen taps the palette "teacher"
    Then the Picker cell shows the sign "teacher"

  Scenario: A move from the Picker cell to a hexagon and a lift chooses its palette
    When the pen touches the tool "picker"
    And the pen moves to the palette "teacher"
    And the pen lifts
    Then the picker is "T"

  Scenario: A tap beside the hexagons closes them and keeps the palette
    Given the pen tapped the tool "picker"
    When the pen taps the "red" well
    Then the hexagons of the palettes are closed
    And the picker is "R"

  Scenario: A finger chooses a palette too
    Given a finger tapped the tool "picker"
    When a finger taps the palette "teacher"
    Then the picker is "T"

  # The hexagons of a choice are sober

  Scenario: The hexagons of the palettes have the background color of the tray
    When the pen taps the tool "picker"
    Then the hexagons of the palettes have the look "sober"

  Scenario: The hexagons of the center have the background color of the tray
    When the pen opens the hexagons of the "red" well
    Then the hexagons of the center have the look "sober"

  Scenario: The center of the hexagons shows the color before the hold
    When the pen opens the hexagons of the "red" well
    Then the center of the hexagons shows the color of the "red" well

  # The Teacher colors

  Scenario: A tap on a Teacher color gives a color that follows the theme
    Given the picker shows the Teacher colors
    When the pen taps the "red" well
    And the pen draws a line on the page
    Then the line has place 2 of Teacher

  Scenario: A hold on a Teacher color opens nothing
    Given the picker shows the Teacher colors
    When the pen stays 400 ms on the "red" well
    Then no ring is open

  Scenario: The second row keeps its wells under Teacher
    Given the picker shows the Teacher colors
    When the pen taps the "brush 8" well
    Then the pen has the width 8 at 100%

  # The tray has a place in the window

  Scenario: A finger drags the tray from a well
    Given the tray is at (700,16) in a window of 1024 by 768
    When a finger drags from the "red" well by (-200,300)
    Then the tray is at (500,316)

  Scenario: The pen drags the tray by its grip
    Given the tray is at (700,16) in a window of 1024 by 768
    When the pen drags from the grip by (-200,300)
    Then the tray is at (500,316)

  Scenario: A pen drag from a well does not move the tray
    Given the tray is at (700,16) in a window of 1024 by 768
    When the pen drags from the "red" well by (-200,300)
    Then the tray is at (700,16)

  Scenario: The tray stops at the edge of the window
    Given the tray is at (700,16) in a window of 1024 by 768
    When a finger drags from the "red" well by (-900,900)
    Then the tray is at (0,660)

  Scenario: A smaller window brings the tray back in
    Given the tray is at (700,600) in a window of 1024 by 768
    When the window becomes 800 by 600
    Then the tray is at (494,492)

  Scenario: A wide window again lets the tray leave the left edge
    Given the tray is at (700,16) in a window of 1024 by 768
    And the window becomes 200 by 768
    And the window becomes 1024 by 768
    When a finger drags from the "red" well by (300,0)
    Then the tray is at (300,16)

  Scenario: A drag draws no well again
    Given the tray is at (700,16) in a window of 1024 by 768
    And the wells are watched
    When a finger drags from the "red" well by (-200,300)
    Then no well drew again

  Scenario: A new color draws only its well again
    Given the wells are watched
    And the pen holds the "red" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then only the "red" well drew again

  Scenario: The host hears the place at the lift
    Given the tray is at (700,16) in a window of 1024 by 768
    When a finger drags from the "red" well by (-200,300)
    Then the host heard the place (500,316) once

  Scenario: The place stays across a reload
    Given the tray is at (700,16) in a window of 1024 by 768
    And a finger dragged from the "red" well by (-200,300)
    When the host loads the pad again from its settings
    Then the tray is at (500,316)

  Scenario: The wells stay across a reload
    Given the pen chose the picker of the "red" well
    And the pen tapped the "empty" well
    When the host loads the pad again from its settings
    Then the "red" well is empty

  # A finger tap on the page shows the tray or hides it

  Scenario: A new pad starts with the tray hidden
    Then the tray is hidden

  Scenario: A finger tap on the page shows the tray
    When one finger taps the page
    Then the tray shows

  Scenario: A second finger tap hides the tray
    Given one finger tapped the page
    When one finger taps the page
    Then the tray is hidden

  # The host may take a finger tap, at its point of the pad, for a place of
  # its own: lea shows the question of a box. The tray then stays as it is.

  Scenario: A tap that the host takes keeps the tray
    Given the host takes the finger taps
    When one finger taps the page
    Then the tray is hidden
    And the host has the tap at (300,400)

  # The tray shows above the finger, with the pen cell over it

  Scenario: The tray shows above the finger with the pen cell over it
    Given the tray is at (700,16) in a window of 1024 by 768
    When one finger taps the page at (300,400)
    Then the tray is at (282,220)

  Scenario: A left hand shows the pen cell over the finger
    Given the tray is at (700,16) in a window of 1024 by 768
    And a left hand
    When one finger taps the page at (300,400)
    Then the tray is at (12,220)

  Scenario: The color of the pen does not move the tray
    Given the tray is at (700,16) in a window of 1024 by 768
    And the pen tapped the "red" well
    When one finger taps the page at (300,400)
    Then the tray is at (282,220)

  Scenario: The tray shows above the finger in a pane away from the corner
    Given the tray is at (700,16) in a window of 1024 by 768
    And the pane is at (100,50) in the window
    When one finger taps the page at (300,400)
    Then the tray is at (382,270)

  # A left hand mirrors the tray

  Scenario: A left hand has the pen cell on the right
    Given a left hand
    Then the middle of the pen cell is 288 px from the left of the tray

  Scenario: A left hand has undo on the right
    Given a left hand
    Then the middle of the tool "undo" is 288 px from the left of the tray

  Scenario: A left hand has the settings on the left, after the grip
    Given a left hand
    Then the middle of the tool "settings" is 36 px from the left of the tray

  Scenario: The tray shows inside the window
    Given the tray is at (700,16) in a window of 1024 by 768
    And the pen tapped the "red" well
    When one finger taps the page at (10,50)
    Then the tray is at (0,0)

  Scenario: The tray shows below the status bar
    Given the tray is at (700,100) in a window of 1024 by 768 with 24 px of status bar
    And the pen tapped the "red" well
    When one finger taps the page at (10,50)
    Then the tray is at (0,24)

  Scenario: A drag stops at the status bar
    Given the tray is at (700,100) in a window of 1024 by 768 with 24 px of status bar
    When a finger drags from the "red" well by (0,-200)
    Then the tray is at (700,24)

  Scenario: A place kept above the status bar comes back below it
    Given the tray is at (700,100) in a window of 1024 by 768
    And a finger dragged from the "red" well by (0,-100)
    When the host loads the pad again from its settings
    And the window has 24 px of status bar
    Then the tray is at (700,24)

  Scenario: A tap that hides the tray keeps its place
    Given the tray is at (700,16) in a window of 1024 by 768
    And the pen tapped the "red" well
    And one finger tapped the page at (300,400)
    When one finger taps the page at (600,600)
    Then the tray is hidden
    And the tray is at (282,220)

  Scenario: The pen on the page keeps the tray
    Given one finger tapped the page
    And the pen touched the page
    When the pen lifts from the page
    Then the tray shows

  Scenario: A reload keeps a hidden tray
    Given one finger tapped the page
    And one finger tapped the page
    When the host loads the pad again from its settings
    Then the tray is hidden

  Scenario: A reload keeps a shown tray
    Given one finger tapped the page
    When the host loads the pad again from its settings
    Then the tray shows

  # The first tray

  Scenario: The first row holds five colors
    Then the wells 1 to 5 hold only a color

  Scenario: The second row holds three lines and the highlighter
    Then the "brush 1.5" well holds the width 1.5 at 100%
    And the "brush 3" well holds the width 3 at 100%
    And the "brush 8" well holds the width 8 at 100%
    And the "highlighter" well holds the width 16 at 35%

  Scenario: The other wells are empty
    Then 6 wells are empty

  Scenario: The text color follows the theme
    Given the pen tapped the "text" well
    And the pen drew 1 lines on the page
    When the theme becomes dark
    Then the line has the text color of the dark theme

  # The width steps

  Scenario: One step up from 1 gives 1.25
    Given the pen is set to the width 1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves up 9 px
    And the pen lifts
    Then the "red" well holds the width 1.25

  Scenario: One step down from 1 gives 0.875
    Given the pen is set to the width 1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves down 9 px
    And the pen lifts
    Then the "red" well holds the width 0.875

  Scenario: A width between two steps starts from the nearest
    Given the pen is set to the width 1.1 at 100%
    And the pen opened the width of the "red" well
    When the pen moves up 9 px
    And the pen lifts
    Then the "red" well holds the width 1.25

  # A stroke keeps what it was drawn with

  Scenario: A new pad draws in the text color
    When the pen draws a line on the page
    Then the line has the color of the "text" well

  Scenario: A new width serves only the strokes after it
    Given the pen tapped the "brush 3" well
    And the pen drew 1 lines on the page
    When the pen taps the "brush 8" well
    Then the line has the width 3 at 100%

  Scenario: A new color serves only the strokes after it
    Given the pen tapped the "red" well
    And the pen drew 1 lines on the page
    When the pen taps the "blue" well
    Then the line has the color of the "red" well

  Scenario: A Teacher stroke takes the color of the page
    Given the picker shows the Teacher colors
    And the pen tapped the "red" well
    And the pen drew 1 lines on the page
    When the page gives the purple "#112233ff"
    Then the line shows the color "#112233"

  # A change with a selection goes to the selected strokes

  Scenario: A tap on a color gives the color to the selected line
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "red" well
    Then the first line has the color of the "red" well

  Scenario: A line that is not selected keeps its color
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "red" well
    Then the second line has the color of the "text" well

  Scenario: A tap on a color keeps the width of the selected line
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And the pen tapped the "brush 8" well
    And a finger circled the first line
    When the pen taps the "red" well
    Then the first line has the width 3 at 100%

  Scenario: A tap on a line gives the width to the selected line
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "brush 8" well
    Then the first line has the width 8 at 100%

  Scenario: A tap on a line keeps the color of the selected line
    Given the pen tapped the "red" well
    And the pen drew 2 lines on the page
    And the pen tapped the "blue" well
    And a finger circled the first line
    When the pen taps the "brush 8" well
    Then the first line has the color of the "red" well

  Scenario: A new color keeps the opacity of the selected line
    Given the pen tapped the "highlighter" well
    And the pen drew 2 lines on the page
    And the pen tapped the "brush 3" well
    And a finger circled the first line
    When the pen taps the "red" well
    Then the first line has the width 16 at 35%

  Scenario: A color set on the ring goes to the selected line
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen held the "red" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the first line has the color the pen reached

  Scenario: A width set in the width goes to the selected line
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the first line has the width 6 at 100%

  Scenario: With a selection, the width 0 shows in red
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    Then the line shows in red

  Scenario: With a selection, a lift at the width 0 gives the line the width 0.0625
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    And the pen lifts
    Then the first line has the width 0.0625 at 100%

  Scenario: The line stays selected after a change
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "red" well
    Then the first line is selected

  Scenario: Undo gives back the color of the selected line
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen tapped the "red" well
    When the pen taps the tool "undo"
    Then the first line has the color of the "text" well

  # The selected strokes change while the pen moves

  Scenario: A move on the ring shows its color on the selected line
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen held the "red" well
    When the pen moves a quarter turn along the band
    Then the first line has the color under the pen

  Scenario: A move in the width shows the width on the selected line
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    Then the first line has the width 6 at 100%

  Scenario: At the width 0, the selected line shows the width 0.0625
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves down 400 px
    Then the first line has the width 0.0625 at 100%

  Scenario: A move in the opacity shows the opacity on the selected line
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the opacity of the "brush 8" well
    When the pen moves down 9 px
    Then the first line has the width 3 at 90%

  Scenario: A move in the width keeps the line that is not selected
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    Then the second line has the width 3 at 100%

  Scenario: One undo gives back the width from before a move in the width
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    And the pen moved up 36 px
    And the pen lifted
    When the pen taps the tool "undo"
    Then the first line has the width 3 at 100%

  Scenario: A cancel of the pen gives the selected line back its color
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen held the "red" well
    And the pen moved a quarter turn along the band
    When the browser cancels the pen
    Then the first line has the color of the "text" well

  # A change with a selection gives the pen the color, and keeps its width and its opacity

  Scenario: A tap on a color with a selection gives the pen the color
    Given the pen tapped the "blue" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "red" well
    Then the pen cell shows the color of the "red" well at 100%

  Scenario: A color set on the ring with a selection goes to the pen
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen held the "red" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the pen has the color the pen reached

  Scenario: The eyedropper with a selection gives the pen the color
    Given the page shows "#2f6fdcff" under the pen
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen chose the picker of the pen
    When the pen taps the page
    Then the pen has the color "#2f6fdcff"

  Scenario: A tap on a well with the three things keeps the pen's width with a selection
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen taps the "highlighter" well
    Then the pen has the width 3 at 100%

  Scenario: A tap on a line with a selection keeps the pen's color
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen tapped the "red" well
    When the pen taps the "brush 8" well
    Then the pen has the color of the "red" well

  Scenario: A width set with a selection keeps the pen's width
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the pen has the width 3 at 100%

  Scenario: A width set with a selection keeps the width of the well
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the "brush 8" well holds the width 8 at 100%

  Scenario: A tap on a line with no opacity keeps the opacity of the selected line
    Given the pen tapped the "highlighter" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the "empty" well is given the width 8
    When the pen taps the "empty" well
    Then the first line has the width 8 at 35%

  Scenario: A tap on an opacity alone keeps the width of the selected line
    Given the pen tapped the "highlighter" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the "empty" well is given the opacity 80%
    When the pen taps the "empty" well
    Then the first line has the width 16 at 80%

  Scenario: A tap on a color with an opacity gives the two to the selected line
    Given the pen tapped the "brush 3" well
    And the pen drew 2 lines on the page
    And a finger circled the first line
    And the "red" well is given the opacity 40%
    When the pen taps the "red" well
    Then the first line has the color of the "red" well
    And the first line has the width 3 at 40%

  Scenario: A color set on the ring with a selection keeps the color of the well
    Given the pen drew 2 lines on the page
    And a finger circled the first line
    And the pen held the "red" well
    When the pen moves a quarter turn along the band
    And the pen lifts
    Then the "red" well keeps what it held

  # The tray shows the look of the selected strokes

  Scenario: The width starts from the pen's width when the selected lines differ
    Given the pen tapped the "brush 3" well
    And the pen drew 1 lines on the page
    And the pen tapped the "brush 8" well
    And the pen drew 1 lines on the page
    And the pen tapped the "brush 1.5" well
    And a finger circled the first two lines
    And the pen opened the width of the "brush 8" well
    When the pen moves up 36 px
    And the pen lifts
    Then the second line has the width 3 at 100%

  Scenario: A new width of two selected lines keeps the opacity of each
    Given the pen tapped the "brush 3" well
    And the pen drew 1 lines on the page
    And the pen tapped the "highlighter" well
    And the pen drew 1 lines on the page
    And the pen tapped the "brush 8" well
    And a finger circled the first two lines
    And the pen opened the width of the "red" well
    When the pen moves up 36 px
    And the pen lifts
    Then the first line has the width 16 at 100%
    And the second line has the width 16 at 35%

  # The line of a width shows at the zoom of the page

  Scenario: At zoom 2, the line of a width 3 is 6 px wide
    Given the page is zoomed to 2
    When the pen opens the width of the "brush 3" well
    Then the line above the pen is 6 px wide

  Scenario: At zoom 0.5, the line of a width 1.5 is 0.75 px wide
    Given the page is zoomed to 0.5
    When the pen opens the width of the "brush 1.5" well
    Then the line above the pen is 0.75 px wide

  Scenario: At zoom 2, the line of the eraser is twice its width
    Given the page is zoomed to 2
    When the pen holds the tool "eraser"
    Then the line above the pen is 24 px wide

  Scenario: A width set at zoom 2 keeps its width on the page
    Given the page is zoomed to 2
    And the pen opened the width of the "brush 3" well
    When the pen moves up 36 px
    And the pen lifts
    Then the "brush 3" well holds the width 6 at 100%

  # With the switch "zoom", the line shows the width on the screen

  Scenario: With the switch zoom, at zoom 2, the line of a width 3 is 3 px wide
    Given the width stays on the screen at any zoom
    And the page is zoomed to 2
    When the pen opens the width of the "brush 3" well
    Then the line above the pen is 3 px wide

  Scenario: With the switch zoom, at zoom 0.5, the line of a width 1.5 is 1.5 px wide
    Given the width stays on the screen at any zoom
    And the page is zoomed to 0.5
    When the pen opens the width of the "brush 1.5" well
    Then the line above the pen is 1.5 px wide

  Scenario: With the switch zoom, at zoom 2, the line of the eraser keeps its width on the screen
    Given the width stays on the screen at any zoom
    And the page is zoomed to 2
    When the pen holds the tool "eraser"
    Then the line above the pen is 12 px wide

  Scenario: With the switch zoom, a width set at zoom 2 is the width on the screen
    Given the width stays on the screen at any zoom
    And the page is zoomed to 2
    And the pen opened the width of the "brush 3" well
    When the pen moves up 80 px
    And the pen lifts
    Then the "brush 3" well holds the width 6 at 100%

  Scenario: On wet paper, the width of the pen stops at 96
    Given the host allows wet paper
    And the pen paints on wet paper
    And the pen opened the width of the pen
    When the pen moves up 400 px
    Then the line shows the width 96

  # One size unit keeps the size on the glass

  Scenario: A phone in desktop mode has a larger unit
    When a touch screen of 390 by 844 lays the page out 980 by 2121 px
    Then the size unit is about 2.513

  Scenario: A phone on its side reads the longer side of the glass
    When a touch screen of 390 by 844 lays the page out 980 by 452 px
    Then the size unit is about 1.161

  Scenario: A phone in its own layout keeps the unit 1
    When a touch screen of 390 by 844 lays the page out 390 by 844 px
    Then the size unit is 1

  Scenario: A computer keeps the unit 1
    When a screen with no touch of 1440 by 900 lays the page out 980 by 700 px
    Then the size unit is 1

  # What a reload keeps

  Scenario: A reload keeps the pen's color
    Given the pen tapped the "red" well
    When the host loads the pad again from its settings
    Then the pen has the color of the "red" well

  Scenario: A reload keeps the pen's width and opacity
    Given the pen tapped the "highlighter" well
    When the host loads the pad again from its settings
    Then the pen has the width 16 at 35%

  Scenario: A reload keeps the paint tool
    Given the pen tapped the tool "paint"
    When the host loads the pad again from its settings
    Then the tool is "paint"

  Scenario: The wells of another device leave the pen and the tray in place
    Given the tray is at (700,16) in a window of 1024 by 768
    And the pen tapped the "red" well
    When the wells of another device come, with its pen blue and its tray at (10,10)
    Then the "empty" well holds "#123456ff"
    And the pen has the color of the "red" well
    And the tray is at (700,16)

  Scenario: The shared part has no pen and no tray
    When the pen taps the "red" well
    Then the shared part of the settings has the wells, and no color, width, tool or tray

  Scenario: A reload ends the eraser
    Given the pen tapped the tool "eraser"
    When the host loads the pad again from its settings
    Then the tool is "ink"

  Scenario: A reload keeps the width of the eraser
    Given the pen held the tool "eraser"
    And the pen moved up 36 px
    And the pen lifted
    When the host loads the pad again from its settings
    Then the eraser has the width 24

  Scenario: A wrong saved color reads as the text color
    Given the host saved the color "blue"
    When the host loads the pad again from its settings
    Then the pen has the color of the "text" well

  Scenario: A wrong saved well reads as empty
    Given the host saved the "red" well as "a number"
    When the host loads the pad again from its settings
    Then the "red" well is empty

  Scenario: A saved All colors reads as the ring
    Given the host saved the picker "P"
    When the host loads the pad again from its settings
    Then the picker is "R"

  Scenario: A saved tray of sixteen wells keeps its first fifteen
    Given the host saved 16 wells, each with the width 5
    When the host loads the pad again from its settings
    Then the tray has 15 wells
    And every well holds the width 5

  Scenario: A saved well with the pressure off reads as no pressure
    Given the host saved the "brush 8" well with the pressure off
    When the host loads the pad again from its settings
    Then the "brush 8" well has no pressure

  Scenario: A saved well with the pressure and no width reads with no pressure
    Given the host saved the "red" well with the pressure on
    When the host loads the pad again from its settings
    Then the "red" well has no pressure
    And the "red" well keeps what it held

  Scenario: A saved well with an opacity and no width keeps its opacity
    Given the host saved the "red" well with the opacity 40%
    When the host loads the pad again from its settings
    Then the "red" well holds the opacity 40%

  Scenario: Saved wet paper with no drop in a well reads as dry
    Given the host allows wet paper
    And the host saved the paper "wet"
    When the host loads the pad again from its settings
    Then the paper is "strokes"

  Scenario: A reload keeps wet paper when a well holds a drop
    Given the host allows wet paper
    And the "brush 3" well is given the drop "half"
    And the pen tapped the "brush 3" well
    When the host loads the pad again from its settings
    Then the paper is "wet"

  # With the buttons
  #
  # The second row starts with the two buttons of the croquis for the
  # finger: the pen cell is the color button, and the line button follows
  # it. The wells of the row come after them, in their order. The last well
  # of the row has no cell: the tray keeps it, and does not show it. The
  # buttons set the pen and fill no well. The pencil and a finger both use
  # them.
  #
  # A tap on the color button opens the ring of the pen at once, with no
  # hold, in the middle of the window, on the pen's color. The ring then
  # waits: a touch on its band works as the pen on the ring of the pen, and
  # a touch off it closes it with no change. That touch draws nothing. Its
  # center holds only the eyedropper, which picks a color for the pen. The
  # ring that a hold on the pen cell opens keeps its six hexagons.
  #
  # The line button shows the pen's line as a dot: its width as it writes at
  # the zoom of the page, its color and its opacity. A drag from it sets the
  # width and the opacity at once, each from the start of the drag. Up
  # widens the line and down thins it, with no upper limit, down to 0.0625.
  # In page units, the width moves in the steps of the width of a ring: 36
  # px double it, in four steps, so lines fall back on a few widths. With the
  # switch zoom, 80 px double it, with no steps. On wet paper, the width
  # stops at the widest brush. Right raises the opacity and left lowers it:
  # 10% for each 20 px, from 5% to 100%. A left hand keeps right for more.
  # The preview of
  # the line moves with the pointer, at its top left, as wide as a line
  # drawn now. The lift gives the pen the width and the opacity, or gives
  # them to the selected lines, as the width of a well does. A tap opens the
  # row of settings, as the croquis opened its sheet.
  # The width of the ring of a well is the same dial.

  Scenario: The line button follows the pen cell
    Then the pen cell is in column 1 of row 2
    And the line button is in column 2 of row 2

  Scenario: The tray shows fourteen of its fifteen wells
    Then the tray shows 14 of its 15 wells

  Scenario: A tap on the pen cell opens the ring of the pen in the middle of the window
    Given the tray is at (100,100) in a window of 1000 by 800
    When the pen taps the pen cell
    Then the ring of the pen is open in the middle of the window

  Scenario: The ring of the color button opens on the pen's color
    Given the pen tapped the "red" well
    When the pen taps the pen cell
    Then the ring opens on the color of the "red" well

  Scenario: A finger tap on the pen cell opens the ring of the pen
    When a finger taps the pen cell
    Then the ring of the pen is open

  Scenario: A tap on the band of the ring gives the pen its hue
    Given the pen tapped the "red" well
    And the pen tapped the pen cell
    When the pen taps the band of the ring a quarter turn from its start
    Then the pen has another hue than the "red" well
    And the "red" well keeps what it held
    And no ring is open

  Scenario: The ring of the color button holds only the eyedropper in its center
    Given the pen tapped the pen cell
    When the pen touches the center of the ring
    Then the hexagons around the pen show "picker"

  Scenario: The eyedropper of the color button picks for the pen
    Given the page shows "#2f6fdcff" under the pen
    And the pen tapped the pen cell
    And the pen touched the center of the ring
    And the pen moved to "picker"
    And the pen lifted
    When the pen taps the page
    Then the pen has the color "#2f6fdcff"

  Scenario: A touch off the ring closes it with no change
    Given the pen tapped the "red" well
    And the pen tapped the pen cell
    When the pen taps the page off the ring
    Then no ring is open
    And the pen has the color of the "red" well
    And the page is blank

  Scenario: A drag of 36 px up doubles the width of the pen
    Given the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-36)
    Then the pen has the width 8 at 100%

  Scenario: A drag of 9 px up gives the next step of the width
    Given the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-9)
    Then the pen has the width 5 at 100%

  Scenario: With the switch zoom, a drag of 80 px up doubles the width of the pen
    Given the width stays on the screen at any zoom
    And the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-80)
    Then the pen has the width 8 at 100%

  Scenario: With the switch zoom, a drag of 40 px up widens the line with no step
    Given the width stays on the screen at any zoom
    And the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-40)
    Then the pen has a width of about 5.657

  Scenario: A drag of 36 px down halves the width of the pen
    Given the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,36)
    Then the pen has the width 2 at 100%

  Scenario: The width of the line button stops at the thinnest
    Given the pen is set to the width 1 at 100%
    When the pen drags the line button by (0,800)
    Then the pen has the width 0.0625 at 100%

  Scenario: The width of the line button has no upper limit
    Given the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-360)
    Then the pen has the width 4096 at 100%

  Scenario: On wet paper, the line button stops at 96
    Given the host allows wet paper
    And the pen paints on wet paper
    And the pen is set to the width 64 at 100%
    When the pen drags the line button by (0,-80)
    Then the pen has the width 96 at 100%

  Scenario: A drag of 20 px right adds 10% of opacity
    Given the pen is set to the width 4 at 50%
    When the pen drags the line button by (20,0)
    Then the pen has the width 4 at 60%

  Scenario: The opacity of the line button stops at 5%
    Given the pen is set to the width 4 at 50%
    When the pen drags the line button by (-400,0)
    Then the pen has the width 4 at 5%

  Scenario: A drag up and right sets the width and the opacity at once
    Given the pen is set to the width 4 at 50%
    When the pen drags the line button by (40,-36)
    Then the pen has the width 8 at 70%

  Scenario: A left hand keeps right for more opacity
    Given a left hand
    And the pen is set to the width 4 at 50%
    When the pen drags the line button by (20,0)
    Then the pen has the width 4 at 60%

  Scenario: The line button fills no well
    Given the pen is set to the width 4 at 100%
    When the pen drags the line button by (0,-80)
    Then the "text" well keeps what it held
    And the "brush 1.5" well keeps what it held

  Scenario: A finger drag on the line button sets the width and keeps the tray in place
    Given the tray is at (100,100) in a window of 1000 by 800
    And the pen is set to the width 4 at 100%
    When a finger drags the line button by (0,-36)
    Then the pen has the width 8 at 100%
    And the tray is at (100,100)

  Scenario: With a selection, the line button sets the selected lines
    Given the pen is set to the width 3 at 100%
    And the pen drew 2 lines on the page
    And a finger circled the first line
    When the pen drags the line button by (0,-36)
    Then the first line has the width 6 at 100%
    And the second line has the width 3 at 100%
    And the pen has the width 3 at 100%

  Scenario: A tap on the line button opens the row of settings
    When the pen taps the line button
    Then the row of settings is open

  Scenario: A finger tap on the line button opens the row of settings
    When a finger taps the line button
    Then the row of settings is open

  Scenario: The preview of the line shows at the top left of the pen
    Given the tray is at (100,400) in a window of 1000 by 800
    And the pen is set to the width 4 at 100%
    When the pen touches the line button
    And the pen moves by (0,-36)
    Then the preview of the line is 8 px wide, at the top left of the pen

  Scenario: At zoom 2, the preview of a width 3 is 6 px wide
    Given the tray is at (100,400) in a window of 1000 by 800
    And the page is zoomed to 2
    And the pen is set to the width 3 at 100%
    When the pen touches the line button
    Then the preview of the line is 6 px wide, at the top left of the pen

  Scenario: The lift hides the preview
    When the pen drags the line button by (0,-80)
    Then no preview shows

  Scenario: At zoom 2, the dot of the line button shows a width of 3 as 6 px
    Given the page is zoomed to 2
    And the pen is set to the width 3 at 100%
    Then the dot of the line button is 6 px wide

  Scenario: With the switch zoom, at zoom 2, the dot of the line button shows a width of 3 as 3 px
    Given the width stays on the screen at any zoom
    And the page is zoomed to 2
    And the pen is set to the width 3 at 100%
    Then the dot of the line button is 3 px wide
