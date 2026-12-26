Feature: Region

  At a save, the person chooses the region of the preview on the drawing. The
  drawing is dark outside of it. The tray becomes the bar of the region: × in
  place of the color, ✓ in place of the line, a text in the lane of the ink, and
  close, fill, whole and square in the lane of the paint (Anna, 2026-12-26).
  Refused: dots on the edges, which distract; icons with no text, less clear.

  Two fingers pan and zoom the paper, and the region keeps its place in the
  window. A place is in px of the window.

  Background:
    Given a narrow pad with a floating tray
    And the close frame is "(100,100) (300,250)", and the whole one "(0,0) (1000,500)"
    And the region of the preview opens

  Scenario: It opens on the close frame
    Then the region is "(100,100) (300,250)" on the screen
    And the option "close" is on
    And the tray of the pen does not show

  Scenario: A drag in the middle moves the region
    When a finger drags the region from "(200,180)" to "(230,220)"
    Then the region is "(130,140) (330,290)" on the screen
    And no option is on

  Scenario: The region stays in the window
    When a finger drags the region from "(200,180)" to "(390,180)"
    Then the region is "(200,100) (400,250)" on the screen

  Scenario: A drag on an edge moves this edge
    When a finger drags the region from "(300,180)" to "(350,200)"
    Then the region is "(100,100) (350,250)" on the screen

  Scenario: A drag on a corner moves its two edges
    When a finger drags the region from "(100,250)" to "(60,300)"
    Then the region is "(60,100) (300,300)" on the screen

  Scenario: A drag in the dark draws a new region
    When a finger drags the region from "(50,400)" to "(250,700)"
    Then the region is "(50,400) (250,700)" on the screen

  Scenario: A tap in the dark changes nothing
    When a finger drags the region from "(50,400)" to "(53,402)"
    Then the region is "(100,100) (300,250)" on the screen
    And the option "close" is on

  Scenario: A new region too small to see changes nothing
    When a finger drags the region from "(50,400)" to "(80,700)"
    Then the region is "(100,100) (300,250)" on the screen

  Scenario: Two fingers zoom the paper, and the region stays
    When two fingers go from "(100,400) (200,400)" to "(50,400) (250,400)"
    Then the region is "(100,100) (300,250)" on the screen
    And the paper has the zoom 2
    And the frame is "(125,250) (225,325)" on the paper

  Scenario: The second finger gives back what the first one did
    When a finger starts to drag the region from "(200,180)" to "(260,240)"
    And a second finger comes and the two pan the paper by (0,50)
    Then the region is "(100,100) (300,250)" on the screen
    And the frame is "(100,50) (300,200)" on the paper

  Scenario: The square takes the smaller side
    When I tap the option "square"
    Then the region is "(125,100) (275,250)" on the screen

  Scenario: With the square, a new region takes the smaller side of the drag
    When I tap the option "square"
    And a finger drags the region from "(50,400)" to "(250,500)"
    Then the region is "(50,400) (150,500)" on the screen

  Scenario: With the square, a drag on an edge keeps a square
    When I tap the option "square"
    And a finger drags the region from "(275,180)" to "(295,180)"
    Then the region is "(125,90) (295,260)" on the screen

  Scenario: Without the square, a proposed region gets its shape back
    When I tap the option "square"
    And I tap the option "square"
    Then the region is "(100,100) (300,250)" on the screen

  Scenario: A frame larger than the screen moves the paper
    When I tap the option "whole"
    Then the whole region is on the screen
    And the frame is "(0,0) (1000,500)" on the paper

  Scenario: Undo takes back the last region
    When a finger drags the region from "(50,400)" to "(250,700)"
    And I tap the option "whole"
    And I take back the last step
    Then the region is "(50,400) (250,700)" on the screen
    When I take back the last step
    Then the region is "(100,100) (300,250)" on the screen

  Scenario: The check gives the frame, and the view goes back
    When two fingers go from "(100,400) (200,400)" to "(50,400) (250,400)"
    And I take the region
    Then the host gets the frame "(125,250) (225,325)"
    And the paper has the zoom 1
    And the tray of the pen shows

  Scenario: The cross gives no frame
    When I leave the region
    Then the host gets no frame
    And the tray of the pen shows

  Scenario: A hidden tray hides again after the region
    Given the tray of the pen was hidden
    When I take the region
    Then the tray of the pen does not show

  Scenario: The bar of the region goes where it is dragged
    When the bar of the region is dragged to (60,300)
    Then the bar of the region is at (60,300)

  Scenario: Docked, the bar of the region stays at the bottom
    Given the tray is docked
    When the bar of the region is dragged to (60,300)
    Then the bar of the region lies at the bottom of the window
