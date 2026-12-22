import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/duration_format.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/presentation_song_info.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/send_to_client_model.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/dialogs/recordings_dialog.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/modules/recordings/widgets/recording_widgets.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/server_cubit/server_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class PresentationView extends StatefulWidget {
  const PresentationView({super.key});

  @override
  State<PresentationView> createState() => _PresentationViewState();
}

class _PresentationViewState extends State<PresentationView> {
  static const _pageAnimationDuration = Duration(milliseconds: 300);

  final Throttler _throttler = Throttler();
  final PageController _pageViewController = PageController();

  late final PresentationBloc _presentationBloc;
  late final ServerCubit _serverCubit;
  late final InterstitialAdService _ads;
  StreamSubscription<PresentationState>? _presentationSubscription;
  List<PresentationSongInfo> _pages = const [];
  int _currentIndex = 0;
  int _fontSize = PrefsKeys.defaultFontSize;

  AudioPlayer? _audioPlayer;
  String? _lastSongId;
  bool _isPlayerLoading = false;
  bool _showRecordingPanel = false;
  late final RecordingCubit _recordingCubit;

  /// Incremented on every song change so that a slow audio load for a
  /// previous song cannot overwrite the player of the current one.
  int _audioGeneration = 0;

  PresentationSongInfo? get _currentPageInfo =>
      _pages.isEmpty ? null : _pages[_currentIndex];

