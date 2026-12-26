Feature: Frame

  A preview with all the screen shows a small drawing alone in white paper. So
  the pen chooses the part of the drawing to show. "Close" is the usual frame
  (Anna, 2026-12-25): the place where the most happens. "Fill" keeps the most
  of the drawing with the least empty paper, and "Whole" keeps it all.

  The sheet here is 2000 by 1500 pad units. A busy square is a grid of small dark and light spots,
  and a calm square has one color.

  Background:
    Given a large sheet of paper

  Scenario: Whole keeps the drawing and cuts the empty paper
    Given a busy square at (400,300) to (1000,800)
    When I choose the frame "Whole"
    Then the frame holds (400,300) to (1000,800)
    And the frame is less than 900 wide

  Scenario: A stray touch does not count
    Given a busy square at (400,300) to (1000,800)
    And a calm square at (1900,1400) to (1920,1420)
    When I choose the frame "Whole"
    Then the frame is less than 900 wide

  Scenario: Close shows the place where the most happens
    Given a busy square at (1300,200) to (1900,650)
    And a calm square at (100,200) to (700,1300)
    When I choose the frame "Close"
    Then the middle of the frame is in (1300,200) to (1900,650)
    And the frame is less than 900 wide

  Scenario: Fill shows one of several small drawings
    Given a busy square at (100,100) to (700,550)
    And a calm square at (1500,1100) to (1900,1400)
    When I choose the frame "Fill"
    Then the middle of the frame is in (100,100) to (700,550)
    And the frame is less than 900 wide

  Scenario: A frame is never narrower than half the preview's pixels
    Given a busy square at (400,300) to (460,360)
    When I choose the frame "Close"
    Then the frame is at least 380 wide

  Scenario: The frame that a person chose stays as it is
    Given a busy square at (400,300) to (1000,800)
    When I choose the box (10,20) to (110,95)
    Then the frame is (10,20) to (110,95)

  Scenario: A blank page has no frame
    When I choose the frame "Close"
    Then there is no frame
