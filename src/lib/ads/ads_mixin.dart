import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pomocnik_wokalisty/helpers/ad_helper.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

/// Loads an adaptive banner for a screen. Call [initAds] from `initState`
/// and [disposeAds] from `dispose`.
mixin Ads<T extends StatefulWidget> on State<T> {
  final _consentManager = AdMobInitializationHelper();
  bool _isBannerRequested = false;
  BannerAd? bannerAd;

  void initAds() {
    _loadBanner().catchError((Object e) {
      debugPrint("Error when loading ads: $e");
    });
  }

  void disposeAds() {
    bannerAd?.dispose();
    bannerAd = null;
  }

  Widget getBannerWidget() {
    final ad = bannerAd;
    if (ad == null) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }

  Future<void> _loadBanner() async {
    if (!Platform.isAndroid || _isBannerRequested) return;
    _isBannerRequested = true;

    if (!await _consentManager.canRequestAds() || !mounted) return;

    final width = MediaQuery.sizeOf(context).width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;

    await BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => bannerAd = ad as BannerAd);
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint("Ad failed to load with error: $err");
          ad.dispose();
        },
      ),
    ).load();
  }
}
