import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation_settings/cubit/presentation_settings_cubit.dart';
import 'package:pomocnik_wokalisty/modules/presentation_settings/helpers/presentation_settings_validator.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/server_cubit/server_cubit.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PresentationSettings extends StatefulWidget {
  const PresentationSettings({super.key});

  @override
  State<PresentationSettings> createState() => _PresentationSettingsState();
}

class _PresentationSettingsState extends State<PresentationSettings>
    with PresentationSettingsValidator {
  late final PresentationSettingsCubit _presentationSettingsCubit =
      PresentationSettingsCubit(prefs: context.read())..initSettings();

  @override
  void initState() {
    super.initState();
    context.read<ServerCubit>().refreshIp();
  }

  @override
  void dispose() {
    _presentationSettingsCubit.close();
    super.dispose();
  }

  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          getFormSection(context),
          const SizedBox(height: 20.0),
          getServerSection(context),
        ],
      ),
    );
  }

  InputDecorator getFormSection(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: localizations.presentationScreen,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
        contentPadding: const EdgeInsets.only(
          top: 20,
          left: 10,
          right: 10,
          bottom: 50,
        ),
      ),
      child:
          BlocSelector<
            PresentationSettingsCubit,
            PresentationSettingsStateBase,
            AutovalidateMode
          >(
            bloc: _presentationSettingsCubit,
            selector: (state) => state.autovalidateMode,
            builder: (context, AutovalidateMode autovalidateMode) {
              return Form(
                key: _formKey,
                autovalidateMode: autovalidateMode,
                child: Column(
                  children: [
                    BlocBuilder<
                      PresentationSettingsCubit,
                      PresentationSettingsStateBase
                    >(
                      bloc: _presentationSettingsCubit,
                      buildWhen: (previous, current) =>
                          double.tryParse(current.fontSize) != null,
                      builder: (context, state) => Text(
                        localizations.thisWillBeTheFontSize,
                        style: TextStyle(
                          fontSize: double.tryParse(state.fontSize) ?? 15.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20.0),
                    TextFormField(
                      initialValue: _presentationSettingsCubit.state.fontSize,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) =>
                          validateFontSize(value, localizations),
                      onChanged: (value) => _onFontSizeChange(value, context),
                      decoration: InputDecoration(
                        labelText: localizations.fontSize,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  Widget getServerSection(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return BlocBuilder<ServerCubit, ServerState>(
      builder: (context, state) => InputDecorator(
        decoration: InputDecoration(
          labelText: localizations.serverSettings,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
          contentPadding: const EdgeInsets.only(
            top: 20,
            left: 10,
            right: 10,
            bottom: 30,
          ),
        ),
        child: Column(
          children: [
            if (state.serverStarted && state.ip != null) ...[
              QrImageView(
                data: state.ip!,
                size: 200.0,
                // QR scanners need dark modules on a light background,
                // also in the dark theme.
                backgroundColor: Colors.white,
              ),
              const SizedBox(height: 10.0),
              Text(localizations.currentIP),
              Text(
                state.ip!,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10.0),
            ],
            state.serverStarted
                ? Text(
                    localizations.numberOfConnectedDevices(
                      state.activeClientsCount,
                    ),
                  )
                : Text(localizations.serverDown),
            if (state.error case final error?) ...[
              const SizedBox(height: 8.0),
              Text(
                switch (error) {
                  ServerError.noNetwork =>
                    localizations.serverWaitingForNetwork,
                  ServerError.bindFailed => localizations.serverStartFailed,
                },
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            // While waiting for the network the server is still wanted -
            // offer to stop waiting.
            state.serverStarted || state.error == ServerError.noNetwork
                ? TextButton.icon(
                    onPressed: () => context.read<ServerCubit>().stop(),
                    icon: Icon(
                      Icons.stop_circle_outlined,
                      color: Theme.of(context).colorScheme.error,
                      size: 40,
                    ),
                    label: Text(
                      localizations.stopServer,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  )
                : TextButton.icon(
                    onPressed: () => context.read<ServerCubit>().start(),
                    icon: Icon(
                      Icons.play_arrow_outlined,
                      color: AppColors.of(context).success,
                      size: 40,
                    ),
                    label: Text(
                      localizations.startServer,
                      style: TextStyle(color: AppColors.of(context).success),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  void _onFontSizeChange(String value, BuildContext context) {
    if (_formKey.currentState!.validate()) {
      _presentationSettingsCubit.setFontSize(value);
      _showConfirmSaveToast(context);
    } else {
      _presentationSettingsCubit.updateAutovalidateMode(
        AutovalidateMode.always,
      );
    }
  }

  void _showConfirmSaveToast(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    UIHelper.showSnackBar(context, localizations.settingsHaveBeenSaved);
  }
}
