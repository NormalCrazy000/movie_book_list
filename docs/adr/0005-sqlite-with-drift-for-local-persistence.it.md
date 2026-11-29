# 0005. Salvare i dati in SQLite tramite Drift

- Stato: accettato
- Data: 2026-11-29

> [English](0005-sqlite-with-drift-for-local-persistence.md) · **Italiano**

## Contesto

Migliaia di titoli (fino a 10.000), solo sul dispositivo, filtrati per tipo e stato e
cercati per nome in < 100 ms. L'integrità dei dati conta: non esiste una copia sul
server, quindi un cambio di schema non deve mai perdere dati. I dati sono relazionali
e semplici (titoli con tipo, stato, progresso e un campo "dove").

## Opzioni considerate

1. **SQLite tramite Drift**: query e tabelle tipizzate generate dal codice Dart, query
   reattive (`watch`) per la UI, strumenti di migrazione integrati con **snapshot
   dello schema e test di migrazione generati**, indici per ricerca e filtri; SQLite è
   il database embedded più testato che esista / richiede generazione di codice
   (`build_runner`), SQLite viene incluso nell'APK (circa 1–2 MB).
2. **SQLite tramite `sqflite`** con SQL scritto a mano, l'opzione "noiosa": niente
   generazione di codice / query non tipizzate, migrazioni e relativi test scritti a
   mano, solo Android e iOS (per il desktop serve un altro pacchetto).
3. **ObjectBox / Isar (database a oggetti)**: veloci, niente SQL / niente query
   relazionali, Isar non è più mantenuto attivamente, ObjectBox ha un core
   proprietario; più difficili da ispezionare e migrare.
4. **Un file JSON**: nessuna dipendenza / tutto caricato in memoria, nessun indice, un
   crash durante una scrittura può corrompere l'intero file.

## Decisione

**Drift 2.35.4** (generatore `drift_dev` 2.35.3, eseguito con `build_runner` 2.17.1),
su **`sqlite3` 3.9.2**, che include SQLite nell'app tramite i build hook di Dart (il
vecchio `sqlite3_flutter_libs` è a fine vita). Il file del database si apre nello
storage privato dell'app con poche righe di codice nostro (`NativeDatabase` di drift +
**`path_provider` 2.1.6**, di flutter.dev) invece di `drift_flutter`, che si porta
ancora dietro due pacchetti a fine vita. I test di migrazione di Drift supportano
direttamente il target di integrità dei dati.

## Conseguenze

- I file generati (`*.g.dart`) sono prodotti da `build_runner`; la CI li rigenera e
  fallisce se quelli committati non sono aggiornati.
- Ogni cambio di schema aumenta la versione dello schema, salva uno snapshot e porta
  con sé un test di migrazione.
- Drift vive solo nell'adapter di persistenza: il dominio non lo importa.
- Da rivedere se: Drift smette di essere mantenuto, o la generazione di codice diventa
  un peso.
