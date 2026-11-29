# 0004. Build the app with Flutter and Dart

- Status: accepted
- Date: 2026-11-29

> **English** · [Italiano](0004-flutter-and-dart-for-the-app.it.md)

## Context

Android first, but it must be possible to port the app to iOS, desktop and web later
without a rewrite (constraint). Ranked attributes: privacy, offline + speed,
maintainability, look and UX. One developer, no backend. Flutter 3.47 is already
installed on the owner's machine.

## Options considered

1. **Flutter (Dart)**: one codebase and one UI for Android, iOS, Linux, Windows, macOS
   and web; compiled ahead of time to native code, fast; Material 3 built in; mature
   tooling (analyzer, formatter, test runner) all in the SDK, so most gates are native
   / release APK about 15–20 MB; Dart is a less common language; native features
   need plugins.
2. **Kotlin Multiplatform + Compose Multiplatform**: native Kotlin on Android, the
   most "Android-native" option, shared UI with Compose / iOS and web targets are less
   mature than Flutter's, more Gradle configuration, slower builds, more moving parts
   for one developer.
3. **React Native (Expo)**: TypeScript, large ecosystem / the Node toolchain and the
   npm dependency tree are much bigger (more supply-chain surface, more updates);
   desktop is not an official target.
4. **Native Android only (Kotlin + Jetpack Compose)**, the boring option: the
   lightest APK, no extra framework / fails the cross-platform constraint, a port
   means a rewrite.

## Decision

**Flutter 3.50.1 (stable, released 2026-11-20) with Dart 3.14.0.** It is the only
option that meets the cross-platform constraint with one UI codebase and a toolchain
that covers formatter, linter, analyzer and tests without extra installs, which keeps
maintenance low. Performance targets (cold start < 2 s, smooth lists of thousands of
items) are within what Flutter release builds achieve with lazy lists.

## Consequences

- The owner's local Flutter (3.47.8) must be upgraded to 3.50.1 (`flutter upgrade`);
  the version is pinned in `pubspec.yaml` and CI reads it from there.
- The domain code is plain Dart with no Flutter import, so it is tested quickly
  without a device and reused on every platform.
- Plugins are kept to a minimum and each one is checked for network access, so the
  release build keeps no `INTERNET` permission.
- Revisit if: APK size or startup time miss the targets, or Flutter's Android support
  becomes a limiting factor.
