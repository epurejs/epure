---
title: Prune the old ring's center
order: 1
wip: prune-the-old-ring-s-center.md
---

The new tray left dead code in `pen/src/domain/Tray.res` and its views: the `Choosing`, `Hexagons` and ring `Lining` phases, `centerAround`, `choices`, `optionChoices`, `dropChoices`, and some step helpers. Nothing reaches them since the center of the ring opens the square (pen) or does nothing (finger). Remove them with the tests green.
