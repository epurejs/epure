# Finish the ink that follows its content

This card joins "The tiles in the pen file" with what was left of "Marks stretch, text stays together" and "Ink written together stays together".

## Plan

- [ ] Agree on the fixtures with Anna
- [ ] The tiles in the pen file
- [ ] The group and its density
- [ ] The tiles take the place of the cut in `Lift` and `Locate`
- [ ] The eraser in a tile
- [ ] The ink that is already cut

## The tiles in the pen file

**Problem.** The pen file keeps the ink where it is, but not its tiles. After a load, the ink is free and follows no item. The parts of a cut line also lose their shared depth: a pale line then shows a small dark dot at each cut.

**Change.** The file keeps the tiles, the hold of each stroke and its rank, in a tagged part. A reader that does not know it draws the ink at its last place.

These are the tiles that hold a stroke to its item. The tiles of paint are in the file since format 3.

## The group and its density

A word inside a box, or across the edge of a follow tile, is cut letter by letter. Where tiles meet, high density means: group the ink, and connect it to the best candidate (Anna, 2026-12-07).

Measured: of 180 strokes of `pen/cases`, 174 are in a group of 3 or more at one and a half letters, 162 at one letter, 141 at a half. The density of one stroke does not decide. Real marks are not measured.

## The cut in `Lift` and `Locate`

A host uses `Lift.held`, `Lift.far`, `Lift.owner`, `Lift.passages` and `Locate.place`: tell its session when they change.

## Open

The two open questions of the Surface page, under "Open": a small part over an edge, and the words shared with the pen.
