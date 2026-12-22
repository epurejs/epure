Feature: Page

  A pen that holds no PDF can lay pages under the ink, as lea lays the pages
  of a try. A new pen lays none. A host may ask for pages: its wish holds
  only while the pen has no page setting of its own, on a new pad or with a
  file from an older pen. A setting the pen holds, from its file or from the
  Page row, wins over the host. The pages are white A4 pages, 210 by 297, 800 pad units wide, one
  under the other, 24 units apart. They lie on the desk: the color under
  everything. The desk is the theme's ground at first, and the person or the
  host can give it a color. There is always one blank page after the last
  page with ink: a new page comes when the pen writes on the last one. A
  stroke is on the page of its middle. A host that lays the images of a PDF
  takes the place of the pages. A host that lays only a paper color gives the
  desk its color.
  Refused: pages by default, since every host that lays no image would
  show pages it never asked for. Refused: a dependency on lea, since lea is
  an app on the pen and not a library of it.

  The guides are thin grey lines on the screen. They are not ink: the file
  holds no stroke for them. The margin is a line at 10 % of the width from
  each edge, or at 20 % when it is wide. The lines to write on are every
  8 mm at first, or every 7 or 5 mm. They cover the whole page, from edge to
  edge: the first is one step under the top edge, and the last is above the
  bottom edge. Squares add columns at the same distance, the first one step
  right of the left edge, from top to bottom. The margin lines lie over
  them.

  The ink takes the theme of what lies under it, as lea gives a white page
  the ink of a light page. A color is dark under a lightness of 0.5. A
  stroke whose middle is on a page takes the theme of the page color: on a
  white page in a dark theme, it shows the colors of the light theme, and a
  Teacher color its light variant; on a dark page, it shows the colors of
  the dark theme. A stroke on the desk takes the theme of the desk color.
  The page's own colors of a theme reach only the ink that keeps that
  theme. On the theme's ground, the ink keeps the theme.

  A host that lays its own images can declare pages: rectangles of any size,
  each with its theme, light or dark. A stroke whose middle is on one takes
  the theme of that page, and around them the ink keeps the theme of the
  pad. Where two pages meet, the last one wins. With none, all the ink keeps
  the theme of the pad.
  Refused: the theme from the images, since a host loads the images of a PDF
  as the view moves, and the ink would change color with them. Cost: the
  glaze keeps one blend, the one of the pad's theme, on every page.

  The page settings are saved with the pen file. A file from an older pen
  has none, and opens with the defaults: the pages the host asks for, white,
  no guides, a normal margin, on the theme's ground. An older pen skips the
  part that holds them.
  Refused: the page settings in the host's settings, since a file sent to
  another pen keeps its pages. Refused: a new color picker for the page
  settings, since the ring and the Teacher colors already reach every
  color. Cost: the painter builds every stroke again when the pages turn
  on or off in a dark theme.

  When the person gives the desk a new color with its swatch, the change
  is a step of undo. Changes of the desk in a row are one step. The color
  that the host sets stays out of the history.

  With the option `finger` and wet paper, the drawing is one page of a
  fixed size, since an image for a chat needs a frame: the first screen,
  fixed at the first stroke. It shows on dry paper too, on the desk of the
  wet page, so the person sees what the switch to wet keeps. The pen draws
  out of it, and the switch to wet drops that ink. The paint stops at the
  edges of the page, and the desk around it takes none. The image that the
  pad gives is that page.
  Refused: a page that grew at the switch to hold all the ink: the image of
  the chat changed its size. Refused: a pen that draws nothing out of the
  page.
  The switch to wet takes three frames of the view: the wet option shows a
  ring that turns and fills with the share done, and the pad takes no
  stroke, no undo and no switch meanwhile. With no view, it is at once. The view goes anywhere: a pan or a zoom keeps no limit, and
  the home button brings the page back. The zoom keeps its limits, from
  10% to 3200%.
  Refused: a zoom that stops at the whole page, and a view kept inside it.

  The scenarios start on a pad whose host asks for pages.

  Background:
    Given a blank pad with pages

  # Who asks for pages

  Scenario: A new pad of a host that does not ask lays no page
    When a host that does not ask for pages starts a new pad
    Then the pad lays no page

  Scenario: A host that asks for pages gets them
    When a host that asks for pages starts a new pad
    Then the pad lays 1 page

  Scenario: A file from an older pen gets pages when the host asks
    Given the pen wrote on page 1
    When the pad saves its file with no page settings and opens it again
    Then the pad lays 2 pages

  Scenario: A file from an older pen gets no page when the host does not ask
    Given the pen wrote on page 1
    When the pad saves its file with no page settings and a host that does not ask for pages opens it
    Then the pad lays no page

  Scenario: A file with the pages off stays off when the host asks
    Given the pages were turned off
    When the pad saves its file and opens it again
    Then the pad lays no page

  # The pages

  Scenario: A blank pad lays one page
    Then the pad lays 1 page

  Scenario: A line on the last page brings a new page
    When the pen writes on page 1
    Then the pad lays 2 pages

  Scenario: The pages are white A4 pages, one under the other
    When the pen writes on page 1 and on page 2
    Then the pad lays 3 white pages of 800 by 1131 units, 24 units apart

  Scenario: A stroke across two pages is on the page of its middle
    When the pen draws a line from (300,1250) up to (300,1000)
    Then the pad lays 2 pages

  Scenario: An undo of the ink on the last page takes its blank page away
    Given the pen wrote on page 1 and on page 2
    When the pen undoes the last line
    Then the pad lays 2 pages

  Scenario: With the pages off, the pad lays no page
    When the pages are turned off
    Then the pad lays no page

  Scenario: The images of a PDF take the place of the pages
    When the host lays the images of a PDF
    Then the pad lays no page

  # The desk

  Scenario: The desk is the theme's ground at first
    Then the desk is the theme's ground

  Scenario: The host gives the desk a color
    When the host sets the desk color "#2b2b2bff"
    Then the desk is "#2b2b2bff"

  Scenario: A paper color of the host is the desk
    When the host lays the paper "#f4ecd8ff"
    Then the desk is "#f4ecd8ff"
    And the pad lays 1 page

  # A new desk color is a step of undo

  Scenario: Undo takes back a new desk color
    Given the pen gave the desk swatch the color "#2f353dff"
    When the pen taps the tool "undo"
    Then the desk is the theme's ground

  Scenario: Redo gives the desk color again
    Given the pen gave the desk swatch the color "#2f353dff"
    And the pen tapped the tool "undo"
    When the pen taps the tool "redo"
    Then the desk is "#2f353dff"

  Scenario: Changes of the desk in a row are one step of undo
    Given the pen gave the desk swatch the color "#2f353dff"
    And the pen gave the desk swatch the color "#30343aff"
    When the pen taps the tool "undo"
    Then the desk is the theme's ground

  Scenario: The desk color of the host is no step of undo
    Given the pen wrote on page 1
    And the host sets the desk color "#2b2b2bff"
    When the pen taps the tool "undo"
    Then the desk is "#2b2b2bff"
    And the pad lays 1 page

  # The guides

  Scenario: The margin is normal at first, with no line to write on
    Then each page has a margin line at 10 % and at 90 % of its width
    And the pages have no line to write on

  Scenario: A wide margin is at a fifth of the width
    When the margin width becomes "wide"
    Then each page has a margin line at 20 % and at 80 % of its width

  Scenario: With the margin off, the pages have no margin line
    When the margin is turned off
    Then the pages have no margin line

  Scenario: The lines are every 8 mm, from one step under the top
    When the guides become "lines"
    Then each page has 37 lines to write on, every 8 mm, from 8 mm under its top

  Scenario: Lines can be every 7 mm
    When the guides become "lines"
    And the spacing becomes 7 mm
    Then each page has 42 lines to write on, every 7 mm, from 7 mm under its top

  Scenario: Lines can be every 5 mm
    When the guides become "lines"
    And the spacing becomes 5 mm
    Then each page has 59 lines to write on, every 5 mm, from 5 mm under its top

  Scenario: Squares add columns at the same distance
    When the guides become "squares"
    Then each page has 26 columns, every 8 mm, from 8 mm right of its left edge

  Scenario: The squares cover the whole page
    When the guides become "squares"
    Then every line to write on is as wide as its page
    And every column is as tall as its page

  Scenario: The margin lines lie over the guides
    When the guides become "squares"
    Then the margin lines come after the guides

  Scenario: Squares of 5 mm have 41 columns
    When the guides become "squares"
    And the spacing becomes 5 mm
    Then each page has 41 columns, every 5 mm, from 5 mm right of its left edge

  Scenario: The guides are thin grey lines
    When the guides become "squares"
    Then every guide is a grey line 1.2 units thick

  Scenario: The guides are not ink
    Given the guides became "lines"
    And the pen wrote on page 1
    When the pad saves its file and opens it again
    Then the pad holds 1 stroke

  # The ink on a page

  Scenario: In a dark theme, the text ink on a page takes the light theme's color
    Given the theme is dark
    When the pen writes on page 1
    Then the line shows the text color of the light theme

  Scenario: In a dark theme, a Teacher color on a page takes its light variant
    Given the theme is dark
    And the pen has place 0 of Teacher
    When the pen writes on page 1
    Then the line shows the light variant of place 0 of Teacher

  Scenario: In a dark theme, the page's own text color does not reach a page
    Given the theme is dark
    And the page gives the main color "#d8d8d8"
    When the pen writes on page 1
    Then the line shows the text color of the light theme

  Scenario: In a dark theme, the ink on the desk keeps the theme
    Given the theme is dark
    When the pen draws a line from (900,300) up to (1000,250)
    Then the line shows the text color of the dark theme

  Scenario: With the pages off, the ink keeps the dark theme
    Given the theme is dark
    And the pages were turned off
    When the pen writes on page 1
    Then the line shows the text color of the dark theme

  Scenario: The text ink on a dark page is light
    Given the page color is "#2f353dff"
    When the pen writes on page 1
    Then the line shows the text color of the dark theme

  Scenario: The text ink on a dark desk is light
    Given the desk color is "#2f353dff"
    When the pen draws a line from (900,300) up to (1000,250)
    Then the line shows the text color of the dark theme

  Scenario: In a dark theme, the text ink on a light desk is dark
    Given the theme is dark
    And the desk color is "#f6f1e3ff"
    When the pen draws a line from (900,300) up to (1000,250)
    Then the line shows the text color of the light theme

  Scenario: With the pages off, the ink on a page follows the desk
    Given the desk color is "#2f353dff"
    And the pages were turned off
    When the pen writes on page 1
    Then the line shows the text color of the dark theme

  # The pages that the host declares

  Scenario: On a light page of a dark pad, the ink takes the light theme
    Given the theme is dark
    And the host declares a "light" page of 300 by 200 at (100,100)
    When the pen draws a line from (150,150) up to (250,140)
    Then the line shows the text color of the light theme

  Scenario: Around the page, the ink keeps the dark theme
    Given the theme is dark
    And the host declares a "light" page of 300 by 200 at (100,100)
    When the pen draws a line from (500,150) up to (600,140)
    Then the line shows the text color of the dark theme

  Scenario: On a dark page of a light pad, the ink takes the dark theme
    Given the host declares a "dark" page of 300 by 200 at (100,100)
    When the pen draws a line from (150,150) up to (250,140)
    Then the line shows the text color of the dark theme

  Scenario: On a light page, a Teacher color takes its light variant
    Given the theme is dark
    And the pen has place 0 of Teacher
    And the host declares a "light" page of 300 by 200 at (100,100)
    When the pen draws a line from (150,150) up to (250,140)
    Then the line shows the light variant of place 0 of Teacher

  Scenario: A stroke over the edge of a page takes the theme at its middle
    Given the theme is dark
    And the host declares a "light" page of 300 by 200 at (100,100)
    When the pen draws a line from (350,150) up to (650,140)
    Then the line shows the text color of the dark theme

  Scenario: The images of the host alone leave the theme of the pad
    Given the theme is dark
    And the host lays the images of a PDF
    When the pen draws a line from (150,150) up to (250,140)
    Then the line shows the text color of the dark theme

  Scenario: A page that the host declares later changes the ink
    Given the theme is dark
    And the host lays the images of a PDF
    When the host declares a "light" page of 300 by 200 at (100,100)
    Then the ink takes its look again

  # The file

  Scenario: A reopened file keeps the page settings
    Given the desk color is "#30343aff"
    And the page color is "#fdf6e3ff"
    And the guides became "squares"
    And the spacing became 7 mm
    And the margin width became "wide"
    When the pad saves its file and opens it again
    Then the page settings read "pages on, page #fdf6e3ff, desk #30343aff, squares every 7 mm, margin at 20 %"

  Scenario: A reopened file keeps the pages off and no margin
    Given the pages were turned off
    And the margin was turned off
    When the pad saves its file and opens it again
    Then the page settings read "pages off, page #ffffffff, desk of the theme, no guides, no margin"

  Scenario: A file with a spacing other than 5, 7 or 8 mm opens with 8 mm
    Given the guides became "lines"
    And the spacing became 6 mm
    When the pad saves its file and opens it again
    Then the page settings read "pages on, page #ffffffff, desk of the theme, lines every 8 mm, margin at 10 %"

  Scenario: A file from an older pen opens with the defaults of the host
    Given the pen wrote on page 1
    And the guides became "lines"
    When the pad saves its file with no page settings and opens it again
    Then the page settings read "pages on, page #ffffffff, desk of the theme, no guides, margin at 10 %"

  Scenario: A file with page settings keeps format 2
    When the pad saves its file
    Then the file has the format 2 and a part with the tag 6

  # With the finger, the wet paper is one page

  Scenario: With the finger, the wet page is the first screen
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    When the paper becomes wet
    Then the pad declares one page of 400 by 600 at (0,0)

  Scenario: With the finger, the switch to wet keeps the first screen when the ink goes out of it
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    And the view is at (0,0) with zoom 0.5
    And the finger drew through "(0,100) (400,100)"
    When the paper becomes wet
    Then the pad declares one page of 400 by 600 at (0,0)

  Scenario: With the finger, the page shows on dry paper
    Given a pad where the finger draws
    When the pane is 400 by 600 px
    Then the ground shows a page of 400 by 600 at (0,0)

  Scenario: With the finger, the page stays as the first stroke fixed it
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    And the finger drew through "(10,10) (50,10)"
    When the pane is 500 by 700 px
    Then the ground shows a page of 400 by 600 at (0,0)

  Scenario: With the finger, the image of dry paper is the page
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    And the view is at (0,0) with zoom 0.5
    And the finger drew through "(0,100) (400,100)"
    When the host asks the image of the drawing
    Then the image frames the page of 400 by 600 at (0,0)

  Scenario: With the finger, the switch to wet shows its progress
    Given a pad where the finger draws
    And the view of the pad gives it frames
    And the pane is 400 by 600 px
    And the finger drew through "(10,10) (50,10)"
    When the paper becomes wet
    Then the switch to wet is at 0%
    And the paper is still dry
    When the next frame comes
    Then the switch to wet is at 50%
    When the next frame comes
    Then the switch to wet is done

  Scenario: While the paper soaks, the finger draws nothing
    Given a pad where the finger draws
    And the view of the pad gives it frames
    And the pane is 400 by 600 px
    And the finger drew through "(10,10) (50,10)"
    And the paper became wet
    When the finger draws through "(10,100) (50,100)"
    Then the pad has 1 stroke

  Scenario: With the finger, the paint stops at the edge of the page
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    And the paper became wet
    And the view is at (0,0) with zoom 0.5
    When the finger draws through "(150,100) (250,100)"
    Then the paper holds paint at (380,200)
    And the paper is bare at (420,200)

  Scenario: With the finger, the image is the page
    Given a pad where the finger draws
    And the pane is 400 by 600 px
    And the paper became wet
    And the view is at (0,0) with zoom 0.5
    When the host asks the image of the drawing
    Then the image frames the page of 400 by 600 at (0,0)
