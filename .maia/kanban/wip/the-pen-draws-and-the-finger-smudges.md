# The pen draws and the finger smudges

Anna, 2026-12-30: "could we use the pen to draw and the finger to smudge?", then "finger option ALWAYS PRESENT but only on when the user sets it (then kept like any other setting)" and "when in vector mode, the finger selects".

## Intention

- The option "finger" is in the tray of each pad on a tablet. It is off until the person turns it on, and the device keeps it as any other setting. No option of the host turns it on, and the first touch of a pen no longer turns it off.
- On, while the pen paints (pencil, ink, gouache or the smudge): one finger smudges the paint, 40 pt wide on the screen at each zoom, whatever the brush of the pen (Anna, 2026-12-30). Its strength follows the opacity of the pen. It is full on gouache at 100%. On the pencil and ink, it leaves traces of the lines, removes some color and spreads the rest. The brush of the pen keeps its paint, its color and its style.
- On, with vector lines or their fill: one finger selects and moves, as with the option off.
- Two fingers pan and zoom in each case. A palm does nothing while the pen writes.
- Off: a finger selects and moves, as today.
- A phone does not change: it has no pen, so its finger draws, and it shows no option.

Settled (Anna, 2026-12-30): on a tablet with no pen, the finger draws with the option on, until a pen touches the pad for the first time. The device remembers that a pen came (`penMet`).

Settled (Anna, 2026-12-30): the finger smudges the lines of the pencil too, as graphite. For the brush of the pen, they stay dry.

Anna validated the finger (2026-12-30): pen updates its docs and its screenshots, and morse takes `~finger=true` out.

The scale to judge the strokes and the styles (Anna, 2026-12-30): a charcoal portrait that fills a 13" iPad, with thin scratched lines of 1 to 4 pt, dark wide strokes, and large smudged greys. The picture is a reference and stays out of the repository.

## Scenarios

```gherkin
Scenario: The option is off at the start
  Given a new pad on a tablet
  Then the tray shows the option "finger"
  And the option "finger" is off

Scenario: The device keeps the option
  Given the person turned the option "finger" on
  When the pad opens again
  Then the option "finger" is on

Scenario: The finger smudges while the pen paints
  Given the option "finger" is on
  And the pen paints with "gouache" in red
  When a finger drags over the paint
  Then the paint moves with the finger
  And the finger lays no red

Scenario: The pen paints after the finger
  Given a finger smudged the paint
  When the pen draws a line
  Then the line has the color and the brush that the pen had before

Scenario: With vector lines, the finger selects
  Given the option "finger" is on
  And the pen draws vector lines
  When a finger circles a line
  Then the line is selected

Scenario: Two fingers move the view
  Given the option "finger" is on
  And the pen paints with "gouache"
  When two fingers drag on the page
  Then the view moves
  And the paint does not change

Scenario: A palm smudges nothing
  Given the option "finger" is on
  And the pen writes a line
  When a palm touches the page
  Then the paint under the palm does not change

Scenario: Undo takes a smudge back
  Given a finger smudged the paint
  When the pen taps undo
  Then the paint is as before the smudge
```

## Technical approach

- `Pad.fingerDoes` says what one finger does: `Draws`, `Smudges` or `Moves`. The gestures take `~finger` for the first and `~rubs` for the second.
- The smudge starts after 6 px, so a tap still shows and hides the tray, and most pinches start no stroke. A finger that smudges never rests.
- The finger smudges as gouache with each brush, since only wet paper holds the paint of all the brushes. The paint of ink goes into the wet paper first, as a step of its own. A second finger within 250 ms takes both back.
- Under the finger, the dry lines of the pencil first become paint of their cells, with the same look (`Wet.moistens`). The other lines stay dry.
- A tap on the paint button goes from the pencil to its smudge too (Anna, 2026-12-30). It moves the dry lines as the finger, with the width and the opacity of the pen.
- The pencil loses its large blotches (Anna, 2026-12-30: a line looked like Morse code): the noise of the pressure, `bump`, goes from 0.7 to 0.1. The fine grain stays.
- The pencil goes black where it goes up and down in one line, with no pressure too (Anna, 2026-12-30). The mask of the line adds the passes, and the texture of the pen changes along the line. The fixed grain of the paper goes from 60% to 15%: it showed as a coin under a sheet.
- The pencil keeps a wide soft edge with grain at each width, and its smudge leaves the hollows of the paper bare (Anna, 2026-12-30, from a sheet of six gestures of a real pencil). The finger follows the opacity of the pen.
- The pencil changes its width less with the pressure (Anna, 2026-12-30): from 0.8 to 1.3 times the width of the pen, and no longer from 0.4 to 2. With no pressure, it is paler.
- The pad keeps the brush of the pen aside during the smudge (`smudging`), and the buttons show it.
- With lines selected, the finger moves them, also while the pen paints.
- The option `~finger` of the host and `fingerChosen` are gone. The rules of the phone come with `~mobile`. A saved `finger: true` stays on.
- `pen/check/finger.mjs` checks the smudge in Chrome: gouache, ink and the pencil, and undo.

## Plan

- [x] Agree on the tablet with no pen
- [x] The option: always there, off at the start, kept
- [x] The finger smudges while the pen paints
- [x] With vector lines, the finger selects
- [x] Tests, the docs and lea
- [x] The finger smudges the pencil
- [x] Anna tries it on the iPad
- [x] Tell pen and morse
- [x] The grain of the pencil: "E is better" (Anna, 2026-12-30), then compared with the six gestures of a real pencil: `.maia/drawings/pencil-techniques.mjs`
- [x] The two reference pictures, an area of each drawn again with the pencil: `.maia/drawings/pencil-areas.mjs`
- [x] Commit, when Anna says it
