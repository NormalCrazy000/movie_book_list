# 0002. Keep the repository private

- Status: accepted
- Date: 2026-11-29

> **English** · [Italiano](0002-repository-visibility-private.it.md)

## Context

A personal app with a single user. GitHub repository
`NormalCrazy000/movie_book_list` already exists. The owner chose a private repository.

## Options considered

1. **Private**: only the owner sees the code / GitHub's free security scanners (secret
   scanning, push protection, CodeQL) need GitHub Advanced Security on private repos;
   Actions minutes are limited on the free plan.
2. **Public**: free scanners and unlimited Actions minutes on standard runners /
   everything in the history is public forever; stricter CI hardening needed.
3. **Private now, public later**: public rules from day one / more setup work for a
   switch that isn't planned.

## Decision

Private, with the base rules of the setup: the gates that GitHub provides only on public
repos (secret scanning, CodeQL) are covered by CI tools (gitleaks, Semgrep or an
equivalent, OSV-Scanner), chosen in Phase 4. Least-privilege workflow permissions and
actions pinned to a commit SHA apply anyway.

## Consequences

- No `SECURITY.md`, `CONTRIBUTING.md` or `CODEOWNERS` are required (single owner).
- CI must stay within the free minutes of a private repo: Android builds are the
  heaviest job, so the APK is built only where needed (release, and a debug build in
  CI to prove the app compiles).
- Revisit if: the owner wants to publish the code. Then follow the *going public later*
  steps (full-history secrets scan, review for personal data, public-repo rules).
