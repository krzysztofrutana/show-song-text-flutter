import 'dart:io';

import 'package:async_preferences/async_preferences.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/backup/library_backup_actions.dart';
import 'package:pomocnik_wokalisty/modules/dialogs/policy_dialog.dart';
import 'package:pomocnik_wokalisty/modules/localization/bloc/localization_cubit.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/bloc/navigation_drawer_bloc.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_cubit.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_state.dart';

class MyNavigationDrawer extends StatefulWidget {
  const MyNavigationDrawer({super.key});

  @override
  State<MyNavigationDrawer> createState() => _MyNavigationDrawerState();
}

class _MyNavigationDrawerState extends State<MyNavigationDrawer> {
  final _initializationHelper = AdMobInitializationHelper();
  late final Future<bool> _future;
  late final Future<String> _versionFuture;

  final List<DropdownMenuEntry<String>> _supportedLanguageList = [
    const DropdownMenuEntry<String>(
      value: 'pl',
      label: "PL",
      leadingIcon: _Flag('pl', size: 25),
    ),
    const DropdownMenuEntry<String>(
      value: 'en',
      label: "EN",
      leadingIcon: _Flag('en', size: 25),
    ),
  ];

  late final TapGestureRecognizer _privacyPolicyRecognizer;
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _changePrivacyRecognizer;

  @override
  void initState() {
    super.initState();

    _future = _isUnderGdpr();
    _versionFuture = _getActualVersion();
    _privacyPolicyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicy('privacy_policy');
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicy('terms_and_conditions');
    _changePrivacyRecognizer = TapGestureRecognizer()
      ..onTap = _changePrivacyPreferences;
  }

  @override
  void dispose() {
    _privacyPolicyRecognizer.dispose();
    _termsRecognizer.dispose();
    _changePrivacyRecognizer.dispose();
    super.dispose();
  }

  String get _languageCode {
    final code = context.read<LocalizationCubit>().state.locale.languageCode;
    return _supportedLanguageList.any((entry) => entry.value == code)
        ? code
        : LocalizationCubit.fallbackLanguageCode;
  }

  void _showPolicy(String fileNamePrefix) {
    final language = _languageCode;
    showDialog(
      context: context,
      builder: (context) =>
          PolicyDialog(mdFileName: '${fileNamePrefix}_$language.md'),
    );
  }

