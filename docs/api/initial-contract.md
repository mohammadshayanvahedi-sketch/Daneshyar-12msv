# Initial API contract (design only)

Base path: `/api/v1`

## Identity

- `POST /auth/login`
- `POST /auth/refresh`
- `POST /auth/logout`
- `GET /me`
- `GET /me/schools`
- `POST /me/active-school`

## School administration

- `GET /schools/:schoolId/academic-years`
- `POST /schools/:schoolId/academic-years`
- `GET /schools/:schoolId/teachers`
- `POST /schools/:schoolId/teachers`
- `PATCH /schools/:schoolId/teachers/:teacherId`
- `GET /schools/:schoolId/attendance`
- `POST /schools/:schoolId/attendance/sessions`
- `POST /schools/:schoolId/attendance/records:batch`
- `GET /schools/:schoolId/reports/attendance`

Every route requires authentication and server-side membership/role checks. `schoolId` in the URL is a selector only; it is not authorization. The server must verify that the authenticated user has the required membership and permission for that school.

Offline sync endpoints and conflict rules must be specified before enabling multi-device writes. This document does not imply that these endpoints exist yet.
