`~/git/epure` is the creative home: one pnpm workspace. `editor/` and `site/` joined with their history. Each folder keeps its own `AGENTS.md`.

`docs/` holds the working docs. Read `docs/index.md`, `docs/intention.md` and `docs/tasks.md` first. A task is one file in `docs/tasks/`, with `status: next | started | done`; the number in its name gives its order.

What is not in the docs is lost. Write each choice into the page or task it belongs to. Keep the text short.

`pnpm docs:dev` serves the docs with the editor. A one-off check is `pnpm docs:build`.
