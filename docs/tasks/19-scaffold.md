---
title: Move the scaffold to radif's new graph
status: next
---
The template of `create-epure` still calls `client.edges`, which radif removed with the old graph (`a0d4f526`). radif uses `let?`: the template enables `LetUnwrap`. Then `pnpm site:test` passes against radif `0.1.0-beta.24` in the local registry. See [One workspace](#workspace).
