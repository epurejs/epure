Feature: Mixing

  A vector line keeps its own mixing mode (Anna, 2026-12-30), one of those that paint
  has: see `Mix`. The line mixes with the paint and the lines under it, in the order of the
  drawing, and never with itself or with the paper: on bare paper it keeps its color, as
  paint does. The fills stay behind all the lines.

  A drag from the mix button opens the modes, and the lift chooses, as on the paint button
  (Anna, 2026-12-30). A tap opens them too. The mode goes to the selected lines, or to the
  pen for its next line. A hold opens them too (Anna, 2027-01-01). A row above the
  modes turns lines into pixels: the selected ones, or all of them, whatever the brush. Refused: the sign of the
  pixels in place of the mix button while lines are selected, which hid the mode of these
  lines.

  The file adds no byte to a stroke: an entry of its table of brushes is a brush and a mode.
  Refused: a mode in each stroke. An older pen shows the lines as "over".

  The colors here come from the rule on the CPU, `Mix.lays`. `check/mix.mjs` compares the
  painter with it in Chrome.

  Background:
    Given a pad with no finger option
    And the pen has the color "#2040c0" and the width 20
    And the pen drew through "(10,50) (90,50)"
    And the pen has the color "#f0d020" and the width 20

  Scenario: A new line takes the mode of the pen
    Given the pen has the mode "multiply"
    When the pen draws through "(50,10) (50,90)"
    Then the color at (50,50) is the "multiply" of "#f0d020" over "#2040c0"
    And the color at (50,20) is "#f0d020"

  # Anna, 2027-01-01: "a few weird and crazy mixing mode". All eight stay. They come from
  # chemistry, optics and color theory. Blue #2f6fd0 and yellow #f2c230 lie under the paint.
  Scenario: The strange modes make colors of their own
    Then the modes make these colors:
      | mode        | paint   | under   | color   |
      | litmus      | #f08a24 | #2f6fd0 | #be3e5b |
      | fluorescent | #f08a24 | #2f6fd0 | #d68f5c |
      | film        | #f08a24 | #2f6fd0 | #41bfaf |
      | opponent    | #f08a24 | #2f6fd0 | #8c4bcc |
      | permute     | #f08a24 | #2f6fd0 | #ca7938 |
      | solar       | #f08a24 | #2f6fd0 | #dff9f4 |
      | contrast    | #f08a24 | #2f6fd0 | #0063ac |
      | xor         | #f08a24 | #2f6fd0 | #ddffee |
      | litmus      | #2b9fc4 | #f2c230 | #ffafba |
      | fluorescent | #2b9fc4 | #f2c230 | #e8b58d |
      | film        | #2b9fc4 | #f2c230 | #b6cd1d |
      | opponent    | #2b9fc4 | #f2c230 | #b1dc33 |
      | permute     | #2b9fc4 | #f2c230 | #a9a9cd |
      | solar       | #2b9fc4 | #f2c230 | #e19df4 |
      | contrast    | #2b9fc4 | #f2c230 | #ffd59e |
      | xor         | #2b9fc4 | #f2c230 | #dd22ff |

  # Anna, 2026-12-31: "50% orange on top of 50% orange on paper and get zero change".
  Scenario: A flat line at 50% on itself changes nothing
    Given the pen has the color "#f08a24" and the opacity 0.5
    And the pen drew through "(10,200) (90,200)"
    And the pen has the mode "flat"
    When the pen draws through "(50,160) (50,240)"
    Then the color at (50,200) is "#f08a24"
    And the ink at (50,200) covers 50%
    And the ink at (50,170) covers 50%

  Scenario: A flat line covers by the larger of the two opacities
    Given the pen has the color "#f08a24" and the opacity 0.8
    And the pen drew through "(10,200) (90,200)"
    And the pen has the mode "flat"
    And the pen has the color "#2f7fd0" and the opacity 0.3
    When the pen draws through "(50,160) (50,240)"
    Then the ink at (50,200) covers 80%

  Scenario: The mode of the selected lines changes
    Given the pen drew through "(50,10) (50,90)"
    And the last line is selected
    When the pen taps the mix button and chooses "difference"
    Then the modes of the lines are "over difference"
    And the last line is still selected
    And the pen keeps the mode "over"

  Scenario: With no selection, the mode is for the next line
    When the pen taps the mix button and chooses "difference"
    Then the modes of the lines are "over"
    And the pen keeps the mode "difference"

  Scenario: Undo gives the mode back
    Given the pen drew through "(50,10) (50,90)"
    And the last line is selected
    And the pen tapped the mix button and chose "multiply"
    When the pen taps undo
    Then the modes of the lines are "over over"

  Scenario: The same mode again is no step of undo
    Given the last line is selected
    When the pen taps the mix button and chooses "over"
    And the pen taps undo
    Then the pad has 0 lines

  Scenario: The mix button shows the mode of the selected lines
    Given the pen has the mode "multiply"
    And the pen drew through "(50,10) (50,90)"
    And the pen has the mode "over"
    When the last line is selected
    Then the mix button shows "×"

  Scenario: With several modes in the selection, the mix button shows the pen's
    Given the pen has the mode "multiply"
    And the pen drew through "(50,10) (50,90)"
    And the pen has the mode "add"
    When all the lines are selected
    Then the mix button shows "+"

  Scenario: The eraser keeps the mode of the pieces
    Given the pen has the mode "multiply"
    And the pen drew through "(50,10) (50,190)"
    When the eraser goes through "(20,120) (80,120)"
    Then the modes of the lines are "over multiply multiply"

  Scenario: The file keeps the modes
    Given the pen has the mode "multiply"
    And the pen drew through "(50,10) (50,90)"
    When another pad loads the file of the drawing
    Then the modes of the lines of that pad are "over multiply"

  Scenario: The modes add no byte to a stroke
    Given the pen has the mode "multiply"
    And the pen drew 40 lines more
    Then the file is at most 20 bytes longer than with all the lines in "over"

  Scenario: The selected lines become pixels
    Given the pen drew through "(50,10) (50,90)"
    And the last line is selected
    When the pen holds the mix button and chooses the pixels
    Then the pad has 1 line
    And the painter gave the pixels of 1 line

  Scenario: All the lines become pixels
    Given the pen drew through "(50,10) (50,90)"
    When the pen holds the mix button and chooses the pixels
    Then the pad has 0 lines
    And the painter gave the pixels of all the lines

  Scenario: With lines on the pad, a drag from the mix button opens the modes, not the pixels
    When the pen drags out of the mix button
    Then the modes are open

  # The runs of the painter: a copy of the picture costs much more than a line, so the
  # lines that mix share it when they do not meet, whatever lines come between them.

  Scenario: Lines that mix and do not overlap share one copy
    Given the pen has the mode "multiply"
    And the pen drew through "(10,200) (90,200)"
    And the pen drew through "(10,300) (90,300)"
    Then the runs are "over, 2 mixed"

  Scenario: Lines that mix and overlap each read a new copy
    Given the pen has the mode "multiply"
    And the pen drew through "(10,200) (90,200)"
    And the pen drew through "(50,150) (50,250)"
    Then the runs are "over, 1 mixed, 1 mixed"

  Scenario: A line that covers goes over a line that mixes
    Given the pen has the mode "multiply"
    And the pen drew through "(10,200) (90,200)"
    And the pen has the mode "over"
    And the pen drew through "(50,150) (50,250)"
    Then the runs are "over, 1 mixed, over"

  Scenario: The eraser takes a line away, and the next lines need fewer copies
    Given the pen has the mode "multiply"
    And the pen drew through "(10,200) (90,200)"
    And the pen drew through "(50,150) (50,250)"
    And the runs are "over, 1 mixed, 1 mixed"
    When the pen taps undo
    And the pen draws through "(10,400) (90,400)"
    Then the runs are "over, 2 mixed"

  Scenario: A line that covers far from two lines that mix takes no copy more
    Given the pen has the mode "multiply"
    And the pen drew through "(10,200) (90,200)"
    And the pen has the mode "over"
    And the pen drew through "(10,300) (90,300)"
    And the pen has the mode "multiply"
    And the pen drew through "(10,400) (90,400)"
    Then the runs are "over, 2 mixed"
