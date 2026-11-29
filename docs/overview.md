# Overview

> **English** · [Italiano](overview.it.md)

movie_book_list is a personal Android app, fully offline and without accounts, to keep
track of the manga, anime, films, TV series and books its owner has finished, is
following, or wants to start. Data stays on the phone; it moves only through a CSV
export/import started by the user. Details: [architecture](architecture.md).

```mermaid
flowchart LR
  owner([Owner]) --> app[movie_book_list app]
  app --> db[(SQLite on the phone)]
  app --> csv[/CSV file chosen by the owner/]
```

## Feature map

| Feature | Page | Main modules |
| --- | --- | --- |
| About screen (version, storage check, privacy statement) — walking skeleton | – | ui/about, application, adapters/platform, adapters/persistence |

The features to build next are listed in [TODO.md](../TODO.md).

## Glossary

| Term | Meaning |
| --- | --- |
| Title / media item | One manga, anime, film, TV series or book in the lists |
| Type | manga, anime, film, TV series, book |
| Status | *want to start*, *in progress*, *finished* |
| Progress | Episode (anime, series), volume or chapter (manga), page or chapter (book) |
| Where | Where the title is being watched or read (e.g. a streaming service, paper) |
