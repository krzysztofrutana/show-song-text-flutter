import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pomocnik_wokalisty/helpers/ad_helper.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

/// Interstitial ad shown on every third call of [showInterstitialAds].
/// Call [initializeInterstitialMobileAdsSDK] from `initState` and
/// [disposeInterstitialAds] from `dispose`.
mixin InterstitialAds {
  static int _showAdCounter = 0;
  final _consentManager = AdMobInitializationHelper();
  bool _isMobileAdsInitializeCalled = false;
  bool _isDisposed = false;
  InterstitialAd? interstitialAd;

  void showInterstitialAds() {
    _showAdCounter++;
    if (_showAdCounter < 3) return;

    final ad = interstitialAd;
    if (ad == null) return;
    _showAdCounter = 0;

    // The ad can be shown only once - forget it so it is never reused.
    interstitialAd = null;
    try {
      ad.show();
    } catch (e) {
      debugPrint("Error when showing ads: $e");
      ad.dispose();
      _loadAd();
    }
  }

  void _loadAd() {
    if (_isDisposed) return;

    InterstitialAd.load(
      adUnitId: AdHelper.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _loadAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint("Ad failed to show: $error");
              ad.dispose();
              _loadAd();
            },
          );
          interstitialAd = ad;
        },
        onAdFailedToLoad: (err) {
          debugPrint("Ad failed to load with error: $err");
        },
      ),
    );
  }

  Future<void> initializeInterstitialMobileAdsSDK() async {
    if (!Platform.isAndroid || _isMobileAdsInitializeCalled) return;
    _isMobileAdsInitializeCalled = true;

    try {
      if (await _consentManager.canRequestAds()) {
        _loadAd();
      }
    } catch (e) {
      debugPrint("Error when loading ads: $e");
    }
  }

  void disposeInterstitialAds() {
    _isDisposed = true;
    interstitialAd?.dispose();
    interstitialAd = null;
  }
}