  Future<void> _changePrivacyPreferences() async {
    final localizations = AppLocalizations.of(context)!;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();

    final didChangePreferences = await _initializationHelper
        .changePrivacyPreferences();

    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text(
          didChangePreferences
              ? localizations.yourPrivacyChoicesHaveBeenUpdated
              : localizations
                    .anErrorOccurredWhileTryingToChangeYourPrivacyPreferences,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final items = _getNavigationItems(context);
    return BlocBuilder<NavigationDrawerBloc, NavigationDrawerState>(
      builder: (context, state) {
        return Drawer(
          // The whole drawer scrolls: with a fixed header and footer a phone
          // held horizontally had no room left for the items. When
          // everything fits, the footer stays at the bottom.
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _makeHeaderItem(context)),
              SliverList.builder(
                itemCount: items.length,
                itemBuilder: (context, index) =>
                    _makeListItem(items[index], state),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _makeFooterItem(context, localizations),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _isUnderGdpr() async {
    if (!Platform.isAndroid) return false;

    final preferences = AsyncPreferences();
    return await preferences.getInt('IABTCF_gdprApplies') == 1;
  }

  List<_NavigationItem> _getNavigationItems(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return [
      _NavigationItem(
        page: NavigationPage.songsList,
        title: localizations.songsList,
        icon: const ImageIcon(
          AssetImage('assets/images/icons/note.png'),
          size: 20,
        ),
      ),
      _NavigationItem(
        page: NavigationPage.playlistList,
        title: localizations.playlists,
        icon: const ImageIcon(
          AssetImage('assets/images/icons/playlist.png'),
          size: 20,
        ),
      ),
      _NavigationItem(
        page: NavigationPage.serverSettings,
        title: localizations.presentationSettings,
        icon: const ImageIcon(
          AssetImage('assets/images/icons/settings.png'),
          size: 20,
        ),
      ),
      _NavigationItem(
        title: localizations.clientMode,
        icon: const Icon(Icons.cast, size: 20),
      ),
      _NavigationItem(
        title: localizations.exportLibrary,
        icon: const Icon(Icons.file_upload_outlined, size: 20),
        action: LibraryBackupActions.export,
      ),
      _NavigationItem(
        title: localizations.importLibrary,
        icon: const Icon(Icons.file_download_outlined, size: 20),
        action: LibraryBackupActions.import,
      ),
      _NavigationItem(
        page: NavigationPage.help,
        title: localizations.help,
        icon: const Icon(Icons.help_outline, size: 20),
      ),
    ];
  }

  Widget _getSelectedLanguageIcon(String languageCode) {
    return _Flag(languageCode, size: 18);
  }

  Widget _makeHeaderItem(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    // Not DrawerHeader - its fixed height is too small for the text when the
    // system font is large.
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.fromLTRB(
        16,
        16 + MediaQuery.paddingOf(context).top,
        16,
        8,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: Divider.createBorderSide(context)),
      ),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.topCenter,
            child: CircleAvatar(
              // The logo file is ~2000 px - decoding it at full size took
              // ~15 MB of memory for a 70 dp avatar.
              backgroundImage: ResizeImage(
                AssetImage('assets/images/logo/logo.png'),
                width: 256,
              ),
              radius: 35,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.bottomCenter,
            child: AutoSizeText(
              localizations.singersAssistant,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              maxLines: 1,
              minFontSize: 10,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: AutoSizeText(
              "by Krzysztof Rutana",
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold),
              maxLines: 1,
              minFontSize: 8,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FutureBuilder<String>(
              future: _versionFuture,
              builder: (context, snapshot) {
                return AutoSizeText(
                  snapshot.hasData ? "${snapshot.data}" : "",
                  style: Theme.of(context).textTheme.labelSmall,
                  maxLines: 1,
                  minFontSize: 8,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _makeListItem(_NavigationItem data, NavigationDrawerState state) =>
      Card(
        shape: const ContinuousRectangleBorder(),
        elevation: 0,
        margin: EdgeInsets.zero,
        child: Builder(
          builder: (BuildContext context) => ListTile(
            title: Text(data.title),
            leading: data.icon,
            // Shows which page is open.
            selected: data.page != null && data.page == state.navigationPage,
            selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
            selectedColor: Theme.of(context).colorScheme.onSecondaryContainer,
            onTap: () => _handleItemClick(context, data),
          ),
        ),
      );

  Widget _makeFooterItem(
    BuildContext context,
    AppLocalizations localizations,
  ) => Builder(
    builder: (context) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: FractionalOffset.bottomCenter,
            child: Column(
              children: <Widget>[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: PopupMenuButton<String>(
                          initialValue: _languageCode,
                          onSelected: (value) {
                            context.read<LocalizationCubit>().setLocale(
                              Locale.fromSubtags(languageCode: value),
                            );
                          },
                          itemBuilder: (context) => _supportedLanguageList
                              .map(
                                (e) => PopupMenuItem<String>(
                                  value: e.value,
                                  child: Row(
                                    children: [
                                      if (e.leadingIcon != null) e.leadingIcon!,
                                      const SizedBox(width: 8),
                                      Text(e.label),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    localizations.language,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                _getSelectedLanguageIcon(_languageCode),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 24,
                        width: 1,
                        color: Theme.of(context).dividerColor.withAlpha(128),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BlocBuilder<ThemeCubit, ThemeState>(
                          builder: (context, state) {
                            return PopupMenuButton<ThemeMode>(
                              initialValue: state.themeMode,
                              onSelected: (value) {
                                context.read<ThemeCubit>().setThemeMode(value);
                              },
                              itemBuilder: (context) => [
                                _buildThemeMenuItem(
                                  context,
                                  ThemeMode.system,
                                  localizations.systemTheme,
                                  Icons.settings_brightness_outlined,
                                ),
                                _buildThemeMenuItem(
                                  context,
                                  ThemeMode.light,
                                  localizations.lightTheme,
                                  Icons.light_mode_outlined,
                                ),
                                _buildThemeMenuItem(
                                  context,
                                  ThemeMode.dark,
                                  localizations.darkTheme,
                                  Icons.dark_mode_outlined,
                                ),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        localizations.theme,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      state.themeMode == ThemeMode.system
                                          ? Icons.settings_brightness_outlined
                                          : state.themeMode == ThemeMode.light
                                          ? Icons.light_mode_outlined
                                          : Icons.dark_mode_outlined,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text.rich(
              textAlign: TextAlign.center,
              TextSpan(
                children: [
                  TextSpan(
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    text: localizations.privacyPolicy,
                    recognizer: _privacyPolicyRecognizer,
                  ),
                  TextSpan(
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    text: ' ${localizations.and} ',
                  ),
                  TextSpan(
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    text: localizations.termsAndConditions,
                    recognizer: _termsRecognizer,
                  ),
                ],
              ),
            ),
          ),
          FutureBuilder(
            future: _future,
            builder: (context, snapshot) => Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Visibility(
                visible: snapshot.hasData && snapshot.data == true,
                child: Text.rich(
                  textAlign: TextAlign.center,
                  TextSpan(
                    children: [
                      TextSpan(
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                        text: localizations.changePrivacyPolicy,
                        recognizer: _changePrivacyRecognizer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  void _handleItemClick(BuildContext context, _NavigationItem item) {
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    // Close the drawer first, so it is not open after coming back.
    navigator.pop();

    if (item.action case final action?) {
      // The drawer is gone once it closes - run the action in the
      // navigator's context, which stays.
      action(navigator.context);
      return;
    }

    final page = item.page;
    if (page == null) {
      router.push(AppRoutes.client);
    } else {
      context.read<NavigationDrawerBloc>().add(NavigateToEvent(page));
    }
  }

  PopupMenuItem<ThemeMode> _buildThemeMenuItem(
    BuildContext context,
    ThemeMode value,
    String label,
    IconData icon,
  ) {
    return PopupMenuItem<ThemeMode>(
      value: value,
      child: Row(
        children: [Icon(icon, size: 20), const SizedBox(width: 8), Text(label)],
      ),
    );
  }
}

Future<String> _getActualVersion() async {
  final packageInfo = await PackageInfo.fromPlatform();
  final version = packageInfo.version;
  final code = packageInfo.buildNumber;
  return '$version.$code';
}

class _NavigationItem {
  const _NavigationItem({
    required this.title,
    required this.icon,
    this.page,
    this.action,
  });

  /// `null` means the client mode screen, which is pushed on top of [Home]
  /// (unless the item has an [action]).
  final NavigationPage? page;

  /// Run instead of opening a page, e.g. exporting the library.
  final void Function(BuildContext context)? action;
  final String title;
  final Widget icon;
}

/// The flag of a language as an emoji - a flag package bundled megabytes
/// of images to show two of them.
class _Flag extends StatelessWidget {
  const _Flag(this.languageCode, {required this.size});

  final String languageCode;
  final double size;

  static const _emoji = {'pl': '🇵🇱', 'en': '🇬🇧'};

  @override
  Widget build(BuildContext context) {
    return Text(
      _emoji[languageCode] ?? '🏳️',
      style: TextStyle(fontSize: size * 0.8, height: 1),
    );
  }
}
