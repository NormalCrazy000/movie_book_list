# 0006. Use Flutter's built-in state management and wire dependencies by hand

- Status: accepted
- Date: 2026-11-29

> **English** · [Italiano](0006-built-in-state-management-and-manual-wiring.it.md)

## Context

A small app with a handful of screens. Maintainability favours few dependencies.
Drift already provides reactive queries (`Stream`s) that the UI can listen to.

## Options considered

1. **Flutter built-ins** (`ChangeNotifier` / `ValueNotifier`, `StreamBuilder`,
   `ListenableBuilder`) and **constructor injection** wired in `main.dart`, the boring
   option: no dependency, nothing to learn beyond Flutter / some boilerplate if the app
   grows a lot.
2. **Riverpod**: compile-safe providers, testable / a new dependency and concepts,
   often with code generation.
3. **Bloc**: strict event/state pattern / heavier boilerplate for a small app.

## Decision

Option 1. Each screen has a small controller (`ChangeNotifier`) that receives the use
cases it needs through its constructor. The composition root (`lib/main.dart` and
`lib/app/`) creates the database, the repositories and the controllers.

## Consequences

- No state-management library to approve or update.
- Controllers are plain classes, unit-testable with fake repositories.
- Revisit if: wiring by hand becomes error-prone (many screens sharing state), then
  consider Riverpod with a new ADR.
