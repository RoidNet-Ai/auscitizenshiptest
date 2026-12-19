/// Ad unit hooks. Real ids are passed at build time, so none live in the repo:
/// --dart-define=ADMOB_BANNER_ANDROID=... --dart-define=ADMOB_BANNER_IOS=...
/// The AdMob app ids must also be added to AndroidManifest.xml and Info.plist
/// when ads are switched on. Until then no ad SDK code runs.
class AdConfig {
  static const String bannerAndroid = String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String bannerIos = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';

  static const String interstitialAndroid = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String interstitialIos = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');

  static String bannerUnit(bool isIos) => isIos ? bannerIos : bannerAndroid;
  static String interstitialUnit(bool isIos) => isIos ? interstitialIos : interstitialAndroid;

  /// True only when a real unit id is configured for this build.
  /// No test id is ever used as a fallback: without a real unit the app
  /// shows no ads at all.
  static bool get isConfigured => bannerAndroid.isNotEmpty || bannerIos.isNotEmpty;
}
