import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/iap_config.dart';
import '../store/app_store.dart';
import 'pro_grant.dart';

class ProOffer {
  const ProOffer({
    required this.id,
    required this.kind,
    required this.price,
    this.perWeek,
  });

  final String id;
  final PassKind kind;

  /// Localized price string from the store.
  final String price;

  /// Localized per-week equivalent, when the store provides one.
  final String? perWeek;
}

/// Standard plans and the one-time welcome plans.
class Offers {
  const Offers({this.standard = const [], this.welcome = const []});

  final List<ProOffer> standard;
  final List<ProOffer> welcome;
}

/// Store backend behind the paywall. Production uses RevenueCat; tests use a fake.
abstract class PurchaseBackend {
  bool get configured;
  Future<void> start(void Function(ProGrant grant) onChanged);
  Future<Offers> offers();

  /// Returns the grant after the purchase, or null when the user cancelled.
  Future<ProGrant?> buy(String offerId);
  Future<ProGrant> restore();
}

class NoBackend implements PurchaseBackend {
  @override
  bool get configured => false;
  @override
  Future<void> start(void Function(ProGrant) onChanged) async {}
  @override
  Future<Offers> offers() async => const Offers();
  @override
  Future<ProGrant?> buy(String offerId) async => null;
  @override
  Future<ProGrant> restore() async => ProGrant.none;
}

class RevenueCatBackend implements PurchaseBackend {
  RevenueCatBackend(this._key);

  final String _key;
  final Map<String, Package> _packages = {};

  @override
  bool get configured => true;

  /// The `pro` entitlement covers lifetime. Pass expiry is computed from the
  /// purchase dates, so a non-renewing pass ends on time even where the
  /// store gives it no duration.
  static ProGrant _grant(CustomerInfo i) {
    final fromDates = ProGrant.fromPurchases([
      for (final t in i.nonSubscriptionTransactions)
        if (DateTime.tryParse(t.purchaseDate) case final d?) (t.productIdentifier, d.toLocal()),
    ]);
    final entitled = i.entitlements.active[IAPConfig.entitlement];
    final lifetime = fromDates.lifetime ||
        (entitled != null && entitled.productIdentifier.startsWith(IAPConfig.lifetimeProductId));
    return ProGrant(lifetime: lifetime, expiresAt: fromDates.expiresAt);
  }

  @override
  Future<void> start(void Function(ProGrant) onChanged) async {
    await Purchases.configure(PurchasesConfiguration(_key));
    Purchases.addCustomerInfoUpdateListener((i) => onChanged(_grant(i)));
    onChanged(_grant(await Purchases.getCustomerInfo()));
  }

  static const _order = {PassKind.week: 0, PassKind.month: 1, PassKind.lifetime: 2};

  List<ProOffer> _map(Offering? o) {
    final out = <ProOffer>[];
    for (final p in o?.availablePackages ?? const <Package>[]) {
      // Packages are told apart by product, not package type: the passes use
      // custom package ids, and `$rc_lifetime` appears in both offerings.
      final kind = IAPConfig.kindOf(p.storeProduct.identifier);
      if (kind == null) continue;
      _packages[p.storeProduct.identifier] = p;
      out.add(ProOffer(
        id: p.storeProduct.identifier,
        kind: kind,
        price: p.storeProduct.priceString,
        perWeek: p.storeProduct.pricePerWeekString,
      ));
    }
    out.sort((a, b) => _order[a.kind]! - _order[b.kind]!);
    return out;
  }

  @override
  Future<Offers> offers() async {
    final all = await Purchases.getOfferings();
    _packages.clear();
    return Offers(
      standard: _map(all.current),
      welcome: _map(all.all[IAPConfig.welcomeOffering]),
    );
  }

  @override
  Future<ProGrant?> buy(String offerId) async {
    final pkg = _packages[offerId];
    if (pkg == null) return null;
    try {
      final r = await Purchases.purchase(PurchaseParams.package(pkg));
      return _grant(r.customerInfo);
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) == PurchasesErrorCode.purchaseCancelledError) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<ProGrant> restore() async => _grant(await Purchases.restorePurchases());
}

enum PurchaseIssue { none, unavailable, failed }

