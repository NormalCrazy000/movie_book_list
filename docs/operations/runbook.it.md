# Runbook

> [English](runbook.md) · **Italiano**

## Da fare una volta: la chiave di firma di release

La stessa chiave deve firmare **ogni** release, per sempre: Android rifiuta un
aggiornamento firmato con una chiave diversa. Perderla vuol dire disinstallare l'app
(esportando prima in CSV).

1. Crea il keystore sulla tua macchina, fuori dal repository:

   ```sh
   keytool -genkeypair -v -keystore ~/movie_book_list-release.jks \
     -keyalg RSA -keysize 4096 -validity 36500 -alias release
   ```

2. **Fanne un backup offline** (es. una chiavetta USB cifrata e una voce nel password
   manager con le password). Non va mai in git.
3. Salvalo nei segreti del repository:

   ```sh
   base64 -w0 ~/movie_book_list-release.jks | gh secret set ANDROID_KEYSTORE_BASE64
   gh secret set ANDROID_KEYSTORE_PASSWORD
   gh secret set ANDROID_KEY_ALIAS --body release
   gh secret set ANDROID_KEY_PASSWORD
   ```

## Da fare una volta: il token di release-please

Una PR aperta con il `GITHUB_TOKEN` di default non avvia i workflow di CI, quindi
release-please ha bisogno di un suo token.

1. GitHub → Settings → Developer settings → Fine-grained tokens → *Generate new token*:
   accesso *Only select repositories* → questo repo; permessi *Contents: Read and
   write*, *Pull requests: Read and write*; scadenza a tua scelta (metti un promemoria
   in [TODO.it.md](../../TODO.it.md)).
2. `gh secret set RELEASE_PLEASE_TOKEN` e incollalo.

## Fare una release

1. Il lavoro arriva su `main` con PR il cui titolo è un Conventional Commit
   (`feat: …`, `fix: …`).
2. release-please tiene aperta una PR *chore: release X.Y.Z* con versione e changelog.
   Su quella PR girano i test end-to-end.
3. Quando vuoi una release, **tu** controlli e unisci quella PR. Gli agenti non lo
   fanno mai.
4. `release.yml` crea il tag `vX.Y.Z`, la GitHub Release e allega
   `movie_book_list-X.Y.Z.apk` e `SHA256SUMS.txt`.

Prova senza pubblicare: Actions → *release* → *Run workflow* (compila e firma l'APK,
non carica niente).

## Installare o aggiornare sul telefono

1. Scarica l'APK e `SHA256SUMS.txt` dalla GitHub Release.
2. Facoltativo: verificalo, `sha256sum -c SHA256SUMS.txt`.
3. Apri l'APK sul telefono (la prima volta consenti *installa app sconosciute* al
   browser o al file manager). Gli aggiornamenti si installano sopra l'app esistente e
   mantengono i dati.

## Backup e ripristino

Il backup di Android è disattivato apposta (privacy). Il backup è l'**export CSV**
(feature ancora da costruire): esporta prima di cambiare telefono o disinstallare,
importa sulla nuova installazione.

## Stato

La schermata *Informazioni* mostra la versione e la versione di SQLite: se mostra una
versione, il database si è aperto correttamente.
