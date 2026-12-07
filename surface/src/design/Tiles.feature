Feature: Tiles

  Ink that is written together stays together. A tile is a rectangle of ink
  with one anchor. It starts small, and each pen stroke that joins it makes
  it larger. It moves as one thing and never stretches.

  An item defines a follow zone: for a class of a diagram, its box. Its
  follow tile is the zone and a margin of 12 around it, since the hand does
  not always start inside the box. Below, "in a box" and "in a follow zone"
  mean in the follow tile. A pen stroke mostly inside the follow tiles is
  cut, one part for each item. Other ink goes into a made tile.

  One pen stroke has one mode. A mark follows the stops with all its length:
  no part of it stays fixed. Ink of a made tile only moves. A line with an
  end in a follow tile is a mark. So is a large thin pen stroke over, under or
  around the items of a row, also when it touches none of them.

  A mark goes with one row of items, never with two: the row that holds the
  most of it, or the closest. Between two rows it goes with the row above,
  unless the row below is less than half as far. In a row the follow tiles
  touch: their border is the middle of the gap. A letter in a gap, outside
  the margins of 12, is still text.

  The margin does not stretch with the box, so ink on an edge stays on it.
  Where two margins overlap, the closest box wins.

  A tile has a margin, the room for the next word: one and a half letters on
  each side, and half of that above and below. A letter is as high as the
  tallest pen stroke of the tile, from 12 to 24. A pen stroke in the margin
  joins the tile at any time, but a sign in a box stays in the box. A
  pen stroke near a tile, outside its margin, joins it within 2 s.

  A pen stroke that joins a tile and goes through another one makes them one
  tile. It follows the item of the latest connection. Ink in a follow zone
  wins over a sign, and a sign wins over an item that was only the closest.

  A tile follows the item of the last mark near it. With no mark, it
  follows the item closest to its first pen stroke. A line with one end in a
  follow zone and the other end at a tile connects the tile to that item, at
  any time. All of the line goes with the item, and the tile moves with the
  outer end of the line. Text written later at that end does too.

  Refused: a part of the line in the item, and the rest in the tile. The two
  parts came apart. Refused: a line between two rows in three parts.

  A line drawn toward a box also connects when its tip stops at most 8 before
  the box.

  A tile with ink in a follow zone touches that item, and is locked to it: it
  moves both ways with the place where its ink crosses the edge. If the tile
  touches two items, the latest wins. In the margin, a tile that touches no
  item moves only up and down.

  Refused: each tile in the margin moves only up and down. A wider class tore
  the lines between its box and the tile. Refused: a pen stroke connects only
  when a quarter of it is in a box. A small end in the box was torn too.

  An item can show a picture over its box: its body. The body tells how close
  the item is, and cuts nothing.

  A drag of a pen stroke takes it out of the ink and writes it again at its
  new place, so all the rules apply again. It sticks to the item that it
  followed: between two items, it changes at two thirds of the way. Its mode is
  the mode of new ink at that place: a mark dragged to the empty paper is a
  tile. A tile that loses the line or the sign that connected it goes back to
  the item that it followed before.

  Refused: a cut of all ink at the item edges. It left half words on the
  page. Refused: the closest class for each pen stroke. Text between two
  rows went to the wrong one.

  The layout has two rows of three classes, 100 wide and 84 high: classes 1 to 3
  at y 0, and classes 4 to 6 at y 120. In its item, a box goes from 32 to 52 down
  and from 12 to 88 across. So a follow tile goes from 20 to 64 down, and the
  follow tiles of a row touch.

  Background:
    Given two rows of three classes

  # The follow zone

  Scenario: A line inside two boxes is cut
    When the pen draws "60,40 160,44"
    Then the classes "1 2" hold ink
    And there are 0 tiles

  Scenario: A sign just outside a box goes with its class
    When the pen draws "40,56 52,60"
    Then the classes "1" hold ink
    And there are 0 tiles

  Scenario: The margin of a box does not stretch
    Given the pen drew "4,40 96,40"
    When the class 1 gets 200 wide
    Then the ink goes from x 4 to x 196

  Scenario: The closest box wins where two margins overlap
    Given the class 2 moves by -20,0
    When the pen draws "94,36 96,42"
    Then the classes "2" hold ink

  Scenario: A word outside the boxes is not cut
    When the pen writes a word from 70 to 140 at y 76
    Then there is 1 tile
    And no class holds ink

  Scenario: A cut gives two ranges of one pen stroke
    When the pen draws "60,40 160,40"
    Then its parts are "0.00-0.40 0.40-1.00"

  # One pen stroke has one mode

  Scenario: The follow tiles of a row touch
    Given the class 2 moves by 40,0
    Then the follow tile of the class 1 ends at x 120
    And the follow tile of the class 2 starts at x 120

  Scenario: The last follow tile of a row keeps its margin
    Then the follow tile of the class 3 ends at x 300

  Scenario: A line through the gap between two classes is cut at its middle
    Given the class 2 moves by 40,0
    When the pen draws "20,40 200,40"
    Then the classes "1 2" hold ink
    And there are 0 tiles
    And its parts are "0.00-0.56 0.56-1.00"

  Scenario: A line that leaves its class stretches with all its length
    Given the pen drew "12,40 88,100"
    And the classes "1" hold ink
    And there are 0 tiles
    When the class 1 gets 200 wide
    Then the ink goes from x 12 to x 188

  Scenario: A line that ends a little under the next class stays with its class
    When the pen draws "60,40 110,100"
    Then the classes "1" hold ink

  Scenario: A line from one class to another goes with one row
    When the pen draws "50,40 50,160"
    Then the classes "1" hold ink
    And there are 0 tiles

  Scenario: A line with more ink in the row below goes with that row
    When the pen draws "50,56 50,180"
    Then the classes "4" hold ink

  Scenario: A curve that dips under two classes is cut between them
    When the pen draws "40,50 70,90 130,90 160,50"
    Then the classes "1 2" hold ink
    And there are 0 tiles

  Scenario: A curve under a row that touches no follow tile goes with that row
    When the pen draws "40,78 80,90 120,90 160,78"
    Then the classes "1 2" hold ink

  Scenario: A curve just over a row goes with that row
    When the pen draws "40,134 80,124 120,124 160,134"
    Then the classes "4 5" hold ink

  Scenario: A ring around a class goes with that class
    When the pen draws "0,10 98,10 98,74 2,74 2,14"
    Then the classes "1" hold ink

  Scenario: A word in one pen stroke under a row stays whole
    When the pen draws "40,76 46,90 52,76 48,90 60,76 66,90 72,76 68,90 80,76 86,90 92,76 88,90 100,76"
    Then no class holds ink
    And there is 1 tile

  # How a tile grows

  Scenario: A tile starts small
    When the pen draws "20,76 24,86"
    Then the tile 1 is 4 wide

  Scenario: A tile grows with each letter
    When the pen writes a word from 20 to 80 at y 76
    Then there is 1 tile
    And the tile 1 is 60 wide

  Scenario: A later pen stroke inside a tile joins it
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen draws "40,78 46,84"
    Then there is 1 tile

  Scenario: A later word in the margin of a tile joins it
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen writes a word from 94 to 134 at y 76
    Then there is 1 tile
    And the tile 1 is 114 wide

  Scenario: A later word under a tile joins it
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen writes a word from 20 to 60 at y 92
    Then there is 1 tile

  Scenario: A later word outside the margin starts a new tile
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen writes a word from 120 to 160 at y 76
    Then there are 2 tiles

  Scenario: Tall letters give a wide margin
    Given the pen drew "20,66 24,90"
    And 60 s passed
    When the pen writes a word from 54 to 90 at y 76
    Then there is 1 tile

  Scenario: A sign in a box under the margin stays in the box
    Given the pen wrote a word from 20 to 80 at y 70
    And 60 s passed
    When the pen draws "40,58 52,62"
    Then the classes "1" hold ink
    And the tile 1 is 60 wide

  Scenario: A far word starts a new tile
    Given the pen wrote a word from 20 to 60 at y 76
    When the pen writes a word from 220 to 260 at y 76
    Then there are 2 tiles

  # A pen stroke joins two tiles

  Scenario: A line through two tiles makes one tile
    Given the pen drew "330,150 332,230"
    And the pen drew "400,150 402,230"
    And there are 2 tiles
    When the pen draws "320,160 420,162"
    Then there is 1 tile
    And the tile follows "6"

  Scenario: The connected tile wins over a later tile that is only close
    Given the pen wrote a word from 20 to 60 at y 76
    And the pen drew "40,88 42,150"
    And 60 s passed
    And the pen wrote a word from 130 to 170 at y 76
    And there are 2 tiles
    When the pen draws "50,80 140,80"
    Then there is 1 tile
    And the tile follows "4"

  Scenario: Two joined tiles move together
    Given the pen drew "330,150 332,230"
    And the pen drew "400,150 402,230"
    And the pen drew "320,160 420,162"
    When the class 6 moves by 0,40
    Then the tile spans 320,190 to 420,270

  # What a tile follows

  Scenario: A word follows the closest class
    When the pen writes a word from 20 to 80 at y 76
    Then the tile 1 follows "1"

  Scenario: The first pen stroke decides between two rows
    Given the pen drew "20,74 70,74"
    When the pen writes a word from 20 to 80 at y 108
    Then there is 1 tile
    And the tile 1 follows "1"

  Scenario: The latest mark wins between two rows
    Given the pen drew "40,150 60,150"
    And the pen drew "40,60 60,60"
    When the pen writes a word from 20 to 80 at y 104
    Then the tile 1 follows "1"

  Scenario: The mark before the latest one loses
    Given the pen drew "40,50 60,50"
    And the pen drew "40,142 60,142"
    When the pen writes a word from 20 to 80 at y 88
    Then the tile 1 follows "4"

  Scenario: An old mark does not count
    Given the pen drew "40,150 60,150"
    And 60 s passed
    When the pen writes a word from 20 to 80 at y 76
    Then the tile 1 follows "1"

  Scenario: A sign in a box just after the word connects the word
    Given the pen wrote a word from 20 to 80 at y 88
    When the pen draws "40,145 60,145"
    Then the tile 1 follows "4"

  Scenario: A word far from all content is free
    When the pen writes a word from 20 to 80 at y 400
    Then the tile 1 is free

  # A line connects

  Scenario: A word at the end of a line follows the class of the line
    Given the pen drew "60,160 90,180 130,172 160,90"
    When the pen writes a word from 150 to 210 at y 72
    Then there is 1 tile
    And the tile 1 follows "5"
    And the classes "4 5" hold ink

  Scenario: A late word at the end of a line joins the line
    Given the pen drew "60,160 90,180 130,172 160,90"
    And 60 s passed
    When the pen writes a word from 150 to 210 at y 72
    Then there is 1 tile
    And the tile 1 follows "5"

  Scenario: A later line connects a free tile
    Given the pen wrote a word from 20 to 80 at y 300
    And 60 s passed
    When the pen draws "50,298 50,170"
    Then there is 1 tile
    And the tile 1 follows "4"
    And the classes "4" hold ink

  Scenario: A later line moves the connection
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen draws "50,88 50,160"
    Then the tile 1 follows "4"

  Scenario: An arrow in one pen stroke connects the word to the class of its head
    Given the pen wrote a word from 20 to 80 at y 76
    When the pen draws "50,88 52,150 43,136 52,150 61,136"
    Then there is 1 tile
    And the tile 1 follows "4"
    And the classes "4" hold ink

  Scenario: The head of an arrow goes with the class
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 52,150"
    When the pen draws "40,132 52,150 64,132"
    Then there is 1 tile
    And the tile 1 follows "4"
    And the classes "4 4" hold ink

  Scenario: An arrow from a class to a word connects the word
    Given the pen wrote a word from 20 to 80 at y 76
    And 60 s passed
    When the pen draws "50,160 52,90 44,102 52,90 60,102"
    Then there is 1 tile
    And the tile 1 follows "4"

  Scenario: An arrow that stops just before a box connects the word
    Given the pen wrote a word from 20 to 80 at y 76
    When the pen draws "50,88 50,134 43,124 50,134 57,124"
    Then there is 1 tile
    And the tile 1 follows "4"
    And the tile 1 is 10 high

  Scenario: The head of an arrow before a box does not make the tile larger
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 50,134"
    When the pen draws "42,124 50,134"
    And the pen draws "58,124 50,134"
    Then there is 1 tile
    And the tile 1 follows "4"
    And the tile 1 is 10 high

  Scenario: A line under a box does not connect to it
    Given the pen wrote a word from 120 to 180 at y 94
    And the pen drew "150,106 152,150"
    And 60 s passed
    When the pen draws "110,70 190,70"
    Then the tile 1 follows "5"

  Scenario: A later short line into a box connects the tile
    Given the pen wrote a word from 20 to 80 at y 94
    And the pen wrote a word from 20 to 80 at y 116
    And 60 s passed
    When the pen draws "50,128 56,148"
    Then there is 1 tile
    And the tile 1 follows "4"

  Scenario: A sign in a box under a tile stays in the box
    Given the pen drew "20,56 24,86"
    And the pen wrote a word from 30 to 80 at y 76
    And 60 s passed
    When the pen draws "26,58 34,62"
    Then the classes "1" hold ink

  Scenario: A line beside a word keeps the word on its class
    Given the pen wrote a word from 20 to 70 at y 76
    When the pen draws "110,170 100,96"
    And the pen writes a word from 96 to 140 at y 84
    Then there are 2 tiles
    And the tile 1 follows "1"
    And the tile 2 follows "5"

  Scenario: A word at the end of a fresh line does not join the old word beside it
    Given the pen wrote a word from 20 to 70 at y 76
    And 60 s passed
    And the pen drew "90,170 86,92"
    When the pen writes a word from 80 to 130 at y 80
    Then there are 2 tiles
    And the tile 1 follows "1"
    And the tile 2 follows "4"

  Scenario: A letter written into a word stays in it after a fresh line
    Given the pen wrote a word from 20 to 70 at y 76
    And 60 s passed
    And the pen drew "94,170 90,96"
    When the pen draws "40,78 46,84"
    Then there is 1 tile
    And the tile 1 follows "1"

  Scenario: A tall letter that goes into a box stays whole
    When the pen draws "50,56 50,82"
    And the pen writes a word from 56 to 90 at y 72
    Then there is 1 tile
    And no class holds ink

  # A drag of a pen stroke

  Scenario: A letter dragged away leaves its tile
    Given the pen wrote a word from 20 to 80 at y 76
    When the pen stroke 5 is dragged by 140,0
    Then there are 2 tiles
    And the tile 1 is 44 wide
    And the tile 2 follows "3"

  Scenario: The first letter dragged away leaves the word together
    Given the pen wrote a word from 20 to 80 at y 76
    When the pen stroke 1 is dragged by 200,0
    Then there are 2 tiles
    And the tile 1 is 48 wide

  Scenario: A letter dragged to a word joins it
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "220,76 224,86"
    When the pen stroke 6 is dragged by -130,0
    Then there is 1 tile
    And the tile 1 is 74 wide

  Scenario: A sign dragged to another class goes with that class
    Given the pen drew "40,40 50,44"
    When the pen stroke 1 is dragged by 100,120
    Then the classes "5" hold ink

  Scenario: A word goes back to its first class when its arrow is dragged away
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 52,150 43,136 52,150 61,136"
    When the pen stroke 6 is dragged by 180,0
    Then the tile 1 follows "1"
    And there is 1 tile
    And the classes "6" hold ink

  Scenario: A dragged arrow connects the word at its end
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "250,88 252,150 243,136 252,150 261,136"
    When the pen stroke 6 is dragged by -200,0
    Then there is 1 tile
    And the tile 1 follows "4"

  Scenario: A cut line is dragged as one pen stroke
    Given the pen drew "60,40 160,44"
    When the pen stroke 1 is dragged by 100,120
    Then the classes "5 6" hold ink

  Scenario: A dragged letter a little past the middle stays with its class
    Given the pen drew "20,76 24,86"
    When the pen stroke 1 is dragged by 0,30
    Then the tile follows "1"

  Scenario: A dragged letter far past the middle goes with the other class
    Given the pen drew "20,76 24,86"
    When the pen stroke 1 is dragged by 0,44
    Then the tile follows "4"

  Scenario: A dragged letter sticks to the class below too
    Given the pen drew "20,118 24,128"
    And the tile follows "4"
    When the pen stroke 1 is dragged by 0,-30
    Then the tile follows "4"

  Scenario: A curve dragged a little away from its row stays with it
    Given the pen drew "40,134 80,124 120,124 160,134"
    When the pen stroke 1 is dragged by 0,-14
    Then the classes "4 5" hold ink

  Scenario: A curve dragged far from its row is a tile that follows it
    Given the pen drew "40,134 80,124 120,124 160,134"
    When the pen stroke 1 is dragged by 0,-30
    Then no class holds ink
    And there is 1 tile

  Scenario: A scribble dragged out of its box to the empty paper is a tile
    Given the pen drew "30,155 42,165 54,155 66,165 79,155"
    And the classes "4" hold ink
    When the pen stroke 1 is dragged by 0,70
    Then no class holds ink
    And there is 1 tile
    And the tile 1 follows "4"

  # The line to the item

  Scenario: The line of a word goes to the box of its class
    When the pen writes a word from 20 to 80 at y 76
    Then the line of the tile 1 goes from 24,76 to 24,52

  Scenario: The line of a tile in the margin goes to the closest edge
    When the pen writes a word from 340 to 400 at y 40
    Then the line of the tile 1 goes from 340,45 to 288,45

  Scenario: Free ink has no line
    When the pen writes a word from 20 to 80 at y 900
    Then the tile 1 has no line

  Scenario: The ink of a deleted class has no line
    Given the pen wrote a word from 20 to 80 at y 76
    When the class 1 is deleted
    Then the tile 1 has no line

  Scenario: A preview tells what a drop gives, and changes nothing
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 52,150 43,136 52,150 61,136"
    When a drag of the pen stroke 6 by 180,0 is previewed
    Then in the preview, the only tile follows "1"
    And the ink is as before the preview
    And the tile 1 follows "4"

  # A picture over a box

  Scenario: A word just over a picture goes with the class of the picture
    Given the classes 4 and 5 show a picture from y 90
    When the pen writes a word from 20 to 80 at y 72
    Then the tile 1 follows "4"

  Scenario: A curve just over the pictures goes with their row
    Given the classes 4 and 5 show a picture from y 90
    When the pen draws "40,76 80,84 120,84 160,76"
    Then the classes "4 5" hold ink

  Scenario: A letter on a picture is not cut
    Given the classes 4 and 5 show a picture from y 90
    When the pen draws "40,100 48,112"
    Then no class holds ink
    And the tile 1 follows "4"

  # A new layout

  Scenario: A tile moves with its class
    Given the pen wrote a word from 120 to 180 at y 76
    When the class 2 moves by 30,50
    Then the tile 1 moved by 30,50

  Scenario: A tile does not stretch
    Given the pen wrote a word from 20 to 80 at y 76
    When the class 1 gets 200 wide
    Then the tile 1 is 60 wide

  Scenario: A tile in the margin moves only up and down
    Given the pen wrote a word from -80 to -20 at y 40
    When the class 1 moves by 30,50
    Then the tile 1 moved by 0,50

  Scenario: A sign in the box does not lock a tile in the margin
    Given the pen drew "280,40 290,44"
    When the pen writes a word from 320 to 380 at y 40
    And the class 3 moves by 30,50
    Then the tile 1 moved by 0,50

  Scenario: A tile in the margin with a line into a box moves with its edge
    Given the pen wrote a word from 340 to 400 at y 40
    And the pen drew "338,45 280,45"
    When the class 3 gets 200 wide
    Then the tile 1 moved by 100,0

  Scenario: A letter in the margin that goes a little into a box moves with its edge
    Given the pen drew "296,40 330,20 340,60 310,60"
    And no class holds ink
    When the class 3 gets 200 wide
    Then the tile 1 moved by 100,0

  Scenario: A later letter that goes a little into a box locks the tile
    Given the pen wrote a word from 340 to 400 at y 40
    And 60 s passed
    And the pen drew "296,40 330,20 340,60 310,60"
    And there is 1 tile
    When the class 3 gets 200 wide
    Then the tile 1 moved by 100,0

  Scenario: A tile that touches two classes moves with the latest
    Given the pen wrote a word from 340 to 380 at y 90
    And the pen drew "342,88 290,50"
    And the pen drew "342,102 290,150"
    And there is 1 tile
    When the class 3 moves by 70,0
    And the class 6 moves by 30,0
    Then the tile 1 moved by 30,0

  Scenario: A sign in another box does not take a tile that touches a class
    Given the pen wrote a word from 20 to 80 at y 88
    And the pen drew "50,86 50,40"
    When the pen draws "40,145 60,145"
    Then the tile 1 follows "1"

  Scenario: A tile in the margin that loses its line moves only up and down
    Given the pen wrote a word from 340 to 400 at y 40
    And the pen drew "338,45 280,45"
    And the pen stroke 6 is dragged by 0,400
    When the class 3 moves by 30,50
    Then the tile 1 moved by 0,50

  Scenario: The tile of a deleted class stays in place
    Given the pen wrote a word from 20 to 80 at y 76
    When the class 1 is deleted
    Then the tile 1 moved by 0,0
    And the tile 1 is an orphan

  # The zoom

  Scenario: Small writing at a high zoom has a small reach
    Given the zoom is 6
    And the pen drew "20,76 22,79"
    When the pen draws "52,76 54,79"
    Then there are 2 tiles

  Scenario: The same writing at a low zoom is one tile
    Given the pen drew "20,76 22,79"
    When the pen draws "52,76 54,79"
    Then there is 1 tile

  # An act changes only its own ink

  Scenario: A letter changes its tile, not the others
    Given 100 more words far away
    And the pen wrote a word from 20 to 80 at y 76
    When the pen draws "84,76 88,86 92,76"
    Then it changed 1 tile and 1 stroke

  Scenario: A class that moves changes one row for each tile
    Given 100 more words far away
    And the pen drew "40,40 50,44"
    And 60 s passed
    And the pen wrote a word from 20 to 80 at y 76
    When the class 1 moves by 30,50
    Then it changed 2 tiles and 0 strokes

  Scenario: A wider class changes the strokes that it holds
    Given the pen drew "40,40 50,44"
    And 60 s passed
    And the pen wrote a word from 20 to 80 at y 76
    When the class 1 gets 200 wide
    Then it changed 1 tile and 1 stroke

  # Undo

  Scenario: An undone line gives the word back to its first class
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 52,150 43,136 52,150 61,136"
    When the act is undone
    Then the tile 1 follows "1"
    And no class holds ink

  Scenario: An undone and redone line connects the word again
    Given the pen wrote a word from 20 to 80 at y 76
    And the pen drew "50,88 52,150 43,136 52,150 61,136"
    When the act is undone
    And the act is undone
    Then the tile 1 follows "4"
    And the classes "4" hold ink
