import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class DanaGuide extends StatefulWidget {
  const DanaGuide({super.key, required this.role, required this.message});
  final String role;
  final String message;

  @override
  State<DanaGuide> createState() => _DanaGuideState();
}

class _DanaGuideState extends State<DanaGuide> {
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entered = true);
    });
  }

  ({String title, String subtitle, IconData outfit, Color color, bool right}) get _look {
    switch (widget.role) {
      case 'student':
        return (title: 'دانا', subtitle: 'همراه یادگیری', outfit: Icons.backpack_rounded, color: AppColors.blue, right: true);
      case 'teacher':
        return (title: 'دانا', subtitle: 'دستیار معلم', outfit: Icons.menu_book_rounded, color: AppColors.purple, right: false);
      case 'deputy':
        return (title: 'دانا', subtitle: 'دستیار معاون', outfit: Icons.fact_check_rounded, color: AppColors.success, right: true);
      case 'school_manager':
        return (title: 'دانا', subtitle: 'دستیار مدیر', outfit: Icons.work_rounded, color: AppColors.warning, right: false);
      case 'organization_manager':
      case 'admin':
        return (title: 'دانا', subtitle: 'مدیریت سازمان', outfit: Icons.business_center_rounded, color: AppColors.persian, right: true);
      default:
        return (title: 'دانا', subtitle: 'راهنمای خانواده', outfit: Icons.favorite_rounded, color: AppColors.blue, right: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = _look;
    final avatar = AnimatedSlide(
      offset: _entered ? Offset.zero : Offset(look.right ? -0.8 : 0.8, 0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: _entered ? 1 : 0,
        duration: const Duration(milliseconds: 350),
        child: _DanaCharacter(color: look.color, outfit: look.outfit),
      ),
    );
    final bubble = Expanded(child: AnimatedOpacity(
      opacity: _entered ? 1 : 0,
      duration: const Duration(milliseconds: 550),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: look.color.withOpacity(.34)),
          boxShadow: [BoxShadow(color: look.color.withOpacity(.09), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${look.title} • ${look.subtitle}', style: TextStyle(fontWeight: FontWeight.w800, color: look.color, fontSize: 12)),
            const Spacer(),
            Icon(Icons.tips_and_updates_outlined, size: 15, color: look.color),
          ]),
          const SizedBox(height: 5),
          Text(widget.message, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.55)),
        ]),
      ),
    ));
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: look.right ? [bubble, const SizedBox(width: 9), avatar] : [avatar, const SizedBox(width: 9), bubble],
      ),
    );
  }
}

class _DanaCharacter extends StatelessWidget {
  const _DanaCharacter({required this.color, required this.outfit});
  final Color color;
  final IconData outfit;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 66,
    height: 78,
    child: Stack(alignment: Alignment.topCenter, children: [
      Positioned(bottom: 0, child: Container(
        width: 48, height: 34,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(.95), color.withOpacity(.58)]),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18), bottom: Radius.circular(12)),
          border: Border.all(color: Colors.white.withOpacity(.5), width: 1.5),
        ),
        child: Icon(outfit, color: Colors.white, size: 20),
      )),
      Positioned(top: 0, child: Container(
        width: 58, height: 58,
        decoration: BoxDecoration(
          color: const Color(0xFFFFE6D5),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [BoxShadow(color: color.withOpacity(.25), blurRadius: 9, offset: const Offset(0, 3))],
        ),
        child: Stack(children: [
          Positioned(top: 4, left: 7, right: 7, child: Container(
            height: 15,
            decoration: BoxDecoration(
              color: const Color(0xFF39283B),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18), bottom: Radius.circular(8)),
            ),
          )),
          const Positioned(top: 24, left: 12, child: _DanaEye()),
          const Positioned(top: 24, right: 12, child: _DanaEye()),
          Positioned(bottom: 9, left: 0, right: 0, child: Center(child: Container(
            width: 9, height: 4,
            decoration: BoxDecoration(color: const Color(0xFF9B5361), borderRadius: BorderRadius.circular(5)),
          ))),
          Positioned(bottom: 8, left: 4, child: Container(width: 8, height: 5, decoration: BoxDecoration(color: const Color(0xFFFFA0A0).withOpacity(.65), borderRadius: BorderRadius.circular(8)))),
          Positioned(bottom: 8, right: 4, child: Container(width: 8, height: 5, decoration: BoxDecoration(color: const Color(0xFFFFA0A0).withOpacity(.65), borderRadius: BorderRadius.circular(8)))),
        ]),
      )),
      Positioned(top: 1, right: 3, child: Icon(Icons.star_rounded, color: color, size: 15)),
    ]),
  );
}

class _DanaEye extends StatelessWidget {
  const _DanaEye();
  @override
  Widget build(BuildContext context) => Container(
    width: 11, height: 13,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
    child: Center(child: Container(width: 5, height: 7, decoration: const BoxDecoration(color: Color(0xFF5364A8), shape: BoxShape.circle))),
  );
}
