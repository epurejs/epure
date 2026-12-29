Feature: File

  The pen file keeps the whole drawing: its strokes, the paint of wet paper,
  and a small preview, which a chat or a list shows with no reading of the
  drawing. The paint loses 1 of 255 at most, by default (Anna, 2026-12-25), so
  it takes a third of the place, and a second save loses nothing more.

  Its format number is 3 (Anna, 2026-12-25). Refused: the number 2 of before,
  since an older pen would open the file with no paint, and lose the paint at
  its next save.

  Refused: a WebP with loss. It blurs the edge between two strong colors, and
  each save loses more.

  Background:
    Given a drawing from an iPad, with a stroke, paint, lines turned into pixels and pencil lines

  Scenario: The paint comes back
    When I save it with a loss of 0 and open the file
    Then no byte of the pencil lines moved
    And the cells are the same to the precision of the GPU
    And the file gives the stroke

  Scenario: A loss stays under its limit
    When I save it with a loss of 1 and open the file
    Then no byte of the paint moved by more than 1

  Scenario: A host can ask for a larger loss
    When I save it with a loss of 4 and open the file
    Then no byte of the paint moved by more than 4

  Scenario: A second save loses nothing more
    When I save it with a loss of 1 and open the file
    And I save again what I opened
    Then the two files have the same paint

  Scenario: The paint comes back with no WebP
    When I save it with no WebP and open the file
    Then no byte of the paint moved by more than 1

  Scenario: A line turned into pixels comes back as sharp
    When I save it with a loss of 1 and open the file
    Then a line turned into pixels keeps the color of each pixel

  Scenario: Paint of an older pen opens with the finer resolution
    Given a tile with one cell for a unit, and a small picture in some of them
    Then it has 2 by 2 cells for a unit
    And each pixel of the picture is a cell, and each old cell is 4 cells

  Scenario: Only a tile that changed is compressed again
    When I save it twice
    Then the second save compresses 0 layers
    When I paint one more cell and save it
    Then the last save compresses 1 layer

  Scenario: Bare paper takes no place
    Given a drawing with a stroke, and tiles with no paint
    When I save it with a loss of 1
    Then the file has 0 tiles

  Scenario: The paint takes WebP by default
    When I save it with no option
    Then the paint is in WebP

  Scenario: The preview needs no reading of the drawing
    When I save it with a preview 780 pixels wide
    Then the first bytes of the file give the preview, with its size and its frame
    And fewer bytes give no preview

  Scenario: A page shows the preview with no codec
    When I save it with a preview 780 pixels wide
    Then the address of the preview gives its JPEG
    And the first bytes of the file draw a picture with the size of the preview
    And fewer bytes draw what the host shows in its place

  Scenario: A file with no preview
    When I save it with a loss of 1 and open the file
    Then the file has no preview

  Scenario: Only the tiles in view are read
    When I save it with a loss of 1
    Then the view from (0,0) to (200,200) has the tile "0,0" alone
    And that tile reads with no other tile

  Scenario: An older pen refuses the file
    When I save it with a loss of 1
    Then the file has the format 3

  Scenario: A reader skips the parts that it does not know
    When I save it with a preview 780 pixels wide
    And a pen that knows no paint and no preview opens it
    Then it shows the stroke on bare paper

  Scenario: A file of format 2 opens, with its paint
    When I save it with a preview 780 pixels wide
    And the file says the format 2
    Then it opens with its stroke, its paint and its preview

  Scenario: A file with the strokes alone
    When I save its strokes alone
    Then the file has 0 tiles
    And the file has no preview

  Scenario: An unknown format does not open
    When I save it with a loss of 1
    And the file says the format 4
    Then the file does not open

  # A host with pages of its own, as lea over a PDF, moves the paint of each page to
  # its place in the file, and back.

  Scenario: The paint moves by whole cells and comes back
    When its rows from 0 to 300 move down by 1000 and back
    Then no byte of the paint of these rows moved

  Scenario: Moved paint covers the paint under it, and leaves the rest
    When its paint lies over the paint of another drawing
    Then each cell shows the upper paint, or the paint under it

  Scenario: The pad takes the paint of a file
    When I save it with a loss of 1 and open the file
    And another pad, with paint of its own, loads the file
    Then that pad shows the stroke and the paint of the file alone
    And there is nothing to undo

  Scenario: Undo keeps the paint of a file
    When I save it with a loss of 1 and open the file
    And another pad, with paint of its own, loads the file
    And that pad paints past the budget of undo, then undoes it all
    Then that pad shows the stroke and the paint of the file alone
