---
title: Extract the surface from the pen
order: 8
---

`@epure/surface` holds the plane: camera, zoom, tiles, backdrop, GPU, frame loop, snapshot. The pen keeps the ink. Nothing changes for the person who draws.

**Done (2026-12-06).** 11 modules moved: `Gl`, `Canvas`, `Backdrop`, `Rtree`, `Curve`, `Effect`, `Ribbon`, `Lines`, `Area`, `Pages`, `Freeze`. New: `Shape`, `Pointer`. See `docs/surface.md`, "Moved from the pen".

**Next step.** The surface ink and state, then `Ribbons`, `Painter`, `Export`, `ScribbleView`. Each choice of the note "The pen modules: surface or pen" waits for Anna. At this step, the 11 alias files of the pen go: the pen and lea name `EpureSurface.<Module>` directly.
