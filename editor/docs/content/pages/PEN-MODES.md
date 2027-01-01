# Mixing modes

A mixing mode says what the paint does with the color under it. The mix button of the tray shows the sign of the mode: a tap, a hold or a drag opens all of them.

Each picture has the same bands: yellow, red, green, blue and black. Over them go three lines in the mode: pink, blue and orange. At the left, gouache. At the right, vector lines. On bare paper, a paint keeps its own color in each mode.

<style>
.prose .mode { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 0.4rem 1.6rem; align-items: start; margin: 0 0 2.4rem; }
.prose .mode img { display: block; width: 100%; height: auto; border: 1px solid var(--grey-light); }
.prose .mode h3 { margin: 0 0 0.5rem; }
.prose .mode h3 i { display: inline-block; min-width: 1.5em; font: 500 1.4em/1 "Times New Roman", Times, serif; }
.prose .mode p { margin: 0 0 0.6rem; }
@media (max-width: 60rem) { .prose .mode { grid-template-columns: minmax(0, 1fr); } }
</style>

## The common modes

They lie the closest to the button.

<div class="mode">
<img src="./screens/modes/flat.jpg" width="1120" height="560" alt="Three lines in the mode Flat over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="flat"><i>≡</i>Flat</h3>
<p>Two paints do not add up: the larger opacity stays. The same color on itself changes nothing, as with inks for illustration.</p>
<p><b>Look:</b> Here the lines are at 50%. The red line vanishes in the red band.</p>
<p><b>Use:</b> Large even areas at a low opacity, with no mark where two strokes meet.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/over.jpg" width="1120" height="560" alt="Three lines in the mode Over over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="over"><i>=</i>Over</h3>
<p>The paint covers what is under it, by its opacity. Two layers cover more than one.</p>
<p><b>Look:</b> The same lines at 50%: each crossing is darker than its two lines.</p>
<p><b>Use:</b> The mode to start with. It covers at 100% and glazes under it.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/multiply.jpg" width="1120" height="560" alt="Three lines in the mode Multiply over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="multiply"><i>×</i>Multiply</h3>
<p>Each paint takes away some of the light, as two sheets of colored glass. The result is always darker.</p>
<p><b>Look:</b> Blue on yellow gives a dark green, and anything on black stays black.</p>
<p><b>Use:</b> Shadows and glazes. In gouache the brush takes up the dark paint and carries it along, so the line ends dirty.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/add.jpg" width="1120" height="560" alt="Three lines in the mode Add over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="add"><i>+</i>Add</h3>
<p>The lights add up, as two lamps on one wall. The result is always lighter.</p>
<p><b>Look:</b> Each crossing is lighter than its two lines.</p>
<p><b>Use:</b> Glow and sparks, on a dark color.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/darken.jpg" width="1120" height="560" alt="Three lines in the mode Darken over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="darken"><i>∧</i>Darken</h3>
<p>For the red, the green and the blue of the light, the lower value stays.</p>
<p><b>Look:</b> Orange keeps its color on yellow, and black stays black.</p>
<p><b>Use:</b> A line under a drawing that is darker than it.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/lighten.jpg" width="1120" height="560" alt="Three lines in the mode Lighten over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="lighten"><i>∨</i>Lighten</h3>
<p>For the red, the green and the blue of the light, the higher value stays.</p>
<p><b>Look:</b> The lines pass over the black band as if it was not there.</p>
<p><b>Use:</b> Light lines over a dark ink, with less glare than with add.</p>
</div>
</div>


## The strange modes

<div class="mode">
<img src="./screens/modes/difference.jpg" width="1120" height="560" alt="Three lines in the mode Difference over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="difference"><i>Δ</i>Difference</h3>
<p>The result is the distance between the two colors. Two equal colors give black.</p>
<p><b>Look:</b> Pink on red gives a deep blue, since only their blue differs.</p>
<p><b>Use:</b> Neon on dark colors, a negative on light ones.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/hue.jpg" width="1120" height="560" alt="Three lines in the mode Hue over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="hue"><i>∠</i>Hue</h3>
<p>The paint gives only its hue. What is under it keeps its light.</p>
<p><b>Look:</b> The black band stays dark, and the yellow one stays light.</p>
<p><b>Use:</b> A new color for a finished drawing, with its shadows kept.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/subtract.jpg" width="1120" height="560" alt="Three lines in the mode Subtract over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="subtract"><i>−</i>Subtract</h3>
<p>The paint takes its light away from what is under it.</p>
<p><b>Look:</b> Most crossings go to black or to a strong red.</p>
<p><b>Use:</b> Hard, burnt shadows.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/pigment.jpg" width="1120" height="560" alt="Three lines in the mode Pigment over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="pigment"><i>λ</i>Pigment</h3>
<p>The paints mix as powders do, by what each absorbs (Kubelka and Munk).</p>
<p><b>Look:</b> Blue on yellow gives green, not grey.</p>
<p><b>Use:</b> Mixes as on a real palette.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/grain.jpg" width="1120" height="560" alt="Three lines in the mode Grain over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="grain"><i>∷</i>Grain</h3>
<p>The paint settles in grains, as a heavy pigment in the hollows of a paper. The colors mix as with over.</p>
<p><b>Look:</b> The bands show between the grains.</p>
<p><b>Use:</b> Texture, sand, stone and skies.</p>
</div>
</div>


