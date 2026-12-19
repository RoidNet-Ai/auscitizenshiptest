import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import 'ads_service.dart';
import 'purchase_service.dart';

/// One interstitial at a natural break (after a result), for free users only,
/// never more than once every few minutes and never at launch.
class InterstitialService {
  InterstitialService(this._ref);

  final Ref _ref;
  InterstitialAd? _ad;
  DateTime _last = DateTime.now();
  static const _gap = Duration(minutes: 4);

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> preload() async {
    if (_ad != null || !_ref.read(adsGateProvider)) return;
    final unit = AdConfig.interstitialUnit(_ios);
    if (unit.isEmpty) return;
    await InterstitialAd.load(
      adUnitId: unit,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _ad = ad,
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  void maybeShow() {
    if (_ref.read(proProvider).isPro || !_ref.read(adsGateProvider)) return;
    final ad = _ad;
    if (ad == null) {
      preload();
      return;
    }
    if (DateTime.now().difference(_last) < _gap) return;
    _ad = null;
    _last = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        preload();
      },
      onAdFailedToShowFullScreenContent: (a, _) => a.dispose(),
    );
    ad.show();
  }
}

final interstitialProvider = Provider<InterstitialService>(InterstitialService.new);
