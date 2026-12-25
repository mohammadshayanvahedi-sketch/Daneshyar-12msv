# گزارش وضعیت نسخه ۱۱ (Daneshyar-11) — ۱۴۰۵/۰۹/۲۰ (۲۰۲۶-۱۲-۱۱)

این گزارش بر اساس اجرای واقعی ابزارها در محیط توسعه تهیه شده است؛ هیچ نتیجه‌ای بدون اجرا اعلام نشده است.

## ۱. وضعیت مخزن GitHub — BLOCKED

| مورد | وضعیت |
|---|---|
| ساخت مخزن `shfcmobilesh-crypto/Daneshyar-11` | **BLOCKED** |
| Push به GitHub | **BLOCKED** |

**علت دقیق:** در محیط اجرا هیچ اعتبارنامه GitHub وجود ندارد:

- ابزار `gh` (GitHub CLI) نصب نیست.
- متغیرهای محیطی `GITHUB_TOKEN` / `GH_TOKEN` تنظیم نشده‌اند (تنها توکن موجود مخصوص سرویس دیگر است).
- `git ls-remote` روی `https://github.com/shfcmobilesh-crypto/Daneshyar-10.git` با خطای «could not read Username» شکست خورد؛ یعنی نه مخزن عمومی است و نه اعتبارنامه‌ای برای دسترسی وجود دارد.

**مجوز لازم:** یک Personal Access Token با دسترسی `repo` (برای مخزن خصوصی: نقش Repository Administration یا حداقل `repo` + `workflow`) در متغیر محیطی `GH_TOKEN` یا از طریق ورود `gh auth login`. تا پیش از آن، کل توسعه به‌صورت یک مخزن Git کامل و محلی (branch `main`، ۷ commit مرحله‌ای) آماده Push است:

```bash
cd Daneshyar-11
git remote add origin https://github.com/shfcmobilesh-crypto/Daneshyar-11.git
git push -u origin main
```

## ۲. بررسی وضعیت واقعی نسخه ۱۰ (گزارش پیش از تغییر)

سورس واقعی از بسته `Daneshyar-10-main-4.zip` استخراج شد (۶۴ فایل Dart، ۱۱۱ فایل). یافته‌های کلیدی:

- **معماری:** Flutter + Riverpod + GoRouter، کاملاً آفلاین با `shared_preferences`؛ شش نقش (دانش‌آموز، معلم، معاون، والدین، مدیر مدرسه، مدیر مجموعه).
- **قابلیت‌های واقعی سالم:** حساب دانش‌آموزی با هش رمز، تکالیف/برنامه‌ریز/فلش‌کارت، دفتر نمرات و تقویم امتحان، محتوای آموزشی و آزمون‌ساز مدیر، دفتر مستقل معلمان و حضور و غیاب v10 با rollback و AuditLog، سال تحصیلی، مجوز نقش‌ها، پشتیبان JSON با rollback.
- **ضعف‌های امنیتی بحرانی:** رمز نقش‌ها چهاررقمی هاردکد با مقایسه متنی (`constants.dart:22`)، بدون قفل تلاش ورود، اتصال والد صرفاً تایپ دستی نام/کلاس (`v8_parent_child_*`) بدون هیچ تأیید واقعی.
- **خطاهای کامپایل:** `flutter analyze` روی نسخه ۱۰ **۶ خطا** داشت (`DialogThemeData`، سه بار `Color.withValues`، `DropdownButtonFormField.initialValue`) — طبق BUILD-INFO نسخه ۱۰ هیچ‌گاه analyze/test/build اجرا نشده بود.
- **دو سیستم موازی حضور و غیاب** (`v5_attendance` و `daneshyar_v10_attendance`) و شمارش دانش‌آموزان داشبورد فقط از `v5_students` (معمولاً صفر).
- **حذف بدون تأیید** در دفتر نمرات و تقویم امتحان.
- **بدون هیچ کد شبکه‌ای/Backend** — `apps/backend` فقط README طراحی است و `apps/admin-web` اسکلت نمایشی Next.js.

## ۳. Commitهای نسخه ۱۱ (۷ مرحله‌ای)

1. `19b1f8d` — chore: import Daneshyar-10 baseline source (unmodified)
2. `974d3d0` — fix: resolve 6 analyzer errors blocking compilation
3. `8a95c62` — feat(v11): secure role auth + verified parent-child link
4. `150c470` — chore(release): bump version to 11.0.0+11
5. `a8d8d5c` — fix(ux): confirm deletions; real student count in dashboard
6. `bd928de` — test: add role auth and parent-child link suites
7. `docs` — docs: v11 status report, BUILD-INFO, README (این commit)

نسخه ۱۰ تغییری نکرده است؛ توسعه فقط در مخزن جدید انجام شده است.

## ۴. فایل‌های ایجادشده / اصلاح‌شده

**جدید:**
- `lib/services/role_auth_service.dart` — اعتبارنامه نقش‌ها با PBKDF2-HMAC-SHA256، قفل تلاش ورود، تغییر/بازنشانی رمز
- `lib/services/parent_child_service.dart` — اتصال تأییدشده والد-فرزند و خلاصه فقط‌خواندنی فرزند
- `test/role_auth_service_test.dart` (۱۴ تست)
- `test/parent_child_service_test.dart` (۸ تست)
- `docs/release/v11-report.md` — همین گزارش

