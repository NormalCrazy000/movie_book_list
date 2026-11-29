# 0003. No open-source licence: all rights reserved

- Status: accepted
- Date: 2026-11-29

> **English** · [Italiano](0003-project-licence.it.md)

## Context

The repository is private (ADR 0002) and the app is for personal use. Without a
licence file the code is "all rights reserved" by default. The licence also decides
which dependency licences are acceptable (Phase 4).

## Options considered

1. **No `LICENSE` file, "all rights reserved"** stated in the README / nobody may reuse
   the code, which is fine for a private personal project.
2. **MIT** / allows reuse, useful only if the repo goes public.
3. **GPL-3.0** / copyleft, as above.

## Decision

Option 1, until the owner decides to publish the code. Dependencies must have
permissive licences (MIT, BSD, Apache-2.0, Zlib…), the exact list is agreed in Phase 4,
so that any licence can still be chosen later.

## Consequences

- Nothing to add to the repo apart from a line in the README.
- Revisit if: the repository becomes public (ADR 0002).
