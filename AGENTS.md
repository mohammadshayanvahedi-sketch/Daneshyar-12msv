# Project notes — Daneshyar (Flutter)

- Offline Flutter app (Riverpod + go_router + shared_preferences). No backend.
- **Sandbox has no Flutter/Dart SDK and no network → `flutter analyze/test/build`
  cannot run here.** Verify in a Flutter-enabled env/CI. The project CI
  (`.github/workflows/build-apk.yml`) runs analyze+test+APK build.
- Version is `12.0.0+12` (pubspec, lib/core/constants.dart, VERSION). The About
  page is intentionally left untouched (product rule) and shows an older version.
- VIP 12 new data uses **independent** `daneshyar_v12_*` SharedPreferences keys
  so existing v10/v11 student data is never touched.
- Curriculum seed (`lib/data/seed/curriculum_seed.dart`) is compiled offline and
  **intentionally unverified** (all `verified: false`). Admins flip the flag in
  the curriculum panel after checking against chap.sch.ir. Don't mark verified
  without a real source check.
- Known Flutter API pitfalls in this codebase: use `DropdownButtonFormField.value:`
  (not `initialValue:`), avoid `Iterable.firstOrNull` (no `collection` dep), avoid
  `Color.withValues`. The project's CHANGELOG documents these as past compile errors.
- New modules: curriculum browser/admin, offline AI assistant (search_engine +
  persian_text + offline_ai_service), teacher management, attendance + deputy
  approval, SMS config (provider-gated, never fakes delivery), parent dashboard,
  video management/library.
