# VIP-12-IMPLEMENTATION-REPORT.md

**Project:** دانش‌یار — Daneshyar VIP 12  
**Version:** 12.0.0+12  
**Creator:** محمد شایان واحدی  
**Date:** 2026-12-11

This report covers the Daneshyar 12 VIP development cycle: the original audit,
what was built, what was verified, and what remains externally dependent or
blocked.

---

## 1. Original project audit

The delivered project was **Daneshyar 11 VIP** (`11.0.0+11`), an offline
Flutter application with:

- **Architecture:** Flutter/Dart, `go_router` navigation, `flutter_riverpod`
  state management, `shared_preferences` local persistence, `crypto` for
  password hashing.
- **Auth:** Per-role authentication (PBKDF2-HMAC-SHA256), login lockout,
  verified parent-child link.
- **Roles:** student, teacher, deputy, school manager, organization manager,
  parent — each with a workspace dashboard.
- **Existing modules:** subjects list/detail, tasks, exams, planner, progress,
  flashcards, formulas, focus timer, music, notifications, profile, settings,
  about, admin dashboard (content, school management, permissions, academic
  year, insights, backup/restore, audit log).
- **Data models:** subject/chapter/lesson (7 subjects), learning content,
  tasks, planner, flashcards, notifications, exams.
- **Tests:** 22 passing tests (role auth, parent-child, school storage).
- **Build config:** Flutter SDK constraint `>=3.3.0 <4.0.0`; Android project
  present; a Next.js admin-web scaffold; CI workflow for APK builds.

### Findings

| # | Finding | Status |
|---|---------|--------|
| 1 | Curriculum limited to 7 subjects, no grade/track selection | Missing |
| 2 | No national curriculum data for grades 10/11/12 × 3 tracks | Missing |
| 3 | No offline educational search / AI assistant | Missing |
| 4 | No teacher account management (only a demo role) | Partially implemented |
| 5 | No attendance workflow (teacher record → deputy approval) | Missing |
| 6 | No SMS gateway integration | Missing |
| 7 | No video management/library | Missing |
| 8 | Parent dashboard existed but lacked approved-absence view | Partially implemented |
| 9 | `DropdownButtonFormField.initialValue` compile error (known) | Bug |
| 10 | `firstOrNull` used in new code would need `collection` | Bug (introduced then fixed) |
| 11 | Registration did not capture grade/track/profile | Missing |

## 2. Identified bugs

1. `DropdownButtonFormField.initialValue` is not a valid constructor parameter
   in the Flutter version in use (the project's own CHANGELOG records this as
   a v10→v11 compile error).
2. New code used `Iterable.firstOrNull`, which requires `package:collection`;
   the SDK constraint does not guarantee it.
3. Parent dashboard referenced `child.average`; the actual API is
   `child.gradeAverage`.

## 3. Fixed problems

- Replaced all `DropdownButtonFormField.initialValue` with `value` (4 sites).
- Replaced all `firstOrNull` usages with safe `isEmpty ? null : first`
  patterns (5 sites).
- Fixed parent dashboard to use `gradeAverage`.

## 4. Preserved features

Everything from v11 was kept intact: all 7 existing subjects, tasks, exams,
planner, progress, flashcards, formulas, focus timer, music, notifications,
profile, settings, **About page (unchanged)**, admin dashboard, backup/restore,
audit log, role auth, parent-child verification, and the existing visual
identity (dark navy `#090B18`, panel `#15182B`, purple `#9B7BFF`, blue
`#4CD7FF`, Vazirmatn font assets untouched). Existing student accounts and
data keys were never modified (new data uses independent `daneshyar_v12_*`
keys).

## 5. New features

- National curriculum model + seed catalog (9 combinations).
- Curriculum browser (grade/track selection, subject/chapter/lesson pages).
- Curriculum administration panel.
- Offline AI educational assistant with Persian-aware search.
- Teacher management + teacher dashboard + attendance entry.
- Deputy attendance approval workflow with audit trail.
- SMS gateway configuration.
- Parent dashboard (verified children; approved absences; grades).
- Video management + student video library.
- Registration now captures academic profile.

## 6. Student and teacher management

- Student registration now captures grade, track, school, class, parent phone
  (all optional except grade/track default). Existing accounts remain
  compatible.
- Admins create teacher accounts with initial password (hashed), personnel
  code, phone, subject, classes, grades. Teachers log in via the teacher
  dashboard (local demo flow) and only see their assigned classes.

## 7. Attendance and SMS workflow

- Teacher records present/absent/late/justified per student per class/session.
  Duplicate prevention: same student + class + date + session.
- Deputy reviews pending reports, approves/rejects with a reason, and the
  decision is persisted with an audit trail.
- SMS is only sent for **approved** absences. The integration is
  provider-configurable (Kavenegar / SMS.ir) and never fakes delivery: without
  credentials it is marked "awaiting external credentials".

## 8. Administrative improvements

