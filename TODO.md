# TODO

> **English** · [Italiano](TODO.it.md)

Things to do in the future. When an item becomes work, build it with
`feature-workflow` and remove it from here: the history stays in git and in the
feature's page under `docs/features/`. The Italian copy is kept in step.

## Next

Ready to be picked up, in order.

- [ ] Set up release signing — create the keystore, back it up offline, add the four `ANDROID_*` secrets ([runbook](docs/operations/runbook.md))
- [ ] Create the `RELEASE_PLEASE_TOKEN` fine-grained token and secret ([runbook](docs/operations/runbook.md))
- [ ] Add a title by hand — domain model (type, title, status), Drift table (schema v1 → v2 with its first migration test), list on the home screen
- [ ] See the list filtered by type and status
- [ ] Change a title's status with one tap
- [ ] Update progress (episode, volume/chapter, page) with "+1"
- [ ] Record where a title is watched or read
- [ ] Edit and delete a title
- [ ] Search a title by name (target < 100 ms on 5,000 titles, `perf` test)
- [ ] Export everything to CSV — document the format in `docs/api/csv-format.md`; needs a library card for the file picker
- [ ] Import from CSV (also as restore), round-trip test with the export
- [ ] First release `v0.1.0` — merge the release-please PR when the first features are in

## Later

Wanted, but not now.

- [ ] APK size: the universal APK is ~52 MB; build only `android-arm64` (+ `android-arm`) or split per ABI ([ADR 0007](docs/adr/0007-build-toolchain-and-packaging.md))
- [ ] Check for a new Flutter stable every month: Dependabot does not update the Flutter SDK, the Gradle plugins or the mermaid-cli image
- [ ] Gradle dependency locking, so OSV-Scanner also covers the Android Gradle dependencies
- [ ] Renew `RELEASE_PLEASE_TOKEN` before it expires
- [ ] Branch protection with required checks, if the GitHub plan ever allows it on private repos
- [ ] Run the end-to-end tests locally on the phone once (`flutter test integration_test`)
- [ ] Other platforms (iOS, desktop, web): `flutter create --platforms=<…> .`
- [ ] Going public: follow the *going public later* steps ([ADR 0002](docs/adr/0002-repository-visibility-private.md))

## Ideas

Not decided yet: to discuss before they become work.

- Statistics (how many finished per year, per type)
