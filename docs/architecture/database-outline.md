# Initial PostgreSQL entity outline

```text
organizations
  id, name, status, created_at

schools
  id, organization_id, name, timezone, status, created_at

users
  id, phone, email, display_name, password_hash, status, created_at

school_memberships
  id, user_id, school_id, role, status, created_at

academic_years
  id, school_id, title, starts_on, ends_on, is_active

classes
  id, school_id, academic_year_id, grade, major, name

subjects
  id, school_id, title, code

teacher_profiles
  id, school_id, user_id, staff_code, subject_id, status

class_teacher_assignments
  id, school_id, academic_year_id, class_id, teacher_id, subject_id

students
  id, school_id, user_id, student_code, status

enrollments
  id, school_id, academic_year_id, student_id, class_id, status

attendance_sessions
  id, school_id, academic_year_id, class_id, subject_id, teacher_id, held_at

attendance_records
  id, school_id, session_id, student_id, status, note, created_by

exams
  id, school_id, academic_year_id, class_id, subject_id, title, held_at

grades
  id, school_id, exam_id, student_id, score, graded_by

audit_events
  id, school_id, actor_user_id, action, entity_type, entity_id, created_at
```

All school-owned tables must be tenant-scoped. Add foreign keys, uniqueness constraints, indexes, and RLS policies before production. This outline is a design document, not a migrated or deployed database.