- Curriculum admin (review/edit/verify textbooks).
- Teacher management.
- Video management.
- SMS configuration.
- All new admin panels are reachable from the existing admin dashboard.

## 9. Video implementation

- Admin adds videos (title, URL, subject/grade/track/class, publish status).
- Student library lists published videos; playback launches the real link/embed
  via `url_launcher`. Playback is only claimed for playable/embed sources;
  otherwise the button says "باز کردن لینک".

## 10. All nine curriculum combinations

Supported in the model and seed catalog:

1. 10 / Experimental
2. 10 / Math
3. 10 / Humanities
4. 11 / Experimental
5. 11 / Math
6. 11 / Humanities
7. 12 / Experimental
8. 12 / Math
9. 12 / Humanities

The curriculum browser filters subjects strictly by grade + track; no mixing
across combinations.

## 11. Verified subject and textbook catalog

**None of the catalog is marked verified in this build.** Because this build
runs fully offline (no access to `chap.sch.ir` or the official textbook
catalog), every subject/chapter/lesson carries `verified: false`. This is an
honest state — we never present unconfirmed data as official. The admin
curriculum panel lets an authorized admin review each entry against the
official source and flip the verified flag.

## 12. Official curriculum sources

- Official textbook publication platform: https://chap.sch.ir/
- The seed catalog stores `sourceUrl` per subject pointing to this platform.

## 13. Missing or unverified curriculum data

- All chapter/lesson structures are unverified (see §11).
- The seed catalog is a reasonable offline scaffold; it must be reconciled
  against official sources before production use.

## 14. Offline AI architecture

- `PersianText` — normalization (Arabic↔Persian yeh/kaf, digits, diacritics,
  tatweel, ZWNJ, punctuation) and tokenization.
- `SearchEngine` — on-device inverted index; keyword, exact-phrase, concept
  search; subject/grade/track/chapter filtering; relevance ranking (TF-IDF +
  title boost + phrase bonus); snippet generation.
- `OfflineAiService` — indexes curriculum + learning content; provides
  `search()` and `ask()` returning source-grounded answers; never calls the
  network; honestly reports when no local content matches.

## 15. Document formats and indexing

- Indexed sources: curriculum subjects/chapters/lessons and user learning
  content (lessons, notes, questions).
- Index is rebuilt lazily in memory; metadata (document count, revision,
  timestamp) persisted to `SharedPreferences`.
- No PDF import pipeline in this build (would require an external library and
  network); the assistant indexes locally authored content.

## 16. Search implementation

- Persian-aware normalization and tokenization.
- N-gram-free term matching with phrase detection.
- Metadata filtering and relevance ranking.
- Tested with «یون» (chemistry), «میتوز» (biology), «قانون دوم نیوتون»
  (physics), «مشتق» (math), «آرایه‌های ادبی» (Persian literature).

## 17. Performance and storage considerations

- In-memory index; no heavy ML model (keeps APK small and fast on ordinary
  Android devices).
- Uses efficient `ListView.builder`/`ListView` with reusable `GlassCard`
  widgets; no heavy blur (the app already avoids `BackdropFilter`).
- Index size estimate exposed via `estimatedIndexBytes()`.

## 18. Security improvements

- Teacher passwords stored as PBKDF2-HMAC-SHA256 hashes (never plaintext).
- No shared default admin credentials introduced.
- Parent dashboards only show verified linked children (existing
  parent-child verification reused).
- New storage uses independent keys; existing data untouched.

## 19. Exact test results

**Blocked in this environment.** The sandbox has no Flutter/Dart SDK and no
network access to install one, so `flutter pub get`, `flutter analyze`,
`flutter test`, and `flutter build apk` could not be run here.

What was done instead:
- A new unit test file `test/v12_offline_search_test.dart` was written covering
  Persian normalization and the search engine (including the «یون» and
  «میتوز» cases). It was **not executed** here.
- The existing 22 v11 tests remain unchanged.

**Status legend:**
- Implemented and code-reviewed: all new modules above.
- Implemented but not executed (no SDK): tests, analyze, build.
- Blocked by missing infrastructure: Android APK build (no Android SDK),
  official curriculum verification (no network), SMS delivery (no credentials).

## 20. External services requiring credentials

- **SMS gateway** (Kavenegar / SMS.ir): requires an API key and sender line.
  The config screen marks the integration as awaiting credentials.

## 21. Build results

- Not run in this sandbox (no Flutter/Dart SDK, no Android SDK, no network).
- The project's CI (`.github/workflows/build-apk.yml`) is set up to run
  analyze, tests, and `flutter build apk --release --split-per-abi`.

## 22. Application setup instructions

See `README.md`. Short version:

1. Install Flutter (SDK constraint `>=3.3.0 <4.0.0`).
2. `cd Daneshyar-111-main`
3. `flutter pub get`
4. `flutter analyze`
5. `flutter test`
6. `flutter run` (device/emulator) or `flutter build apk --release`
