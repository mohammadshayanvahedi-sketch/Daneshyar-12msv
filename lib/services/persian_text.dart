
// ===== Persian/Arabic text normalization (VIP 12) =====
// Used by the offline search engine and the educational assistant so that
// Persian and Arabic variants match each other (ي/ی, ك/ک, أ/إ/ا, ة/ه,
// Arabic-Indic digits, diacritics, tatweel, punctuation and spacing).

class PersianText {
  PersianText._();

  static const String _arabicYe = '\u064A'; // ي
  static const String _persianYe = '\u06CC'; // ی
  static const String _arabicKaf = '\u0643'; // ك
  static const String _persianKaf = '\u06A9'; // ک
  static const String _alefHamzaAbove = '\u0623'; // أ
  static const String _alefHamzaBelow = '\u0625'; // إ
  static const String _alefMadda = '\u0622'; // آ
  static const String _alef = '\u0627'; // ا
  static const String _taMarbuta = '\u0629'; // ة
  static const String _ha = '\u0647'; // ه
  static const String _tatweel = '\u0640'; // ـ
  static const String _zwnj = '\u200C'; // نیم‌فاصله

  // Arabic diacritics (harakat) + Quranic marks to strip.
  static const String _diacritics =
      '\u064B\u064C\u064D\u064E\u064F\u0650\u0651\u0652'
      '\u0653\u0654\u0655\u0656\u0657\u0658\u0659\u065A'
      '\u065B\u065C\u065D\u065E\u065F\u0670\u0671\u06D6'
      '\u06D7\u06D8\u06D9\u06DA\u06DB\u06DC\u06DD\u06DE'
      '\u06DF\u06E0\u06E1\u06E2\u06E3\u06E4\u06E5\u06E6'
      '\u06E7\u06E8\u06E9\u06EA\u06EB\u06EC\u06ED';

  /// Normalizes a Persian/Arabic string for indexing and matching.
  static String normalize(String input) {
    if (input.isEmpty) return input;

    var s = input;

    // Character-level fixes.
    s = s.replaceAll(_arabicYe, _persianYe);
    s = s.replaceAll(_arabicKaf, _persianKaf);
    s = s.replaceAll(_alefHamzaAbove, _alef);
    s = s.replaceAll(_alefHamzaBelow, _alef);
    s = s.replaceAll(_taMarbuta, _ha);
    s = s.replaceAll(_tatweel, '');
    s = s.replaceAll(_zwnj, ' ');

    // Strip diacritics.
    final buffer = StringBuffer();
    for (final rune in s.runes) {
      if (!_diacritics.contains(String.fromCharCode(rune))) {
        buffer.writeCharCode(rune);
      }
    }
    s = buffer.toString();

    // Normalize digits: Arabic-Indic and Persian digits -> Latin.
    final digits = <int, String>{
      0x0660: '0', 0x0661: '1', 0x0662: '2', 0x0663: '3',
      0x0664: '4', 0x0665: '5', 0x0666: '6', 0x0667: '7',
      0x0668: '8', 0x0669: '9',
      0x06F0: '0', 0x06F1: '1', 0x06F2: '2', 0x06F3: '3',
      0x06F4: '4', 0x06F5: '5', 0x06F6: '6', 0x06F7: '7',
      0x06F8: '8', 0x06F9: '9',
    };
    final db = StringBuffer();
    for (final rune in s.runes) {
      db.write(digits[rune] ?? String.fromCharCode(rune));
    }
    s = db.toString();

    // Replace punctuation with spaces (keeps letters/digits/ZWNJ removed).
    final pb = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      if (_isPunctuation(ch)) {
        pb.write(' ');
      } else {
        pb.write(ch);
      }
    }
    s = pb.toString();

    // Collapse whitespace and trim.
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _isPunctuation(String ch) {
    const punctuation = '،؛؟!?.,:;()[]{}«»“”‘’"\'*-_/\\|~`@#%^&+=<>';
    return punctuation.contains(ch);
  }

  /// Tokenizes normalized text into lowercase terms.
  static List<String> tokenize(String input) {
    final normalized = normalize(input).toLowerCase();
    if (normalized.isEmpty) return const [];
    return normalized.split(' ').where((t) => t.isNotEmpty).toList();
  }

  /// Normalizes a phone number: strips spaces/dashes, keeps digits.
  static String normalizePhone(String input) {
    final digits = normalize(input).replaceAll(RegExp(r'[^0-9]'), '');
    return digits;
  }

  static bool isValidIranianPhone(String input) {
    final digits = normalizePhone(input);
    // 11 digits starting with 09.
    return digits.length == 11 && digits.startsWith('09');
  }
}
