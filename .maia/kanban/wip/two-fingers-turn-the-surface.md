# Two fingers turn the surface

Asked by lea on 2026-12-28 (`.maia/inbox/from-lea-2026-12-28-21-59-48.md`). Anna put it in Next the same day. Nothing here is agreed yet: Anna reads the fixture and the open points before the build.

## Fixture (draft)

```gherkin
  Scenario: Two fingers do not turn the surface by default
    When two fingers turn by 40°
    Then the angle of the view is 0°

  Scenario: With "rotate", two fingers turn the surface under them
    Given "rotate" is on
    When two fingers turn by 40°
    Then the angle of the view is 40°
    And the paper stays under the two fingers

  Scenario: Near 0°, the surface snaps back at the lift
    Given "rotate" is on
    When two fingers turn by 8° and lift
    Then the angle of the view is 0°
    And the middle of the two fingers did not move on the paper

  Scenario: Off, the surface goes back to 0°
    Given "rotate" is on
    And the angle of the view is 40°
    When the pen taps "rotate"
    Then the angle of the view is 0°

  Scenario: The pen writes under its tip on a turned surface
    Given the angle of the view is 90°
    When the pen draws to the right of the screen
    Then the line shows under the pen
    And its points go down or up on the pad, and not to the right
```

The same for the eraser, the loop of a selection, the wet brush and the check.

## Open points

- The name and the unit of the angle in the view. Proposed: `angle`, in radians, clockwise on the screen.
- "Near" is 10°, as lea proposes.
- Lea says that the pen file keeps the zoom. It does not: `File.res` keeps no view. Lea keeps the view itself (`SavedView.res`), so it can keep the angle there.
- The switch is a new one in the paper options, whose rows are not committed yet.

## Technical approach (draft)

- `Gesture.view` gets the angle. `Gesture.toPad` and one inverse, `toScreen`, are the only places that turn a point. About 85 lines read `view.x`, `view.y` or `view.zoom` in `pen/src` and `surface/src`, and each must go through them.
- `Pad.screenOf` gives the box around a turned screen, to choose the tiles and the strokes. The image of the check needs the screen itself.
- The shaders of `Painter`, `WetGpu` and `TipGpu` take a matrix in place of `u_origin` and `u_k`. The scissor boxes and the copies of tiles assume axes: check each one.
- The tilt of the pencil (`azimuth`, `turn`) is on the screen: it turns by the angle.
- The scroll and the glide of one finger go up and down the page: they follow the screen.

## Plan

- [ ] Anna agrees on the fixture and the open points
- [ ] The view and the gesture
- [ ] The hit tests, the eraser, the selection
- [ ] The shaders, the paper, the pages and the guides
- [ ] The switch, its help, the docs and the changelog
- [ ] Build lea, and tell lea the name and the unit
