# The pen draws and the finger smudges

Anna, 2026-12-30: "could we use the pen to draw and the finger to smudge?", then "finger option ALWAYS PRESENT but only on when the user sets it (then kept like any other setting)" and "when in vector mode, the finger selects".

## Intention

- The option "finger" is in the tray of each pad on a tablet. It is off until the person turns it on, and the device keeps it as any other setting. No option of the host turns it on, and the first touch of a pen no longer turns it off.
- On, while the pen paints (pencil, ink, gouache or the smudge): one finger smudges the paint, with the width of the pen. The brush of the pen keeps its paint, its color and its style.
- On, with vector lines or their fill: one finger selects and moves, as with the option off.
- Two fingers pan and zoom in each case. A palm does nothing while the pen writes.
- Off: a finger selects and moves, as today.
- A phone does not change: it has no pen, so its finger draws, and it shows no option.

Open: does the finger draw on a tablet with no pen? Proposed: with the option on, it draws until a pen touches the pad for the first time, and the device remembers that a pen came.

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

- `Gesture.step` already draws with one finger when `~finger` is true, and drops the stroke when a second finger comes soon. The pad gives `true` only while it paints.
- A stroke that a finger starts takes the smudge as its brush, for that stroke alone: the settings, `pad.brush` and the paint button do not change.
- `pad.fingerHost` gave the default and the rules of the phone page. The rules that the phone needs go to `mobile`. To look at first: `wetCapable` and the soak read it too.
- `fingerChosen` goes. A saved `finger: true` stays on.
- With the pencil, which has no smudge, the finger takes the smudge of gouache, as the paint button does.

## Plan

- [ ] Agree on the tablet with no pen
- [ ] The option: always there, off at the start, kept
- [ ] The finger smudges while the pen paints
- [ ] With vector lines, the finger selects
- [ ] Tests, the docs and lea
- [ ] Anna tries it on the iPad
