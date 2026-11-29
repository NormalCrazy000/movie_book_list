# movie_book_list

> [English](README.md) · **Italiano**

Un'app Android personale e offline per tenere traccia di manga, anime, film, serie TV
e libri che hai finito, che stai seguendo o che vuoi iniziare. Niente account, niente
rete: i dati restano sul telefono e si spostano solo con export/import CSV.

## Prerequisiti

- Flutter **3.50.1** (la versione in [`pubspec.yaml`](pubspec.yaml)), con l'SDK Android
  e il JDK 21 (`flutter doctor` deve essere verde per Android).
- Una volta per clone, attiva gli hook git: `git config core.hooksPath .githooks`.

## Avvio

```sh
flutter pub get
flutter run            # su un telefono collegato o un emulatore (build debug, id ….debug)
```

## Controlli

```sh
tool/check.sh                         # formato, codegen, analyze, test, copertura, docs
tool/check.sh --android --licenses    # + APK di release, manifest privacy, Android Lint, licenze
```

Tutti i comandi, e i controlli che girano solo in CI: [AGENTS.md](AGENTS.md).

## Installare una release

Scarica l'APK dall'ultima GitHub Release e aprilo sul telefono:
[runbook](docs/operations/runbook.it.md).

## Altro

- Documentazione: [docs/](docs/README.it.md)
- Lavoro previsto: [TODO.it.md](TODO.it.md)
- Modifiche per versione: [CHANGELOG.md](CHANGELOG.md)

Licenza: nessuna. Tutti i diritti riservati ([ADR 0003](docs/adr/0003-project-licence.it.md)).