  @override
  void initState() {
    super.initState();

    _presentationBloc = context.read<PresentationBloc>();
    _recordingCubit = RecordingCubit(recordingService: context.read());
    _serverCubit = context.read<ServerCubit>();
    _ads = context.read<InterstitialAdService>();

    _pages = _buildPages(_presentationBloc.state.songs);
    // The songs are usually set right before this screen is pushed; the event
    // may still be in flight, so pick them up as soon as they arrive.
    _presentationSubscription = _presentationBloc.stream.listen((state) {
      if (!mounted || _pages.isNotEmpty || state is! PresentationActive) {
        return;
      }
      setState(() => _pages = _buildPages(state.songs));
      _onCurrentPageChanged();
    });

    _fontSize =
        context.read<SharedPreferences>().getInt(PrefsKeys.fontSize) ??
        PrefsKeys.defaultFontSize;

    FullScreenHelper.instance.setFullScreen(true);
    WakelockHelper.instance.enable();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onCurrentPageChanged();
    });
  }

  List<PresentationSongInfo> _buildPages(List<Song> songs) => [
    for (var i = 0; i < songs.length; i++)
      PresentationSongInfo(
        songNumber: i + 1,
        totalSongsCount: songs.length,
        song: songs[i],
      ),
  ];

  @override
  void dispose() {
    _presentationSubscription?.cancel();
    _throttler.cancel();
    _audioGeneration++;
    _disposeAudioPlayer();
    // Discards a recording that was not stopped.
    _recordingCubit.close();
    FullScreenHelper.instance.setFullScreen(false);
    WakelockHelper.instance.disable();
    _pageViewController.dispose();
    for (final controller in _songScrollControllers.values) {
      controller.dispose();
    }
    _clearClients();
    _presentationBloc.add(ClearPresentationStore());
    // Never during a presentation - only when it is over.
    _ads.maybeShow();
    super.dispose();
  }

  /// Keys sent by page turner pedals (and keyboards): down / page down /
  /// space scroll the song forward and move to the next song at its end; up /
  /// page up scroll back and move to the previous song at its beginning.
  static final _forwardKeys = {
    LogicalKeyboardKey.pageDown,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.space,
  };
  static final _backKeys = {
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.arrowUp,
  };

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    // Holding a pedal repeats the key - keep scrolling.
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (_forwardKeys.contains(key)) {
      _throttle(() => _scrollSong(forward: true));
      return KeyEventResult.handled;
    }
    if (_backKeys.contains(key)) {
      _throttle(() => _scrollSong(forward: false));
      return KeyEventResult.handled;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowRight) {
      _throttle(_handleNextSong);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _throttle(_handlePreviousSong);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.exit) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _throttle(VoidCallback action) {
    _throttler.throttle(
      duration: const Duration(milliseconds: 200),
      onThrottle: action,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = _currentPageInfo;

    return BlocProvider.value(
      value: _recordingCubit,
      child: RecordingErrorListener(
        child: BlocListener<RecordingCubit, RecordingState>(
          // Confirms a finished take - no ad here, an audience may watch.
          listenWhen: (previous, current) =>
              previous.isRecording && !current.isRecording && !current.failed,
          listener: (context, _) => UIHelper.showSuccessSnackBar(
            context,
            AppLocalizations.of(context)!.recordingSaved,
          ),
          child: Focus(
            autofocus: true,
            onKeyEvent: _onKeyEvent,
            child: PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) async {
                if (didPop) return;
                if (await confirmLeavingRecording(context, _recordingCubit) &&
                    context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: SafeArea(
                child: Scaffold(
                  appBar: AppBar(
                    leading: BackButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            currentPage?.title ?? "",
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        if (_pages.length > 1 && currentPage != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${currentPage.songNumber}/${currentPage.totalSongsCount}',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ],
                      ],
                    ),
                  ),
                  body: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                          child: _pages.isEmpty
                              ? Center(
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    )!.noTextToDisplay,
                                  ),
                                )
                              : PageView.builder(
                                  controller: _pageViewController,
                                  itemCount: _pages.length,
                                  onPageChanged: (index) {
                                    setState(() => _currentIndex = index);
                                    _onCurrentPageChanged();
                                  },
                                  itemBuilder: (context, index) =>
                                      _buildPage(index),
                                ),
                        ),
                      ),
                      _buildAudioSection(),
                    ],
                  ),
                  bottomNavigationBar: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.previousSong,
                        icon: const Icon(Icons.first_page),
                        onPressed: currentPage?.previousSongExist ?? false
                            ? _handlePreviousSong
                            : null,
                      ),
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.nextSong,
                        icon: const Icon(Icons.last_page),
                        onPressed: currentPage?.nextSongExist ?? false
                            ? _handleNextSong
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Part of the visible text a pedal press scrolls by - the last lines stay
  /// visible, so the singer does not lose the place.
  static const _pedalScrollFraction = 0.8;

  /// Scroll controllers of the songs, by page index.
  final Map<int, ScrollController> _songScrollControllers = {};

  ScrollController _songScrollController(int index) =>
      _songScrollControllers.putIfAbsent(index, ScrollController.new);

  void _scrollSong({required bool forward}) {
    final controller = _songScrollControllers[_currentIndex];
    if (controller == null || !controller.hasClients) {
      forward ? _handleNextSong() : _handlePreviousSong();
      return;
    }

    final position = controller.position;
    final atEdge = forward
        ? position.pixels >= position.maxScrollExtent - 1
        : position.pixels <= position.minScrollExtent + 1;
    if (atEdge) {
      forward ? _handleNextSong() : _handlePreviousSong();
      return;
    }

    final step = position.viewportDimension * _pedalScrollFraction;
    final target = (position.pixels + (forward ? step : -step)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    controller.animateTo(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Widget _buildPage(int index) {
    final page = _pages[index];
    // Only the user's font size is set here - the system text scale is
    // applied once by [Text] itself (the same way as on the client screen).
    return SingleChildScrollView(
      controller: _songScrollController(index),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          page.pageText,
          style: TextStyle(fontSize: _fontSize.toDouble()),
          textAlign: TextAlign.left,
        ),
      ),
    );
  }

  void _onCurrentPageChanged() {
    _sendTextToClients();
    _onSongChanged();
  }

  void _handlePreviousSong() {
    if (!(_currentPageInfo?.previousSongExist ?? false)) return;
    _pageViewController.previousPage(
      duration: _pageAnimationDuration,
      curve: Curves.easeInOut,
    );
  }

  void _handleNextSong() {
    if (!(_currentPageInfo?.nextSongExist ?? false)) return;
    _pageViewController.nextPage(
      duration: _pageAnimationDuration,
      curve: Curves.easeInOut,
    );
  }

  void _sendTextToClients() {
    final page = _currentPageInfo;
    if (page == null) return;

    // Also while the server is paused by a lost network - it keeps the last
    // text for the clients that come back.
    _serverCubit.send(
      SendToClientModel(text: page.pageText, title: page.title).toMessage(),
    );
  }

  /// The presentation is over - connected screens stop showing its text.
  /// An empty text is understood by every version of the client screen.
  void _clearClients() {
    _serverCubit.send(const SendToClientModel(text: '', title: '').toMessage());
  }

  void _onSongChanged() {
    final page = _currentPageInfo;
    if (page == null) return;
    final songId = page.song.uuid;
    if (songId == _lastSongId) return;
    _lastSongId = songId;

    _audioGeneration++;
    _disposeAudioPlayer();
    // The audio is loaded when Play is pressed - preparing it for every
    // song passed (for a YouTube link a network request and buffering)
    // wasted data and battery during a performance.
    if (mounted) setState(() {});
  }

  void _startAudio() {
    final page = _currentPageInfo;
    if (page == null || _isPlayerLoading) return;
    _initAudioPlayer(page.song, _audioGeneration, play: true);
  }

  Future<void> _initAudioPlayer(
    Song song,
    int generation, {
    bool play = false,
  }) async {
    final audioSource = _resolveAudioSource(song);
    if (audioSource == null) return;

    setState(() => _isPlayerLoading = true);

    final player = AudioPlayer();
    try {
      final source = await audioSource();
      await player.setAudioSource(source);
    } catch (e) {
      await player.dispose();
      if (!mounted || generation != _audioGeneration) return;
      setState(() => _isPlayerLoading = false);
      final loc = AppLocalizations.of(context)!;
      UIHelper.showErrorSnackBar(
        context,
        e is _MissingAudioFile
            ? loc.audioFileMissing
            : loc.errorWithMessage(loc.cannotPlayAudioFromSavedLink),
      );
      return;
    }

    if (!mounted || generation != _audioGeneration) {
      // The user moved to another song (or left) while loading.
      await player.dispose();
      return;
    }

    setState(() {
      _audioPlayer = player;
      _isPlayerLoading = false;
    });
    // Completes only when playback stops - not awaited.
    if (play) unawaited(player.play());
  }

  /// Returns a factory for the song's audio source, or `null` if the song has
  /// no audio. A cached download is used only if it matches the current URL.
  Future<AudioSource> Function()? _resolveAudioSource(Song song) {
    final sourceUrl = song.audioUrl;
    final sourceFile = song.audioFilePath;
    final cachePath = song.audioCachePath;

    if (sourceFile != null) {
      return () async {
        if (!await File(sourceFile).exists()) {
          throw const _MissingAudioFile();
        }
        return AudioSource.file(sourceFile);
      };
    }

    if (sourceUrl == null) return null;

    if (cachePath != null && song.audioCachedUrl == sourceUrl) {
      return () async {
        if (await File(cachePath).exists()) {
          return AudioSource.file(cachePath);
        }
        return _remoteAudioSource(sourceUrl);
      };
    }

    return () => _remoteAudioSource(sourceUrl);
  }

  Future<AudioSource> _remoteAudioSource(String url) async {
    final videoId = AudioUrlHelper.youtubeVideoId(url);
    if (videoId == null) {
      return AudioSource.uri(Uri.parse(url));
    }

    final yt = YoutubeExplode();
    try {
      // The library's own client order (with its fallback) - a single
      // forced client stops working whenever YouTube blocks it.
      final manifest = await yt.videos.streams
          .getManifest(videoId)
          .timeout(const Duration(seconds: 30));
      final audio = manifest.audioOnly.withHighestBitrate();
      return AudioSource.uri(audio.url);
    } finally {
      yt.close();
    }
  }

  void _disposeAudioPlayer() {
    final player = _audioPlayer;
    _audioPlayer = null;
    _isPlayerLoading = false;
    player?.stop();
    player?.dispose();
  }

  Widget _buildAudioSection() {
    final page = _currentPageInfo;
    if (page == null) return const SizedBox(height: 48);

    final song = page.song;
    final hasAudio = song.audioUrl != null || song.audioFilePath != null;
    final loc = AppLocalizations.of(context)!;

    return Row(
      mainAxisAlignment: hasAudio
          ? MainAxisAlignment.start
          : MainAxisAlignment.end,
      children: [
        if (hasAudio)
          Expanded(
            child: _audioPlayer != null
                ? AudioPlayerBar(
                    key: ObjectKey(_audioPlayer),
                    player: _audioPlayer!,
                  )
                : _isPlayerLoading
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Text(loc.playerLoading),
                      ],
                    ),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.play_arrow),
                      tooltip: loc.play,
                      onPressed: _startAudio,
                    ),
                  ),
          ),
        IconButton(
          icon: const Icon(Icons.mic, size: 28),
          onPressed: () {
            // The panel holds the only sign of a running take - it stays
            // until the take is stopped.
            if (_recordingCubit.state.isRecording) return;
            setState(() => _showRecordingPanel = !_showRecordingPanel);
          },
          tooltip: loc.recordings,
        ),
        if (_showRecordingPanel) ...[
          BlocBuilder<RecordingCubit, RecordingState>(
            bloc: _recordingCubit,
            buildWhen: (previous, current) =>
                previous.isRecording != current.isRecording ||
                previous.elapsed != current.elapsed,
            builder: (context, state) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.isRecording)
                  Text(
                    formatDuration(state.elapsed),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                IconButton(
                  icon: Icon(
                    state.isRecording
                        ? Icons.stop_circle_outlined
                        : Icons.fiber_manual_record,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _recordingCubit.toggle(song.uuid),
                  tooltip: state.isRecording ? loc.stopRecording : loc.record,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.list),
            onPressed: () => showDialog(
              context: context,
              builder: (_) => RecordingsDialog(songUuid: song.uuid),
            ),
            tooltip: loc.recordingsList,
          ),
        ],
      ],
    );
  }
}

/// The song's audio file was deleted or moved outside the app.
class _MissingAudioFile implements Exception {
  const _MissingAudioFile();
}
