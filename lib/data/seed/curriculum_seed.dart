// ===== National curriculum seed catalog (VIP 12) =====
// Covers all nine combinations: grades 10/11/12 x three academic tracks.
//
// IMPORTANT — VERIFICATION STATUS:
// This catalog is compiled from general knowledge of the official Iranian
// high-school curriculum. Because this build runs fully offline (no access to
// chap.sch.ir or the official textbook catalog), NO entry is marked verified.
// Every subject/chapter carries `verified: false` and a reference to the
// official source platform. An authorized administrator can review each entry
// against the official source and flip the verified flag in the curriculum
// administration panel. We never present unconfirmed data as official.

import '../models/curriculum.dart';

class CurriculumSeed {
  CurriculumSeed._();

  static const String officialSource = 'https://chap.sch.ir/';

  static List<CurriculumSubject> all() => [
        ..._experimental(),
        ..._math(),
        ..._humanities(),
      ];

  static List<CurriculumSubject> forCombination(
    AcademicGrade grade,
    AcademicTrack track,
  ) {
    return all().where((s) => s.grade == grade && s.track == track).toList();
  }

  static List<CurriculumSubject> forGrade(AcademicGrade grade) {
    return all().where((s) => s.grade == grade).toList();
  }

  // ---------------------------------------------------------------- helpers
  static CurriculumSubject _s({
    required String id,
    required String title,
    required AcademicGrade grade,
    required AcademicTrack track,
    required String textbook,
    List<CurriculumChapter> chapters = const [],
  }) =>
      CurriculumSubject(
        id: id,
        title: title,
        grade: grade,
        track: track,
        textbookTitle: textbook,
        verified: false,
        sourceUrl: officialSource,
        chapters: chapters,
      );

  static CurriculumChapter _c(int n, String t,
      [List<String> lessons = const []]) {
    return CurriculumChapter(
      number: n,
      title: t,
      verified: false,
      lessons: lessons
          .map((l) => CurriculumLesson(title: l, verified: false))
          .toList(),
    );
  }

