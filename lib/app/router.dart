
// ===== App router: go_router config =====
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import '../data/models/teacher.dart';
import '../features/auth/role_selection_screen.dart';
import '../features/auth/student_accounts_screen.dart';
import '../features/student_tools/academic_tools_screen.dart';
import '../features/auth/role_login_screen.dart';
import '../features/roles/workspace_dashboard.dart';
import '../features/roles/parent_link_screen.dart';
import '../features/home/home_shell.dart';
import '../features/subjects/subjects_list_screen.dart';
import '../features/tasks/tasks_screen.dart';
import '../features/exams/exams_screen.dart';
import '../features/planner/planner_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/flashcards/flashcards_screen.dart';
import '../features/formulas/formulas_screen.dart';
import '../features/focus_timer/focus_timer_screen.dart';
import '../features/music/music_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/about/about_screen.dart';
import '../features/coming_soon/coming_soon_screen.dart';
import '../features/admin/admin_dashboard.dart';
import '../features/content/admin_content_screen.dart';
import '../features/content/content_reader_screen.dart';
import '../features/content/pdf_reader_screen.dart';
import '../features/admin/local_management_screen.dart';

// Prevent duplicate TeacherManagementScreen import.
// All other classes from this file remain available.
import '../features/admin/school_management_screens.dart'
    hide TeacherManagementScreen;

import '../features/admin/role_permissions_screen.dart';
import '../features/admin/academic_year_screen.dart';
import '../features/admin/admin_insights_screen.dart';
import '../features/admin/backup_restore_screen.dart';
import '../features/admin/audit_log_screen.dart';
import '../features/curriculum/curriculum_browser_screen.dart';
import '../features/curriculum/curriculum_subject_screen.dart';
import '../features/curriculum/curriculum_lesson_screen.dart';
import '../features/teacher/teacher_dashboard.dart';
import '../features/teacher/attendance_entry_screen.dart';
import '../features/deputy/attendance_approval_screen.dart';
import '../features/deputy/deputy_dashboard.dart';
import '../data/models/deputy.dart';
import '../features/admin/deputy_management_screen.dart';

// The dedicated teacher management screen is the only source
// of TeacherManagementScreen in this router.
import '../features/admin/teacher_management_screen.dart';
import '../features/admin/server_connection_screen.dart';
import '../features/admin/offline_school_hub_screen.dart';

