import 'app_config.dart';

/// A purchasable plan as shown on the paywall.
enum PassKind { week, month, lifetime }

/// In-app purchase hooks (RevenueCat). Nothing is created in the stores or in
/// RevenueCat from this repo. Offerings are fetched dynamically, so product
/// ids and prices can be set up later in the dashboards without an app update.
class IAPConfig {
  /// RevenueCat entitlement that unlocks Pro.
  static const String entitlement = 'pro';

  /// Product ids to create in both stores: com.roidnet.{app}.{product}.
  static String get weekProductId => '${AppConfig.packageName}.pass_1week';
  static String get monthProductId => '${AppConfig.packageName}.pass_1month';
  static String get lifetimeProductId => '${AppConfig.packageName}.pro_lifetime';

  /// Which plan a store product is, or null for an unknown product. Matching on
  /// the prefix also covers `pro_lifetime_welcome`.
  static PassKind? kindOf(String productId) {
    if (productId.startsWith(weekProductId)) return PassKind.week;
    if (productId.startsWith(monthProductId)) return PassKind.month;
    if (productId.startsWith(lifetimeProductId)) return PassKind.lifetime;
    return null;
  }

  /// Length of each non-renewing pass, in days. Null for any other product.
  static int? passDays(String productId) {
    if (productId.startsWith(weekProductId)) return 7;
    if (productId.startsWith(monthProductId)) return 30;
    return null;
  }

  /// RevenueCat offering ids. `default` is the current offering; `welcome`
  /// holds the one-time discounted copy (about 40-50% off) of the same plans.
  static const String welcomeOffering = 'welcome';

  /// Planned prices (AUD) for the dashboards. Never shown in the app; the
  /// paywall shows the localized price the store returns.
  static const String plannedWeekPrice = '4.99';
  static const String plannedMonthPrice = '9.99';
  static const String plannedLifetimePrice = '29.99';

  /// Welcome offering: `pro_lifetime_welcome` (AUD 17.99) only.
  static const String plannedWelcomeLifetimePrice = '17.99';

  /// Minimum gap between value-moment paywalls.
  static const Duration paywallCooldown = Duration(hours: 24);

  /// Public SDK keys, passed at build time so no key lives in the repo:
  /// flutter build --dart-define=RC_KEY_ANDROID=... --dart-define=RC_KEY_IOS=...
  static const String revenueCatKeyAndroid = String.fromEnvironment('RC_KEY_ANDROID');
  static const String revenueCatKeyIos = String.fromEnvironment('RC_KEY_IOS');

  static bool isConfigured(bool isIos) =>
      (isIos ? revenueCatKeyIos : revenueCatKeyAndroid).isNotEmpty;
}
