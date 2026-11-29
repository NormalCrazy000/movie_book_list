# 0002. Tenere il repository privato

- Stato: accettato
- Data: 2026-11-29

> [English](0002-repository-visibility-private.md) · **Italiano**

## Contesto

App personale con un solo utente. Il repository GitHub
`NormalCrazy000/movie_book_list` esiste già. Il proprietario ha scelto un repository
privato.

## Opzioni considerate

1. **Privato**: solo il proprietario vede il codice / gli scanner gratuiti di GitHub
   (secret scanning, push protection, CodeQL) sui repo privati richiedono GitHub
   Advanced Security; i minuti di Actions sono limitati nel piano gratuito.
2. **Pubblico**: scanner gratuiti e minuti di Actions illimitati sui runner standard /
   tutta la storia è pubblica per sempre; serve un hardening della CI più severo.
3. **Privato ora, pubblico dopo**: regole da repo pubblico fin dal primo giorno / più
   lavoro di setup per un passaggio non previsto.

## Decisione

Privato, con le regole base del setup: i controlli che GitHub offre solo sui repo
pubblici (secret scanning, CodeQL) sono coperti da tool in CI (gitleaks, Semgrep o un
equivalente, OSV-Scanner), scelti nella Fase 4. Permessi minimi nei workflow e action
fissate a uno SHA di commit valgono comunque.

## Conseguenze

- `SECURITY.md`, `CONTRIBUTING.md` e `CODEOWNERS` non sono necessari (un solo
  proprietario).
- La CI deve restare nei minuti gratuiti di un repo privato: la build Android è il job
  più pesante, quindi l'APK si costruisce solo dove serve (release, e una build debug
  in CI per dimostrare che l'app compila).
- Da rivedere se: il proprietario vuole pubblicare il codice. Allora si seguono i
  passi di *going public later* (scansione dei segreti su tutta la storia, revisione
  dei dati personali, regole da repo pubblico).