  // ------------------------------------------------------- experimental track
  static List<CurriculumSubject> _experimental() => [
        // ---- Grade 10 ----
        _s(
          id: 'exp10_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'فارسی (۱)',
          chapters: [
            _c(1, 'چشمه و سنگ', ['قصه عینکم', 'از آموختن، یک اندوزم']),
            _c(2, 'نگاهی به فلسفه‌ی زبان', ['سهروردی', 'در امواج سند']),
            _c(3, 'داستان و حکایت', ['آفتاب حسن', 'مهر و وفا']),
            _c(4, 'ادبیات بومی و محلی', ['مثلثات', 'بوی مهر']),
          ],
        ),
        _s(
          id: 'exp10_arabic',
          title: 'عربی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'عربی، زبان قرآن (۱)',
          chapters: [
            _c(1, 'مُراجَعَةُ المَکتَبَة'),
            _c(2, 'عِلْمُ الْخَیْر'),
            _c(3, 'مُنَاشَدَةُ الْأَدَب'),
          ],
        ),
        _s(
          id: 'exp10_english',
          title: 'زبان انگلیسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'English for Schools (1)',
          chapters: [
            _c(1, 'Greetings & Introductions', ['Lesson 1: Hello!', 'Lesson 2: My Class']),
            _c(2, 'My Family', ['Lesson 3: Family Members', 'Lesson 4: Describing People']),
            _c(3, 'Daily Routines', ['Lesson 5: My Day', 'Lesson 6: Free Time']),
          ],
        ),
        _s(
          id: 'exp10_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'ریاضی (۱)',
          chapters: [
            _c(1, 'مجموعه، الگو و دنباله', ['مجموعه‌ها', 'الگوهای خطی و درجه دو', 'دنباله‌ها']),
            _c(2, 'عبارت‌های جبری و معادله', ['عبارت‌های جبری', 'اتحادها', 'معادله درجه دوم']),
            _c(3, 'هندسه و اندازه‌گیری', ['استدلال', 'هندسه تحلیلی', 'مساحت و حجم']),
            _c(4, 'تابع', ['نمودار تابع', 'تابع خطی', 'تابع درجه دو']),
            _c(5, 'مثلثات', ['نسبت‌های مثلثاتی', 'روابط مثلثاتی', 'کاربردها']),
            _c(6, 'آمار و احتمال', ['آمار', 'احتمال']),
          ],
        ),
        _s(
          id: 'exp10_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'فیزیک (۱)',
          chapters: [
            _c(1, 'فیزیک و اندازه‌گیری', ['ابعاد و یکاها', 'چگالی', 'اندازه‌گیری']),
            _c(2, 'کار، انرژی و توان', ['کار', 'انرژی جنبشی', 'انرژی پتانسیل', 'توان']),
            _c(3, 'ویژگی‌های فیزیکی مواد', ['فشار', 'شناوری', 'گرما و دما']),
            _c(4, 'دما و گرما', ['دما', 'انبساط', 'انتقال گرما']),
          ],
        ),
        _s(
          id: 'exp10_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'شیمی (۱)',
          chapters: [
            _c(1, 'کیهان، زادگاه الفبای هستی', ['عنصرها', 'اتم و آرایش الکترونی', 'جدول تناوبی']),
            _c(2, 'ماده و تغییرات آن', ['آرایش الکترونی', 'پیوند شیمیایی', 'واکنش‌های شیمیایی']),
            _c(3, 'مخلوط‌ها', ['محلول‌ها', 'غلظت', 'جداسازی']),
          ],
        ),
        _s(
          id: 'exp10_biology',
          title: 'زیست‌شناسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'زیست‌شناسی (۱)',
          chapters: [
            _c(1, 'دنیای زنده', ['ویژگی‌های جانداران', 'سطح سازمان‌یافتگی']),
            _c(2, 'تنوع جانداران', ['باکتری‌ها', 'آغازیان', 'قارچ‌ها', 'گیاهان', 'جانوران']),
            _c(3, 'سلول', ['ساختار سلول', 'غشا', 'اندامک‌ها', 'هسته']),
            _c(4, 'تنظیم شرایط داخلی', ['انتشار و اسمز', 'تنظیم آب و یون']),
          ],
        ),
        _s(
          id: 'exp10_geography',
          title: 'جغرافیا',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'جغرافیای ایران (۱)',
          chapters: [
            _c(1, 'جغرافیا، علمی برای زندگی'),
            _c(2, 'ناهمواری‌های ایران'),
            _c(3, 'آب و هوا'),
            _c(4, 'آب‌های ایران'),
          ],
        ),
        _s(
          id: 'exp10_history',
          title: 'تاریخ',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'تاریخ (۱) جهان باستان',
          chapters: [
            _c(1, 'تاریخ و تاریخ‌نگاری'),
            _c(2, 'ورود آریایی‌ها'),
            _c(3, 'تمدن‌های باستانی'),
          ],
        ),
        _s(
          id: 'exp10_religion',
          title: 'دین و زندگی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.experimental,
          textbook: 'دین و زندگی (۱)',
          chapters: [
            _c(1, 'هدف زندگی'),
            _c(2, 'آینده روشن'),
            _c(3, 'پیش‌درآمدی بر حکومت اسلامی'),
          ],
        ),

        // ---- Grade 11 ----
        _s(
          id: 'exp11_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'فارسی (۲)',
          chapters: [
            _c(1, 'ادبیات تعلیمی'),
            _c(2, 'ادبیات پایداری'),
            _c(3, 'ادبیات غنایی'),
          ],
        ),
        _s(
          id: 'exp11_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'ریاضی (۲)',
          chapters: [
            _c(1, 'هندسه تحلیلی و جبر', ['بردارها', 'خط و صفحه', 'حد و پیوستگی']),
            _c(2, 'تابع', ['تابع نمایی', 'تابع لگاریتمی', 'تابع مثلثاتی']),
            _c(3, 'حد و پیوستگی', ['حد', 'پیوستگی']),
            _c(4, 'مشتق', ['مشتق', 'مشتق‌پذیری', 'کاربرد مشتق']),
          ],
        ),
        _s(
          id: 'exp11_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'فیزیک (۲)',
          chapters: [
            _c(1, 'الکتریسیته ساکن', ['بار الکتریکی', 'میدان الکتریکی', 'پتانسیل']),
            _c(2, 'جریان الکتریکی و مدارهای جریان مستقیم', ['جریان', 'مقاومت', 'مدارها']),
            _c(3, 'مغناطیس', ['میدان مغناطیسی', 'نیروی مغناطیسی', 'القای الکترومغناطیسی']),
            _c(4, 'القای الکترومغناطیسی و جریان متناوب', ['القا', 'جریان متناوب']),
          ],
        ),
        _s(
          id: 'exp11_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'شیمی (۲)',
          chapters: [
            _c(1, 'قدرت خداوند در شیمی', ['پیوندها', 'قدرت جاذبه']),
            _c(2, 'ردپای گازها در زندگی', ['گازها', 'قوانین گازی']),
            _c(3, 'آب، آینه حیات', ['آب', 'محلول‌ها']),
          ],
        ),
        _s(
          id: 'exp11_biology',
          title: 'زیست‌شناسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'زیست‌شناسی (۲)',
          chapters: [
            _c(1, 'تنظیم عصبی', ['دستگاه عصبی', 'سلول عصبی', 'پیام عصبی']),
            _c(2, 'حواس', ['گیرنده‌های حسی', 'بینایی', 'شنوایی']),
            _c(3, 'دستگاه حرکتی', ['اسکلت', 'ماهیچه']),
            _c(4, 'تنظیم شیمیایی', ['هورمون‌ها', 'غدد']),
            _c(5, 'ایمنی', ['دفاع غیراختصاصی', 'دفاع اختصاصی']),
          ],
        ),
        _s(
          id: 'exp11_earth',
          title: 'زمین‌شناسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'زمین‌شناسی',
          chapters: [
            _c(1, 'آفرینش کیهان و تکوین زمین'),
            _c(2, 'منابع معدنی'),
            _c(3, 'منابع آب و خاک'),
            _c(4, 'زمین پویا'),
          ],
        ),
        _s(
          id: 'exp11_environment',
          title: 'انسان و محیط زیست',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'انسان و محیط زیست',
          chapters: [
            _c(1, 'آب، سرچشمه زندگی'),
            _c(2, 'خاک و زندگی'),
            _c(3, 'آلودگی هوا'),
            _c(4, 'انرژی و محیط زیست'),
          ],
        ),
        _s(
          id: 'exp11_history',
          title: 'تاریخ معاصر ایران',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.experimental,
          textbook: 'تاریخ معاصر ایران',
          chapters: [
            _c(1, 'حکومت قاجار'),
            _c(2, 'انقلاب مشروطه'),
            _c(3, 'حکومت پهلوی'),
            _c(4, 'انقلاب اسلامی'),
          ],
        ),

        // ---- Grade 12 ----
        _s(
          id: 'exp12_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'فارسی (۳)',
          chapters: [
            _c(1, 'ادبیات حماسی'),
            _c(2, 'ادبیات عرفانی'),
            _c(3, 'ادبیات نمایشی'),
          ],
        ),
        _s(
          id: 'exp12_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'ریاضی (۳)',
          chapters: [
            _c(1, 'تابع', ['تابع', 'ترکیب توابع', 'وارون تابع']),
            _c(2, 'مثلثات', ['تساوی مثلثاتی', 'معادلات مثلثاتی']),
            _c(3, 'حد', ['حد', 'پیوستگی', 'حد بی‌نهایت']),
            _c(4, 'مشتق', ['مشتق', 'کاربرد مشتق', 'بهینه‌سازی']),
            _c(5, 'کاربرد مشتق', ['صعود و نزول', 'نقاط بحرانی']),
            _c(6, 'انتگرال', ['انتگرال نامعین', 'انتگرال معین', 'مساحت']),
          ],
        ),
        _s(
          id: 'exp12_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'فیزیک (۳)',
          chapters: [
            _c(1, 'حرکت بر خط راست', ['حرکت', 'سرعت', 'شتاب', 'سقوط آزاد']),
            _c(2, 'دینامیک', ['قوانین نیوتون', 'نیروها', 'حرکت دایره‌ای']),
            _c(3, 'نوسان و موج', ['نوسان', 'موج', 'صوت']),
            _c(4, 'آشنایی با فیزیک اتمی و هسته‌ای', ['اتم', 'هسته', 'واپاشی']),
          ],
        ),
        _s(
          id: 'exp12_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'شیمی (۳)',
          chapters: [
            _c(1, 'مولکول‌ها در خدمت تندرستی', ['ترکیبات آلی', 'داروها']),
            _c(2, 'آسایش و رفاه', ['پلیمرها', 'مواد']),
            _c(3, 'شیمی جلوه‌ای از هنر، زیبایی و ماندگاری', ['رنگ‌ها', 'شیمی و هنر']),
            _c(4, 'شیمی راهی به سوی آینده روشن', ['انرژی', 'شیمی سبز']),
          ],
        ),
        _s(
          id: 'exp12_biology',
          title: 'زیست‌شناسی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'زیست‌شناسی (۳)',
          chapters: [
            _c(1, 'مولکول‌های اطلاعاتی', ['DNA', 'RNA', 'پروتئین']),
            _c(2, 'جریان اطلاعات در یاخته', ['همانندسازی', 'رونویسی', 'ترجمه']),
            _c(3, 'انتقال اطلاعات در نسل‌ها', ['وراثت', 'کروموزوم‌ها']),
            _c(4, 'تغییر در اطلاعات وراثتی', ['جهش', 'مهندسی ژنتیک']),
            _c(5, 'از ماده به انرژی', ['تنفس یاخته‌ای', 'فتوسنتز']),
            _c(6, 'از انرژی به ماده', ['چرخه مواد', 'بوم‌سازگان']),
            _c(7, 'فناوری‌های نوین زیستی', ['زیست‌فناوری', 'کاربردها']),
          ],
        ),
        _s(
          id: 'exp12_health',
          title: 'سلامت و بهداشت',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.experimental,
          textbook: 'سلامت و بهداشت',
          chapters: [
            _c(1, 'سلامت و سبک زندگی'),
            _c(2, 'بهداشت روان'),
            _c(3, 'بهداشت تغذیه'),
            _c(4, 'بهداشت فردی و اجتماعی'),
          ],
        ),
      ];

