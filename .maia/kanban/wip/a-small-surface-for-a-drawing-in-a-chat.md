# A small surface for a drawing in a chat

Asked by morse on 2026-12-28 (`.maia/inbox/from-morse-2026-12-28-21-22-18.md`), then widened by Anna the same day: a limit on the surface and on the zoom out, and a first zoom of 2.

## Fixture

For `pen/src/design/Phone.feature`, in a window of 390 by 844:

```gherkin
  # The limits of a small drawing

  Scenario: The drawing starts at the first zoom of the host
    Given the host starts at zoom 2, with a smallest zoom of 1
    Then the zoom is 2

  Scenario: A pinch stops at the smallest zoom of the host
    Given the host starts at zoom 2, with a smallest zoom of 1
    When the person pinches out as far as they can
    Then the zoom is 1

  Scenario: The home button gives the first zoom back
    Given the host starts at zoom 2, with a smallest zoom of 1
    When the person pinches out as far as they can
    And the person taps the home button
    Then the zoom is 2

  Scenario: Without a limit, the zoom goes down to 0.1
    When the person pinches out as far as they can
    Then the zoom is 0.1

  Scenario: The paper is full
    Given the host allows 2 wet tiles
    And the person painted on 2 tiles
    When the person paints a line from these tiles to a bare tile
    Then the line shows on the 2 tiles only
    And a message says that the paper is full

  Scenario: A full paper still takes paint where it is wet
    Given the host allows 2 wet tiles
    And the person painted on 2 tiles
    When the person paints on the first tile
    Then the first tile has the new paint

  Scenario: Undo gives a tile back
    Given the host allows 2 wet tiles
    And the person painted on 2 tiles
    When the person undoes the last line
    Then the person can paint on another tile
```

## Decisions

- The zoom has its own limit (Anna, 2026-12-28).
- The surface is counted in wet tiles, not in screens (Anna, 2026-12-28). Refused: a surface with edges, `~surface={width, height}`, that stops the pan.

## Technical approach

- Three optional arguments of `Pad.make`: `~start=2.`, the first zoom; `~zoom=(1., 32.)`, the smallest and the largest; `~tiles=32`, the most wet tiles. Without them, nothing changes.
- The pinch clamps to the zoom of the pad, and `sees` of a game too. The region of the preview (`Zone.proposes`) stays free: its view is temporary, and `Region.closes` gives the view back.
- `Check.home` gives the first view of the pad, not `Pad.origin`.
- A full paper makes no new tile, on the CPU and on the GPU: the brush skips a bare tile. The message is `pad.notice`, which the view already shows. A soak counts too, beside `soakBudget`.
- Limit: a vector line on dry paper makes no tile, so `~tiles` does not count it.
- A full paper: the brush paints only on tiles that are wet, and a message says so (Anna, 2026-12-28).
- When lines become pixels, a line with no room stays ink: the pad chooses the lines before, so no picture is cut.
- Limit: the paint of a host brush (`paintsWith`, the tiles of `TipGpu`) does not count before it soaks. Morse has no host brush.
- Limit: on the GPU, an empty brush that crosses bare paper makes a tile, which counts. Undo gives it back.

## Known facts

- `Check.imageScale` already gives at most the pixels of the screen, at each zoom. So the cost of a zoom out is in the drawing: wet paper has 256 cells for 256 units, and zoom 0.1 shows 100 times the surface of zoom 1.
- A screen at zoom 2 covers a quarter of the tiles of zoom 1. The price: one cell of wet paint is 2 px on the screen, so wet paint looks softer. Vector lines stay sharp.

- A wet tile costs about 1 MiB on the CPU while its cells are there, and 0.5 MiB on the GPU. The picture of soaked ink adds about 2.75 MiB at 3 pixels for a unit. 32 tiles are about 48 MiB of paint. A screen of 390 by 844 at zoom 1 touches at most 15 tiles.

## Plan

- [x] Anna agrees on the fixture and the rule of a full paper
- [x] Scenarios in `pen/src/design/Phone.feature`, bound in `PhoneSteps.res`
- [x] The limits of the zoom in the pinch and in `sees`
- [x] The count of the wet tiles, on the CPU and the GPU, with the message
- [x] `~start`, `~zoom` and `~tiles` in `Pad.make`, and `Check.home`
- [x] `pen/llms.txt` and the changelog
- [x] Build lea
- [x] Pack the pen in `dist/packs/`, and tell morse the version and the names
- [x] A tab "chat" in the main page of the cell, whose server now gives the drawings of the chat. A Chrome of 390 by 844 with a GPU: zoom 2 at the start, 1 at the end of a pinch, and a full paper at 32 tiles
- [x] Anna tries it on a phone: the cell, the tab "chat", then [+]. 32 tiles work (2026-12-28)
- [x] The viewer of the chat page: one finger glides on in all directions, and the preview shows while the drawing loads (Anna, 2026-12-28)

## The glitches of the glide (2026-12-28)

- At the lift, the drawing stood still for 2 to 3 frames, then went on at about half the speed of the finger. The speed now comes from the last 100 ms, and the glide starts at the time of the last place.
- A pad that shows a drawing sent each visible tile to the GPU again in each frame: `Wet.gpuOf` compared an engine with its wrapper from the store. On "ui", 1786 tiles in one slide, and none now. This is in the pen, so morse has it too, until it takes a new pack.
- The tiles off the screen go to the GPU before the preview goes.
- Refused: a slide of the canvas alone, by CSS. The pen already draws on the GPU, and a canvas as large as the way of the glide costs about 90 MB on a phone.
- [x] Anna tries the glide on the phone: smooth (2026-12-28)
- [x] A new pack in `dist/packs/`, and a message to morse

## The viewer is in the package (Anna, 2026-12-28)

The glide, the turn and the preview while it loads were in the chat of the playground only, so the pack did not have them. They are now `Pen.Viewer` and `Pen.Viewing`, and the chat uses them. The fixture is `pen/src/design/Viewer.feature`. The box and the close button are the host's.
