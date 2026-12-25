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

  String get _roleTip => switch (widget.role) {
    'student' => 'برای شروع، از کارت درس‌ها وارد فصل شو؛ ابزارهای مطالعه هم در دسترسی سریع هستند.',
    'teacher' => 'از فهرست کلاس‌ها شروع کن؛ سپس محتوا، تکلیف و حضور و غیاب کلاس خودت را مدیریت کن.',
    'deputy' => 'گزارش‌های حضور و غیاب را بررسی کن و موارد نیازمند تأیید را از بخش مربوطه پیگیری کن.',
    'school_manager' => 'ابتدا اطلاعات مدرسه و کلاس‌ها را تکمیل کن؛ بعد حساب معلم‌ها و دسترسی‌ها را بساز.',
    'organization_manager' || 'admin' => 'از بخش مدارس و مدیران، مدرسه بساز و برای هر مدیر نام کاربری و کد پرسنلی جدا صادر کن.',
    _ => 'از کارت‌های هر بخش استفاده کن؛ راهنماهای همان صفحه مسیر انجام کار را نشان می‌دهند.',
  };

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
          const SizedBox(height: 7),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.touch_app_rounded, size: 15, color: look.color),
            const SizedBox(width: 5),
            Expanded(child: Text(_roleTip, style: TextStyle(fontSize: 11, color: look.color.withOpacity(.95), height: 1.45))),
          ]),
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
    width: 82,
    height: 92,
    child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Positioned(bottom: 0, child: Container(
        width: 54, height: 39,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(.95), color.withOpacity(.48)]),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withOpacity(.42)),
          boxShadow: [BoxShadow(color: color.withOpacity(.18), blurRadius: 12)],
        ),
        child: Icon(outfit, color: Colors.white, size: 23),
      )),
      Positioned(top: 5, child: Container(
        width: 61, height: 59,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [const Color(0xFF34445F), const Color(0xFF151D32)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(.9), width: 2),
          boxShadow: [BoxShadow(color: color.withOpacity(.25), blurRadius: 13)],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Positioned(top: -9, child: Container(width: 3, height: 12, color: color)),
          Positioned(top: -1, child: Icon(Icons.circle, size: 8, color: color)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _RobotEye(color: color), const SizedBox(width: 12), _RobotEye(color: color),
          ]),
          Positioned(bottom: 9, child: Container(width: 18, height: 3,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)))),
        ]),
      )),
      Positioned(right: -1, bottom: 14, child: Transform.rotate(
        angle: -.55,
        child: Icon(Icons.touch_app_rounded, color: color, size: 25),
      )),
      Positioned(left: 0, top: 0, child: Icon(Icons.auto_awesome_rounded, color: color, size: 14)),
    ]),
  );
}

class _RobotEye extends StatelessWidget {
  const _RobotEye({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 10, height: 13,
    decoration: BoxDecoration(
      color: color.withOpacity(.16),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: color, width: 1.4),
      boxShadow: [BoxShadow(color: color.withOpacity(.3), blurRadius: 5)],
    ),
  );
}

  const _DanaEye();
  @override
  Widget build(BuildContext context) => Container(
    width: 11, height: 13,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
    child: Center(child: Container(width: 5, height: 7, decoration: const BoxDecoration(color: Color(0xFF5364A8), shape: BoxShape.circle))),
  );
}
