import 'dart:async';
import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/ad_helper.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

/// Adaptive anchored banner ad. Takes no space until an ad is loaded, while
/// the keyboard is open, and on platforms without ads or without the user's
/// consent.
///
/// A failed load is retried after [BannerRetrySchedule] delays, and a new
/// ad sized for the new width is loaded when the width changes (rotation,
/// split screen).
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> with WidgetsBindingObserver {
  final _consent = AdMobInitializationHelper();
  final _retries = BannerRetrySchedule();
  BannerAd? _ad;

  /// The width the current ad was requested for.
  int? _width;

  /// Whether the current ad was requested for a landscape screen.
  bool _landscape = false;

  /// Increased by every load, so a late answer to an older load is dropped.
  int _generation = 0;
  Timer? _retryTimer;
  Timer? _resizeTimer;

  /// Read from the view - a Scaffold hides the keyboard from the
  /// MediaQuery of its body.
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    final open = View.of(context).viewInsets.bottom > 0;
    if (open != _keyboardOpen) setState(() => _keyboardOpen = open);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screen = MediaQuery.sizeOf(context);
    final width = screen.width.truncate();
    final landscape = screen.width > screen.height;
    if (_width == null) {
      _width = width;
      _landscape = landscape;
      _load();
    } else if (width != _width) {
      // Wait for the rotation to settle before asking for a new size.
      _resizeTimer?.cancel();
      _resizeTimer = Timer(const Duration(milliseconds: 300), () {
        _width = width;
        _landscape = landscape;
        _retries.reset();
        _retryTimer?.cancel();
        // An ad of the old width may not fit any more.
        _ad?.dispose();
        setState(() => _ad = null);
        _load();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    _retryTimer?.cancel();
    _resizeTimer?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  void _load() {
    if (!Platform.isAndroid) return;
    final generation = ++_generation;
    _request(generation).catchError((Object e) {
      debugPrint('Error when loading ads: $e');
      _scheduleRetry(generation);
    });
  }

  Future<void> _request(int generation) async {
    final width = _width!;
    if (!await _consent.canRequestAds() || !_isCurrent(generation)) return;

    // In landscape an adaptive banner takes a quarter of the height - the
    // standard one leaves room for the form.
    final size = _landscape
        ? AdSize.banner
        : await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !_isCurrent(generation)) return;

    await BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!_isCurrent(generation)) {
            ad.dispose();
            return;
          }
          _retries.reset();
          final previous = _ad;
          setState(() => _ad = ad as BannerAd);
          previous?.dispose();
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Ad failed to load with error: $error');
          ad.dispose();
          _scheduleRetry(generation);
        },
      ),
    ).load();
  }

  bool _isCurrent(int generation) => mounted && generation == _generation;

  void _scheduleRetry(int generation) {
    if (!_isCurrent(generation)) return;
    final delay = _retries.next();
    if (delay == null) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, _load);
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null) return const SizedBox.shrink();

    // Hidden while the keyboard is open: in landscape the space above it is
    // smaller than the banner, and an ad next to the keys invites mistaps.
    // Offstage keeps the AdWidget mounted - one taken out of the tree cannot
    // show its ad again.
    return Offstage(
      offstage: _keyboardOpen,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}

/// When to retry a failed banner load: after growing [delays], then not
/// any more until [reset] (a loaded ad or a new width).
@visibleForTesting
class BannerRetrySchedule {
  BannerRetrySchedule({
    this.delays = const [
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 2),
      Duration(minutes: 5),
      Duration(minutes: 5),
    ],
  });

  final List<Duration> delays;
  int _failures = 0;

  /// The delay before the next attempt, or `null` when there are no more.
  Duration? next() => _failures < delays.length ? delays[_failures++] : null;

  void reset() => _failures = 0;
}