  // ------------------------------------------------------------- math track
  static List<CurriculumSubject> _math() => [
        // ---- Grade 10 ----
        _s(
          id: 'm10_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'فارسی (۱)',
          chapters: [
            _c(1, 'چشمه و سنگ', ['قصه عینکم', 'از آموختن، یک اندوزم']),
            _c(2, 'نگاهی به فلسفه‌ی زبان', ['سهروردی', 'در امواج سند']),
            _c(3, 'داستان و حکایت', ['آفتاب حسن', 'مهر و وفا']),
            _c(4, 'ادبیات بومی و محلی', ['مثلثات', 'بوی مهر']),
          ],
        ),
        _s(
          id: 'm10_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'ریاضی (۱)',
          chapters: [
            _c(1, 'مجموعه، الگو و دنباله', ['مجموعه‌ها', 'الگوهای خطی و درجه دو', 'دنباله‌ها']),
            _c(2, 'عبارت‌های جبری و معادله', ['عبارت‌های جبری', 'اتحادها', 'معادله درجه دوم']),
            _c(3, 'هندسه و اندازه‌گیری', ['استدلال', 'هندسه تحلیلی', 'مساحت و حجم']),
            _c(4, 'تابع', ['نمودار تابع', 'تابع خطی', 'تابع درجه دو']),
            _c(5, 'مثلثات', ['نسبت‌های مثلثاتی', 'روابط مثلثاتی', 'کاربردها']),
            _c(6, 'آمار و احتمال', ['آمار', 'احتمال']),
          ],
        ),
        _s(
          id: 'm10_geometry',
          title: 'هندسه',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'هندسه (۱)',
          chapters: [
            _c(1, 'ترسیم‌های هندسی و استدلال'),
            _c(2, 'قضیه تالس و تشابه'),
            _c(3, 'چندضلعی‌ها'),
            _c(4, 'تجسم فضایی'),
          ],
        ),
        _s(
          id: 'm10_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'فیزیک (۱)',
          chapters: [
            _c(1, 'فیزیک و اندازه‌گیری', ['ابعاد و یکاها', 'چگالی', 'اندازه‌گیری']),
            _c(2, 'کار، انرژی و توان', ['کار', 'انرژی جنبشی', 'انرژی پتانسیل', 'توان']),
            _c(3, 'ویژگی‌های فیزیکی مواد', ['فشار', 'شناوری', 'گرما و دما']),
            _c(4, 'دما و گرما', ['دما', 'انبساط', 'انتقال گرما']),
          ],
        ),
        _s(
          id: 'm10_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'شیمی (۱)',
          chapters: [
            _c(1, 'کیهان، زادگاه الفبای هستی', ['عنصرها', 'اتم و آرایش الکترونی', 'جدول تناوبی']),
            _c(2, 'ماده و تغییرات آن', ['آرایش الکترونی', 'پیوند شیمیایی', 'واکنش‌های شیمیایی']),
            _c(3, 'مخلوط‌ها', ['محلول‌ها', 'غلظت', 'جداسازی']),
          ],
        ),
        _s(
          id: 'm10_arabic',
          title: 'عربی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'عربی، زبان قرآن (۱)',
          chapters: [
            _c(1, 'مُراجَعَةُ المَکتَبَة'),
            _c(2, 'عِلْمُ الْخَیْر'),
            _c(3, 'مُنَاشَدَةُ الْأَدَب'),
          ],
        ),
        _s(
          id: 'm10_english',
          title: 'زبان انگلیسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'English for Schools (1)',
          chapters: [
            _c(1, 'Greetings & Introductions', ['Lesson 1: Hello!', 'Lesson 2: My Class']),
            _c(2, 'My Family', ['Lesson 3: Family Members', 'Lesson 4: Describing People']),
            _c(3, 'Daily Routines', ['Lesson 5: My Day', 'Lesson 6: Free Time']),
          ],
        ),
        _s(
          id: 'm10_religion',
          title: 'دین و زندگی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.math,
          textbook: 'دین و زندگی (۱)',
          chapters: [
            _c(1, 'هدف زندگی'),
            _c(2, 'آینده روشن'),
            _c(3, 'پیش‌درآمدی بر حکومت اسلامی'),
          ],
        ),

        // ---- Grade 11 ----
        _s(
          id: 'm11_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'ریاضی (۲)',
          chapters: [
            _c(1, 'هندسه تحلیلی و جبر', ['بردارها', 'خط و صفحه', 'حد و پیوستگی']),
            _c(2, 'تابع', ['تابع نمایی', 'تابع لگاریتمی', 'تابع مثلثاتی']),
            _c(3, 'حد و پیوستگی', ['حد', 'پیوستگی']),
            _c(4, 'مشتق', ['مشتق', 'مشتق‌پذیری', 'کاربرد مشتق']),
          ],
        ),
        _s(
          id: 'm11_calculus',
          title: 'حسابان',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'حسابان (۱)',
          chapters: [
            _c(1, 'دنباله‌ها', ['دنباله', 'حد دنباله']),
            _c(2, 'حد و پیوستگی', ['حد', 'پیوستگی']),
            _c(3, 'مشتق', ['مشتق', 'قواعد مشتق‌گیری']),
            _c(4, 'کاربرد مشتق', ['صعود و نزول', 'نقاط اکسترمم']),
          ],
        ),
        _s(
          id: 'm11_geometry',
          title: 'هندسه',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'هندسه (۲)',
          chapters: [
            _c(1, 'دایره'),
            _c(2, 'بیضی'),
            _c(3, 'سهمی'),
            _c(4, 'هذلولی'),
          ],
        ),
        _s(
          id: 'm11_stats',
          title: 'آمار و احتمال',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'آمار و احتمال',
          chapters: [
            _c(1, 'آمار توصیفی'),
            _c(2, 'احتمال'),
            _c(3, 'متغیر تصادفی'),
          ],
        ),
        _s(
          id: 'm11_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'فیزیک (۲)',
          chapters: [
            _c(1, 'الکتریسیته ساکن', ['بار الکتریکی', 'میدان الکتریکی', 'پتانسیل']),
            _c(2, 'جریان الکتریکی و مدارهای جریان مستقیم', ['جریان', 'مقاومت', 'مدارها']),
            _c(3, 'مغناطیس', ['میدان مغناطیسی', 'نیروی مغناطیسی', 'القای الکترومغناطیسی']),
            _c(4, 'القای الکترومغناطیسی و جریان متناوب', ['القا', 'جریان متناوب']),
          ],
        ),
        _s(
          id: 'm11_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'شیمی (۲)',
          chapters: [
            _c(1, 'قدرت خداوند در شیمی', ['پیوندها', 'قدرت جاذبه']),
            _c(2, 'ردپای گازها در زندگی', ['گازها', 'قوانین گازی']),
            _c(3, 'آب، آینه حیات', ['آب', 'محلول‌ها']),
          ],
        ),
        _s(
          id: 'm11_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'فارسی (۲)',
          chapters: [
            _c(1, 'ادبیات تعلیمی'),
            _c(2, 'ادبیات پایداری'),
            _c(3, 'ادبیات غنایی'),
          ],
        ),
        _s(
          id: 'm11_environment',
          title: 'انسان و محیط زیست',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.math,
          textbook: 'انسان و محیط زیست',
          chapters: [
            _c(1, 'آب، سرچشمه زندگی'),
            _c(2, 'خاک و زندگی'),
            _c(3, 'آلودگی هوا'),
            _c(4, 'انرژی و محیط زیست'),
          ],
        ),

        // ---- Grade 12 ----
        _s(
          id: 'm12_math',
          title: 'ریاضی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'ریاضی (۳)',
          chapters: [
            _c(1, 'تابع', ['تابع', 'ترکیب توابع', 'وارون تابع']),
            _c(2, 'مثلثات', ['تساوی مثلثاتی', 'معادلات مثلثاتی']),
            _c(3, 'حد', ['حد', 'پیوستگی', 'حد بی‌نهایت']),
            _c(4, 'مشتق', ['مشتق', 'کاربرد مشتق', 'بهینه‌سازی']),
            _c(5, 'کاربرد مشتق', ['صعود و نزول', 'نقاط بحرانی']),
            _c(6, 'انتگرال', ['انتگرال نامعین', 'انتگرال معین', 'مساحت']),
          ],
        ),
        _s(
          id: 'm12_calculus',
          title: 'حسابان',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'حسابان (۲)',
          chapters: [
            _c(1, 'تابع نمایی و لگاریتمی'),
            _c(2, 'مثلثات'),
            _c(3, 'حد و پیوستگی'),
            _c(4, 'مشتق'),
            _c(5, 'کاربرد مشتق'),
            _c(6, 'انتگرال'),
          ],
        ),
        _s(
          id: 'm12_geometry',
          title: 'هندسه',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'هندسه (۳)',
          chapters: [
            _c(1, 'بردارها'),
            _c(2, 'ماتریس'),
            _c(3, 'مقاطع مخروطی'),
          ],
        ),
        _s(
          id: 'm12_discrete',
          title: 'ریاضیات گسسته',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'ریاضیات گسسته',
          chapters: [
            _c(1, 'آشنایی با نظریه اعداد'),
            _c(2, 'گراف'),
            _c(3, 'ترکیبیات'),
          ],
        ),
        _s(
          id: 'm12_physics',
          title: 'فیزیک',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'فیزیک (۳)',
          chapters: [
            _c(1, 'حرکت بر خط راست', ['حرکت', 'سرعت', 'شتاب', 'سقوط آزاد']),
            _c(2, 'دینامیک', ['قوانین نیوتون', 'نیروها', 'حرکت دایره‌ای']),
            _c(3, 'نوسان و موج', ['نوسان', 'موج', 'صوت']),
            _c(4, 'آشنایی با فیزیک اتمی و هسته‌ای', ['اتم', 'هسته', 'واپاشی']),
          ],
        ),
        _s(
          id: 'm12_chemistry',
          title: 'شیمی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'شیمی (۳)',
          chapters: [
            _c(1, 'مولکول‌ها در خدمت تندرستی', ['ترکیبات آلی', 'داروها']),
            _c(2, 'آسایش و رفاه', ['پلیمرها', 'مواد']),
            _c(3, 'شیمی جلوه‌ای از هنر، زیبایی و ماندگاری', ['رنگ‌ها', 'شیمی و هنر']),
            _c(4, 'شیمی راهی به سوی آینده روشن', ['انرژی', 'شیمی سبز']),
          ],
        ),
        _s(
          id: 'm12_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.math,
          textbook: 'فارسی (۳)',
          chapters: [
            _c(1, 'ادبیات حماسی'),
            _c(2, 'ادبیات عرفانی'),
            _c(3, 'ادبیات نمایشی'),
          ],
        ),
      ];

