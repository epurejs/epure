Feature: Painting

  The GPU draws the ink. Each finished stroke of lines is a list of cubic
  curves, kept once in one buffer, one instance for each curve. Each frame
  draws into one canvas the size of the view. The vertex
  shader cuts each curve into straight pieces, as many as the zoom needs:
  on the screen, each piece stays within a quarter pixel of the curve. So a
  zoom builds nothing again, and a straight line is one piece. The ribbon
  follows the curves at half the width on each side. A disc at each end of
  each curve makes a round cap at each end of the stroke and a round outer
  side at each sharp turn. A ribbon covers a point when the point is within
  half the width of one of its curves.
  Refused: the canvas painter. With tiles of 512 px it still painted again
  at each zoom, and its large canvases took about 196 MB, made again at
  each resize of lea's pane. Refused: a cut of the curves on the CPU at
  each zoom, since it builds the buffer again. Refused: a distance to the
  curve in the fragment shader, which costs at each pixel, and which a
  width that changes makes hard. Refused: a smooth edge in the shader,
  which leaves a light line where a translucent stroke crosses itself.
  Refused: watercolor with multiply, which needs two passes for each
  stroke on a transparent canvas. Refused: a grain brush, which belongs to
  a painting app. Cost: a renderer of our own, with its geometry, its
  edges and its blends, and a test of the pixels needs a browser.

  The newest stroke is nearest. A change of the strokes writes only the
  strokes that came. A stroke that went leaves a hole in the buffer, and the
  next curves that fit take it. Refused: all the strokes built again after
  each change but a new stroke on top. With 20,000 strokes, each move of the
  eraser took 80 ms. The pieces of a cut stroke keep its depth. A new color
  or width of the pen writes nothing. While the
  pen writes, the live stroke sends again only its loose tail. A translucent
  stroke is light as a whole, also while the pen writes: all its curves
  have one depth, and the depth test writes each pixel once. Strokes that
  move are drawn after the others, at the finger's offset. A paint area
  covers its inside, less its cuts.

  A frame draws only the ink that meets the view. An R-tree holds the box
  of each stroke and of each paint area, and finds those that meet the
  view. A frame draws them in the order of the strokes, not of the buffer.
  Strokes next to each other in the buffer are drawn in one call.
  Refused: a packed R-tree with a loose list, since the dynamic tree
  existed and was used. Refused: a buffer sorted by place, since
  translucent ink would blend in the wrong order.

  For the shader effects, the ink keeps, at each place, where it lies on
  its stroke: how far along the stroke, in pad units, the stroke's number,
  and the time the pen wrote it, in seconds. Only a stroke the pen writes on this page
  keeps its times: a stroke from before has none. The host gives four
  numbers of its own to the pad, and every shader of an effect reads them
  as `u_host`. They are 0 until the host sets them.
  An effect is a list of passes, whose hooks the host writes in GLSL. A
  particle is a function of its number and the time, so its physics runs
  in the shader. Refused: a closed set of effects in the pen, and an aura
  on the ribbon alone, since a host may need any stage and any scope.
  Cost: an effect draws again on each frame.

  On a backdrop with the glaze, the painter first draws the ink alone over
  a clear ground, with the normal blend, so an opaque stroke covers the
  strokes under it. Then it lays the whole ink once over the page: it
  multiplies a light page and screens a dark one. Around the pages, the
  ink covers, so white ink stays white on the host's paper. The pages are
  the images of the backdrop, or the pad's own pages. A stroke that crosses
  the edge of a page can change color there. Without the glaze, or
  without a backdrop, the painter draws the ink straight on the canvas.
  Refused: a brush that covers, since the two kinds of ink need the ink
  drawn twice and one more texture, and the file must keep the kind.
  The host chooses the glaze for the whole layer. Refused: a blend for
  each stroke, since the layer is isolated, so a stroke can blend only
  with older ink, never with the PDF. Refused: a rule in the host's CSS on
  the pen's class names, which a rename would break with no error.
  Refused: the name `blend`, since the person chooses how the ink looks
  over the page, not a blend function. Refused: a multisampled
  framebuffer of the pen's own for the ink, which holds about 8 times the
  pixels of the view. Cost: one texture the size of the canvas while a
  backdrop is glazed, and one more copy and one more clear each frame.

  The host lays its backdrop, the images of a PDF, under the ink, and the
  pen draws them first in its own frame. Refused: a backdrop as an effect
  pass, since a pass is GLSL, and the backdrop is images the host owns.
  Cost: the pen holds the host's images on the GPU, and the host says
  which ones it keeps.

  The host can ask a picture of a rectangle of the pad. The painter draws
  the paper, the backdrop and the ink again for that rectangle, at the
  scale the host gives: so many pixels for each pad unit.

  The view is at the top left corner with zoom 1, so screen points and pad
  points are the same, and it is 1024 by 768.

  Background:
    Given a blank pad
    And I set the width to 10

  Scenario: A dot is a disc
    When the pen taps (100,100)
    Then the ribbon covers (104,100)
    And the ribbon does not cover (104,104)

  Scenario: A wide dot is round
    Given I set the width to 768
    When the pen taps (500,500)
    Then the ribbon covers (879.7,550)
    And the ribbon does not cover (881.7,550.3)

  # A very wide line looked like a succession of circles, with bumps at its edge (Anna,
  # 2027-01-01): the width was known only at the ends of each curve, and the sides lay
  # square to the curve. Now a curve is cut where its width bends, and its sides lean to
  # touch the circles at both ends. The cuts are only in the drawing. Refused: a finer fit,
  # which adds points to the file and keeps the circles.
  Scenario: A very wide line whose pressure goes up and down has a smooth edge
    When the pen draws a wave 60 wide whose pressure goes up and down
    Then the edge of the ribbon at zoom 2 lies within 0.3 of the circles of the pen
    And the fitted line has fewer curves than the ribbon

  Scenario: The line in hand has the same smooth edge
    When the pen holds a wave 60 wide whose pressure goes up and down
    Then the edge of the live ribbon at zoom 2 lies within 0.3 of the circles of the pen

  Scenario: A wide line with pressure has the same edge after a save and a load
    When the pen draws a wave 60 wide whose pressure goes up and down
    Then the line has the same width everywhere after a save and a load, within 0.5
    And a second save changes no width

  Scenario: A line with no pressure keeps its curves
    When the pen draws a wave 60 wide with one pressure
    Then the ribbon has the curves of the fitted line

  Scenario: A pen tap that trembles is a full disc at every width, at zoom 1
    A pen tap moves by a few tenths of a pixel before it lifts. Fitted, those
    points made one short curve that turns sharply: its two half discs face
    different ways, its strip is too short to join them, and the dot lost a
    wedge or a flat side. A stroke that stays within its width is drawn
    through its points, in straight pieces: each piece is round at both ends,
    so the dot is whole.
    Given I set the width to 1
    When the pen taps (100,100) with a tremor
    And I set the width to 3
    And the pen taps (200,100) with a tremor
    And I set the width to 8
    And the pen taps (300,100) with a tremor
    And I set the width to 16
    And the pen taps (400,100) with a tremor
    And I set the width to 35
    And the pen taps (500,100) with a tremor
    Then the ribbon as the GPU draws it at zoom 1 covers the disc of radius 0.15 around (100,100)
    And the ribbon as the GPU draws it at zoom 1 covers the disc of radius 1.15 around (200,100)
    And the ribbon as the GPU draws it at zoom 1 covers the disc of radius 3.65 around (300,100)
    And the ribbon as the GPU draws it at zoom 1 covers the disc of radius 7.65 around (400,100)
    And the ribbon as the GPU draws it at zoom 1 covers the disc of radius 17.15 around (500,100)

  Scenario: A pen tap that trembles is a full disc at every width, at zoom 4
    Given I set the width to 1
    When the pen taps (100,100) with a tremor
    And I set the width to 3
    And the pen taps (200,100) with a tremor
    And I set the width to 8
    And the pen taps (300,100) with a tremor
    And I set the width to 16
    And the pen taps (400,100) with a tremor
    And I set the width to 35
    And the pen taps (500,100) with a tremor
    Then the ribbon as the GPU draws it at zoom 4 covers the disc of radius 0.15 around (100,100)
    And the ribbon as the GPU draws it at zoom 4 covers the disc of radius 1.15 around (200,100)
    And the ribbon as the GPU draws it at zoom 4 covers the disc of radius 3.65 around (300,100)
    And the ribbon as the GPU draws it at zoom 4 covers the disc of radius 7.65 around (400,100)
    And the ribbon as the GPU draws it at zoom 4 covers the disc of radius 17.15 around (500,100)

  Scenario: A short pen stroke is drawn in straight pieces
    When the pen taps (100,100) with a tremor
    Then the stroke is drawn in straight pieces

  Scenario: A stroke longer than its width is still fitted
    When the pen draws through "100,100 130,100 160,104"
    Then the stroke is fitted in curves

  Scenario: A line keeps its width
    When the pen draws through "100,100 200,100"
    Then the ribbon covers (150,104.8)
    And the ribbon does not cover (150,105.2)

  Scenario: With the pressure, a line is narrower where the pen pressed lightly
    Given I turn the pressure on
    When the pen draws through (100,100) at pressure 0.05 and (200,100) at pressure 0.1
    Then the ribbon covers (195,104.5)
    And the ribbon does not cover (105,104)

  Scenario: A new normal pressure redraws the lines drawn with the pressure
    Given I turn the pressure on
    When the pen draws through (100,100) at pressure 0.04 and (200,100) at pressure 0.08
    And I set the normal pressure to 0.04
    Then the ribbon covers (105,104.5)

  Scenario: Without the pressure, a light touch keeps the width
    When the pen draws through (100,100) at pressure 0.5 and (200,100) at pressure 1
    Then the ribbon covers (105,104.8)

  Scenario: With the pressure, the live stroke is narrower where the pen pressed lightly
    Given I turn the pressure on
    When the pen goes down at (100,100) at pressure 0.05 and moves to (200,100) at pressure 0.1
    Then the live ribbon covers (195,104.5)
    And the live ribbon does not cover (105,104)

  Scenario: A line has a round cap at each end
    When the pen draws through "100,100 200,100"
    Then the ribbon covers (204,100)
    And the ribbon does not cover (204,104)

  Scenario: A sharp turn is round on its outer side
    When the pen draws through "100,100 200,100 200,200"
    Then the ribbon covers (203,97)
    And the ribbon does not cover (204,96)

  Scenario: At zoom 1, the pieces of a curve stay within a quarter pixel of it
    When the pen draws a circle of radius 100 around (300,300)
    Then at zoom 1 every piece is within 0.25 px of the stroke's curves

  Scenario: At zoom 32, the pieces of a curve stay within a quarter pixel of it
    When the pen draws a circle of radius 100 around (300,300)
    Then at zoom 32 every piece is within 0.25 px of the stroke's curves

  Scenario: A curve takes more pieces at a larger zoom
    When the pen draws a circle of radius 100 around (300,300)
    Then the curves take more pieces at zoom 8 than at zoom 1

  Scenario: A straight line is one piece at every zoom
    When the pen draws through "100,100 200,100"
    Then at zoom 8 each curve of the stroke takes 1 piece

  Scenario: A long curve is split so that it takes 16 pieces at most at zoom 32
    When the pen draws a circle of radius 2000 around (3000,3000)
    Then at zoom 32 each curve of the stroke takes 16 pieces at most
    And at zoom 32 every piece is within 0.25 px of the stroke's curves

  Scenario: A zoom does not build the buffer again
    Given the pen drew a stroke "a" through "100,100 200,100"
    When I zoom to 4
    Then the buffer was not built again

  Scenario: The newest stroke is nearest
    Given the pen drew a stroke "a" through "100,100 200,100"
    When the pen draws a stroke "b" through "150,50 150,150"
    Then the stroke "b" is nearer than the stroke "a"

  Scenario: A new stroke adds only its own curves
    Given the pen drew a stroke "a" through "100,100 200,100"
    When the pen draws a stroke "b" through "100,200 200,200"
    Then the buffer was not built again

  Scenario: A delete removes only its own stroke
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,200 200,200"
    And one finger circled through "50,150 250,150 250,250 50,250 50,160"
    When I delete the selection
    Then the buffer was not built again
    And the buffer holds 1 stroke
    And the frame draws "a"

  Scenario: The eraser writes only the pieces that it leaves
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,300 200,300"
    When the eraser goes from (150,90) to (150,110)
    Then the buffer was not built again
    And the buffer holds 3 strokes
    And the ribbon does not cover (150,100)
    And the ribbon covers (110,100)
    And the ribbon covers (190,100)

  Scenario: The pieces of a cut stroke stay under a newer stroke
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "120,50 120,150"
    When the eraser goes from (160,90) to (160,110)
    Then the newest ink at (120,100) is the stroke "b"

  Scenario: An undone cut gives the stroke back
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the eraser went from (150,90) to (150,110)
    When I undo
    Then the buffer was not built again
    And the buffer holds 1 stroke
    And the ribbon covers (150,100)

  Scenario: The curves of a new stroke take the room of a deleted one
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,200 200,200"
    And one finger circled through "50,50 250,50 250,150 50,150 50,60"
    When I delete the selection
    And the pen draws a stroke "c" through "100,300 200,300"
    Then the buffer has room for 2 curves
    And the frame draws "b c"

  Scenario: A new width of the pen writes nothing
    Given the pen drew a stroke "a" through "100,100 200,100"
    When I set the width to 20
    Then the buffer did not change

  Scenario: A frame draws only the strokes that meet the view
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,5000 200,5000"
    Then the frame draws "a"

  Scenario: After a pan, the frame draws the strokes that now meet the view
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,5000 200,5000"
    When I pan the view to (0,4800)
    Then the frame draws "b"

  Scenario: Strokes next to each other in the buffer take one call
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,200 200,200"
    And the pen drew a stroke "c" through "100,300 200,300"
    Then the frame draws the lines in 1 call

  Scenario: A stroke added after the build meets the view
    Given the pen drew a stroke "a" through "100,5000 200,5000"
    When the pen draws a stroke "b" through "100,100 200,100"
    Then the frame draws "b"

  Scenario: A paint area out of view is not drawn
    Given the paint tool drew through "100,5000 300,5000 300,5200 100,5200 100,5000"
    Then the frame draws no paint area

  Scenario: Strokes that move are drawn after the others
    Given the pen drew a stroke "a" through "100,100 200,100"
    And the pen drew a stroke "b" through "100,300 200,300"
    And the pen drew a stroke "c" through "100,500 200,500"
    And one finger circled through "50,250 250,250 250,350 50,350 50,260"
    When one finger drags from (150,300) to (150,350) and stays down
    Then the frame draws "a c", then "b" moved by (0,50)

  Scenario: The ink knows how far along its stroke it lies
    When the pen draws through "100,100 200,100"
    Then the ink at (100,100) lies 0 along its stroke
    And the ink at (200,100) lies 100 along its stroke

  Scenario: Inside a curve, the ink knows how far along its stroke it lies
    When the pen draws a half circle of radius 100 from (200,300) over (300,200) to (400,300)
    Then the ink at (300,200) lies 157 along its stroke, within 1

  Scenario: The ink knows its stroke's number
    Given the pen drew a stroke "a" through "100,100 200,100"
    When the pen draws a stroke "b" through "100,200 200,200"
    Then the ink of the stroke "b" has the number 1

  Scenario: The ink keeps the time the pen wrote it
    When the pen writes through "100,100 200,100" from 2 s to 3 s
    Then the ink at (100,100) was written at 2 s
    And the ink at (200,100) was written at 3 s

  Scenario: Inside a curve, the ink keeps the time the pen wrote it
    When the pen writes through "100,100 200,100" from 2 s to 3 s
    Then the ink at (150,100) was written at 2.5 s

  Scenario: A stroke from before the page keeps no time
    When the pad loads a stroke through "100,100 200,100" written at 2 s
    Then the ink at (100,100) was written long ago

  Scenario: The host's numbers are 0 at first
    Then the host's numbers are "0 0 0 0"

  Scenario: The pad keeps the numbers the host gives
    When the host gives the numbers "120 3.5 1 0"
    Then the host's numbers are "120 3.5 1 0"

  Scenario: Every shader of an effect reads the host's numbers
    Then every shader of a ribbon, particles and screen pass declares "uniform vec4 u_host;"

  Scenario: A stroke with no ink takes the theme's text color
    Given the theme is dark
    When the pen draws through "100,100 200,100"
    Then the ribbon has the dark theme's text color

  Scenario: A watercolor stroke keeps its brush's opacity
    When the host loads a watercolor stroke through "100,100 200,100"
    Then the ribbon's opacity is 0.45

  Scenario: The live stroke has a ribbon before the lift
    When the pen goes down at (100,100) and moves to (200,100)
    Then the live ribbon covers (150,100)

  Scenario: A translucent live stroke is no darker where it crosses itself
    Given the pen has the opacity 40%
    When the pen writes through "100,100 200,100 150,50 150,150" without lifting
    Then every curve of the live ribbon has the same depth

  Scenario: While the pen writes, a new point sends again only the loose tail
    When the pen writes through "100,100 110,105 120,100 130,105 140,100 150,105 160,100 170,105 180,100 190,105 200,100 210,105 220,100 230,105 240,100 250,105 260,100 270,105 280,100 290,105" without lifting
    Then the live ribbon froze at least 1 curve
    And each new point leaves the curves the live ribbon sent before the tail as they were

  Scenario: A paint area covers its inside
    When the paint tool draws through "100,100 300,100 300,300 100,300 100,100"
    Then the ribbon covers (200,200)

  Scenario: A cut removes the ink of a paint area
    Given the paint tool drew through "100,100 300,100 300,300 100,300 100,100"
    When the eraser goes from (150,200) to (250,200)
    Then the ribbon does not cover (200,200)
    And the ribbon covers (200,250)

  Scenario: A snapshot frames its rectangle
    Given a painter that keeps its snapshots
    When the host asks a snapshot of 300 by 200 at (100,50) with scale 2
    Then the painter draws from (100,50) with 2 pixels for each unit
    And the painter draws 600 by 400 pixels

  Scenario: A snapshot's size rounds up to whole pixels
    Given a painter that keeps its snapshots
    When the host asks a snapshot of 100.2 by 50 at (0,0) with scale 1.5
    Then the painter draws 151 by 75 pixels

  Scenario: A snapshot of an empty rectangle is nothing
    Given a painter that keeps its snapshots
    When the host asks a snapshot of 0 by 200 at (100,50) with scale 2
    Then the host gets no picture

  Scenario: A pad with no painter gives no snapshot
    When the host asks a snapshot of 300 by 200 at (100,50) with scale 2
    Then the host gets no picture

  Scenario: On a light backdrop, the glaze lays the ink once to multiply the page
    Given the host lays a backdrop
    When the host turns the glaze on
    Then the ink is laid once and multiplies the page

  Scenario: On a dark backdrop, the glaze lays the ink once to screen the page
    Given the host lays a backdrop
    And the theme is dark
    When the host turns the glaze on
    Then the ink is laid once and screens the page

  Scenario: With the glaze, the ink multiplies the page and covers around it
    Given the host lays a page of 200 by 300 at (100,50)
    When the host turns the glaze on
    Then the ink multiplies at (150,100)
    And the ink covers at (50,100)
    And the ink covers at (150,400)

  Scenario: On a dark page, the ink screens the page and covers around it
    Given the host lays a page of 200 by 300 at (100,50)
    And the theme is dark
    When the host turns the glaze on
    Then the ink screens at (150,100)
    And the ink covers at (50,100)

  Scenario: The paper of a page glazes as its images do
    Given the host lays a page of 200 by 300 at (100,50) as the ground
    When the host turns the glaze on
    Then the ink multiplies at (150,100)
    And the ink covers at (50,100)

  Scenario: Without the glaze, the ink is drawn straight over the backdrop
    When the host lays a backdrop
    Then the ink is drawn straight on the canvas

  Scenario: Without a backdrop, the glaze leaves the ink straight on the canvas
    When the host turns the glaze on
    Then the ink is drawn straight on the canvas
