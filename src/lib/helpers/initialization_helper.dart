import 'dart:async';
import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';

/// Gathers the user's consent (UMP / GDPR) and only then initializes the
/// Mobile Ads SDK, as recommended by Google.
class AdMobInitializationHelper {
  /// The running or finished SDK initialization - cleared when it fails, so
  /// a later call tries again.
  static Future<void>? _initialization;

  /// Completes when the consent flow has finished (the consent form, if
  /// required, has been dismissed) and the SDK is initialized when allowed.
  Future<FormError?> initialize() async {
    if (!Platform.isAndroid) return null;

    // Consent given in an earlier session already allows ads - start the
    // SDK now instead of after the consent server answers (Google's UMP
    // guidance).
    unawaited(_initializeIfAllowed());

    final updateError = await _requestConsentInfoUpdate();
    if (updateError != null) {
      // Offline or UMP error - consent from a previous session may still
      // allow serving ads.
      await _initializeIfAllowed();
      return updateError;
    }

    FormError? formError;
    if (await ConsentInformation.instance.isConsentFormAvailable()) {
      formError = await _showConsentFormIfRequired();
    }

    await _initializeIfAllowed();
    return formError;
  }

  /// Refreshes the consent status. A slow network must not hold the start
  /// of the app - after [_consentUpdateTimeout] it counts as an error, like
  /// being offline.
  Future<FormError?> _requestConsentInfoUpdate() {
    final completer = Completer<FormError?>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (!completer.isCompleted) completer.complete(null);
      },
      (error) {
        if (!completer.isCompleted) completer.complete(error);
      },
    );
    return completer.future.timeout(
      _consentUpdateTimeout,
      onTimeout: () =>
          FormError(errorCode: 0, message: 'Consent update timed out'),
    );
  }

  static const _consentUpdateTimeout = Duration(seconds: 15);

  Future<FormError?> _showConsentFormIfRequired() async {
    final status = await ConsentInformation.instance.getConsentStatus();
    if (status != ConsentStatus.required) return null;

    final consentForm = await _loadConsentForm();
    if (consentForm.error != null) return consentForm.error;

    return _showForm(consentForm.form!);
  }

  Future<({ConsentForm? form, FormError? error})> _loadConsentForm() {
    final completer = Completer<({ConsentForm? form, FormError? error})>();
    ConsentForm.loadConsentForm(
      (form) => completer.complete((form: form, error: null)),
      (error) => completer.complete((form: null, error: error)),
    );
    return completer.future;
  }

  Future<FormError?> _showForm(ConsentForm form) {
    final completer = Completer<FormError?>();
    form.show((error) => completer.complete(error));
    return completer.future;
  }

  Future<void> _initializeIfAllowed() async {
    final running = _initialization;
    if (running != null) return running;
    if (!await canRequestAds()) return;

    // Another call may have started it while consent was checked.
    final initialization = _initialization ??= MobileAds.instance
        .initialize()
        .then((_) {});
    try {
      await initialization;
    } catch (error, stackTrace) {
      if (identical(_initialization, initialization)) _initialization = null;
      ErrorReporting.report(error, stackTrace);
    }
  }

  /// Shows the privacy options form so the user can change their choices.
  /// Returns `true` when the form was shown and dismissed without an error.
  Future<bool> changePrivacyPreferences() async {
    if (!Platform.isAndroid) return false;

    final updateError = await _requestConsentInfoUpdate();
    if (updateError != null) return false;

    final completer = Completer<FormError?>();
    await ConsentForm.showPrivacyOptionsForm(
      (error) => completer.complete(error),
    );
    final error = await completer.future;
    if (error != null) return false;

    await _initializeIfAllowed();
    return true;
  }

  Future<bool> canRequestAds() async {
    if (!Platform.isAndroid) return false;
    return ConsentInformation.instance.canRequestAds();
  }
}
