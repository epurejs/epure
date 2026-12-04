# Compact spaces

A **topology** on a set $X$ is a family $\tau$ of subsets of $X$, called
_open sets_. It holds $\emptyset$ and $X$, every union of open sets, and
every finite intersection of them. A set is _closed_ when its complement is
open. The closure of a set is the smallest closed set that holds it:

$$
\overline{A} = \bigcap \{\, F \supseteq A : F \text{ closed in } X \,\}
$$

A map $f : X \to Y$ is continuous when the preimage of every open set is
open. On ℝ, this is the old rule: for every ε > 0 there is a δ > 0 such that
|x − y| < δ gives |f(x) − f(y)| < ε.

::: definition
A space $X$ is **compact** when every open cover of $X$ has a finite
subcover.
:::

::: theorem
A closed subset of a compact space is compact.
:::

The proof adds the open set $X \setminus F$ to an open cover of the closed
set $F$.[^cover]

[^cover]: The sets of the cover with $X \setminus F$ cover $X$. A finite part of them covers $X$, and so covers $F$.

| Space | Compact | Connected |
| --- | :-: | :-: |
| $[0, 1]$ | yes | yes |
| ℝ | no | yes |
| ℚ ∩ [0, 1] | no | no |
| the Cantor set | yes | no |

## Exercises

- [x] Show that every metric space is Hausdorff.
- [ ] Show that the image of a compact space under a continuous map is compact.
- [ ] Find an open cover of $(0, 1)$ with no finite subcover.
