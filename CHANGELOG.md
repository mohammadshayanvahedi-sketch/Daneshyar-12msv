# Changelog

## 12.0.0+12 — Daneshyar 12 VIP

### Added
- Complete national curriculum model and seed catalog covering all nine grade/track combinations (grades 10, 11, 12 × experimental, math, humanities). Every entry is explicitly marked unverified until checked against the official source (chap.sch.ir); nothing unconfirmed is presented as official.
- Curriculum browser with grade/track selection, subject catalog, chapter/lesson navigation, and verified-status badges.
- Curriculum administration panel for authorized admins to review, edit and verify textbook metadata without destroying student progress.
- Genuinely offline educational assistant: Persian-aware full-text search engine (normalization, keyword/phrase/concept search, metadata filtering, relevance ranking) over locally indexed curriculum + learning content, with source-grounded answers.
- Teacher management: admins create teacher accounts (PBKDF2-hashed passwords, personnel code, subject, classes, grades); teacher dashboard and attendance entry.
- Attendance workflow: teachers record present/absent/late/justified with duplicate prevention; deputy approval/rejection with audit trail; approved absences only flow to SMS.
- SMS gateway configuration (provider, API key, sender, template, phone validation) with honest "awaiting external credentials" state — never fakes delivery.
- Parent dashboard showing only verified linked children (attendance, approved absences, grades).
- Video management and student video library with real link/embed playback.
- Registration now captures grade, track, school, class and parent phone.

### Fixed
- Replaced `DropdownButtonFormField.initialValue` with `value` (project's known compile error).
- Removed `firstOrNull` usages that would require `package:collection` (Dart 3.3 SDK constraint).
- Parent dashboard now uses `gradeAverage` (matches `ChildSummary` API).

### Security
- Teacher passwords stored as PBKDF2-HMAC-SHA256 hashes, never plaintext.
- No shared default admin credentials introduced; teacher accounts are created by admins.

### Important limitations
- Still an offline Flutter application; no live backend.
- The curriculum catalog is compiled offline and is NOT yet verified against official sources; admins must review and flip the verified flag.
- No Android SDK in the sandbox, so analyze/test/build could not be executed here; run in a Flutter-enabled environment/CI.
- The About page is intentionally unchanged (product rule).

## 11.0.0+11 — Daneshyar 11 VIP

### Added
- Real per-role authentication: salted PBKDF2-HMAC-SHA256 credentials stored per role (no more plain-text 4-digit PIN comparison).
- Secure password change for every workspace role, plus a manager-only credential reset (organization manager verifies their own password first).
- Login lockout: 5 failed attempts lock the role for 5 minutes; remaining attempts are shown after each failure.
- Verified parent-child link: parents confirm the child's real student account (username + password) instead of typing a name manually; verified links are stored locally.
- Parent read-only dashboard per verified child: grade average (out of 20), recent grades, attendance records matched from school records and presence percentage.
- Read-only, side-effect-free student credential verification and per-student data access on `StorageService` (parent verification never switches the active account).

### Fixed
- Six analyzer errors that broke compilation: `DialogThemeData` → `DialogTheme`, `Color.withValues` → `withOpacity`, `DropdownButtonFormField.initialValue` → `value`.
- Removed all unused imports (analyzer now reports 0 errors / 0 warnings).
- Version constants, pubspec and VERSION updated consistently to 11.0.0+11 (workspace and backup screens now say نسخه ۱۱).

### Security
- Role passwords hashed with PBKDF2-HMAC-SHA256 (20,000 iterations, random salt); the legacy demo PINs seed the local credential on first login so v10 installs keep working and can be hardened immediately.
- Failed-attempt limiting and cooldown stored locally; success resets the counters.
- Parent access to child data requires verification of that child's account credentials; no other students' data is reachable.

### Important limitations
- Still an offline Flutter application: no live backend, PostgreSQL, server-side authorization, or cloud backup is included in this release. `apps/backend` remains a design document.
- The legacy demo PINs still exist as a one-time migration seed and are printed in the README; change each role password after first login.
- The About page is intentionally unchanged (product rule), so its displayed version string remains 10.0.0.
- Android release build must run in CI (`build-apk.yml`); no Android SDK is available in the development sandbox.

## 10.0.0+10 — Daneshyar 10 VIP

### Added
- Academic-year management with a single active year.
- Local administrator dashboard and attendance summary reports.
- Local JSON backup and restore for SharedPreferences data.
- Academic-year identifier on newly created attendance records.
- Initial multi-school and backend architecture documentation plus a responsive Next.js RTL admin-web UI scaffold.
- Local audit history for teacher and attendance create/update/delete actions.
- Automated tests for teacher/attendance storage migration and corruption preservation.

### Fixed and hardened
- Centralized migration of v9 teacher and attendance records into v10 storage keys.
- Preserved malformed local JSON before returning an empty result.
- Reported storage failures instead of silently treating writes as successful.
- Added duplicate teacher detection and success/failure feedback.
- Added rollback in teacher and attendance edits/deletes when persistence fails.
- Validated attendance form before closing it.
- Guarded against missing teachers, empty class lists, and invalid dropdown values.
- Restricted teacher attendance views and new attendance entries to the teacher matching the signed-in display name.
- Applied authentication checks to all `/admin/*` routes, including newly added pages.

### Important limitations
- Version 10 remains an offline Flutter application. No live backend, PostgreSQL database, cloud backup, or functioning web admin portal is included yet.
- Local demo role passwords remain embedded for offline testing and must not be used for real school data.
- Flutter analyze, Android release build, and on-device tests must be run in Flutter-enabled CI/device environments before production use.
