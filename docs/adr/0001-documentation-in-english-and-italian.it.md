# 0001. Scrivere la documentazione in inglese e in italiano

- Stato: accettato
- Data: 2026-11-29

> [English](0001-documentation-in-english-and-italian.md) · **Italiano**

## Contesto

Il proprietario ha chiesto la documentazione sia in italiano sia in inglese. La
manutenibilità è l'attributo di qualità n. 3: due lingue raddoppiano il lavoro sulla
documentazione e le due copie possono divergere.

## Opzioni considerate

1. **Solo inglese**: una sola copia, la lingua di default dei tool e degli agenti / il
   proprietario ha chiesto anche l'italiano.
2. **Solo italiano**: la lingua del proprietario / tool, librerie e agenti lavorano in
   inglese.
3. **Entrambe, un file per lingua affiancati** (`nome.md` in inglese, `nome.it.md` in
   italiano, ognuno con il link all'altro) / doppie modifiche, le copie possono divergere.
4. **Entrambe nello stesso file** (due sezioni) / file lunghi, link alle sezioni
   fragili, i linter Markdown vedono un documento misto.

## Decisione

Opzione 3. Ogni pagina in `docs/` e i file `README.md`, `TODO.md` e `CONTRIBUTING.md`
(se c'è) nella root esistono in inglese (`*.md`) e in italiano (`*.it.md`), con il
selettore della lingua nella seconda riga. **L'inglese è la copia di riferimento**: se
le due versioni non coincidono, vale l'inglese. Eccezioni: `CHANGELOG.md` (generato
dal tool di release, solo inglese), `AGENTS.md` (istruzioni per gli agenti, solo
inglese), commenti e doc comment nel codice (solo inglese).

## Conseguenze

- Ogni modifica alla documentazione, anche quelle fatte da `feature-workflow`,
  aggiorna entrambi i file nello stesso commit. `AGENTS.md` riporta la regola.
- Il controllo dei link in CI segnala una traduzione mancante quando il selettore
  della lingua punta a un file che non esiste.
- Da rivedere se: tenere allineate le due copie costa più di quanto vale, o la copia
  italiana non viene mai letta.
