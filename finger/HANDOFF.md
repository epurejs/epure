# Handoff: the finger croquis

Asked by Anna on 2026-12-20. A sheet to draw with a finger on a phone, for a chat app. Card: `.maia/kanban/next/a-croquis-to-draw-with-the-finger-in-a-chat.md`. WIP page: `.maia/kanban/wip/a-croquis-to-draw-with-the-finger-in-a-chat.md`. Wireframes: `docs/finger/wireframes.svg`.

## Done

- `src/mix.js`: Oklab mix of two paints (straight lightness, hue the short way, chroma mean).
- `src/width.js`: width from the pressure, else from the speed (slow is wide). A touch with pressure 0 or 0.5 counts as no pressure.
- `src/sheet.js`: canvas, pointer events, undo, eraser, image as PNG.
- `src/board.js`: tubes drop blobs. A drag of a blob onto another mixes them at 50%. A tap takes the color.
- `src/main.js`, `index.html`, `src/style.css`: chat, draw button, sheet, mix sheet.
- `test/mix.test.js`: 9 tests pass.

## Not done

- The page was never opened in a browser or on a phone. Check first: the pointer events, the speed width, the sheet at 430 px and below.
- Mix is a plain 50% drop. The pen has the real Mix (ring, amount by distance) in `pen/src`, in ReScript. Anna has not decided whether the croquis reuses it.
- No `.feature` fixtures: plain vitest for now.
- `pnpm install` fails on this machine (`~/git/minidoc` is missing), so `finger/` has no `node_modules`. Tests ran with `../pen/node_modules/.bin/vitest run` and a temporary symlink, now removed.
- Nothing is committed. `pnpm-workspace.yaml` lists `finger`.

## Run

`pnpm --filter @epure/finger dev` on port 5220. Ask Anna to start it in its cell.

## Settled by Anna

- Without pressure, the width follows the speed. Refused: a fixed width.
