---
title: The tiles in the pen file
order: 6
---

**Problem.** The pen file keeps the ink where it is, but not its tiles. After a load, the ink is free and follows no item. The parts of a cut line also lose their shared depth: a pale line then shows a small dark dot at each cut.

**Change.** The file keeps the tiles, the hold of each stroke and its rank, in a tagged part. A reader that does not know it draws the ink at its last place.
