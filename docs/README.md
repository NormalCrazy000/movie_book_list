# Documentation

> **English** · [Italiano](README.it.md)

| Document | What it is |
| --- | --- |
| [overview.md](overview.md) | What the app is, the feature map, the glossary |
| [architecture.md](architecture.md) | Requirements, modules and rules, diagrams, conventions, tests, gates |
| [adr/](adr/) | One file per significant decision |
| [dependencies.md](dependencies.md) | Everything downloaded from outside the repo |
| [features/](features/) | One page per feature (added by `feature-workflow`) |
| [operations/configuration.md](operations/configuration.md) | Build-time variables and CI secrets |
| [operations/runbook.md](operations/runbook.md) | Signing key, releases, installing, backup |
| [operations/troubleshooting.md](operations/troubleshooting.md) | Symptom → cause → fix |

There is no `api/` folder yet: the app has no HTTP API. The CSV import/export format
will be documented in `api/csv-format.md` with its feature.

## Reading paths

- New to the project → [overview](overview.md), then [features](features/).
- Developer → [overview](overview.md), [architecture](architecture.md), [ADRs](adr/),
  [AGENTS.md](../AGENTS.md) for the commands.
- Cutting a release or installing → [runbook](operations/runbook.md).

Planned work: [TODO.md](../TODO.md). Release history: [CHANGELOG.md](../CHANGELOG.md).

Every page exists in English (`*.md`, the reference) and Italian (`*.it.md`):
[ADR 0001](adr/0001-documentation-in-english-and-italian.md).
