import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pomocnik_wokalisty/helpers/ad_helper.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

/// The app-wide interstitial ad.
///
/// One ad is preloaded for the whole app and shown on every [showEvery]-th
/// call of [maybeShow], no matter which screen calls it. Does nothing on
/// platforms without ads or when the user's consent does not allow ads.
class InterstitialAdService {
  InterstitialAdService({
    AdMobInitializationHelper? consent,
    this.showEvery = 3,
  }) : _consent = consent ?? AdMobInitializationHelper();

  final AdMobInitializationHelper _consent;
  final int showEvery;

  int _counter = 0;
  InterstitialAd? _ad;
  bool _loading = false;

  /// Loads an ad in the background if none is ready. Safe to call often.
  Future<void> preload() async {
    if (!Platform.isAndroid || _ad != null || _loading) return;
    _loading = true;

    try {
      if (!await _consent.canRequestAds()) {
        _loading = false;
        return;
      }
    } catch (e) {
      debugPrint('Cannot check ad consent: $e');
      _loading = false;
      return;
    }

    await InterstitialAd.load(
      adUnitId: AdHelper.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              preload();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Ad failed to show: $error');
              ad.dispose();
              preload();
            },
          );
          _ad = ad;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Ad failed to load with error: $error');
        },
      ),
    );
  }

  /// Counts an ad opportunity (e.g. starting a presentation) and shows the
  /// preloaded ad on every [showEvery]-th one.
  void maybeShow() {
    _counter++;
    final ad = _ad;
    if (_counter < showEvery || ad == null) {
      preload();
      return;
    }

    _counter = 0;
    // An ad can be shown only once - forget it so it is never reused.
    _ad = null;
    try {
      ad.show();
    } catch (e) {
      debugPrint('Error when showing ads: $e');
      ad.dispose();
      preload();
    }
  }

  void dispose() {
    _ad?.dispose();
    _ad = null;
  }
}
