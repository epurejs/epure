Feature: Paint on the surface

  A host lays paint in layers over the plane. The surface asks the same acts of
  each layer, whatever brush paints in it: it wipes, it ends a line, it clears.
  One patch holds what an act changed, in every layer and in the ink tiles, and
  undo puts it back with one act (Anna, 2026-12-25: one single API for all
  brushes).

  Background:
    Given a surface with a wet layer and a brush layer over it

  Scenario: The patch of a line puts its layer back
    Given a line "a" in the layer "brush"
    When the surface ends the line
    Then the patch changes "brush"
    When the patch goes back
    Then the layer "brush" holds ""
    When the patch goes back
    Then the layer "brush" holds "a"

  Scenario: The eraser wipes every layer, as one patch
    Given a line "a" in the layer "wet"
    And a line "b" in the layer "brush"
    And the surface ended the line
    When the eraser goes over the paint
    And the surface ends the line
    Then the layer "wet" holds ""
    And the layer "brush" holds ""
    And the patch changes "wet, brush"
    When the patch goes back
    Then the layer "wet" holds "a"
    And the layer "brush" holds "b"

  Scenario: A line that is taken back leaves nothing
    Given a line "a" in the layer "brush"
    When the surface takes the line back
    Then the layer "brush" holds ""
    When the surface ends the line
    Then there is no patch

  Scenario: Two patches of one layer go back in the order of an undo
    Given a line "a" in the layer "wet"
    And the surface ended the line
    And a line "b" in the layer "wet"
    When the two patches are joined
    And the patch goes back
    Then the layer "wet" holds ""
    When the patch goes back
    Then the layer "wet" holds "a b"

  Scenario: A patch gives up the paint of a layer and keeps the rest
    Given a line "a" in the layer "wet"
    And a line "b" in the layer "brush"
    When the surface ends the line
    Then the patch keeps 1 byte of "wet"
    When the patch gives up "wet"
    Then the patch changes "brush"

  Scenario: The ink and the paint of all the layers go
    Given a line "a" in the layer "wet"
    And a line "b" in the layer "brush"
    When the surface clears
    Then the layer "wet" holds ""
    And the layer "brush" holds ""