  // --------------------------------------------------------- humanities track
  static List<CurriculumSubject> _humanities() => [
        // ---- Grade 10 ----
        _s(
          id: 'h10_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'فارسی (۱)',
          chapters: [
            _c(1, 'چشمه و سنگ', ['قصه عینکم', 'از آموختن، یک اندوزم']),
            _c(2, 'نگاهی به فلسفه‌ی زبان', ['سهروردی', 'در امواج سند']),
            _c(3, 'داستان و حکایت', ['آفتاب حسن', 'مهر و وفا']),
            _c(4, 'ادبیات بومی و محلی', ['مثلثات', 'بوی مهر']),
          ],
        ),
        _s(
          id: 'h10_literary',
          title: 'علوم و فنون ادبی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'علوم و فنون ادبی (۱)',
          chapters: [
            _c(1, 'تاریخ ادبیات'),
            _c(2, 'عروض و قافیه'),
            _c(3, 'سبک‌شناسی'),
          ],
        ),
        _s(
          id: 'h10_logic',
          title: 'منطق',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'منطق',
          chapters: [
            _c(1, 'منطق، دانش استدلال'),
            _c(2, 'مفهوم و مصداق'),
            _c(3, 'تعریف'),
            _c(4, 'قضیه'),
            _c(5, 'استدلال'),
          ],
        ),
        _s(
          id: 'h10_sociology',
          title: 'جامعه‌شناسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'جامعه‌شناسی (۱)',
          chapters: [
            _c(1, 'کنش اجتماعی'),
            _c(2, 'هویت'),
            _c(3, 'فرهنگ'),
            _c(4, 'نهاد اجتماعی'),
          ],
        ),
        _s(
          id: 'h10_economics',
          title: 'اقتصاد',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'اقتصاد',
          chapters: [
            _c(1, 'مقدمه‌ای بر علم اقتصاد'),
            _c(2, 'بازار'),
            _c(3, 'نقش دولت در اقتصاد'),
          ],
        ),
        _s(
          id: 'h10_math',
          title: 'ریاضی و آمار',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'ریاضی و آمار (۱)',
          chapters: [
            _c(1, 'معادله و تابع'),
            _c(2, 'الگوهای خطی'),
            _c(3, 'آمار'),
          ],
        ),
        _s(
          id: 'h10_history',
          title: 'تاریخ',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'تاریخ (۱) جهان باستان',
          chapters: [
            _c(1, 'تاریخ و تاریخ‌نگاری'),
            _c(2, 'ورود آریایی‌ها'),
            _c(3, 'تمدن‌های باستانی'),
          ],
        ),
        _s(
          id: 'h10_geography',
          title: 'جغرافیا',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'جغرافیای ایران (۱)',
          chapters: [
            _c(1, 'جغرافیا، علمی برای زندگی'),
            _c(2, 'ناهمواری‌های ایران'),
            _c(3, 'آب و هوا'),
            _c(4, 'آب‌های ایران'),
          ],
        ),
        _s(
          id: 'h10_arabic',
          title: 'عربی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'عربی، زبان قرآن (۱)',
          chapters: [
            _c(1, 'مُراجَعَةُ المَکتَبَة'),
            _c(2, 'عِلْمُ الْخَیْر'),
            _c(3, 'مُنَاشَدَةُ الْأَدَب'),
          ],
        ),
        _s(
          id: 'h10_english',
          title: 'زبان انگلیسی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'English for Schools (1)',
          chapters: [
            _c(1, 'Greetings & Introductions', ['Lesson 1: Hello!', 'Lesson 2: My Class']),
            _c(2, 'My Family', ['Lesson 3: Family Members', 'Lesson 4: Describing People']),
            _c(3, 'Daily Routines', ['Lesson 5: My Day', 'Lesson 6: Free Time']),
          ],
        ),
        _s(
          id: 'h10_religion',
          title: 'دین و زندگی',
          grade: AcademicGrade.grade10,
          track: AcademicTrack.humanities,
          textbook: 'دین و زندگی (۱)',
          chapters: [
            _c(1, 'هدف زندگی'),
            _c(2, 'آینده روشن'),
            _c(3, 'پیش‌درآمدی بر حکومت اسلامی'),
          ],
        ),

        // ---- Grade 11 ----
        _s(
          id: 'h11_literary',
          title: 'علوم و فنون ادبی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'علوم و فنون ادبی (۲)',
          chapters: [
            _c(1, 'تاریخ ادبیات'),
            _c(2, 'عروض و قافیه'),
            _c(3, 'سبک‌شناسی'),
          ],
        ),
        _s(
          id: 'h11_philosophy',
          title: 'فلسفه',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'فلسفه (۱)',
          chapters: [
            _c(1, 'فلسفه چیست؟'),
            _c(2, 'تاریخ فلسفه'),
            _c(3, 'معرفت‌شناسی'),
          ],
        ),
        _s(
          id: 'h11_sociology',
          title: 'جامعه‌شناسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'جامعه‌شناسی (۲)',
          chapters: [
            _c(1, 'فرهنگ جهانی'),
            _c(2, 'تغییرات اجتماعی'),
            _c(3, 'هویت فرهنگی'),
          ],
        ),
        _s(
          id: 'h11_psychology',
          title: 'روانشناسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'روانشناسی',
          chapters: [
            _c(1, 'روانشناسی، علم مطالعه رفتار'),
            _c(2, 'احساس، ادراک و توجه'),
            _c(3, 'حافظه و یادگیری'),
            _c(4, 'انگیزش و هیجان'),
          ],
        ),
        _s(
          id: 'h11_math',
          title: 'ریاضی و آمار',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'ریاضی و آمار (۲)',
          chapters: [
            _c(1, 'آمار'),
            _c(2, 'احتمال'),
            _c(3, 'تابع'),
          ],
        ),
        _s(
          id: 'h11_history',
          title: 'تاریخ',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'تاریخ (۲) ایران و جهان باستان',
          chapters: [
            _c(1, 'ایران باستان'),
            _c(2, 'جهان باستان'),
            _c(3, 'ورود اسلام به ایران'),
          ],
        ),
        _s(
          id: 'h11_geography',
          title: 'جغرافیا',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'جغرافیای ایران (۲)',
          chapters: [
            _c(1, 'جمعیت'),
            _c(2, 'فعالیت‌های اقتصادی'),
            _c(3, 'مناطق ایران'),
          ],
        ),
        _s(
          id: 'h11_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade11,
          track: AcademicTrack.humanities,
          textbook: 'فارسی (۲)',
          chapters: [
            _c(1, 'ادبیات تعلیمی'),
            _c(2, 'ادبیات پایداری'),
            _c(3, 'ادبیات غنایی'),
          ],
        ),

        // ---- Grade 12 ----
        _s(
          id: 'h12_literary',
          title: 'علوم و فنون ادبی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'علوم و فنون ادبی (۳)',
          chapters: [
            _c(1, 'تاریخ ادبیات'),
            _c(2, 'عروض و قافیه'),
            _c(3, 'سبک‌شناسی'),
            _c(4, 'آرایه‌های ادبی'),
          ],
        ),
        _s(
          id: 'h12_philosophy',
          title: 'فلسفه',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'فلسفه (۲)',
          chapters: [
            _c(1, 'فلسفه و زندگی'),
            _c(2, 'فلسفه اسلامی'),
            _c(3, 'فلسفه معاصر'),
          ],
        ),
        _s(
          id: 'h12_sociology',
          title: 'جامعه‌شناسی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'جامعه‌شناسی (۳)',
          chapters: [
            _c(1, 'نابرابری اجتماعی'),
            _c(2, 'قدرت و سیاست'),
            _c(3, 'جهانی شدن'),
          ],
        ),
        _s(
          id: 'h12_math',
          title: 'ریاضی و آمار',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'ریاضی و آمار (۳)',
          chapters: [
            _c(1, 'آمار و احتمال'),
            _c(2, 'الگوهای خطی'),
            _c(3, 'تابع نمایی'),
          ],
        ),
        _s(
          id: 'h12_history',
          title: 'تاریخ',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'تاریخ (۳) ایران و جهان معاصر',
          chapters: [
            _c(1, 'ایران معاصر'),
            _c(2, 'جهان معاصر'),
            _c(3, 'انقلاب اسلامی'),
          ],
        ),
        _s(
          id: 'h12_geography',
          title: 'جغرافیا',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'جغرافیای ایران (۳)',
          chapters: [
            _c(1, 'جغرافیای انسانی'),
            _c(2, 'جغرافیای اقتصادی'),
            _c(3, 'جغرافیای سیاسی'),
          ],
        ),
        _s(
          id: 'h12_social',
          title: 'علوم اجتماعی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'علوم اجتماعی',
          chapters: [
            _c(1, 'کنش اجتماعی'),
            _c(2, 'نهادهای اجتماعی'),
            _c(3, 'توسعه'),
          ],
        ),
        _s(
          id: 'h12_persian',
          title: 'فارسی',
          grade: AcademicGrade.grade12,
          track: AcademicTrack.humanities,
          textbook: 'فارسی (۳)',
          chapters: [
            _c(1, 'ادبیات حماسی'),
            _c(2, 'ادبیات عرفانی'),
            _c(3, 'ادبیات نمایشی'),
          ],
        ),
      ];
}
