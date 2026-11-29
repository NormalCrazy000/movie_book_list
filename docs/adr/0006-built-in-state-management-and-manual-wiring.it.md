# 0006. Usare la gestione dello stato integrata in Flutter e collegare le dipendenze a mano

- Stato: accettato
- Data: 2026-11-29

> [English](0006-built-in-state-management-and-manual-wiring.md) · **Italiano**

## Contesto

Un'app piccola con poche schermate. La manutenibilità favorisce poche dipendenze.
Drift fornisce già query reattive (`Stream`) che la UI può ascoltare.

## Opzioni considerate

1. **Strumenti integrati in Flutter** (`ChangeNotifier` / `ValueNotifier`,
   `StreamBuilder`, `ListenableBuilder`) e **iniezione via costruttore** collegata in
   `main.dart`, l'opzione "noiosa": nessuna dipendenza, niente da imparare oltre a
   Flutter / un po' di codice ripetitivo se l'app cresce molto.
2. **Riverpod**: provider verificati in compilazione, testabili / una dipendenza e
   concetti nuovi, spesso con generazione di codice.
3. **Bloc**: schema eventi/stati rigoroso / più codice ripetitivo per un'app piccola.

## Decisione

Opzione 1. Ogni schermata ha un piccolo controller (`ChangeNotifier`) che riceve dal
costruttore i casi d'uso che gli servono. La composition root (`lib/main.dart` e
`lib/app/`) crea il database, i repository e i controller.

## Conseguenze

- Nessuna libreria di gestione dello stato da approvare o aggiornare.
- I controller sono classi semplici, testabili con repository finti.
- Da rivedere se: il collegamento a mano diventa soggetto a errori (molte schermate
  che condividono stato); allora valutare Riverpod con un nuovo ADR.
