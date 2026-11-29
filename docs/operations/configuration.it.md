# Configurazione

> [English](configuration.md) · **Italiano**

L'app **non ha configurazione a runtime** né file di impostazioni: sul telefono non
c'è niente da configurare. Tutto ciò che segue si usa solo **in fase di build**.

## Variabili d'ambiente di build

Lette da [`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) per la
firma di release. In locale possono arrivare invece da un `android/key.properties`
ignorato da git (chiavi `storeFile`, `storePassword`, `keyAlias`, `keyPassword`).
Senza, le build di release sono firmate con la chiave di debug (vanno bene per i
controlli, non si installano sopra una release vera).

| Variabile | Significato | Obbligatoria | Segreta |
| --- | --- | --- | --- |
| `ANDROID_KEYSTORE_PATH` | Percorso del keystore di release (`.jks`) | per release firmate | no (il file sì) |
| `ANDROID_KEYSTORE_PASSWORD` | Password del keystore | per release firmate | sì |
| `ANDROID_KEY_ALIAS` | Alias della chiave di firma | per release firmate | no |
| `ANDROID_KEY_PASSWORD` | Password della chiave di firma | per release firmate | sì |

## Segreti di GitHub Actions

Impostati una volta dal proprietario (Settings → Secrets and variables → Actions),
vedi il [runbook](runbook.it.md).

| Segreto | Usato da | Contenuto |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `release.yml` | Il keystore di release, in base64 |
| `ANDROID_KEYSTORE_PASSWORD` | `release.yml` | Password del keystore |
| `ANDROID_KEY_ALIAS` | `release.yml` | Alias della chiave |
| `ANDROID_KEY_PASSWORD` | `release.yml` | Password della chiave |
| `RELEASE_PLEASE_TOKEN` | `release.yml` | Token fine-grained: solo questo repo, *Contents* e *Pull requests* in lettura/scrittura |

## Opzioni di build

| Opzione | Dove | Significato |
| --- | --- | --- |
| `version:` | [`pubspec.yaml`](../../pubspec.yaml) | Versione dell'app (SemVer), aggiornata solo da release-please |
| `--build-number` | `release.yml` | `versionCode` Android = `MAJOR*10000 + MINOR*100 + PATCH` |
| `applicationIdSuffix ".debug"` | `build.gradle.kts` | Le build debug si installano accanto all'app di release |
