# Documentazione

> [English](README.md) · **Italiano**

| Documento | Cos'è |
| --- | --- |
| [overview.it.md](overview.it.md) | Cos'è l'app, la mappa delle feature, il glossario |
| [architecture.it.md](architecture.it.md) | Requisiti, moduli e regole, diagrammi, convenzioni, test, controlli |
| [adr/](adr/) | Un file per ogni decisione significativa |
| [dependencies.it.md](dependencies.it.md) | Tutto ciò che si scarica da fuori del repo |
| [features/](features/) | Una pagina per feature (aggiunte da `feature-workflow`) |
| [operations/configuration.it.md](operations/configuration.it.md) | Variabili di build e segreti della CI |
| [operations/runbook.it.md](operations/runbook.it.md) | Chiave di firma, release, installazione, backup |
| [operations/troubleshooting.it.md](operations/troubleshooting.it.md) | Sintomo → causa → soluzione |

Non c'è ancora la cartella `api/`: l'app non ha API HTTP. Il formato CSV di
import/export sarà documentato in `api/csv-format.md` insieme alla sua feature.

## Percorsi di lettura

- Nuovo nel progetto → [overview](overview.it.md), poi [features](features/).
- Sviluppatore → [overview](overview.it.md), [architettura](architecture.it.md),
  [ADR](adr/), [AGENTS.md](../AGENTS.md) per i comandi.
- Fare una release o installare → [runbook](operations/runbook.it.md).

Lavoro previsto: [TODO.it.md](../TODO.it.md). Storia delle release:
[CHANGELOG.md](../CHANGELOG.md).

Ogni pagina esiste in inglese (`*.md`, il riferimento) e in italiano (`*.it.md`):
[ADR 0001](adr/0001-documentation-in-english-and-italian.it.md).
