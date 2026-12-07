import 'dart:io';

import 'package:flutter/foundation.dart';

/// AdMob ad unit IDs.
///
/// Debug and profile builds use Google's official test units - requesting
/// production ads during development counts as invalid traffic and can get
/// the AdMob account suspended.
class AdHelper {
  static const _bannerProd = 'ca-app-pub-4147589820070442/4505043527';
  static const _interstitialProd = 'ca-app-pub-4147589820070442/5606688110';

  // https://developers.google.com/admob/android/test-ads#demo_ad_units
  static const _bannerTest = 'ca-app-pub-3940256099942544/9214589741';
  static const _interstitialTest = 'ca-app-pub-3940256099942544/1033173712';

  static String get bannerAdUnitId {
    _ensureSupported();
    return kReleaseMode ? _bannerProd : _bannerTest;
  }

  static String get interstitialAdUnitId {
    _ensureSupported();
    return kReleaseMode ? _interstitialProd : _interstitialTest;
  }

  static void _ensureSupported() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Unsupported platform');
    }
  }
}
