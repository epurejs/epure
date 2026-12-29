# The paint and a preview in the pen file

**Intention.** A `.pen` file gives back the whole drawing: the strokes, the paint tiles and the pictures of the soaked ink. It also starts with a small picture, which a chat or a list of files shows without reading the drawing.

The format is in the Storage section of `editor/docs/content/pages/PEN.md`. The scenarios are in `File.feature`, `Frame.feature` and `Chat.feature`, in `pen/src/design/`.

## Plan

The two steps are now in the card "Try the pen and the croquis on the iPad".

- [-] Anna checks the previews and the drawings on the iPhone and the iPad
- [-] Anna chooses the samples to keep in git: the repository is public, so `pen/samples/` stays out until then

## Decisions

- **The format number is 3** (Anna, 2026-12-25). The pen still reads number 2. An older pen refuses number 3, so it cannot save the drawing again without its paint. Refused: number 2.
- **The paint is saved with a loss of 1, then as WebP with no loss,** by default (Anna, 2026-12-25). Refused: WebP quality 95, the same size with blurred edges and more damage at each save; deflate with no library, 5.7 MiB against 3.6; no loss, 7.7 MiB.
- **The preview is a JPEG at quality 80, 780 pixels wide,** by default (Anna, 2026-12-24). Refused: PNG at 780, larger on paint; JPEG at 390.
- **A clear ground is an option of the host** (Anna, 2026-12-26): `alpha` in the format of the look, for a WebP or a PNG. The desk color does not come; the pages and a PDF keep theirs. The chat uses WebP with alpha at quality 80, which `@jsquash/webp` writes, since Safari writes no WebP.
- **The frame of the preview is "Close" by default, for now** (Anna, 2026-12-25). The option `frame` and the chat set another. The full screen starts in the same frame.
- **The codec is in the pen,** used with no option, and `@jsquash/webp` is a normal dependency (Anna, 2026-12-26). `~webp=None` saves with deflate. So each host can open each file. Refused: an optional peer dependency, since a host without it cannot open the paint of another host.
- **The pen shows the preview of a file** (Anna, 2026-12-26): `<Pen.Preview bytes alt />` draws an `<img>`, and `Pen.File.urlOf` gives its address with no React. The browser reads the picture, so a host needs no codec for it.
- **The chat is the playground of the pen** (Anna, 2026-12-24): it replaces the phone page. It also keeps each drawing as a raw sample with no loss, so an error of the format cannot hide in it.
- **The chat never reloads by itself** (Anna, 2026-12-24): a reload erased the drawing. Its button "reload" takes the new code.

## To go on

- `pen/storage/pens.mjs` makes the pen files of the samples again, and checks that no byte moved by more than 1. `measure.mjs` and `previews.mjs`, beside it, make the measures of `pen/storage.html` again.
- The saves and the opens are not checked or timed on the iPad and the iPhone. On the Mac, a first save takes 0.5 to 2.9 s and an open 40 to 160 ms.
- "The tiles in the pen file" (in Next) is another card: the tiles that hold a stroke to its text.
