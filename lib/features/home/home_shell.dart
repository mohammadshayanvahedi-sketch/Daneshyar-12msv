// ===== Home shell: bottom navigation + tabbed pages =====
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import 'home_screen.dart';
import '../subjects/subjects_list_screen.dart';
import '../exams/exams_screen.dart';
import '../profile/profile_screen.dart';
import '../admin/admin_dashboard.dart';
import '../admin/local_management_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(roleProvider);
    final isAdmin = role == 'admin';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: ref.watch(bgGradientProvider),
        ),
      ),
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: IndexedStack(
            index: _tab,
            children: [
              const HomeScreen(),
              const SubjectsListScreen(),
              const ExamsScreen(),
              isAdmin ? const AdminDashboard() : const ProfileScreen(),
              if (!isAdmin) const StudentToolsScreen() else const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_rounded),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'خانه',
              ),
              const NavigationDestination(
                icon: Icon(Icons.menu_book_rounded),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'درس‌ها',
              ),
              const NavigationDestination(
                icon: Icon(Icons.quiz_rounded),
                selectedIcon: Icon(Icons.quiz_rounded),
                label: 'آزمون',
              ),
              NavigationDestination(
                icon: Icon(isAdmin
                    ? Icons.admin_panel_settings_rounded
                    : Icons.person_rounded),
                selectedIcon: Icon(isAdmin
                    ? Icons.admin_panel_settings_rounded
                    : Icons.person_rounded),
                label: isAdmin ? 'مدیریت' : 'پروفایل',
              ),
              if (!isAdmin) const NavigationDestination(
                icon: Icon(Icons.widgets_rounded),
                selectedIcon: Icon(Icons.widgets_rounded),
                label: 'امکانات',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Default fallback widget when a route is opened outside the shell.
/// Unused here but kept for completeness in case the router expands.
// ignore: unused_element
class _ShellFallback extends StatelessWidget {
  const _ShellFallback();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: Text('Loading...')),
      );
}
