# Build verification status — Daneshyar 12 VIP (12.0.0+12)

Verification performed on 2026-12-11 in the development sandbox.

> **IMPORTANT:** This sandbox has **no Flutter/Dart SDK** and **no network
> access** to install one. Therefore `flutter pub get`, `flutter analyze`,
> `flutter test`, and `flutter build apk` could **not** be executed here.

## Known-good baseline (v11)

The previous release (11.0.0+11) was verified in a Flutter-enabled sandbox:

- `flutter pub get` — PASS
- `flutter analyze` — PASS (0 errors, 0 warnings)
- `flutter test` — PASS (22/22)
- Android release APK — NOT RUN (no Android SDK); handled by CI
  (`.github/workflows/build-apk.yml`).

## v12 changes

New code was written to match the existing project conventions and to avoid
the known compile errors recorded in the project's own CHANGELOG:

- `DropdownButtonFormField.initialValue` → `value` (fixed in 4 sites).
- `Iterable.firstOrNull` → safe `isEmpty ? null : first` (fixed in 5 sites).
- Parent dashboard `child.average` → `child.gradeAverage`.

A new unit test file was added: `test/v12_offline_search_test.dart`
(Persian normalization + search engine, including «یون» and «میتوز» cases).
It was **not executed** here (no SDK).

## To verify v12

Run in a Flutter-enabled environment:

```
flutter pub get
flutter analyze
flutter test
flutter run
```

Android release APK: `flutter build apk --release --split-per-abi` (or rely
on the CI workflow).

## Known limitations (unchanged by design)

- The About page is intentionally untouched (product rule), so it still
  displays the earlier version string.
- The curriculum catalog is compiled offline and is **not yet verified**
  against official sources; admins must review entries and flip the verified
  flag.
- SMS delivery requires external provider credentials; without them the
  integration is marked "awaiting external credentials".
