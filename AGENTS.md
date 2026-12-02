# AGENTS.md

This file should be a router, not an encyclopedia.

## Local routing

Read these only when the task requires them:

- Read `BUSINESS.md` for product behavior and domain logic.
- `CHANGELOG.md` — release progress (update on releases).
- `README.md` — quickstart, docs map, current product surface.
- `docs/architecture/*` — design truth (agents choose scope; keep schemas/diagrams/relationships up to date).
- `docs/contracts/*` — stable contracts and boundaries.
- `docs/features/*` — accepted feature behavior.
- `docs/ideas/*` — idea triage only.
- `docs/reports/*` — reports/history only when relevant.

## Release execution

When the user explicitly requests a release, start `make release` unchanged,
enter the requested version through the running command's stdin, then run
`make release-push`. Do not pipe the version into the shell command, repeat the
script's checks manually, or monitor unrelated CI.

Before the first tag through a new or materially changed release workflow,
check that the Apple Silicon build produces the archive and checksum, and that
the publisher has the installer and write access to this repository. After
pushing the tag, verify the workflow succeeded and all three assets appear in
the matching GitHub Release.

## Rule priority

1. Application/platform rules and hard safety/security/boundary constraints
2. Current user instruction
3. Project truth docs
4. General best practices
