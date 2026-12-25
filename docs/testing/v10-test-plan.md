# Daneshyar 10 VIP — manual acceptance checklist

Run this checklist on a real Android device after `flutter pub get`, `flutter analyze`, `flutter test`, and a successful release build.

## Teacher management

- [ ] Sign in as school manager and open Teacher Management.
- [ ] Add a teacher with name, subject, and one or more comma-separated classes.
- [ ] Confirm the success message and the new teacher card/table row.
- [ ] Leave the page and reopen it; confirm the teacher remains.
- [ ] Try to add the same name + subject again; confirm duplicate warning.
- [ ] Edit the teacher and verify the updated values persist after reopening.
- [ ] Delete a teacher; confirm the teacher is removed and historical attendance remains.
- [ ] Force a storage failure if possible and verify the in-memory list rolls back.

## Attendance

- [ ] Register an attendance row for each status: present, absent, late, excused.
- [ ] Verify a blank student name or missing class cannot be submitted.
- [ ] Verify a teacher with no assigned class cannot create an attendance row.
- [ ] Verify duplicate student/class/teacher/day/session entries are rejected.
- [ ] Edit a status and delete a row; verify persistence after reopening.
- [ ] Sign in as a teacher and verify only rows linked to the teacher's matching display name appear.
- [ ] Sign in as a student/parent and verify only the linked student's rows appear.

## Migration

- [ ] Install v10 over a copy of v9 data (never use the only copy of production data).
- [ ] Verify v9 teacher IDs remain unchanged in v10.
- [ ] Verify attendance teacherId values still point to the migrated teachers.
- [ ] Verify old v9 keys remain present after migration.
- [ ] Verify migration runs once and does not duplicate records on later launches.

## Academic year, reports, backup

- [ ] Add two academic years and set one active.
- [ ] Verify only one year is active after each selection.
- [ ] Create attendance and verify it stores the active academicYearId.
- [ ] Verify dashboard counts and attendance status totals match stored records.
- [ ] Export a backup file and confirm it is a valid JSON file.
- [ ] Restore the backup on a disposable test install and verify records/settings return.
- [ ] Verify invalid or unrelated JSON files are rejected.

## Security and release readiness

- [ ] Verify non-admin roles cannot open any `/admin/*` route.
- [ ] Verify the About page and creator signature remain unchanged.
- [ ] Verify the Android applicationId remains unchanged so v9-to-v10 upgrade is possible.
- [ ] Do not use demo role passwords or local-only authorization for real school data.
- [ ] Do not publish this offline build as the multi-school online product.

## Web preview

- [ ] Run `npm install` and `npm run build` in `apps/admin-web` with Node.js 20.9 or newer.
- [ ] Verify RTL layout at desktop and mobile widths.
- [ ] Confirm the preview clearly shows that it is not connected to a live backend.

## Not covered by v10 yet

- Official school-wide report cards for multiple students; the existing gradebook is still local to the active student account.

- Multi-school server authorization and tenant isolation.
- Real backend, PostgreSQL, online sync, cloud backup, and connected web admin portal.
- Production signing keystore and store-ready release pipeline.
