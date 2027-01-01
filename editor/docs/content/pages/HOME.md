# editor

A block editor over sections of markdown, and an ink surface for the iPad.
Both are written for a course on topology, and tested against it.

<div class="doors">
<a class="door" href="./try-editor.html"><span class="door__name">Try the editor</span><span class="door__note">A markdown text on the whole page, with formulas, callouts and tables. This browser keeps it.</span></a>
<a class="door" href="./pen-demo/play.html"><span class="door__name">Try the pen</span><span class="door__note">The pen on the whole page, with A4 pages and a tray of colors. This browser keeps the drawing.</span></a>
</div>

## The editor

<div class="shots">
<figure class="shot"><img src="./screens/math.png" width="744" alt="A paragraph with inline formulas, and a formula on its own line" loading="lazy"><figcaption>A formula is an atom: inline between dollars, or on its own line.</figcaption></figure>
<figure class="shot"><img src="./screens/letters.png" width="768" alt="A sentence with ε, δ and ℝ" loading="lazy"><figcaption>Greek and double-struck letters are plain text.</figcaption></figure>
<figure class="shot"><img src="./screens/callouts.png" width="768" alt="A definition and a theorem, each in a frame with its kind in red" loading="lazy"><figcaption>A definition and a theorem are callouts.</figcaption></figure>
<figure class="shot"><img src="./screens/table.png" width="362" alt="A table of spaces, compact or connected" loading="lazy"><figcaption>A table is a header and one block for each row.</figcaption></figure>
<figure class="shot"><img src="./screens/footnote.png" width="768" alt="A footnote number in the text, and its definition" loading="lazy"><figcaption>A footnote shows its number in the text.</figcaption></figure>
<figure class="shot"><img src="./screens/tasks.png" width="768" alt="A list of exercises, one of them done" loading="lazy"><figcaption>A task ticks in place.</figcaption></figure>
<figure class="shot"><img src="./screens/operations.png" width="632" alt="A card of the Operations page: the document before, the act, and the document after" loading="lazy"><figcaption>Each edit is a card, drawn from the test that runs it.</figcaption></figure>
</div>

## The pen

Draw with it at [pen.midasum.com](https://pen.midasum.com). Your drawings stay on your device. The
[Pen page](./pen.html) explains how it works.

<div class="shots">
<figure class="shot"><img src="./screens/pen-pages.png" width="700" alt="An open set in black, and a ball in red around a point, on an A4 page" loading="lazy"><figcaption>The pen writes on A4 pages, one under the other.</figcaption></figure>
<figure class="shot"><img src="./screens/pen-tray.png" width="742" alt="The tray of wells beside the ink" loading="lazy"><figcaption>A tray of wells holds the colors and the brushes.</figcaption></figure>
<figure class="shot"><img src="./screens/pen-written.png" width="600" alt="A statement on compactness written in ink" loading="lazy"><figcaption>A markdown text with formulas becomes strokes.</figcaption></figure>
</div>

## Read on

The **Guide** is for a person who uses the packages: how to install them, the
markdown they read and write, and their API. The **Design** is the project's
own record: the method, the contract of every edit, the model, and the
prototypes of the pen.
