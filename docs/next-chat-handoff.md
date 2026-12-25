# Handoff — Daneshyar 10 VIP

## Project baseline

- Source base: uploaded `Daneshyar-9-VIP-main-2.zip`.
- Flutter package: `daneshyar`.
- Version bumped to `10.0.0+10`.
- Android applicationId intentionally remains `com.hamyar.dars_dahom` to preserve upgrade identity.
- Creator signature remains `محمد شایان واحدی`.
- About page content was left intact except the displayed version string.

## Work included in this archive

- v9-to-v10 migration for dedicated teacher and attendance storage.
- Corrupt JSON preservation before returning empty collections.
- Teacher form duplicate check, save feedback, and rollback on failed writes.
- Attendance form validation, safe teacher/class selection, duplicate-session check, rollback on failed writes, and teacher-name scoped local view.
- Local generic management screen validation and rollback improvements.
- Academic-year manager; newly created attendance records carry the active academic-year ID.
- Admin statistics and attendance summary report.
- Local JSON backup/restore with payload validation and rollback attempt on failed restore.
- Local audit history for teacher and attendance create/update/delete.
- Admin route authentication guard covers all `/admin/*` paths.
- Initial Next.js RTL admin-web dashboard shell and web build workflow.
- Multi-school architecture, database outline, API contract, and manual test checklist.

## Must verify in next session

1. Run `flutter pub get`.
2. Run `dart format .`.
3. Run `flutter analyze` and fix every error.
4. Run `flutter test`.
5. Run `flutter build apk --release --split-per-abi`.
6. Run `npm install && npm run build` in `apps/admin-web`.
7. Complete the manual acceptance checklist in `docs/testing/v10-test-plan.md` on Android.
8. Confirm v9 data migration using a copy of real v9 preferences before installing over the user's only data.

## Explicit limitations

- Flutter and Dart SDKs were unavailable in the file-editing environment; Flutter analyze, tests, and Android build were not executed here.
- npm dependency installation timed out in this environment; the Next.js web build was not executed here.
- The Next.js portal is a UI scaffold only, not a connected admin product.
- NestJS and PostgreSQL are architecture plans only; no live backend is included.
- Multi-school tenant isolation, online sync, cloud backup, and server-side authorization are not implemented.
- The manager report currently summarizes local attendance data. The existing gradebook remains local to the active student; official school-wide report cards require a server-side grade model.
- Local demo role passwords remain embedded and must never protect real school data.
- The Android release build currently inherits the existing debug signing configuration. Configure an owner-controlled release keystore before public distribution.
