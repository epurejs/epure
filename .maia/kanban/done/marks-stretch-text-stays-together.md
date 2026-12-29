---
title: Marks stretch, text stays together
tags: anna
order: -11
wip: marks-stretch-text-stays-together.md
---

**Problem.** A line that starts on a follow tile and goes out was half cut and half fixed. After a new layout, its parts came apart. A word written across the edge of a follow tile is cut.

**Anna's rules (2026-12-07).**
- The host gives only its boxes. The follow tiles of a row touch.
- One movement of the hand has one mode: text that moves, or a mark that is cut and stretches.
- A mark goes with the items of one row: all above or all below.
- The content flows from left to right, then down.
- Where tiles meet, high density means: group the ink, and connect it to the best candidate.

**Built and committed (2026-12-07).** Steps 1 and 2: the follow tiles touch, and one pen stroke has one mode. The rules are on the Surface page, "Ink tiles".

**Next: step 3, the group and its density.** A word inside a box, or across the edge of a follow tile, is still cut letter by letter.

**Measured.** 180 strokes of `pen/cases`: 174 are in a group of 3 or more at one and a half letters, 162 at one letter, 141 at a half. The density of one stroke does not decide. Real marks are not measured.
