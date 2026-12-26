---
title: Brushes API fix
order: -2
wip: brushes-api-fix.md
---

With ink, undo is very slow and a pan freezes. The surface gets one single API for all brushes: the fast one, of gouache and the vector pen. Oil, ink and pencil use it, and their layer over the paper goes away. The three layers stay: pencil, other paint, vector. No brush changes its look.
