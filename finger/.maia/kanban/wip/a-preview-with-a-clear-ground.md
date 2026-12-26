# A preview with a clear ground

**Intention.** A drawing in a chat or a list takes the color that is behind it, not the color of its paper.

## Plan

- [x] Put `alpha` in the format of the preview: `Webp({quality, alpha})` and `Png({alpha})`
- [x] Leave the desk color out of a clear preview
- [x] Write the WebP with `@jsquash/webp`, since Safari writes no WebP
- [x] Use it in the chat; the save button of the playground keeps the JPEG
- [x] Check the previews of two samples in Chrome, over a green ground
- [ ] Anna checks the chat on the iPhone and the iPad

## Decisions

- **The alpha is an option of the host** (Anna, 2026-12-26). The default stays the JPEG at quality 80, which takes the color around the drawing.
- **The chat uses WebP with alpha at quality 80** (Anna, 2026-12-26). Refused: PNG, 456 and 675 KiB on the two samples.
- **The desk color does not come, the pages and a PDF do.** The pad of the chat has a desk color: with it, nothing was clear.

## Sizes, 780 pixels wide

| Sample | JPEG | WebP with alpha | PNG with alpha |
|---|---|---|---|
| 1 | 98 KiB | 137 KiB | 456 KiB |
| 3 | 63 KiB | 144 KiB | 675 KiB |

## Limits

- Ink from the dark theme is light: on a white chat, it is hard to see.
- A host with no codec in `~lossy` gets a PNG in Safari.
