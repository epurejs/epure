---
title: Join
order: 11
---

`git init` in `~/git/epure`. Rewrite a fresh clone of each project with `git filter-repo --to-subdirectory-filter <folder>`, its tags prefixed with the folder. Merge each with `--allow-unrelated-histories`.

| Project | Folder | Branch |
| --- | --- | --- |
| editor | `editor/` | `main`, without `packages/radif` |
| epuremethod.com | `site/` | `main` |

`@radif/editor` stays out: its history stays in the editor repository, and it goes to radif later.

Check: each folder has the commit count of its project, and `git log --follow` finds the history of a file.
