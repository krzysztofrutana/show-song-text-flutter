import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

class InitializeScreen extends StatefulWidget {
  const InitializeScreen({super.key, this.consent});

  /// Only tests pass it.
  final AdMobInitializationHelper? consent;

  @override
  State<InitializeScreen> createState() => _InitializeScreenState();
}

class _InitializeScreenState extends State<InitializeScreen> {
  late final _initializationHelper =
      widget.consent ?? AdMobInitializationHelper();

  @override
  void initState() {
    super.initState();

    _initialize();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  Future<void> _initialize() async {
    final router = GoRouter.of(context);
    final interstitialAds = context.read<InterstitialAdService>();
    final helper = _initializationHelper;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The app opens right away - waiting for the consent server and the
      // Mobile Ads SDK took seconds on every start. A consent form, when one
      // is required, is shown over the app.
      router.go(AppRoutes.home);
      unawaited(_initializeAds(helper, interstitialAds));
    });
  }

  static Future<void> _initializeAds(
    AdMobInitializationHelper helper,
    InterstitialAdService interstitialAds,
  ) async {
    try {
      // The consent flow waits for the user while the form is shown, so
      // the limit is generous - it only guards against a call that never
      // completes.
      await helper.initialize().timeout(const Duration(minutes: 2));
      // Have an ad ready for the first opportunity.
      unawaited(interstitialAds.preload());
    } catch (error, stackTrace) {
      // Ads must never get in the user's way.
      ErrorReporting.report(error, stackTrace);
    }
  }
}
