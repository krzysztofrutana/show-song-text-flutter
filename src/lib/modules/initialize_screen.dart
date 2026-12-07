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

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // The consent flow waits for the user while the form is shown, so
        // the limit is generous - it only guards against a call that never
        // completes.
        await _initializationHelper.initialize().timeout(
          const Duration(minutes: 2),
        );
        // Have an ad ready for the first opportunity.
        unawaited(interstitialAds.preload());
      } catch (error, stackTrace) {
        // Ads must never keep the user out of the app.
        ErrorReporting.report(error, stackTrace);
      } finally {
        router.go(AppRoutes.home);
      }
    });
  }
}
