/// Unified app configuration. All app-specific metadata and external links
/// live here; nothing is hardcoded elsewhere (RoidNet standards).
class AppConfig {
  static const String appNameEn = 'Australian Citizenship Test';
  static const String appNameAr = 'اختبار الجنسية الأسترالية';
  static const String packageName = 'com.roidnet.auscitizenshiptest';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  // Feature flags. Hooks are ready; live third-party keys are added later.
  static const bool supportsHuawei = false;
  static const bool isReligiousApp = false;
  static const bool adsEnabled = false;
  static const bool iapEnabled = false;
  static const bool useFirebase = true; // project roidnet-ai-2

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  static const String appStoreId = '';
  static String get appStoreUrl => 'https://apps.apple.com/app/id$appStoreId';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  // Official sources shown inside the app.
  static const String officialTestUrl =
      'https://immi.homeaffairs.gov.au/citizenship/test-and-interview/learn-about-citizenship-interview-and-test/learn-about-citizenship-test';
  static const String officialBookUrl =
      'https://immi.homeaffairs.gov.au/citizenship-subsite/files/our-common-bond-testable.pdf';
  static const String licenceUrl =
      'https://creativecommons.org/licenses/by/4.0/';

  // The real test rules (Department of Home Affairs).
  static const int examQuestions = 20;
  static const int examValuesQuestions = 5;
  static const int examPassMark = 15;
  static const int examMinutes = 45;
}
