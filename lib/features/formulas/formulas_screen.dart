// ===== Formulas screen: searchable list of math/physics formulas =====
import 'package:flutter/material.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/state_widgets.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/text_styles.dart';
import '../../data/models/formula.dart';
import '../../data/models/subject.dart';
import '../../data/seed/seed_data.dart';

class FormulasScreen extends StatefulWidget {
  const FormulasScreen({super.key});

  @override
  State<FormulasScreen> createState() => _FormulasScreenState();
}

class _FormulasScreenState extends State<FormulasScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Formula> get _allFormulas => [
        const Formula(id: 'fm1', subjectId: 'math', name: 'مجموع دنباله حسابی', expression: 'Sn = n/2 × (a₁ + an)', description: 'مجموع n جمله‌ی اول دنباله‌ی حسابی.'),
        const Formula(id: 'fm2', subjectId: 'math', name: 'مجموع دنباله هندسی', expression: 'Sn = a₁ × (1 - rⁿ) / (1 - r)', description: 'برای r ≠ 1.'),
        const Formula(id: 'fm3', subjectId: 'math', name: 'حل معادله درجه دوم', expression: 'x = (-b ± √(b²-4ac)) / 2a', description: 'ریشه‌های معادله‌ی ax² + bx + c = 0.'),
        const Formula(id: 'fp1', subjectId: 'physics', name: 'سرعت', expression: 'v = d / t', description: 'سرعت = جابه‌جایی ÷ زمان.'),
        const Formula(id: 'fp2', subjectId: 'physics', name: 'شتاب', expression: 'a = (v - v₀) / t', description: 'تغییر سرعت بر زمان.'),
        const Formula(id: 'fp3', subjectId: 'physics', name: 'نیرو', expression: 'F = m × a', description: 'نیروتون قانون دوم نیوتن.'),
        const Formula(id: 'fc1', subjectId: 'chemistry', name: 'چگالی', expression: 'ρ = m / V', description: 'جرم بر حجم.'),
        const Formula(id: 'fb1', subjectId: 'biology', name: 'قانون هاردی-واینبرگ', expression: 'p² + 2pq + q² = 1', description: 'فراوانی alleles در جمعیت.'),
      ];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    final list = q.isEmpty
        ? _allFormulas
        : _allFormulas
            .where((f) => f.name.contains(q) || f.expression.contains(q))
            .toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('فرمول‌نامه'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'جست‌وجوی فرمول...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, color: AppColors.textMuted),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            const EmptyState(
              icon: Icons.functions_rounded,
              title: 'فرمولی پیدا نشد',
              message: 'کلمه دیگری را جست‌وجو کن.',
            )
          else
            ...list.map((f) {
              final subject = _findSubject(f.subjectId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: subject.color.withOpacity(0.20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40, height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: subject.color.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(subject.icon, color: subject.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(f.name,
                                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: subject.color.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(subject.title,
                                      style: AppTextStyles.caption.copyWith(fontSize: 10, color: subject.color)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.bgAlt,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.stroke),
                              ),
                              child: Text(
                                f.expression,
                                style: AppTextStyles.body.copyWith(
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: subject.color,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            if (f.description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(f.description, style: AppTextStyles.caption),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 8),
          Text(
            'فرمول‌های شیمی، زیست و عربی در بروزرسانی بعدی گسترش می‌یابند.',
            style: AppTextStyles.caption.copyWith(fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Subject _findSubject(String id) {
    return SeedData.subjects().firstWhere(
      (s) => s.id == id,
      orElse: () => SeedData.subjects().first,
    );
  }
}
