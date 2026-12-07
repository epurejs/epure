`~/git/epure` is the creative home: one pnpm workspace. The editor project and `site/` joined with their history. This repository is public. The packages `text/`, `editor/`, `pen/` and `surface/` stand at the root; `editor/docs/` is the site of the editor, the text and the pen. Each folder keeps its own `AGENTS.md`.

`docs/` holds the working docs. Read `docs/index.md` and `docs/intention.md` first. The tasks are cards on the maia kanban, not in the docs.

What is not in the docs is lost. Write each choice into the page or the card it belongs to. Keep the text short.

`pnpm docs:dev` serves the docs with the editor. A one-off check is `pnpm docs:build`.
