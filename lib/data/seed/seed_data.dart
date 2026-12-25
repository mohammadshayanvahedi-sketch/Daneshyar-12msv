// ===== Seed data: 7 subjects with chapters =====
// Chapter structure is fixed; learning content is added locally from the admin panel.

import '../models/subject.dart';
import '../../app/theme/app_colors.dart';

class SeedData {
  SeedData._();

  static List<Subject> subjects() {
    return [
      Subject.fromEnum(
        SubjectId.biology,
        AppColors.biology,
        [
          const Chapter(number: 1, title: 'دنیای زنده'),
          const Chapter(number: 2, title: 'تنوع جانداران'),
          const Chapter(number: 3, title: 'سلول'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.chemistry,
        AppColors.chemistry,
        [
          const Chapter(number: 1, title: 'کیهان، زادگاه الفبای هستی'),
          const Chapter(number: 2, title: 'ماده و تغییرات آن'),
          const Chapter(number: 3, title: 'مخلوط‌ها'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.physics,
        AppColors.physics,
        [
          const Chapter(number: 1, title: 'فیزیک و اندازه‌گیری'),
          const Chapter(number: 2, title: 'ویژگی‌های فیزیکی مواد'),
          const Chapter(number: 3, title: 'حرکت'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.math,
        AppColors.math,
        [
          const Chapter(number: 1, title: 'مجموعه، الگو و دنباله'),
          const Chapter(number: 2, title: 'عبارت‌های جبری و معادله'),
          const Chapter(number: 3, title: 'هندسه و اندازه‌گیری'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.persian,
        AppColors.persian,
        [
          const Chapter(number: 1, title: 'چشمه و سنگ'),
          const Chapter(number: 2, title: 'نگاهی به فلسفه‌ی زبان'),
          const Chapter(number: 3, title: 'داستان و حکایت'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.arabic,
        AppColors.arabic,
        [
          const Chapter(number: 1, title: 'مُراجَعَةُ المَکتَبَة'),
          const Chapter(number: 2, title: 'عِلْمُ الْخَیْر'),
          const Chapter(number: 3, title: 'مُنَاشَدَةُ الْأَدَب'),
        ],
      ),
      Subject.fromEnum(
        SubjectId.english,
        AppColors.english,
        [
          const Chapter(number: 1, title: 'Greetings & Introductions'),
          const Chapter(number: 2, title: 'My Family'),
          const Chapter(number: 3, title: 'Daily Routines'),
        ],
      ),
    ];
  }
}