**اصلاح‌شده:**
- `lib/features/auth/role_login_screen.dart` — ورود از طریق سرویس، پیام تلاش‌های باقی‌مانده، گفت‌وگوی تغییر رمز
- `lib/features/roles/parent_link_screen.dart` — بازنویسی کامل با تأیید واقعی و نمایش داده واقعی فرزند
- `lib/services/storage_service.dart` — افزودن `verifyStudentCredentials` (بدون اثر جانبی) و `readStudentDataStringFor`
- `lib/app/theme/app_theme.dart`، `lib/features/subjects/subjects_list_screen.dart`، `lib/features/tasks/tasks_screen.dart` — رفع ۶ خطای کامپایل
- `lib/features/student_tools/academic_tools_screen.dart` — تأیید حذف نمره/امتحان
- `lib/features/admin/admin_insights_screen.dart` — شمارش حساب‌های واقعی دانش‌آموز
- `lib/core/constants.dart`، `pubspec.yaml`، `VERSION`، `CHANGELOG.md`، `README.md`، `BUILD-INFO.md` — نسخه ۱۱ و مستندات
- `lib/features/home/home_shell.dart`، `lib/features/music/music_screen.dart` — حذف importهای بلااستفاده

**دست‌نخورده (طبق قوانین):** صفحه درباره ما، نام برنامه «دانش‌یار»، نام سازنده «محمد شایان واحدی»، ماژول‌های مستقل v10، کلیدهای ذخیره‌سازی قدیمی و مسیر مهاجرت آن‌ها.

## ۵. باگ‌های پیدا و رفع‌شده

| # | باگ | اصلاح |
|---|---|---|
| 1 | `DialogThemeData` ناموجود در SDK پایدار | استفاده از `DialogTheme` (سازگار با هر دو نسل SDK) |
| 2 | `Color.withValues` در سه نقطه | `withOpacity` |
| 3 | `DropdownButtonFormField.initialValue` ناموجود | پارامتر `value` |
| 4 | حذف نمره/امتحان بدون تأیید | دیالوگ تأیید |
| 5 | آمار دانش‌آموزان داشبورد معمولاً صفر | شمارش از `student_profiles` |
| 6 | مقایسه متنی رمز نقش‌ها | PBKDF2 با نمک + مهاجرت خودکار |
| 7 | بدون قفل تلاش ورود | ۵ تلاش → قفل ۵ دقیقه |
| 8 | اتصال والد نمایشی | تأیید اعتبار واقعی حساب فرزند |

## ۶. نتایج اجرای واقعی تست‌ها

| بررسی | نتیجه | توضیح |
|---|---|---|
| `flutter pub get` | **PASS** | Flutter 3.24.5 / Dart 3.5.4 |
| `flutter analyze` | **PASS** | ۰ خطا، ۰ هشدار، ۱۴۶ info سبک (ارثی از v10) |
| `flutter test` | **PASS** | ۲۲/۲۲ تست (هر سه فایل تست) |
| تست مهاجرت v9→v10 | **PASS** | تست‌های قبلی نسخه ۱۰ بدون تغییر باقی مانده‌اند و پاس می‌شوند |
| ورود شش نقش سناریوی کامل UI | **NOT RUN** | بدون دستگاه/شبیه‌ساز اندروید؛ سناریوی منطقی auth با تست واحد پوشش داده شد |
| Build APK Release | **BLOCKED** | Android SDK در محیط نیست؛ CI (`build-apk.yml`) پس از Push انجام می‌دهد |
| Backend / API / وب‌پنل عملیاتی | **NOT IMPLEMENTED** | طبق قرارداد، بخش عملیاتی معرفی نمی‌شود؛ طراحی در `docs/` و `apps/backend/README` |
| تست جداسازی مدارس سمت سرور | **NOT RUN** | نیازمند Backend عملیاتی |

## ۷. قابلیت‌های باقی‌مانده (Roadmap واقعی)

- Push به GitHub و ساخت مخزن خصوصی (نیازمند توکن — بخش ۱).
- Build APK و انتشار Release از طریق GitHub Actions.
- Backend واقعی (NestJS + PostgreSQL) با احراز هویت سمت سرور، جداسازی مدارس و کنترل دسترسی؛ مدل طراحی در `docs/architecture/` و `docs/api/initial-contract.md` موجود است.
- صف همگام‌سازی آفلاین↔سرور (`SyncOperation`) — پس از وجود سرور.
- اتصال معلم به پرونده معلمی با شناسه به‌جای تطبیق نام نمایشی (در حالت آفلاین نیازمند بازطراحی ورود نقش معلم با نام کاربری؛ توصیه: به‌همراه Backend انجام شود).
- ویرایش نمره با تاریخچه (`GradeHistory`)، کارنامه نیم‌سال چنددانش‌آموزی، خروجی PDF/Excel.

## ۸. محدودیت‌ها

- رمزهای آزمایشی نسخه ۱۰ هنوز در جدول ثابت‌ها به‌عنوان مبدأ مهاجرت وجود دارند و در README چاپ شده‌اند؛ پس از نصب باید رمز هر نقش تغییر کند.
- صفحه درباره ما طبق دستور تغییر نکرد؛ بنابراین نسخه نمایش‌داده‌شده در آن همچنان 10.0.0 است.
- فایل پشتیبان JSON همچنان رمزنگاری ندارد (هشدار README نسخه ۱۰ برقرار است).
