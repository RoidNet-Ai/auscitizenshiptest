import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../config/ad_config.dart';
import 'purchase_service.dart';

bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

/// Ads run only when a banner unit id is configured, the user is not Pro, and
/// the consent flow (UMP) has finished with permission to request ads.
bool get adsConfigured => AdConfig.bannerUnit(_ios).isNotEmpty;

class AdsGate extends Notifier<bool> {
  bool _started = false;

  @override
  bool build() => false;

  /// Consent first, then the SDK. Does nothing for Pro users or without ad ids.
  Future<void> start() async {
    if (_started || !adsConfigured || ref.read(proProvider).isPro) return;
    _started = true;
    await _askTracking();
    final params = ConsentRequestParameters(tagForUnderAgeOfConsent: false);
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) async {
          if (await ConsentInformation.instance.canRequestAds()) {
            await MobileAds.instance.updateRequestConfiguration(
              RequestConfiguration(
                ageRestrictedTreatment: AdConfig.tagForChildDirectedTreatment
                    ? AgeRestrictedTreatment.child
                    : AgeRestrictedTreatment.unspecified,
                maxAdContentRating: AdConfig.maxAdContentRating,
              ),
            );
            await MobileAds.instance.initialize();
            state = true;
          }
        });
      },
      (_) {},
    );
  }

  /// iOS only: Apple wants the tracking prompt once the app is active, so wait 1.2 s.
  Future<void> _askTracking() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    try {
      if (await AppTrackingTransparency.trackingAuthorizationStatus == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) {
      // Prompt unavailable on this device: ads fall back to non-personalised.
    }
  }

  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((_) {});
}

final adsGateProvider = NotifierProvider<AdsGate, bool>(AdsGate.new);

/// Adaptive banner that takes no space until it has loaded and never shows for
/// Pro users.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key});

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  Future<void> _load(double width) async {
    _requested = true;
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width.truncate());
    if (size == null || !mounted) return;
    final ad = BannerAd(
      size: size,
      adUnitId: AdConfig.bannerUnit(_ios),
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(proProvider.select((s) => s.isPro));
    final ready = ref.watch(adsGateProvider);
    if (pro || !ready || !adsConfigured) return const SizedBox.shrink();
    if (!_requested) _load(MediaQuery.sizeOf(context).width);
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      bottom: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