class PurchaseState {
  const PurchaseState({
    this.isPro = false,
    this.loading = false,
    this.offers = const Offers(),
    this.issue = PurchaseIssue.none,
    this.restoredNothing = false,
  });

  final bool isPro;
  final bool loading;
  final Offers offers;
  final PurchaseIssue issue;

  /// True after a restore that found no purchase.
  final bool restoredNothing;

  PurchaseState copyWith({
    bool? isPro,
    bool? loading,
    Offers? offers,
    PurchaseIssue? issue,
    bool? restoredNothing,
  }) => PurchaseState(
    isPro: isPro ?? this.isPro,
    loading: loading ?? this.loading,
    offers: offers ?? this.offers,
    issue: issue ?? this.issue,
    restoredNothing: restoredNothing ?? this.restoredNothing,
  );
}

final purchaseBackendProvider = Provider<PurchaseBackend>((ref) {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  if (!IAPConfig.isConfigured(ios)) return NoBackend();
  return RevenueCatBackend(ios ? IAPConfig.revenueCatKeyIos : IAPConfig.revenueCatKeyAndroid);
});

final proProvider = NotifierProvider<ProNotifier, PurchaseState>(ProNotifier.new);

class ProNotifier extends Notifier<PurchaseState> {
  static const _cacheKey = 'pro_grant_v2';

  Timer? _expiry;
  ProGrant _grant = ProGrant.none;

  @override
  PurchaseState build() {
    ref.onDispose(() => _expiry?.cancel());
    _grant = ProGrant.decode(ref.read(prefsProvider).getString(_cacheKey));
    return PurchaseState(isPro: _grant.activeAt(_now()));
  }

  DateTime _now() => ref.read(clockProvider)();

  PurchaseBackend get _backend => ref.read(purchaseBackendProvider);

  bool get available => _backend.configured;

  void _apply(ProGrant g) {
    _grant = g;
    ref.read(prefsProvider).setString(_cacheKey, g.encode());
    _refresh();
  }

  /// Re-evaluates the cached grant against the clock and arms a timer for the
  /// moment a pass runs out, so Pro closes without a restart.
  void _refresh() {
    _expiry?.cancel();
    final now = _now();
    final active = _grant.activeAt(now);
    if (active != state.isPro) state = state.copyWith(isPro: active);
    final end = _grant.expiresAt;
    if (active && !_grant.lifetime && end != null) {
      final wait = end.difference(now);
      // Timers longer than a day are re-armed on the next launch or purchase.
      if (wait < const Duration(days: 1)) _expiry = Timer(wait + const Duration(seconds: 1), _refresh);
    }
  }

  /// Call when the app comes back to the foreground.
  void recheck() => _refresh();

  /// Connects to the store and loads offerings. Safe to call more than once.
  Future<void> start() async {
    if (!_backend.configured) return;
    state = state.copyWith(loading: true, issue: PurchaseIssue.none);
    try {
      await _backend.start(_apply);
      state = state.copyWith(loading: false, offers: await _backend.offers());
      if (state.offers.standard.isEmpty) state = state.copyWith(issue: PurchaseIssue.unavailable);
    } catch (_) {
      state = state.copyWith(loading: false, issue: PurchaseIssue.unavailable);
    }
  }

  Future<void> buy(ProOffer offer) async {
    state = state.copyWith(loading: true, issue: PurchaseIssue.none, restoredNothing: false);
    try {
      final g = await _backend.buy(offer.id);
      if (g != null) _apply(g);
      state = state.copyWith(loading: false);
    } catch (_) {
      state = state.copyWith(loading: false, issue: PurchaseIssue.failed);
    }
  }

  Future<void> restore() async {
    state = state.copyWith(loading: true, issue: PurchaseIssue.none, restoredNothing: false);
    try {
      final g = await _backend.restore();
      _apply(g);
      state = state.copyWith(loading: false, restoredNothing: !g.activeAt(_now()));
    } catch (_) {
      state = state.copyWith(loading: false, issue: PurchaseIssue.failed);
    }
  }
}

/// True when Pro features are open: the user has Pro, or no store is
/// configured in this build (so the app is never locked without a way to pay).
final unlockedProvider = Provider<bool>((ref) {
  final pro = ref.watch(proProvider.select((s) => s.isPro));
  return pro || !ref.watch(purchaseBackendProvider).configured;
});
