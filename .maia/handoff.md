# Handoff — epure, 2026-12-06

From the lapa session. The working docs are now `docs/` here. Read `CLAUDE.md`, then `docs/index.md`, `docs/intention.md` and `docs/tasks.md`.

## Done

- Repository decisions (`docs/repo.md`): editor and epuremethod.com join. Apps and build tools stay apart. GitHub orgs: `epurejs`, `tiliajs`, `radifdb` only. vitest and minidoc: own repositories in `epurejs`. minidoc keeps the `@minidoc` scope, with its own npm org.
- Tasks 03 to 05 are done. `~/git/epure` holds `editor/` (127 commits) and `site/` (45), with history. Tags carry the folder as prefix (`editor-before-epure`…).
- `@radif/editor` (editor's `packages/radif`) stayed out. It goes to radif later.
- Each old repository is frozen: open work committed, tag `before-epure`. The old repositories are still on disk. Nothing is pushed.
- vitest moved to `~/git/vitest`. unicum's link to it changed (not committed in unicum).
- The notes that were in `~/git/epure` are in `~/git/anna/epure-notes/`.
- One pnpm 11.18 workspace, commit `39e2cf1`. 7 suites pass. The working docs moved from lapa, commit `6ad9c11`.

## Open

- Task 06: `pnpm test` passes (7 suites). `pnpm site:test` runs `create-epure` and `@epure/dev` against radif's local registry (`~/git/radif/bin/registry.sh`, port 4873). The local registry now holds radif `beta.24` (versions bumped in `~/git/radif`, not committed). The scaffold template is not yet on radif's new graph: `LetUnwrap` and `client.edges`. Task 06 is done. Task 19 moves the scaffold later.
- `site:dev-publish` builds `@radif/editor` from `../editor`, which no longer holds it.
- Proposed, not answered: `@epure/surface` under the pen.
- No GitHub repository yet for `epurejs/epure`.

## Next

Task 09: `@epure/surface` holds the plane, extracted from the pen (`editor/packages/pen`). Nothing changes for the person who draws.
