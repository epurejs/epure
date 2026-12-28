# Two fingers turn the surface

## The paper options

![The paper options, before and now](.maia/drawings/paper-options-2.png)

Anna agreed on the right one (2026-12-28), and it is built. One color disc: of the pages while they show, and else of the paper. "No color" at the far right gives the first color back and touches no ink. The rotation shows left and right.

Refused: two colors, of which one did nothing with no pages. A bin, which looks like it erases the drawing. For the rotation: one arrow, which looks like undo or redo, an arc over the top, which looks like headphones, and a page under the arrows, which is junk at this size.

Asked by lea on 2026-12-28 (`.maia/inbox/from-lea-2026-12-28-21-59-48.md`). Anna put it in Next the same day. Anna said to build it the same day, so the three proposals below hold.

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

## Decisions

- The name and the unit of the angle in the view. `angle`, in radians, clockwise on the screen.
- No snap to 0° at the lift (Anna, 2026-12-28: "It snaps too soon. Remove snap"). Tried and refused: 10°, as lea proposed, and 20°. The switch off puts the paper straight.
- The tray moved one frame behind the finger, since React draws a move after the next frame. Its place is now written in the event of the finger. A touch no longer draws the whole tray again when the window has the same size.
- Lea says that the pen file keeps the zoom. It does not: `File.res` keeps no view. Lea keeps the view itself (`SavedView.res`), so it can keep the angle there.
- The switch is a new one in the paper options, whose rows are not committed yet.

## Technical approach

- One abstraction (Anna, 2026-12-28: "We do not want issues with paper going in weird places"). `EpureSurface.View` turns every point: `toPad`, `toScreen`, `holding`, `about`, `moved`, `seen`, `boxOn`. `Placed` is the same for the shaders: one GLSL function, `placed`, and one setter for the uniforms. A scenario reads the source of the pen and fails when other code reads the corner of a view.
- Each change of the zoom or of the angle goes through `View.holding`: a point of the pad stays at a point of the screen.
- `View.seen` is the box around a turned screen: it chooses the tiles, the strokes and the pages.
- The pictures of the tiles (soak, game) stay straight on the pad. The image of the check is what the screen shows, turned.
- The tilt of the pencil and the angle of a flat brush follow the hand, so they turn by the angle.
- The scroll and the glide of one finger go up and down the screen.
- The region of the preview and a game need a straight pad. The region gives the angle back when it closes. A game does not.
- The switch is on the device, as the zoom switch: it is the way a person writes there.
- Refused: a matrix in each shader, with its own code for the hit tests.

## Plan

- [x] The view and the gesture
- [x] The hit tests, the eraser, the selection
- [x] The shaders, the paper, the pages and the guides
- [x] The switch, its help, the docs and the changelog
- [x] In Chrome with a GPU: squares, vector lines, wet paint, a selection and new lines turn as one at 30°, at 117°, and back at 0°
- [x] Anna tries it: the turn is ok (2026-12-28). The paper options did not open on a paper with a color, an old fault, now fixed
- [x] The paper options in their own lane, with one color
- [x] The viewer of the chat turns a drawing with two fingers
- [x] Commit, with the new rows of the tray
- [x] Tell lea the name and the unit, and morse the new pack
