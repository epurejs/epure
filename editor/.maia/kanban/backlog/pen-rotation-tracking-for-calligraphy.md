---
title: "Pen: rotation tracking for calligraphy"
tags: pen
order: 3
---

Track the rotation of the pen (barrel roll, `PointerEvent.twist`, with the Apple Pencil Pro), so that a nib draws true calligraphy: the width of the line follows the angle between the nib and the direction of the stroke.

- Read `twist` (and `altitudeAngle` / `azimuthAngle`) on each point.
- Keep the angle in the stroke and in the pen file.
- A calligraphy brush draws with it.
