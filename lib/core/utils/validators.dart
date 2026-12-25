// ===== Simple input validators with Persian error messages =====
class AppValidators {
  AppValidators._();

  static String? required(String? value, {String fieldName = 'این فیلد'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$fieldName الزامی است.';
    return null;
  }

  static String? minLength(String? value, int min, {String? label}) {
    final v = value?.trim() ?? '';
    if (v.length < min) return '${label ?? 'این فیلد'} باید حداقل $min کاراکتر باشد.';
    return null;
  }

  static String? password(String? value, {int min = 4}) {
    final v = value ?? '';
    if (v.isEmpty) return 'رمز عبور الزامی است.';
    if (v.length < min) return 'رمز عبور باید حداقل $min کاراکتر باشد.';
    return null;
  }

  static String? numeric(String? value, {String? label}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final n = num.tryParse(v);
    if (n == null) return '${label ?? 'این فیلد'} باید عدد باشد.';
    return null;
  }
}
