# Publish epure and relink the apps

This card joins "Publish", "Relink the apps" and "Move the scaffold to radif's new graph".

## Plan

- [ ] Move the scaffold to radif's new graph
- [ ] Relink unicum
- [ ] Publish `@epure/surface`, then the pen
- [ ] Deploy the sites
- [ ] Archive the old repositories, with Anna's word

## The scaffold

The template of `create-epure` still calls `client.edges` (`site/create/templates/src/service/LiveNotes.res`), which radif removed with the old graph (`a0d4f526`). radif uses `let?`: the template enables `LetUnwrap`. Then `pnpm site:test` passes against radif `0.1.0-beta.24` in the local registry. See the done card "One workspace".

## Known on 2026-12-29

- lea and maia link to `../epure`. unicum takes `@epure/editor` and `@epure/text` from npm, and minidoc from `old-minidoc`.
- `epurejs/epure` exists on GitHub and is private. `CLAUDE.md` says that it is public.
- `epuremethod/editor` and `epuremethod/epuremethod.com` are not archived. `epurejs/vitest` and `epurejs/minidoc` were not found on GitHub.
- The pen is not on npm.
