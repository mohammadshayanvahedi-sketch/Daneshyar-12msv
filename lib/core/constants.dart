
 // ===== App-wide constants and configuration =====
class AppConstants {
  AppConstants._();

  // App identity
  static const String appName = 'دانش‌یار';
  static const String previousName = 'دانش‌یار';
  static const String creatorName = 'محمد شایان واحدی';
  static const String grade = 'سامانه یکپارچه آموزشی و مدیریتی';
  static const String major = 'نسخه ۱۲ VIP • حالت آفلاین';

  // App version
  static const String version = '12.1.0';
  static const String buildNumber = '13';
  static const int versionCode = 13;

  // Admin password
  // Temporary demo-only offline access codes. These are not secure secrets:
  // the codes are embedded in the APK and MUST be replaced by server-side
  // authentication before any real school data is used.
  static const String defaultAdminPassword = '8642'; // Legacy demo compatibility.
  static const Map<String, String> demoRolePasswords = {
    'teacher': '3579',
    'deputy': '4680',
    'parent': '2468',
    'school_manager': '5791',
    'organization_manager': '8642',
  };

  // Storage keys
  static const String kRole = 'role';
  static const String kDisplayName = 'display_name';
  static const String kThemeIndex = 'theme_index';
  static const String kAnimationsEnabled = 'animations_enabled';
  static const String kMusicVolume = 'music_volume';
  static const String kMusicPath = 'music_path';
  static const String kMusicTitle = 'music_title';
  static const String kMusicCoverPath = 'music_cover_path';
}
