import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../data/models/curriculum.dart';

/// Subtle grade/track identity watermark used behind curriculum pages.
/// It is intentionally low-contrast so it never competes with reading.
class AcademicBackdrop extends StatelessWidget {
  const AcademicBackdrop({
    super.key,
    required this.grade,
    required this.track,
  });

  final AcademicGrade grade;
  final AcademicTrack track;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final IconData mainIcon;
    final IconData secondaryIcon;
    final String motif;
    switch (track) {
      case AcademicTrack.experimental:
        accent = const Color(0xFF00F0FF);
        mainIcon = Icons.biotech_rounded;
        secondaryIcon = Icons.medical_services_outlined;
        motif = 'DNA  •  ⚕  •  BIO';
      case AcademicTrack.math:
        accent = const Color(0xFFBC6CFF);
        mainIcon = Icons.functions_rounded;
        secondaryIcon = Icons.architecture_rounded;
        motif = 'π  •  ∑  •  √';
      case AcademicTrack.humanities:
        accent = const Color(0xFFFF5CA8);
        mainIcon = Icons.gavel_rounded;
        secondaryIcon = Icons.account_balance_rounded;
        motif = '§  •  ⚖  •  LAW';
    }
    final gradeOffset = grade.number == 10 ? 0.0 : grade.number == 11 ? 12.0 : 24.0;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          children: [
            Positioned(
              top: 72 + gradeOffset,
              left: -42,
              child: Transform.rotate(
                angle: -.22,
                child: Icon(mainIcon, size: 210,
                    color: accent.withOpacity(.035)),
              ),
            ),
            Positioned(
              bottom: 92 + gradeOffset,
              right: -28,
              child: Transform.rotate(
                angle: .16,
                child: Icon(secondaryIcon, size: 164,
                    color: accent.withOpacity(.032)),
              ),
            ),
            Positioned(
              top: 150 + gradeOffset,
              right: 16,
              child: Text(motif,
                style: TextStyle(
                  color: accent.withOpacity(.055),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ),
            Positioned(
              bottom: 32,
              left: 18,
              child: Text('GRADE ${grade.number}',
                style: TextStyle(
                  color: AppColors.textSecondary.withOpacity(.045),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
