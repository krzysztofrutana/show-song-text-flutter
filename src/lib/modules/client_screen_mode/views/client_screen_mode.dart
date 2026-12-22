import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/app_settings.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/page_turner.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/cubit/client_screen_mode_cubit.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/send_to_client_model.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/client_cubit/client_cubit.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClientScreenMode extends StatefulWidget {
  const ClientScreenMode({super.key, this.cubit});

  /// Replaces the cubit the screen creates for itself (tests).
  final ClientCubit? cubit;

  @override
  State<ClientScreenMode> createState() => _ClientScreenModeState();
}

class _ClientScreenModeState extends State<ClientScreenMode> {
  late final ClientCubit _clientCubit;
  late final ClientScreenModeCubit _screenModeCubit;
  late final InterstitialAdService _ads;
  StreamSubscription<dynamic>? _dataSubscription;
  String _title = "";
  int _fontSize = PrefsKeys.defaultFontSize;
  bool _isDialogOpen = false;

  /// Moved back to the top whenever a new text arrives.
  final _scrollController = ScrollController();
  final _pedalThrottler = Throttler();

  @override
  void initState() {
    super.initState();

    _clientCubit =
        widget.cubit ??
        ClientCubit(client: context.read(), prefs: context.read());
    _screenModeCubit = context.read<ClientScreenModeCubit>();
    _ads = context.read<InterstitialAdService>();
    _fontSize =
        context.read<SharedPreferences>().getInt(PrefsKeys.fontSize) ??
        PrefsKeys.defaultFontSize;

    // The screen is used as a display, so it must not go to sleep - no
    // matter how the connection was established.
    FullScreenHelper.instance.setFullScreen(true);
    WakelockHelper.instance.enable();

    _dataSubscription = _clientCubit.dataStream.listen(
      (data) => _onDataReceived(data as String),
      onError: _showConnectionErrorToast,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkInitialData();
    });
  }

  @override
  void dispose() {
    _dataSubscription?.cancel();
    _pedalThrottler.cancel();
    _scrollController.dispose();
    _clientCubit.stop();
    if (widget.cubit == null) _clientCubit.close();
    _screenModeCubit.clear();
    FullScreenHelper.instance.setFullScreen(false);
    WakelockHelper.instance.disable();
    // The screen may be watched by an audience - an ad only after leaving it.
    _ads.maybeShow();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return BlocProvider.value(
      value: _clientCubit,
      child: BlocListener<ClientCubit, ClientState>(
        listenWhen: (previous, current) =>
            !previous.connectionError && current.connectionError,
        listener: (context, state) {
          _showSetIpDialog(localizations.connectionFailedCheckIp);
        },
        child: BlocBuilder<ClientCubit, ClientState>(
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              actions: [
                if (!state.isConnected && !state.connectionStarted)
                  IconButton(
                    icon: const Icon(Icons.link),
                    tooltip: localizations.connectionToTheServer,
                    onPressed: () => _showSetIpDialog(null),
                  ),
              ],
              leading: BackButton(onPressed: () => Navigator.of(context).pop()),
              title: Text(_title, overflow: TextOverflow.ellipsis, maxLines: 1),
            ),
            // The whole body keeps the focus, so a pedal scrolls the text -
            // otherwise its keys moved to the Back button and pressed it.
            body: Focus(
              autofocus: true,
              onKeyEvent: _onKeyEvent,
              child: _getBody(state, localizations),
            ),
          ),
        ),
      ),
    );
  }

  /// A page turner pedal connected to this device scrolls its text. Left and
  /// Right do nothing - the presenter changes the songs - but they are taken
  /// too, otherwise they would move the focus to the Back button.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final forward = PageTurner.forwardKeys.contains(key);
    if (forward || PageTurner.backKeys.contains(key)) {
      if (event is! KeyUpEvent) {
        _pedalThrottler.throttle(
          duration: PageTurner.throttle,
          onThrottle: () =>
              PageTurner.scroll(_scrollController, forward: forward),
        );
      }
      return KeyEventResult.handled;
    }
    return key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  Widget _getBody(ClientState state, AppLocalizations localizations) {
    if (!state.isConnected && !state.reconnecting) {
      return Center(
        child: state.connectionStarted
            ? Text(localizations.connecting)
            : Text(localizations.noConnection),
      );
    }

    // The last text stays readable while the connection comes back - and in
    // the same place of the widget tree, so it keeps its scroll position.
    return Column(
      children: [
        if (state.reconnecting) ...[
          const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(localizations.reconnecting),
          ),
        ],
        Expanded(key: const ValueKey('text'), child: _buildText(localizations)),
      ],
    );
  }

  Widget _buildText(AppLocalizations localizations) {
    return BlocBuilder<ClientScreenModeCubit, ClientScreenModeState>(
      builder: (context, state) => SizedBox.expand(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
          child: Text(
            state.text.isEmpty ? localizations.noTextToDisplay : state.text,
            style: TextStyle(
              fontSize: _fontSize.toDouble(),
              color: Theme.of(context).textTheme.bodyLarge?.color,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }

  void _onDataReceived(String data) {
    final model = SendToClientModel.tryDecode(data);
    // Malformed, or a message type added by a newer app version.
    if (model == null) return;

    if (!mounted) return;
    // After reconnecting the server repeats the text that is already shown -
    // the reader must not lose their place.
    if (model.text == _screenModeCubit.state.text && model.title == _title) {
      return;
    }
    _screenModeCubit.setText(model.text);
    setState(() => _title = model.title);
    // A new song starts from its beginning, not where the last one was left.
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _checkInitialData() async {
    final state = _clientCubit.state;
    if (state.isConnected || state.connectionStarted) return;

    if (state.ip.isNotEmpty) {
      await _showReconnectDialog(state.ip);
    } else {
      await _showSetIpDialog(null);
    }
  }

  void _connect(String ip) {
    _clientCubit.setIp(ip);
    _clientCubit.startConnection();
  }

  Future<void> _showReconnectDialog(String lastIp) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final localizations = AppLocalizations.of(context)!;
    final reuse = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          localizations.connectionToTheServer,
          style: const TextStyle(fontSize: 20),
        ),
        content: SingleChildScrollView(
          child: ListBody(
            children: <Widget>[
              Text(
                localizations.theAddressOfTheLastServerUsedIs,
                textAlign: TextAlign.center,
              ),
              Text(
                lastIp,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(localizations.reuseThisAddress, textAlign: TextAlign.center),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            child: Text(localizations.cancel),
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          TextButton(
            child: Text(localizations.yes),
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    _isDialogOpen = false;
    if (!mounted) return;

    if (reuse == true) _connect(lastIp);
  }

  Future<void> _showSetIpDialog(String? errorMessage) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final ip = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ServerIpDialog(
        initialIp: _clientCubit.state.ip,
        errorMessage: errorMessage,
      ),
    );

    _isDialogOpen = false;
    if (!mounted || ip == null) return;

    _connect(ip);
  }

  void _showConnectionErrorToast(Object error, StackTrace stackTrace) {
    // A silent server is expected (it was closed, the network dropped);
    // other socket errors are worth a look.
    if (error is! ConnectionTimeoutException) {
      ErrorReporting.report(error, stackTrace);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.connectionLost)),
    );
  }
}

class _ServerIpDialog extends StatefulWidget {
  const _ServerIpDialog({required this.initialIp, this.errorMessage});

  final String initialIp;
  final String? errorMessage;

  @override
  State<_ServerIpDialog> createState() => _ServerIpDialogState();
}

class _ServerIpDialogState extends State<_ServerIpDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialIp,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  Future<void> _scan() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _QrScannerDialog(),
    );
    if (!mounted || code == null) return;

    // Whatever was scanned is put in the field - the validator tells when it
    // is not an IP address.
    _controller.text = code.trim();
    _confirm();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(localizations.connectionToTheServer),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: ListBody(
            children: <Widget>[
              TextFormField(
                controller: _controller,
                // Not a number keyboard - on some of them (e.g. with a Polish
                // locale) the decimal key is a comma, not a dot.
                keyboardType: TextInputType.text,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _confirm(),
                decoration: InputDecoration(
                  hintText: localizations.enterTheIpFromTheServerSettings,
                  labelText: 'IP',
                  // The message with an example address needs two lines in a
                  // dialog on a small phone.
                  errorMaxLines: 3,
                  suffixIcon: IconButton(
                    tooltip: localizations.scanQrCode,
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: _scan,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return localizations.ipIsRequired;
                  }
                  if (!isValidIpv4(value.trim())) {
                    return localizations.invalidIpAddress;
                  }
                  return null;
                },
              ),
              if (widget.errorMessage != null) ...[
                const SizedBox(height: 10.0),
                Text(
                  widget.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: Text(localizations.cancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextButton(onPressed: _confirm, child: Text(localizations.yes)),
      ],
    );
  }
}

class _QrScannerDialog extends StatefulWidget {
  const _QrScannerDialog();

  @override
  State<_QrScannerDialog> createState() => _QrScannerDialogState();
}

class _QrScannerDialogState extends State<_QrScannerDialog> {
  bool _handled = false;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(localizations.scanQrCode),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
      ],
      content: SizedBox(
        width: 300,
        height: 300,
        child: MobileScanner(
          errorBuilder: (context, error) => _ScannerError(
            permissionDenied:
                error.errorCode == MobileScannerErrorCode.permissionDenied,
          ),
          onDetect: (capture) {
            if (_handled) return;
            for (final barcode in capture.barcodes) {
              final code = barcode.rawValue;
              if (code != null) {
                _handled = true;
                Navigator.of(context).pop(code);
                return;
              }
            }
          },
        ),
      ),
    );
  }
}

/// Shown instead of the camera preview when the camera cannot be used.
class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.permissionDenied});

  final bool permissionDenied;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.no_photography_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(
            permissionDenied
                ? localizations.cameraPermissionDenied
                : localizations.cameraUnavailable,
            textAlign: TextAlign.center,
          ),
          if (permissionDenied) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: AppSettings.open,
              child: Text(localizations.openSettings),
            ),
          ],
        ],
      ),
    );
  }
}

/// Whether [value] is an IPv4 address like `192.168.1.10`.
@visibleForTesting
bool isValidIpv4(String value) {
  final parts = value.split('.');
  if (parts.length != 4) return false;
  for (final part in parts) {
    if (part.isEmpty || part.length > 3) return false;
    final number = int.tryParse(part);
    if (number == null || number < 0 || number > 255 || '$number' != part) {
      return false;
    }
  }
  return true;
}
