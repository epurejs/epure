---
title: "Surface: extract the plane from the pen"
tags: surface, pen
order: 2
---

Make `@epure/surface` in `packages/surface`. The pen depends on it. Nothing changes for the person who draws.

- The surface holds the plane: the camera, the zoom, the tiles, the backdrop, the GPU, the frame loop and the snapshot.
- The pen keeps the ink: the brushes, the tray, the gestures and the pen file.
- The surface knows nothing of its content.
- Fixture: the pen's scenarios stay green. New scenarios name the surface's own API.
