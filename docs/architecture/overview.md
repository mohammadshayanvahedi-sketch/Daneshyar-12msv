# Daneshyar multi-school architecture

## Decision

Start with a modular monolith backend. Do not split into microservices until measured operational needs justify it.

## Applications

- `apps/mobile`: existing Flutter Android application (offline in v10).
- `apps/admin-web`: planned Next.js administrator portal; no connected implementation in v10.
- `apps/backend`: planned NestJS API; no running backend in v10.

## Tenant model

A user may belong to more than one school and may have a different role in each school. Therefore, roles belong to `school_memberships`, not directly to the global user record.

Every school-owned row must include `school_id`. The server must derive permitted school IDs from the authenticated session and membership records. Never trust a client-supplied `school_id` as proof of access.

Use PostgreSQL Row Level Security as defense in depth, alongside service-level authorization and tests that attempt cross-school reads and writes.

## Initial modules

1. Identity and memberships
2. Organizations and schools
3. Academic years, grades, classes, subjects, enrollments
4. Teacher and staff directory
5. Attendance
6. Exams, grades, report cards
7. Educational content
8. Notices and messaging
9. Audit events
10. Subscription and billing (later milestone)

## Offline synchronization

The mobile client will maintain a local operation queue with stable operation IDs, timestamps, entity versions, and retry metadata. The server remains authoritative for permissions and final conflict resolution. Administrative role changes and subscription/payment actions must not be treated as offline-authoritative operations.
