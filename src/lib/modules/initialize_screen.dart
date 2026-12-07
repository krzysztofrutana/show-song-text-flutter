import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';

class InitializeScreen extends StatefulWidget {
  const InitializeScreen({super.key, required this.targetWidget});

  final Widget targetWidget;

  @override
  State<InitializeScreen> createState() => _InitializeScreenState();
}

class _InitializeScreenState extends State<InitializeScreen> {
  final _initializationHelper = AdMobInitializationHelper();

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
    final navigator = Navigator.of(context);
    final interstitialAds = context.read<InterstitialAdService>();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializationHelper.initialize();
      // Have an ad ready for the first opportunity.
      interstitialAds.preload();
      navigator.pushReplacement(
        MaterialPageRoute(builder: (context) => widget.targetWidget),
      );
    });
  }
}
