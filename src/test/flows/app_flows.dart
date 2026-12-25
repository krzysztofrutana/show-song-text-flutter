/// User flows through the real app, shared by `test/app_flow_test.dart`
/// (widget test, CI) and `integration_test/app_test.dart` (emulator or
/// device). See `flow_harness.dart`.
///
/// Every flow starts from an empty library on the song list. Find widgets
/// by what the user sees (texts, tooltips), so a flow reads like the steps a
/// person takes.
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/modules/help/views/help_view.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/presentation_view.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/songs_edit.dart';

import 'flow_harness.dart';

void defineAppFlows() {
  setUp(FlowHarness.reset);

  testWidgets('a new song is validated, saved, presented and edited', (
    tester,
  ) async {
    await FlowHarness.pumpApp(tester);

    // An empty list invites to add the first song.
    expect(find.text('Add your first song'), findsOneWidget);
    await tester.tap(find.byTooltip('Add a song').first);
    await tester.pumpAndSettle();

    // An empty form is not saved.
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);

    await _enter(tester, 'Author', 'Kult');
    await _enter(tester, 'Title', 'Arahja');
    await _enter(tester, 'Text', 'Do ciebie, Arahja');
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();

    // Saving opens the song for editing.
    expect(find.byType(SongsEdit), findsOneWidget);
    await _back(tester);

    // The list follows the repository - no manual reload.
    expect(find.text('Arahja'), findsOneWidget);
    await tester.tap(find.byTooltip('Presentation').first);
    await tester.pumpAndSettle();
    expect(find.byType(PresentationView), findsOneWidget);
    expect(find.textContaining('Do ciebie, Arahja'), findsWidgets);
    await _back(tester);

    // A changed title shows up in the list after saving.
    await tester.tap(find.text('Arahja'));
    await tester.pumpAndSettle();
    await _enter(tester, 'Title', 'Arahja (live)');
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();
    expect(find.text('Saved successfully'), findsOneWidget);
    await _back(tester);
    expect(find.text('Arahja (live)'), findsOneWidget);
    expect(FlowHarness.songs.getAllSongs().single.title, 'Arahja (live)');
  });

  testWidgets('leaving a changed song asks first and can discard', (
    tester,
  ) async {
    await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);

    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();
    await _enter(tester, 'Title', 'Lato');
    await _back(tester);

    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    // Still editing, with the typed title.
    expect(find.byType(SongsEdit), findsOneWidget);

    await _back(tester);
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();

    expect(find.text('Zima'), findsOneWidget);
    expect(FlowHarness.songs.getAllSongs().single.title, 'Zima');
  });

  testWidgets('a deleted song disappears with its recordings', (tester) async {
    final [song] = await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();

    // Record a take - the recorder is faked, the rest is real.
    await tester.tap(find.text('Record').first);
    await _settleIo(tester);
    await tester.tap(find.text('Stop recording').first);
    await _settleIo(tester);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), hasLength(1));

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Confirm deletion'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    // Deleting removes the recording files.
    await _settleIo(tester);
    await tester.pumpAndSettle();

    expect(find.text('Add your first song'), findsOneWidget);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), isEmpty);
  });

  testWidgets('a recording is listed and deleted only after confirming', (
    tester,
  ) async {
    final [song] = await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Record').first);
    await _settleIo(tester);
    await tester.tap(find.text('Stop recording').first);
    await _settleIo(tester);

    // The take's row - the only one with a Play button on this screen.
    final take = find.ancestor(
      of: find.byTooltip('Play'),
      matching: find.byType(ListTile),
    );
    await tester.ensureVisible(take);
    await tester.pumpAndSettle();
    final deleteRecording = find.descendant(
      of: take,
      matching: find.byTooltip('Delete'),
    );
    await tester.tap(deleteRecording);
    await tester.pumpAndSettle();
    expect(find.text('Delete the recording?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), hasLength(1));

    await tester.tap(deleteRecording);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await _settleIo(tester);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), isEmpty);
  });

  testWidgets('leaving during a take asks to save it', (tester) async {
    final [song] = await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Record').first);
    await _settleIo(tester);
    await tester.tap(find.byTooltip('Back').first);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Recording in progress'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await _settleIo(tester);

    expect(find.byType(SongsEdit), findsNothing);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), hasLength(1));
  });

  testWidgets('the list sorts the Polish way and searches without '
      'diacritics', (tester) async {
    await FlowHarness.addSongs(['Zima', 'Łąka', 'Lato', 'Ćma', 'Cisza']);
    await FlowHarness.pumpApp(tester);

    await tester.tap(find.byTooltip('Sort by'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By title'));
    await tester.pumpAndSettle();

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('Cisza'), lessThan(top('Ćma')));
    expect(top('Ćma'), lessThan(top('Lato')));
    expect(top('Lato'), lessThan(top('Łąka')));
    expect(top('Łąka'), lessThan(top('Zima')));
    expect(LocalStorage.instance.getInt(PrefsKeys.songsSortOption), isNotNull);

    await tester.enterText(find.byType(TextField).first, 'laka');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Łąka'), findsOneWidget);
    expect(find.text('Zima'), findsNothing);

    // Lyrics are searched from three letters.
    await tester.enterText(find.byType(TextField).first, 'lyrics of zi');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Zima'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'xyzq');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches the search'), findsOneWidget);
  });

  testWidgets('selected songs are deleted after confirming, Back clears the '
      'selection', (tester) async {
    await FlowHarness.addSongs(['Zima', 'Lato', 'Cisza']);
    await FlowHarness.pumpApp(tester);

    await tester.longPress(find.text('Zima'));
    await tester.pumpAndSettle();
    expect(find.text('Add to playlist'), findsOneWidget);

    // Back leaves the selection, not the app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Add to playlist'), findsNothing);
    expect(find.text('Exit the application'), findsNothing);

    await tester.longPress(find.text('Zima'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Number of songs: 2'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Successfully deleted'), findsOneWidget);
    expect(find.text('Zima'), findsNothing);
    expect(find.text('Lato'), findsNothing);
    expect(find.text('Cisza'), findsOneWidget);
  });

  testWidgets('selected songs go to a playlist and are presented in its '
      'order', (tester) async {
    await FlowHarness.addSongs(['Zima', 'Lato', 'Cisza']);
    await FlowHarness.pumpApp(tester);

    // From the song list to a new playlist.
    await tester.longPress(find.text('Lato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to playlist'));
    await tester.pumpAndSettle();
    expect(find.text('Adding to playlist'), findsOneWidget);
    await tester.tap(find.text('Create new playlist'));
    await tester.pumpAndSettle();
    await _enter(tester, 'Name', 'Koncert');
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    final playlist = FlowHarness.playlists.getAllPlaylists().single;
    expect(playlist.name, 'Koncert');
    expect(playlist.songsIds, hasLength(2));

    await _openDrawerPage(tester, 'Playlists');
    await tester.tap(find.text('Koncert'));
    await tester.pumpAndSettle();
    expect(find.text('Edit playlist'), findsOneWidget);

    // One more song from the selection dialog, found by its search.
    await tester.tap(find.text('Add a song'));
    await tester.pumpAndSettle();
    expect(find.text('Song selection'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'cis',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Cisza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3. Cisza'), findsOneWidget);

    // Removing the first song renumbers the rest.
    await tester.tap(find.byTooltip('Remove from the playlist').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();
    final saved = FlowHarness.playlists.getAllPlaylists().single;
    expect(saved.songsIds, hasLength(2));
    expect(
      saved.songsIds.last,
      FlowHarness.songs
          .getAllSongs()
          .firstWhere((s) => s.title == 'Cisza')
          .uuid,
    );

    await tester.tap(find.text('Presentation'));
    await tester.pumpAndSettle();
    expect(find.byType(PresentationView), findsOneWidget);
    final firstTitle = FlowHarness.songs.getSong(saved.songsIds.first)!.title;
    expect(find.text(firstTitle), findsWidgets);

    // The right arrow (or a page turner pedal) moves to the next song.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Cisza'), findsWidgets);
    await _back(tester);
  });

  testWidgets('a playlist is created, deleted after confirming and its '
      'songs stay', (tester) async {
    await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await _openDrawerPage(tester, 'Playlists');

    expect(find.text('Add your first playlist'), findsOneWidget);
    await tester.tap(find.byTooltip('Add a playlist').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    // A name is required.
    expect(find.text('Name is required'), findsOneWidget);
    await _enter(tester, 'Name', 'Koncert');
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    // Creating a playlist opens it for editing.
    expect(find.text('Edit playlist'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Add your first playlist'), findsOneWidget);
    expect(FlowHarness.playlists.getAllPlaylists(), isEmpty);
    expect(FlowHarness.songs.getAllSongs(), hasLength(1));
  });

  testWidgets('found lyrics fill a new song, replacing typed text only '
      'after asking', (tester) async {
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.byTooltip('Add a song').first);
    await tester.pumpAndSettle();

    await _enter(tester, 'Author', 'Kult');
    await _enter(tester, 'Title', 'Arahja');
    await _enter(tester, 'Text', 'My own words');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Select a song'), findsOneWidget);
    await tester.tap(find.text('Kult - Arahja'));
    await tester.pumpAndSettle();
    expect(find.text('Text found'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    // The typed text is not lost without asking.
    expect(find.text('Replace the song text?'), findsOneWidget);
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(TextFormField, FakeTekstowoService.foundText),
      findsOneWidget,
    );
  });

  testWidgets('the font size accepts only 6 to 100 and is kept', (
    tester,
  ) async {
    await FlowHarness.pumpApp(tester);
    await _openDrawerPage(tester, 'Presentation settings');

    final field = find.byType(TextFormField).first;
    await tester.enterText(field, '5');
    await tester.pumpAndSettle();
    expect(
      find.text('Font size must be a number from 6 to 100'),
      findsOneWidget,
    );

    await tester.enterText(field, '24');
    await tester.pumpAndSettle();
    expect(find.text('Font size must be a number from 6 to 100'), findsNothing);
    expect(LocalStorage.instance.getInt(PrefsKeys.fontSize), 24);
  });

  testWidgets('Back returns to the song list before offering to leave', (
    tester,
  ) async {
    await FlowHarness.pumpApp(tester);
    await _openDrawerPage(tester, 'Help');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Songs list'), findsWidgets);
    expect(find.text('Exit the application'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Exit the application'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('Back closes the open drawer first', (tester) async {
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Exit the application'), findsNothing);
  });

  testWidgets('every drawer page is reachable on a phone held horizontally', (
    tester,
  ) async {
    await FlowHarness.pumpApp(tester);
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    // Items get the full height of the drawer, not a strip between
    // a fixed header and footer.
    await tester.dragUntilVisible(
      find.text('Help'),
      find.byType(Drawer),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(find.text('Client mode').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the drawer fits a large system font', (tester) async {
    await FlowHarness.pumpApp(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('quick search finds lyrics and saves them as a new song', (
    tester,
  ) async {
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.byTooltip('Quick search').first);
    await tester.pumpAndSettle();

    // Neither author nor title - nothing to search for.
    await tester.tap(find.widgetWithText(TextButton, 'Search'));
    await tester.pumpAndSettle();
    expect(
      find.text('To search for a text you need at least the title or author'),
      findsWidgets,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Author'),
      'Kult',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kult - Arahja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    // A preview of the new song before it is saved.
    expect(find.text('Quick search'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    final song = FlowHarness.songs.getAllSongs().single;
    expect(song.title, 'Arahja');
    expect(song.text, FakeTekstowoService.foundText);
    expect(find.text('Arahja'), findsOneWidget);
  });

  testWidgets('a song is added to a playlist from its form and removed '
      'after confirming', (tester) async {
    await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await _openDrawerPage(tester, 'Playlists');
    await tester.tap(find.byTooltip('Add a playlist').first);
    await tester.pumpAndSettle();
    await _enter(tester, 'Name', 'Koncert');
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await _back(tester);
    await _openDrawerPage(tester, 'Songs list');

    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to playlist').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Koncert'));
    await tester.pumpAndSettle();
    expect(find.text('Added song to playlist'), findsOneWidget);
    expect(
      FlowHarness.playlists.getAllPlaylists().single.songsIds,
      hasLength(1),
    );

    final remove = find.byTooltip('Remove from the playlist');
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('Removing a song from a playlist'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(FlowHarness.playlists.getAllPlaylists().single.songsIds, isEmpty);
  });

  testWidgets('selected playlists: one is presented, several are deleted '
      'after confirming', (tester) async {
    final songs = await FlowHarness.addSongs(['Zima', 'Lato']);
    await FlowHarness.playlists.putPlaylists([
      Playlist(uuid: 'p1', name: 'Rock', songsIds: [songs[0].uuid]),
      Playlist(uuid: 'p2', name: 'Pop', songsIds: [songs[1].uuid]),
    ]);
    await FlowHarness.pumpApp(tester);
    await _openDrawerPage(tester, 'Playlists');

    await tester.longPress(find.text('Rock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pop'));
    await tester.pumpAndSettle();

    // Only one playlist at a time can be presented.
    await tester.tap(find.text('Presentation'));
    await tester.pumpAndSettle();
    expect(
      find.text('Please select only one list for presentation'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleting playlists'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Add your first playlist'), findsOneWidget);
    expect(FlowHarness.songs.getAllSongs(), hasLength(2));
  });

  testWidgets('a take recorded in the presentation is listed and deleted '
      'after confirming', (tester) async {
    final [song] = await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.byTooltip('Presentation').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Recordings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Record'));
    await _settleIo(tester);
    await tester.tap(find.byTooltip('Stop recording'));
    await _settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Recording saved'), findsOneWidget);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), hasLength(1));
    // Let the message go - it covers the buttons.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Recordings list'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byTooltip('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete the recording?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await _settleIo(tester);
    await tester.pumpAndSettle();

    expect(find.text('No recordings available'), findsOneWidget);
    expect(FlowHarness.recordings.getBySongUuid(song.uuid), isEmpty);
  });

  testWidgets('an exported library comes back after an import, a wrong file '
      'is refused', (tester) async {
    await FlowHarness.addSongs(['Zima', 'Łąka']);
    await FlowHarness.pumpApp(tester);

    await _openDrawerPage(tester, 'Export library');
    expect(find.text('The library has been saved'), findsOneWidget);
    final backup = FlowHarness.picker.saved!;

    await FlowHarness.songs.deleteSongs(
      FlowHarness.songs.getAllSongs().map((song) => song.uuid),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add your first song'), findsOneWidget);

    FlowHarness.picker.nextPick = FakePickedFile('notes.json', [123, 125]);
    await _openDrawerPage(tester, 'Import library');
    await tester.tap(find.text('Import'));
    await _settleIo(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('This file is not a Singer assistant library backup.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    FlowHarness.picker.nextPick = FakePickedFile('backup.json', backup);
    await _openDrawerPage(tester, 'Import library');
    await tester.tap(find.text('Import'));
    // Parsed in a separate isolate - real time.
    await _settleIo(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Added songs: 2'), findsOneWidget);
    expect(find.text('Łąka'), findsOneWidget);
    expect(find.text('Zima'), findsOneWidget);
  });

  testWidgets('a picked audio file is copied under its own name, also a '
      'document without a path', (tester) async {
    await FlowHarness.addSongs(['Zima']);
    await FlowHarness.pumpApp(tester);
    await tester.tap(find.text('Zima'));
    await tester.pumpAndSettle();

    final pick = find.byTooltip('Audio file');
    await tester.ensureVisible(pick);
    await tester.pumpAndSettle();

    // A file with a path - copied when the song is saved.
    FlowHarness.picker.nextPick = FakePickedFile('test-tone.wav', [
      1,
      2,
      3,
    ], filePath: FlowHarness.pickedAudio.path);
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.text('Selected file: test-tone.wav'), findsOneWidget);
    // The picked file can be played before the song is saved.
    expect(find.byTooltip('Play'), findsOneWidget);
    await _save(tester);
    final stored = FlowHarness.songs.getAllSongs().single.audioFilePath!;
    expect(stored, endsWith('-test-tone.wav'));
    expect(stored, isNot(FlowHarness.pickedAudio.path));
    expect(find.text('Selected file: test-tone.wav'), findsOneWidget);

    // A document without a path (content://) - copied right away.
    FlowHarness.picker.nextPick = FakePickedFile('from-drive.mp3', [4, 5]);
    await tester.ensureVisible(pick);
    await tester.tap(pick);
    await _settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Selected file: from-drive.mp3'), findsOneWidget);
    await _save(tester);
    expect(
      FlowHarness.songs.getAllSongs().single.audioFilePath,
      endsWith('-from-drive.mp3'),
    );
  });
}

Future<void> _enter(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), text);
  await tester.pumpAndSettle();
}

/// Saves the edited song - the button scrolls away with a long form.
Future<void> _save(WidgetTester tester) async {
  await tester.ensureVisible(find.byIcon(Icons.save));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.save));
  // Saving copies a picked audio file.
  await _settleIo(tester);
  await tester.pumpAndSettle();
}

/// Lets file operations (the recordings) finish - a widget test runs in
/// fake time, where they would not complete on their own.
///
/// Every file step continues only after a pump, so the next one can start -
/// a few rounds cover starting or stopping a take.
Future<void> _settleIo(WidgetTester tester) async {
  for (var round = 0; round < 8; round++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  // Not pumpAndSettle - a running take ticks every second.
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back').first);
  await tester.pumpAndSettle();
}

Future<void> _openDrawerPage(WidgetTester tester, String page) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(page).last);
  await tester.pumpAndSettle();
}