import '../features/admin/curriculum_admin_screen.dart';
import '../features/admin/video_management_screen.dart';
import '../features/admin/sms_config_screen.dart';
import '../features/video/video_library_screen.dart';
import '../features/parent/parent_dashboard_screen.dart';
import '../features/achievements/achievements_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final role = ref.watch(roleProvider);
  final activeStudentId = ref.watch(activeStudentIdProvider);
  final adminAuthed = ref.watch(adminAuthedProvider);
  final currentTeacherId = ref.watch(currentTeacherIdProvider);
  final currentDeputyId = ref.watch(currentDeputyIdProvider);
  final deputies = ref.watch(deputiesProvider);
  final rolePermissions = ref.watch(rolePermissionsProvider);

  return GoRouter(
    initialLocation: '/role',
    debugLogDiagnostics: false,

    redirect: (context, state) {
      final loc = state.uri.path;
      if (loc == '/role/login' &&
          state.uri.queryParameters['role'] == 'teacher') {
        return '/teacher';
      }
      if (loc == '/role/login' &&
          state.uri.queryParameters['role'] == 'deputy') {
        return '/deputy';
      }


      // Role selection is available before a role is chosen.
      if (loc == '/role') {
        if (role == null) return null;

        if (role == 'student') {
          return activeStudentId == null ? '/accounts' : '/home';
        }

        if (role == 'teacher') {
          return currentTeacherId == null
              ? '/teacher'
              : '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId!)}';
        }
        if (role == 'deputy') {
          return currentDeputyId == null
              ? '/deputy'
              : '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId!)}';
        }

        if (!adminAuthed) return '/role/login?role=$role';

        return (role == 'school_manager' ||
                role == 'organization_manager')
            ? '/admin'
            : '/workspace';
      }

      // Require role selection.
      if (role == null &&
          loc != '/admin/login' &&
          loc != '/role/login') {
        return '/role';
      }

      // Protect every administrative route, including newly added modules.
      if (loc.startsWith('/admin') && loc != '/admin/login') {
        if (role != 'school_manager' &&
            role != 'organization_manager' &&
            role != 'admin') {
          return '/role';
        }

        if (!adminAuthed) return '/role/login?role=$role';
      }

      if (loc == '/admin/schools' && role != 'organization_manager') {
        return '/admin';
      }

      if (loc == '/admin/permissions') {
        if (role != 'organization_manager' || !adminAuthed) {
          return '/admin';
        }
      }

      if (loc == '/parent/link' &&
          (role != 'parent' || !adminAuthed)) {
        return '/workspace';
      }

      if (loc.startsWith('/teacher')) {
        if (role != 'teacher') return '/role';
        if (loc == '/teacher' && currentTeacherId == null) return null;
        if (currentTeacherId == null) return '/teacher';

        if (loc == '/teacher') {
          return '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
        }
        if (loc == '/teacher/panel') {
          final requestedId = state.uri.queryParameters['id'] ?? '';
          if (requestedId != currentTeacherId) return '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
        }
        if (loc == '/teacher/attendance') {
          final requestedId = state.uri.queryParameters['teacher'] ?? '';
          if (requestedId != currentTeacherId) return '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
          final teacher = ref.read(teachersProvider).where((t) => t.id == currentTeacherId);
          if (teacher.isEmpty || !teacher.first.permissions.contains('attendance')) {
            return '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
          }
        }
        final module = switch (loc) {
          '/teacher/curriculum' => 'curriculum',
          '/teacher/resources' => 'resources',
          '/teacher/videos' => 'videos',
          '/teacher/timetable' => 'timetable',
          _ => null,
        };
        if (module != null) {
          final teacher = ref.read(teachersProvider).where((t) => t.id == currentTeacherId);
          if (teacher.isEmpty || !teacher.first.permissions.contains(module)) {
            return '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
          }
        }
      }

      if (loc.startsWith('/deputy')) {
        if (role != 'deputy') return '/role';
        if (loc == '/deputy' && currentDeputyId == null) return null;
        if (currentDeputyId == null) return '/deputy';
        if (loc == '/deputy') {
          return '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId)}';
        }
        if (loc == '/deputy/panel') {
          final requestedId = state.uri.queryParameters['id'] ?? '';
          if (requestedId != currentDeputyId) {
            return '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId)}';
          }
        }
        final deputy = deputies.where((item) => item.id == currentDeputyId);
        if (deputy.isEmpty || !deputy.first.isActive) return '/deputy';
      }

      if (loc == '/attendance/approval' && role == 'deputy') {
        final deputy = currentDeputyId == null
            ? <DeputyAccount>[]
            : deputies.where((item) => item.id == currentDeputyId).toList();
        if (deputy.isEmpty || !deputy.first.permissions.contains('attendance')) {
          return currentDeputyId == null
              ? '/deputy'
              : '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId)}';
        }
      }

      if (loc == '/workspace' && role == 'deputy') {
        return currentDeputyId == null
            ? '/deputy'
            : '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId)}';
      }

      if (loc == '/workspace' && role == 'teacher') {
        return currentTeacherId == null
            ? '/teacher'
            : '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
      }

      if (loc == '/workspace') {
        if (role != 'teacher' &&
            role != 'deputy' &&
            role != 'parent') {
          return '/role';
        }

        if (role != 'deputy' && !adminAuthed) {
          return '/role/login?role=$role';
        }
      }

      if (loc.startsWith('/manage/') &&
          role != 'student' &&
          role != 'teacher' &&
          role != 'deputy' &&
          !adminAuthed) {
        return role == 'teacher' ? '/teacher' : '/role/login?role=$role';
      }

      if (loc.startsWith('/manage/') && role == 'deputy') {
        final module = loc.split('/').last;
        final deputy = currentDeputyId == null
            ? <DeputyAccount>[]
            : deputies.where((item) => item.id == currentDeputyId).toList();
        if (deputy.isEmpty || !deputy.first.permissions.contains(module)) {
          return currentDeputyId == null
              ? '/deputy'
              : '/deputy/panel?id=${Uri.encodeComponent(currentDeputyId)}';
        }
      }

      if (loc.startsWith('/manage/') && role == 'teacher') {
        final module = loc.split('/').last;
        final teacher = currentTeacherId == null
            ? <TeacherAccount>[]
            : ref.read(teachersProvider).where((t) => t.id == currentTeacherId).toList();
        if (teacher.isEmpty || !teacher.first.permissions.contains(module)) {
          return currentTeacherId == null
              ? '/teacher'
              : '/teacher/panel?id=${Uri.encodeComponent(currentTeacherId)}';
        }
      }

      if (loc.startsWith('/manage/') &&
          role != null &&
          role != 'teacher' &&
          role != 'deputy' &&
          !_roleCanAccessModule(
            role,
            loc.split('/').last,
            rolePermissions,
          )) {
        if (role == 'student') return '/home';

        return (role == 'school_manager' ||
                role == 'organization_manager')
            ? '/admin'
            : '/workspace';
      }

      // Prevent an already authenticated admin from reopening login.
      if (loc == '/admin/login' &&
          adminAuthed &&
          (role == 'school_manager' ||
              role == 'organization_manager' ||
              role == 'admin')) {
        return '/admin';
      }

      return null;
    },

    routes: [
      GoRoute(
        path: '/role',
        builder: (_, __) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/accounts',
        builder: (_, state) => StudentAccountsScreen(
          forceChooser: state.uri.queryParameters['switch'] == '1',
        ),
      ),
      GoRoute(
        path: '/grades',
        builder: (_, __) => const GradebookScreen(),
      ),
      GoRoute(
        path: '/exam-calendar',
        builder: (_, __) => const ExamCalendarScreen(),
      ),
      GoRoute(
        path: '/study-assistant',
        builder: (_, __) => const OfflineStudyAssistantScreen(),
      ),
      GoRoute(
        path: '/admin/login',
        builder: (_, state) => RoleLoginScreen(
          role: state.uri.queryParameters['role'] ??
              'organization_manager',
        ),
      ),
      GoRoute(
        path: '/role/login',
        builder: (_, state) => RoleLoginScreen(
          role: state.uri.queryParameters['role'] ?? 'teacher',
        ),
      ),
      GoRoute(
        path: '/parent/link',
        builder: (_, __) => const ParentLinkScreen(),
      ),
      GoRoute(
        path: '/workspace',
        builder: (_, __) => const WorkspaceDashboard(),
      ),
      GoRoute(
        path: '/manage/:module',
        builder: (_, state) {
          final module =
              state.pathParameters['module'] ?? 'general';

          if (module == 'teachers') {
            return const TeacherManagementScreen();
          }

          if (module == 'attendance') {
            return const AttendanceManagementScreen();
          }

          if (module == 'server') {
            return const ServerConnectionScreen();
          }

          if (module == 'music') {
            return const MusicScreen(showBackButton: true);
          }

          return LocalManagementScreen(module: module);
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminDashboard(),
      ),
      GoRoute(
        path: '/admin/schools',
        builder: (_, __) => const OfflineSchoolHubScreen(),
      ),
      GoRoute(
        path: '/admin/content',
        builder: (_, state) => AdminContentScreen(initialSubjectId: state.uri.queryParameters['subjectId']),
      ),
      GoRoute(
        path: '/admin/permissions',
        builder: (_, __) => const RolePermissionsScreen(),
      ),
      GoRoute(
        path: '/admin/exams',
        builder: (_, __) => const AdminExamsScreen(),
      ),
      GoRoute(
        path: '/admin/academic-year',
        builder: (_, __) => const AcademicYearScreen(),
      ),
      GoRoute(
        path: '/admin/dashboard',
        builder: (_, __) => const AdminInsightsScreen(),
      ),
      GoRoute(
        path: '/admin/reports',
        builder: (_, __) =>
            const AdminInsightsScreen(showReports: true),
      ),
      GoRoute(
        path: '/admin/backup',
        builder: (_, __) => const BackupRestoreScreen(),
      ),
      GoRoute(
        path: '/admin/audit-log',
        builder: (_, __) => const AuditLogScreen(),
      ),
      GoRoute(
        path: '/pdf-reader',
        builder: (_, state) => PdfReaderScreen(
          path: state.uri.queryParameters['path'] ?? '',
          title: state.uri.queryParameters['title'] ?? 'مطالعه PDF',
        ),
      ),
      GoRoute(
        path: '/content',
        builder: (_, state) => ContentReaderScreen(
          subjectId:
              state.uri.queryParameters['subjectId'] ?? '',
          type: state.uri.queryParameters['type'] ?? 'lesson',
          chapterNumber: int.tryParse(
            state.uri.queryParameters['chapter'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/content/:id',
        builder: (_, state) => ContentReaderScreen(
          subjectId:
              state.uri.queryParameters['subjectId'] ?? '',
          type: state.uri.queryParameters['type'] ?? 'lesson',
          contentId: state.pathParameters['id'],
        ),
      ),

      // ----- VIP 12 routes -----
      GoRoute(
        path: '/achievements',
        builder: (_, __) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/curriculum',
        builder: (_, __) => const CurriculumBrowserScreen(),
      ),
      GoRoute(
        path: '/curriculum/subject',
        builder: (_, state) => CurriculumSubjectScreen(
          subjectId: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/curriculum/lesson',
        builder: (_, state) => CurriculumLessonScreen(
          subjectId:
              state.uri.queryParameters['subject'] ?? '',
          chapterNumber: int.tryParse(
                state.uri.queryParameters['chapter'] ?? '',
              ) ??
              0,
          lessonTitle:
              state.uri.queryParameters['lesson'] ?? '',
        ),
      ),
      GoRoute(
        path: '/deputy',
        builder: (_, __) => const DeputyDashboard(),
      ),
      GoRoute(
        path: '/deputy/panel',
        builder: (_, state) => DeputyPanelScreen(
          deputyId: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/admin/deputies',
        builder: (_, __) => const DeputyManagementScreen(),
      ),
      GoRoute(
        path: '/teacher',
        builder: (_, __) => const TeacherDashboard(),
      ),
      GoRoute(
        path: '/teacher/curriculum',
        builder: (_, __) => const CurriculumAdminScreen(),
      ),
      GoRoute(
        path: '/teacher/resources',
        builder: (_, __) => const AdminContentScreen(),
      ),
      GoRoute(
        path: '/teacher/videos',
        builder: (_, __) => const VideoManagementScreen(),
      ),
      GoRoute(
        path: '/teacher/timetable',
        builder: (_, __) => const LocalManagementScreen(module: 'timetable'),
      ),
      GoRoute(
        path: '/teacher/panel',
        builder: (_, state) => TeacherPanelScreen(
          teacherId: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/teacher/attendance',
        builder: (_, state) => AttendanceEntryScreen(
          teacherId:
              state.uri.queryParameters['teacher'] ?? '',
          className:
              state.uri.queryParameters['class'] ?? '',
        ),
      ),
      GoRoute(
        path: '/attendance/approval',
        builder: (_, __) => const AttendanceApprovalScreen(),
      ),
      GoRoute(
        path: '/admin/teachers',
        builder: (_, __) => const TeacherManagementScreen(),
      ),
      GoRoute(
        path: '/admin/curriculum',
        builder: (_, __) => const CurriculumAdminScreen(),
      ),
      GoRoute(
        path: '/admin/videos',
        builder: (_, __) => const VideoManagementScreen(),
      ),
      GoRoute(
        path: '/admin/sms',
        builder: (_, __) => const SmsConfigScreen(),
      ),
      GoRoute(
        path: '/videos',
        builder: (_, __) => const VideoLibraryScreen(),
      ),
      GoRoute(
        path: '/parent/dashboard',
        builder: (_, __) => const ParentDashboardScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeShell(),
      ),
      GoRoute(
        path: '/subjects',
        builder: (_, __) => const SubjectsListScreen(),
      ),
      GoRoute(
        path: '/subjects/:id',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return CurriculumSubjectScreen(subjectId: id);
        },
      ),
      GoRoute(
        path: '/tasks',
        builder: (_, __) => const TasksScreen(),
      ),
      GoRoute(
        path: '/exams',
        builder: (_, __) => const ExamsScreen(),
      ),
      GoRoute(
        path: '/planner',
        builder: (_, __) => const PlannerScreen(),
      ),
      GoRoute(
        path: '/progress',
        builder: (_, __) => const ProgressScreen(),
      ),
      GoRoute(
        path: '/flashcards',
        builder: (_, __) => const FlashcardsScreen(),
      ),
      GoRoute(
        path: '/formulas',
        builder: (_, __) => const FormulasScreen(),
      ),
      GoRoute(
        path: '/focus',
        builder: (_, __) => const FocusTimerScreen(),
      ),
      GoRoute(
        path: '/music',
        builder: (_, __) => const MusicScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (_, __) => const AboutScreen(),
      ),
      GoRoute(
        path: '/coming-soon',
        builder: (_, state) {
          final title =
              state.uri.queryParameters['title'] ?? 'به‌زودی';
          final iconParam =
              state.uri.queryParameters['icon'];
          final icon = _parseIcon(iconParam);

          return ComingSoonScreen(
            title: title,
            icon: icon,
          );
        },
      ),
    ],

    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('مسیر یافت نشد: ${state.uri.path}'),
      ),
    ),
  );
});

bool _roleCanAccessModule(
  String role,
  String module,
  Map<String, Set<String>> permissions,
) {
  // Students may use only their own learning workspace; management modules are denied.
  if (role == 'student') return false;

  if (role == 'organization_manager' || role == 'admin') {
    return true;
  }

  if (role == 'school_manager') {
    return !{'general', 'permissions'}.contains(module);
  }

  return permissions[role]?.contains(module) ?? false;
}

IconData _parseIcon(String? name) {
  switch (name) {
    case 'video':
      return Icons.play_circle_outline_rounded;
    case 'note':
      return Icons.picture_as_pdf_rounded;
    case 'quiz':
      return Icons.quiz_rounded;
    case 'school':
      return Icons.school_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}
