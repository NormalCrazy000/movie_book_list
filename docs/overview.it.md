# Panoramica

> [English](overview.md) · **Italiano**

movie_book_list è un'app Android personale, completamente offline e senza account, per
tenere traccia di manga, anime, film, serie TV e libri che il proprietario ha finito,
sta seguendo o vuole iniziare. I dati restano sul telefono; si spostano solo con un
export/import CSV avviato dall'utente. Dettagli: [architettura](architecture.it.md).

```mermaid
flowchart LR
  owner([Proprietario]) --> app[App movie_book_list]
  app --> db[(SQLite sul telefono)]
  app --> csv[/File CSV scelto dal proprietario/]
```

## Mappa delle feature

| Feature | Pagina | Moduli principali |
| --- | --- | --- |
| Schermata Informazioni (versione, controllo archivio, privacy) — walking skeleton | – | ui/about, application, adapters/platform, adapters/persistence |

Le prossime feature da costruire sono in [TODO.it.md](../TODO.it.md).

## Glossario

| Termine | Significato |
| --- | --- |
| Titolo / media item | Un manga, anime, film, serie TV o libro nelle liste |
| Tipo | manga, anime, film, serie TV, libro |
| Stato | *voglio iniziare*, *in corso*, *finito* |
| Progresso | Episodio (anime, serie), volume o capitolo (manga), pagina o capitolo (libro) |
| Dove | Dove si sta guardando o leggendo il titolo (es. un servizio di streaming, cartaceo) |
