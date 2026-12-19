---
title: Nested lists and a heading of level four
tags: anna, editor
order: 5
---

**Built (2026-12-15).** The editor edits nested lists and tasks in place, and it knows `####` titles. The decisions are in `editor/SESSION.md` of commit `522ed91`, and the rules on the Operations page, "Nested items".

**Settled by Anna (2026-12-15).** h4 has no key. The display keeps Cmd+Alt+4.

**Fixed on the way.** An item or a title that became a paragraph lost its blank line in the file. The file then read it as text of its neighbour.

**For a host.** Each step of a list draws as a list of its own, with `data-depth`. The host's CSS indents it: maia needs these rules.

**Later.** A drag of an item takes the items under it along.
