# 0003. Nessuna licenza open source: tutti i diritti riservati

- Stato: accettato
- Data: 2026-11-29

> [English](0003-project-licence.md) · **Italiano**

## Contesto

Il repository è privato (ADR 0002) e l'app è per uso personale. Senza un file di
licenza il codice è per default "tutti i diritti riservati". La licenza decide anche
quali licenze delle dipendenze sono accettabili (Fase 4).

## Opzioni considerate

1. **Nessun file `LICENSE`, "tutti i diritti riservati"** scritto nel README / nessuno
   può riusare il codice, il che va bene per un progetto personale privato.
2. **MIT** / permette il riuso, utile solo se il repo diventa pubblico.
3. **GPL-3.0** / copyleft, come sopra.

## Decisione

Opzione 1, finché il proprietario non decide di pubblicare il codice. Le dipendenze
devono avere licenze permissive (MIT, BSD, Apache-2.0, Zlib…); la lista esatta si
concorda nella Fase 4, così resta possibile scegliere qualsiasi licenza in futuro.

## Conseguenze

- Nel repo basta una riga nel README.
- Da rivedere se: il repository diventa pubblico (ADR 0002).
