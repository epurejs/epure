---
title: Repository
description: Which projects join ~/git/epure.
---
# Repository

::: proposed
**Libraries and sites join. Apps stay apart.**
An app has its own data, its own remote and much open work. It links the
packages with `file:../epure/…`.
:::

Home on github is not 'epuremethod' but `epurejs` from now on. I reserved the org.

::: settled
**Three GitHub orgs** 2026-12-06
`epurejs`, `tiliajs` and `radifdb`. No other org.
:::

::: settled
**epuremethod.com rests** 2027-01-01
Nothing is published there, and the site stays as it is. The tools get their home under `epurejs`. Later, one page replaces the site: how Anna works today, with real examples from the maia cards. Refused: an update of the old text, which explains a way of work that Anna left.
:::

::: grid Projects
"name   holds    place"
"name   remote   commits"
/ 11rem 1fr 9rem

{name, label Project}
{holds, label Holds}
{place, label Proposed}
{remote, label Remote, secondary}
{commits, label History, secondary}
{joins, color green}
{apart, color grey}

editor
  holds `@epure/text`, `@epure/editor`, `@epure/pen`, (`@radif/editor` goes into radif)
  place joins
  remote epuremethod/editor
  commits 129, 31 MB
vitest
  holds `@epure/vitest`
  place apart
  remote epurejs/vitest
minidoc
  holds `@minidoc/cli`, `@minidoc/blocks`, `@minidoc/live`
  place apart
  remote epurejs/minidoc
  commits 104, 22 MB
epuremethod.com
  holds the method's site
  place joins
  remote epuremethod/epuremethod.com
  commits 44, 12 MB
lea
  holds app
  place apart
  remote gaspard/lea
  commits 51, 21 MB
unicum
  holds app
  place apart
  remote midasum/unicum
  commits 8, 8.5 MB
maia
  holds app
  place apart
  remote gaspard/maia
  commits 34, 8.8 MB
tilia
  holds public library, its own name
  place apart
  remote tiliajs/tilia
  commits 340, 26 MB
:::

::: settled
**Build tools stay apart** 2026-12-06
`epurejs/epure` is the creative surface. vitest and minidoc are build
tools: each is its own repository in the `epurejs` org, out of the
monorepo. minidoc keeps the `@minidoc` scope. It is the documentation
tool, and about 30 projects depend on it: a rename costs too much.
On npm, `minidoc` is an org of its own. Before the first publication, make sure the scope is ours.
:::