## The modes of chemistry, light and the eye

Eight modes that give colors a person would not choose. They come from paint chemistry, optics, photography, color theory and computers.

<div class="mode">
<img src="./screens/modes/litmus.jpg" width="1120" height="560" alt="Three lines in the mode Litmus over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="litmus"><i>⇌</i>Litmus</h3>
<p>From chemistry. A warm paint is an acid and a cool one a base. Each turns the hue under it its own way, as litmus does, and the light stays. A strong color turns it more.</p>
<p><b>Look:</b> Pink turns yellow to a sea green, and blue turns it to pink.</p>
<p><b>Use:</b> Two paints that send one drawing to two opposite palettes.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/fluorescent.jpg" width="1120" height="560" alt="Three lines in the mode Fluorescent over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="fluorescent"><i>∗</i>Fluorescent</h3>
<p>From chemistry. The paint takes the blue light under it, and some of the green, and gives it back as its own color, as a highlighter does.</p>
<p><b>Look:</b> Orange goes bright on yellow. Black has no light to give, so it stays dark.</p>
<p><b>Use:</b> Warm light from a pale or a blue ground.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/film.jpg" width="1120" height="560" alt="Three lines in the mode Oil film over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="film"><i>∿</i>Oil film</h3>
<p>From optics. The light of the two colors is the thickness of a film of oil. At each thickness, some waves of light vanish, and the others give the color.</p>
<p><b>Look:</b> A small change of light gives another color: blue on red, green on yellow.</p>
<p><b>Use:</b> Soap, petrol and beetles. Try it on a gradient.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/opponent.jpg" width="1120" height="560" alt="Three lines in the mode Opponent over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="opponent"><i>⊥</i>Opponent</h3>
<p>From Hering: the eye sees a color as red against green, and as yellow against blue. The paint gives only the first of these. The light and the yellow or blue under it stay.</p>
<p><b>Look:</b> Pink makes each band redder, and blue makes each greener.</p>
<p><b>Use:</b> To warm or to cool a drawing, and keep its light.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/permute.jpg" width="1120" height="560" alt="Three lines in the mode Permute over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="permute"><i>σ</i>Permute</h3>
<p>The paint puts the red, the green and the blue under it in other places. Each channel of the paint says which other channel goes there.</p>
<p><b>Look:</b> Yellow becomes blue under pink. Black stays black, since a grey has three equal channels.</p>
<p><b>Use:</b> A new palette from the same drawing, with no change in its greys.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/solar.jpg" width="1120" height="560" alt="Three lines in the mode Solar over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="solar"><i>∩</i>Solar</h3>
<p>From photography (Sabattier). The lights add up, but past the full light they fold back to the dark.</p>
<p><b>Look:</b> On black the paint keeps its color. On yellow it turns to its near opposite.</p>
<p><b>Use:</b> Prints that look exposed twice.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/contrast.jpg" width="1120" height="560" alt="Three lines in the mode Contrast over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="contrast"><i>≠</i>Contrast</h3>
<p>From Chevreul: a color pushes its neighbor toward its opposite. Here the color under the paint really moves away from the paint.</p>
<p><b>Look:</b> Pink makes yellow go to lime, and blue makes red stronger.</p>
<p><b>Use:</b> Crossings that vibrate.</p>
</div>
</div>

<div class="mode">
<img src="./screens/modes/xor.jpg" width="1120" height="560" alt="Three lines in the mode Exclusive or over five bands, in gouache and as vector lines" loading="lazy">
<div>
<h3 id="xor"><i>⊕</i>Exclusive or</h3>
<p>From computers. Each channel is four bits. A bit that is the same in the two colors goes out, and a bit that differs stays.</p>
<p><b>Look:</b> In gouache, a soft change of the paint gives bands, as the contour lines of a map.</p>
<p><b>Use:</b> Accidents. It is the hardest one to predict.</p>
</div>
</div>

## In a file and in an export

A file keeps the mode of each line, and an older pen shows a mode that it does not know as over. SVG and PDF have multiply, darken, lighten, difference and hue, and SVG has add too. In the other modes, the line covers there.

The rules are in `pen/src/domain/Mix.res`, on the CPU and in GLSL, and `pen/check/mix.mjs` compares the two. `pen/bin/modes.mjs` draws the pictures of this page with the real pen. The choices and what we refused are on the page [Pen](./pen.html).
