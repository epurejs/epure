---
title: Ink written together stays together
tags: anna
order: -12
wip: ink-written-together-stays-together.md
---

**Problem.** The item edges cut all the ink. After a new layout, half words are all over the page. Text between two rows goes to the wrong item.

**Built and committed (2026-12-07).** The rules are on the Surface page, "Ink tiles". The code is `surface/src/domain/feature/Tiles.res`, with its scenarios in `Tiles.feature`. The croquis is a UML class diagram to write on, with a slider for each value. A finger drags a pen stroke, and the tiles follow at each move. Anna tried the ink and the drag: "It works".

**Next.** The card "The surface API from the croquis" has the two answers (the line between two classes, the drag) and the API.

**Later.**
- The tiles take the place of the cut in `Lift` and `Locate`. A host uses `Lift.held`, `Lift.far`, `Lift.owner`, `Lift.passages` and `Locate.place`: tell its session when they change.
- The ink that is already cut.
- The eraser in a tile.
