# TODO

> [English](TODO.md) · **Italiano**

Cose da fare in futuro. Quando una voce diventa lavoro, si costruisce con
`feature-workflow` e si toglie da qui: la storia resta in git e nella pagina della
feature in `docs/features/`. La copia inglese è allineata a questa.

## Prossime

Pronte da prendere, in ordine.

- [ ] Configurare la firma delle release — crea il keystore, fanne un backup offline, aggiungi i quattro segreti `ANDROID_*` ([runbook](docs/operations/runbook.it.md))
- [ ] Creare il token fine-grained `RELEASE_PLEASE_TOKEN` e il suo segreto ([runbook](docs/operations/runbook.it.md))
- [ ] Aggiungere un titolo a mano — modello di dominio (tipo, titolo, stato), tabella Drift (schema v1 → v2 con il primo test di migrazione), lista nella home
- [ ] Vedere la lista filtrata per tipo e stato
- [ ] Cambiare lo stato di un titolo con un tocco
- [ ] Aggiornare il progresso (episodio, volume/capitolo, pagina) con "+1"
- [ ] Indicare dove si guarda o si legge un titolo
- [ ] Modificare ed eliminare un titolo
- [ ] Cercare un titolo per nome (target < 100 ms su 5.000 titoli, test `perf`)
- [ ] Esportare tutto in CSV — documentare il formato in `docs/api/csv-format.md`; serve una scheda per il selettore di file
- [ ] Importare da CSV (anche come ripristino), test di round-trip con l'export
- [ ] Prima release `v0.1.0` — unire la PR di release-please quando ci sono le prime feature

## Più avanti

Volute, ma non ora.

- [ ] Dimensione dell'APK: l'APK universale è ~52 MB; compilare solo `android-arm64` (+ `android-arm`) o dividere per ABI ([ADR 0007](docs/adr/0007-build-toolchain-and-packaging.it.md))
- [ ] Controllare ogni mese se c'è un nuovo Flutter stable: Dependabot non aggiorna l'SDK Flutter, i plugin Gradle né l'immagine mermaid-cli
- [ ] Lock delle dipendenze Gradle, così OSV-Scanner copre anche le dipendenze Gradle di Android
- [ ] Rinnovare `RELEASE_PLEASE_TOKEN` prima che scada
- [ ] Protezione del branch con controlli obbligatori, se il piano GitHub lo permetterà sui repo privati
- [ ] Lanciare una volta i test end-to-end in locale sul telefono (`flutter test integration_test`)
- [ ] Altre piattaforme (iOS, desktop, web): `flutter create --platforms=<…> .`
- [ ] Rendere pubblico il repo: seguire i passi di *going public later* ([ADR 0002](docs/adr/0002-repository-visibility-private.it.md))

## Idee

Non ancora decise: da discutere prima che diventino lavoro.

- Statistiche (quanti finiti all'anno, per tipo)
