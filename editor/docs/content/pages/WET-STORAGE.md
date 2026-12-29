# Wet storage

> **Under review: not the format.** The paint in the pen file is built, the rest is not. The format in use is the [Storage](./pen.html#storage) section of the Pen page. A choice made here goes there. Since 2026-12-29, a cell of paint is one pixel of the screen, and a tile has no picture of its ink: the sizes below are of before.

## The proposal: wet tiles

The canvas is near infinite. Ink is vector until Wet. Wet turns the ink into pixels, in tiles under the new ink. Then the person paints, draws more vector ink, and presses Wet again.

- **Pixels act on the selection,** and on a phone, on all the ink (Anna, 2026-12-24). It makes tiles only where there is ink. A stroke that leaves the zone stays whole, as vector: no cut stroke.
- **A tile is 256 by 256 pad units.** It holds the paint cells (one for each pad unit), and the picture of its ink at 3× (an iPhone at zoom 1).
- **The brush makes paint tiles where it goes.** No page edge.
- **A zoom past 3× shows the pixels.** Vector ink drawn after the Wet stays sharp.
- **The GPU holds only the tiles in view.** A tile out of view goes to the CPU as a lossless image, and comes back when the view reaches it. A zoom out shows a smaller level of the tiles, as a map does.

| One tile | GPU | Stored, lossless (WebP) |
|---|---|---|
| Paint cells, 256² in RGBA16F | 512 KiB | 1 to 33 KiB |
| Picture of the ink, 768² in RGBA8 | 2.25 MiB | 1 to 130 KiB |
| **A wet tile with ink** | **2.75 MiB** | **2 to 160 KiB** |

The low values are a sparse sketch, the high ones dense paint. Grain and noise in the paint cost more.

### Memory on a phone

The view on an iPhone touches 15 tiles at most: about 41 MiB on the GPU, at any size of drawing. A zoom out keeps this with the smaller levels. So the GPU does not limit the drawing. The CPU keeps the stored tiles: 1,000 tiles is 2 to 160 MiB.

**The budget.** A line in tiles already wet always soaks. The others soak while the budget has room, from the middle of the screen; the rest stay vector, and a message says how many (Anna, 2026-12-23). The budget is measured on an iPhone first (start: 300 MiB of stored tiles). Without the smaller levels and the eviction, the budget is the GPU's: about 100 tiles, 275 MiB.

### How hard

| Step | Size |
|---|---|
| 1. Wet soaks the tiles of the selection, not one fixed page | small |
| 2. The count and the zone before a Wet | small |
| 3. The brush paints with no page edge | small |
| 4. Tiles out of view leave the GPU, in a worker | medium |
| 5. The smaller levels for a zoom out | medium |
| 6. The tiles in the pen file, one tagged part each | medium |

Steps 1 to 3 give the dream on a page of a few screens. Steps 4 and 5 make it near infinite.

## In the file

Built: the [Paint](./pen.html#paint) and [Preview](./pen.html#preview) sections of the Pen page describe it.

## Sharpness

The test is a screenshot of a drawing at 3×, not a page of the pen. Shown at zoom 3.

<figure class="shot"><img src="./screens/wet-ink-3x.png" width="300" alt="Handwriting and small text, sharp"><figcaption>Ink, picture at 3×: sharp.</figcaption></figure>

<figure class="shot"><img src="./screens/wet-ink-cells.png" width="300" alt="The same ink, soft"><figcaption>Ink, cells at one pad unit: soft. So the ink needs the picture at 3×.</figcaption></figure>

<figure class="shot"><img src="./screens/wet-paint-3x.png" width="300" alt="Paint at 3×"><figcaption>Paint, picture at 3×.</figcaption></figure>

<figure class="shot"><img src="./screens/wet-paint-cells.png" width="300" alt="The same paint, the same look"><figcaption>Paint, cells at one pad unit: the same. So paint needs no more cells.</figcaption></figure>

## Refused

- **AVIF or WebP with loss** (Anna, 2026-12-23): high quality only. The file rounds each byte by 1 of 255 at most (Anna, 2026-12-25).
- **Cells at 3 for each pad unit:** 9 times the memory, and no gain on paint.
- **Replay of the brush on open:** a change of the rules changes an old drawing.
- **Set aside: the soaked strokes kept as vectors,** with a mask of the touched cells. Sharp at every zoom and smaller, but the pixels are no longer the truth of the drawing.
