---
title: One workspace
order: 12
---

One root `package.json`, one `pnpm-workspace.yaml` (pnpm 11.18), one lockfile. Links between packages become `workspace:*`. Every test passes.

Done: the root scripts take the place of the project roots (`editor:dev`, `site:dev-publish`…). pnpm 11 asks for `allowBuilds`: esbuild yes, fsevents no. Paths to `maia`, `radif` and `old-minidoc` get one more `../`.

`create-epure` and `@epure/dev` install `@radif/*` betas: they need radif's local registry (`bin/registry.sh` in radif, port 4873). pnpm 11 reads `pnpm_config_registry`, not `npm_config_registry`.

With the registry, `create-epure` passes (23 tests). `@epure/dev` fails 6 of 24, as before the move: its open work asks for the routes under `/_/`, and the registry holds radif `0.1.0-beta.23`, which is older. A new radif beta must go to the local registry.

2026-12-06: `site:dev-publish --no-editor` published radif `0.1.0-beta.24` to the local registry, then stopped: `create-epure` fails 4 of 23 with it. radif now uses `let?`, and the template does not enable `LetUnwrap`. With it, the template still calls `client.edges`, which radif removed with the old graph (`a0d4f526`). The site's open work had started this move; "Move the scaffold to radif's new graph" finishes it.

`pnpm test` leaves out `create-epure` and `@epure/dev`. `pnpm site:test` runs them against the local registry, and stops when the registry does not answer.

Open: `site:dev-publish` builds `@radif/editor` from `../editor`, which no longer holds it.
