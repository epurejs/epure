# Finish the surface package

This card takes the place of "Extract the surface from the pen".

## Plan

- [ ] Anna answers the choices of "The pen modules: surface or pen"
- [ ] The surface ink and state
- [ ] `Ribbons`, `Painter`, `Export` and `ScribbleView`
- [ ] The 11 alias files of the pen go, and lea names `EpureSurface.<Module>`

## The text of the old card

`@epure/surface` holds the plane: camera, zoom, tiles, backdrop, GPU, frame loop, snapshot. The pen keeps the ink. Nothing changes for the person who draws.

**Done (2026-12-06).** 11 modules moved: `Gl`, `Canvas`, `Backdrop`, `Rtree`, `Curve`, `Effect`, `Ribbon`, `Lines`, `Area`, `Pages`, `Freeze`. New: `Shape`, `Pointer`. See `docs/surface.md`, "Moved from the pen".

**Next step.** The surface ink and state, then `Ribbons`, `Painter`, `Export`, `ScribbleView`. Each choice of the note "The pen modules: surface or pen" waits for Anna. At this step, the 11 alias files of the pen go: the pen and lea name `EpureSurface.<Module>` directly.
