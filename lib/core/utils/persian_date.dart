// ===== Persian date helper (Jalali) =====
// Uses shamsi_date package to convert DateTime to Persian (Jalali) date strings.
import 'package:shamsi_date/shamsi_date.dart';

class PersianDate {
  PersianDate._();

  /// Returns the current Persian date in a friendly form, e.g.:
  /// "پنجشنبه، ۲۲ آبان ۱۴۰۴".
  static String today() {
    final now = DateTime.now();
    final jalali = Jalali.fromDateTime(now);
    const weekdayNames = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنجشنبه',
      'جمعه',
    ];
    const monthNames = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];
    final weekday = weekdayNames[jalali.weekDay - 1];
    final month = monthNames[jalali.month - 1];
    final day = _toPersianDigits(jalali.day.toString());
    final year = _toPersianDigits(jalali.year.toString());
    return '$weekday، $day $month $year';
  }

  /// Converts ASCII digits (0-9) in a string to Persian digits.
  static String _toPersianDigits(String s) {
    const map = {'0': '۰', '1': '۱', '2': '۲', '3': '۳', '4': '۴',
      '5': '۵', '6': '۶', '7': '۷', '8': '۸', '9': '۹'};
    return s.split('').map((c) => map[c] ?? c).join();
  }

  /// Converts any string's ASCII digits to Persian digits (public).
  static String toPersianDigits(String s) => _toPersianDigits(s);

  /// Friendly time, e.g. "۱۴:۳۲".
  static String clock(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return _toPersianDigits('$h:$m');
  }
}
