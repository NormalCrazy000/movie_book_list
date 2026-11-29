# 0008. Release con SemVer, release-please e un APK firmato su GitHub Releases

- Stato: accettato
- Data: 2026-11-29

> [English](0008-release-strategy.md) · **Italiano**

## Contesto

Il proprietario vuole release numerate con un APK installabile, sempre firmato con la
stessa chiave, e vuole approvare ogni release tramite una PR. Niente viene unito in
automatico.

## Opzioni considerate

1. **release-please**: un bot tiene aperta una PR di release con la prossima versione
   e il changelog, calcolati dai Conventional Commits; **il proprietario la unisce**,
   l'unione crea il tag `vX.Y.Z` e la GitHub Release, e un job compila, firma e allega
   l'APK / i messaggi di commit devono seguire i Conventional Commits.
2. **semantic-release**: rilascia a ogni push con `feat`/`fix` / nessun passaggio umano,
   il proprietario vuole approvare esplicitamente.
3. **Script manuale** (bump, tag, push) / facile dimenticare un passo, changelog a mano.

## Decisione

Opzione 1, **release-please** (action `googleapis/release-please-action` v5.0.0, CLI
17.11.2), release type `dart`:

- **Schema di versione**: SemVer `MAJOR.MINOR.PATCH`, a partire da `0.1.0`. Prima di
  `1.0.0` le modifiche incompatibili (es. un formato CSV incompatibile) aumentano il
  minor.
- **Unica fonte di verità**: `version:` in `pubspec.yaml`; l'app la mostra a schermo
  leggendola dalla build (nessuna seconda copia scritta a mano).
- **`versionCode`**: calcolato in CI come `MAJOR*10000 + MINOR*100 + PATCH`, passato con
  `--build-number`, così ogni release si installa sopra la precedente.
- **Commit**: Conventional Commits, imposti da commitlint (tool scelto nella Fase 4).
- **Changelog**: `CHANGELOG.md` generato da release-please (solo inglese, ADR 0001).
- **Tag**: `vX.Y.Z` annotati, creati solo dal workflow di release; una ruleset sui tag
  vieta di spostarli o cancellarli (se il piano permette le ruleset sui repo privati).
- **Artefatti**: l'APK firmato e il suo checksum SHA-256 allegati alla GitHub Release.
  Non si pubblica da nessun'altra parte.

## Conseguenze

- Una PR aperta con il `GITHUB_TOKEN` di default non avvia i workflow di CI, quindi la
  PR di release non riceverebbe mai i controlli richiesti: release-please usa un
  personal access token fine-grained (o il token di una GitHub App) salvato come
  segreto, con permessi di scrittura solo su *contents* e *pull requests* di questo
  repo. Da configurare nella Fase 5.
- Il proprietario installa una nuova versione scaricando l'APK dalla GitHub Release.
- Nessuna release vera durante il setup: la prima (`v0.1.0`) la decide il proprietario.
- Da rivedere se: l'app viene pubblicata su uno store, o il proprietario vuole release
  senza PR.
