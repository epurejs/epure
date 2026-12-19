---
title: Ink covers around the pages of a PDF
tags: pen, anna
order: 1
---

**Status.** Built and committed on 2026-12-16 (`7f1d631`). lea is built with it. The rules are in `pen/src/design/Painting.feature`, and on the Pen page, "Backdrop".

**To check by Anna.** On the iPad, in a PDF of lea: white and light ink beside the pages, and a stroke that crosses the edge of a page.

**Problem.** In lea, the ground around the pages is beige (`#e9e6df`). The glaze multiplied there too, so white and light ink took the beige.

**Intention.** With the glaze, the ink multiplies on the pages and covers around them. No new setting, and the pen file does not change.

**Settled by Anna (2026-12-16).** The place decides the blend, not the stroke. Not chosen: a "cover" option in the wells. It needs the ink drawn twice and one more texture, and the file must keep the option.

**Limits.**
- A stroke that crosses the edge of a page can change color there.
- On a tinted page or over print, white ink still does not show.
- Over HTML with no backdrop, the CSS glaze still multiplies everywhere: the pen does not know where the pages are.

**Technical decisions.**
- The pages are the `ground` and the `tiles` of the backdrop, or the pad's own pages (`Pad.pagesIn`).
- The ink is drawn once into its layer. The painter marks the pages in the stencil, then lays the layer twice: with the glaze in the pages, with the normal blend outside.
- Each sample of a pixel takes one blend, so the edge of a page has no seam.
- The snapshot and the eyedropper use the same code.

**Found.** On the software GPU of a headless Chromium (SwiftShader), the glaze over a backdrop draws the ground in place of the ink. It did so before this change. On Metal it is right: test the pixels with `--use-angle=metal`.
