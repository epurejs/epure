# Brief: build the finger features in the pen

Repo: `/Users/anna/git/epure` (pnpm workspace, public). Package: `pen/` (ReScript 12, React, tilia). Read `/Users/anna/git/epure/CLAUDE.md` and the folder's conventions first.

Spec, the authority: `/Users/anna/git/epure/finger/.maia/kanban/wip/move-the-finger-croquis-into-the-pen.md` ("Settled by Anna" overrides "Details"). The scenarios are already written in `pen/src/design/*.feature` (uncommitted). Your job for your group: bind those scenarios in the `*Steps.res` beside each feature (or a new one, e.g. `PhoneSteps.res`), and change the pen's code (`pen/src/domain`, `pen/src/view`, `pen/src/playground` if needed) until they pass. The croquis `finger/src/*.js` is a reference for numbers and rules only: port ideas and small pure functions into ReScript; never copy its Canvas 2D drawing, undo, pinch or eraser code — the pen and `@epure/surface` already do those.

Rules:
- Do not change the meaning of a scenario. If a step's wording must change to fit existing steps, keep the meaning and say so in your report.
- Keep every scenario that passed before passing. Scenarios of the other groups may stay red: they are not bound yet.
- Run `cd /Users/anna/git/epure/pen && npx rescript && npx vitest run src/design/<File>.feature` for the files you touch, and at the end the whole `npx vitest run` and report the count of failures and which features they belong to (only unbound scenarios of other groups may fail).
- Do not run `rescript format`: it reflows whole files and hides the real change. Keep the style of the lines around by hand.
- Comments and docs in the code: short, plain, the style of the files around.
- Do not commit, do not push. Do not touch `finger/`, `lea`, or files outside `pen/` unless the group says so.
- Another session may commit to the pen. Before you start, run `git -C /Users/anna/git/epure status --short pen` and do not revert changes you did not make.

Report (under 25 lines): what you changed (files, functions), scenarios bound and passing per file, any scenario wording you changed, any rule you could not make pass and why, and the full-suite failure count.
