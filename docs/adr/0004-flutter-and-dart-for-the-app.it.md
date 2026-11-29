# 0004. Sviluppare l'app con Flutter e Dart

- Stato: accettato
- Data: 2026-11-29

> [English](0004-flutter-and-dart-for-the-app.md) · **Italiano**

## Contesto

Prima Android, ma deve essere possibile portare l'app su iOS, desktop e web senza
riscriverla (vincolo). Attributi in ordine: privacy, offline + velocità,
manutenibilità, aspetto e UX. Un solo sviluppatore, nessun backend. Flutter 3.47 è già
installato sulla macchina del proprietario.

## Opzioni considerate

1. **Flutter (Dart)**: un solo codice e una sola UI per Android, iOS, Linux, Windows,
   macOS e web; compilato in anticipo in codice nativo, veloce; Material 3 integrato;
   tool maturi (analyzer, formatter, test runner) tutti nell'SDK, quindi la maggior
   parte dei controlli è nativa / APK di release di circa 15–20 MB; Dart è un
   linguaggio meno diffuso; le funzioni native richiedono plugin.
2. **Kotlin Multiplatform + Compose Multiplatform**: Kotlin nativo su Android,
   l'opzione più "nativa", UI condivisa con Compose / i target iOS e web sono meno
   maturi di quelli di Flutter, più configurazione Gradle, build più lente, più parti
   in movimento per un solo sviluppatore.
3. **React Native (Expo)**: TypeScript, ecosistema grande / la toolchain Node e
   l'albero di dipendenze npm sono molto più grandi (più superficie di supply chain,
   più aggiornamenti); il desktop non è un target ufficiale.
4. **Solo Android nativo (Kotlin + Jetpack Compose)**, l'opzione "noiosa": l'APK più
   leggero, nessun framework in più / non rispetta il vincolo multipiattaforma, un
   porting vorrebbe dire riscrivere.

## Decisione

**Flutter 3.50.1 (stable, uscito il 2026-11-20) con Dart 3.14.0.** È l'unica opzione
che rispetta il vincolo multipiattaforma con un solo codice di UI e una toolchain che
copre formatter, linter, analyzer e test senza installazioni extra, il che tiene bassa
la manutenzione. I target di prestazioni (avvio a freddo < 2 s, liste fluide di
migliaia di elementi) sono alla portata delle build di release di Flutter con liste
lazy.

## Conseguenze

- Il Flutter locale del proprietario (3.47.8) va aggiornato a 3.50.1
  (`flutter upgrade`); la versione è fissata in `pubspec.yaml` e la CI la legge da lì.
- Il codice di dominio è Dart puro senza import di Flutter, quindi si testa
  velocemente senza dispositivo e si riusa su ogni piattaforma.
- I plugin sono ridotti al minimo e per ognuno si verifica l'accesso alla rete, così
  la build di release resta senza il permesso `INTERNET`.
- Da rivedere se: dimensione dell'APK o tempo di avvio mancano i target, o il supporto
  Android di Flutter diventa un limite.
