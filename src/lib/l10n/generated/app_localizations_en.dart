// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get addFirstRecording => 'Add first recording';

  @override
  String get addSong => 'Add a song';

  @override
  String get addTo => 'Add to';

  @override
  String get addToFirstPlaylist => 'Add to first playlist';

  @override
  String get addToPlaylistSentence => 'Add to playlist';

  @override
  String get addedSelectedToPlaylist => 'Added selected songs to playlist';

  @override
  String get addedToPlaylist => 'Added song to playlist';

  @override
  String get addingPlaylist => 'Adding a playlist';

  @override
  String get addingToPlaylist => 'Adding to playlist';

  @override
  String get anErrorOccurredWhileRetrievingListInformation =>
      'An error occurred while retrieving list information.';

  @override
  String get anErrorOccurredWhileTryingToChangeYourPrivacyPreferences =>
      'An error occurred while trying to change your privacy preferences';

  @override
  String get and => 'and';

  @override
  String get areYouSureYouWantDeletSelectedLists =>
      'Are you sure you want to delete the selected playlists? The songs stay in the library.';

  @override
  String get areYouSureYouWantDeleteSelectedSongs =>
      'Are you sure you want to delete the selected songs? Their recordings and stored audio files are deleted with them.';

  @override
  String areYouSureYouWantRemoveCurrentSongFromPlaylistAtPosition(
    Object name,
    Object position,
  ) {
    return 'Are you sure you want to remove the song from the playlist $name at position $position?';
  }

  @override
  String areYouSureYouWantRemoveSongFromPlaylistAtPosition(
    Object author,
    Object title,
  ) {
    return 'Are you sure you want to remove the song $title by the artist $author from the playlist?';
  }

  @override
  String get areYouSureYouWantToDeleteThisPlaylist =>
      'Are you sure you want to delete this playlist? The songs stay in the library.';

  @override
  String get areYouSureYouWantToDeleteThisSong =>
      'Are you sure you want to delete this song? Its recordings and stored audio file are deleted with it.';

  @override
  String get areYouSureYouWantToExitWithoutSaving =>
      'Are you sure you want to exit without saving changes?';

  @override
  String get areYouSureYouWantToLeaveTheApplication =>
      'Are you sure you want to leave the application?';

  @override
  String get audioDownloadFailed => 'Failed to download audio';

  @override
  String get audioDownloadedToCache => 'Song downloaded to device cache';

  @override
  String get audioFile => 'Audio file';

  @override
  String audioFileSelected(Object path) {
    return 'Selected file: $path';
  }

  @override
  String get audioLinkIsNotAudio =>
      'This link does not lead to an audio file or a YouTube video';

  @override
  String get audioLinkMustBeHttps =>
      'Enter a YouTube link or an https:// link to an audio file';

  @override
  String get audioNoFile => 'No file selected';

  @override
  String get audioUrl => 'Song URL';

  @override
  String get audioYouTubeHint => 'Song URL (YouTube or mp3 file)';

  @override
  String get author => 'Author';

  @override
  String get authorIsRequired => 'Author is required';

  @override
  String get backToList => 'Back to list';

  @override
  String get byArtistAndTitle => 'By artist and title';

  @override
  String get byTitle => 'By title';

  @override
  String get cameraPermissionDenied =>
      'No access to the camera - allow it in the app settings to scan the QR code';

  @override
  String get cameraUnavailable => 'The camera could not be started';

  @override
  String get cancel => 'Cancel';

  @override
  String get cannotPlayAudioFromSavedLink =>
      'Cannot play audio from the saved link';

  @override
  String get changePrivacyPolicy => 'Change privacy preferences';

  @override
  String get changesWillBeImplementedAfterSavingTheForm =>
      'Changes will be implemented after saving the form';

  @override
  String get clientMode => 'Client mode';

  @override
  String get confirm => 'Confirm';

  @override
  String get confirmDeletion => 'Confirm deletion';

  @override
  String get connecting => 'Connecting';

  @override
  String get connectionFailed => 'Connection failed';

  @override
  String get connectionFailedCheckIp => 'Connection failed, check IP';

  @override
  String get connectionFailedPleaseReenterIp =>
      'Connection failed, please re-enter IP';

  @override
  String get connectionLost => 'Lost the connection to the server';

  @override
  String get connectionToTheServer => 'Connection to the server';

  @override
  String get couldNotFindTextForGivenParameters =>
      'Could not find text for the given parameters';

  @override
  String get couldntFindMatchingArtist => 'Couldn\'t find a matching artist';

  @override
  String get couldntFindMatchingSong => 'Couldn\'t find a matching song';

  @override
  String get create => 'Create';

  @override
  String get createPlaylist => 'Create playlist';

  @override
  String get createdPlaylist => 'Created new playlist';

  @override
  String get currentIP => 'Current IP:';

  @override
  String get darkTheme => 'Dark';

  @override
  String get delete => 'Delete';

  @override
  String get deleteFailed => 'Could not delete';

  @override
  String get deletePlaylist => 'Delete playlist';

  @override
  String get deleteRecording => 'Delete the recording?';

  @override
  String deleteRecordingDescription(String date) {
    return 'The recording from $date will be deleted for good.';
  }

  @override
  String get deleteSong => 'Delete song';

  @override
  String get deletedSuccessfully => 'Successfully deleted';

  @override
  String get deletingPlaylists => 'Deleting playlists';

  @override
  String get deletingSongs => 'Deleting songs';

  @override
  String get discard => 'Discard';

  @override
  String get downloadingAudio => 'Downloading audio...';

  @override
  String get editPlaylist => 'Edit playlist';

  @override
  String get editSong => 'Edit song';

  @override
  String get enterAuthor => 'Enter author';

  @override
  String get enterName => 'Enter a name';

  @override
  String get enterTheIpFromTheServerSettings =>
      'Enter the IP from the server settings';

  @override
  String get enterTitle => 'Enter title';

  @override
  String get error => 'Error';

  @override
  String get errorLoadingPlaylists =>
      'An error occurred while loading playlists. Please try again.';

  @override
  String get errorLoadingSongs =>
      'An error occurred while loading songs. Please try again.';

  @override
  String errorWithMessage(Object message) {
    return 'Error: $message';
  }

  @override
  String get exit => 'Exit';

  @override
  String get exitApplication => 'Exit the application';

  @override
  String get exportLibrary => 'Export library';

  @override
  String get fontSize => 'Font size';

  @override
  String fontSizeOutOfRange(int min, int max) {
    return 'Font size must be a number from $min to $max';
  }

  @override
  String get help => 'Help';

  @override
  String get helpAudioPlaybackDescription =>
      'You can add an audio file link to a song as a direct mp3 URL or a YouTube link. For YouTube links, the app attempts to download the audio stream from Google servers. This is an experimental and not recommended feature, as it only works with the current version of YouTube\'s solutions, which may change dynamically — the app author is not responsible for its functionality. The recommended approach is to select an audio file directly from your device\'s storage. Please note that downloading songs from YouTube without proper copyright permission may violate copyright laws and YouTube\'s terms of service. If a link or file has been added, you will be able to play it back during song presentation.';

  @override
  String get helpAudioPlaybackTitle => 'Audio playback';

  @override
  String get helpClientDescription =>
      'To connect as a client, enter the server\'s IP address or scan the QR code displayed on the main device. Once connected, you will see the lyrics of the song currently being presented.';

  @override
  String get helpClientTitle => 'Client mode';

  @override
  String get helpPlaylistsDescription =>
      'Playlists allow you to group songs into sets. You can create new playlists, edit their names, and add or remove songs. The order of songs on the list can be changed by dragging them using the handle icon.';

  @override
  String get helpPlaylistsTitle => 'Playlists';

  @override
  String get helpPresentationDescription =>
      'Presentation mode allows you to display song lyrics on other devices. In the presentation settings, you can configure the server parameters and see a QR code to facilitate connection.';

  @override
  String get helpPresentationTitle => 'Presentation mode';

  @override
  String get helpRecordingsDescription =>
      'Recordings can be added from the song edit view (Recordings section in the form) or from the presentation view. Both views allow you to browse the recordings list, listen to selected recordings, and delete them.';

  @override
  String get helpRecordingsTitle => 'Recordings';

  @override
  String get helpSongsDescription =>
      'You can add songs manually or search for their lyrics. To add a song, click the \'+\' button on the song list. In the form, you can enter the title, author, and lyrics. Use the search button to automatically download the text.';

  @override
  String get helpSongsTitle => 'Songs management';

  @override
  String get importAction => 'Import';

  @override
  String get importLibrary => 'Import library';

  @override
  String get importLibraryExplanation =>
      'Songs and playlists from the file will be added to the library, and the ones already in the app will be updated from the file. Audio files and recordings are not part of the backup.';

  @override
  String get invalidBackupFile =>
      'This file is not a Singer assistant library backup.';

  @override
  String get invalidIpAddress =>
      'This is not a valid IP address (e.g. 192.168.1.10)';

  @override
  String get ipIsRequired => 'IP is required';

  @override
  String get language => 'Language:';

  @override
  String get latest => 'Latest';

  @override
  String get leave => 'Leave';

  @override
  String get libraryExportFailed => 'The library could not be saved';

  @override
  String get libraryExported => 'The library has been saved';

  @override
  String get libraryImportFailed => 'The file could not be read';

  @override
  String libraryImported(int songs, int playlists, int updated, int skipped) {
    return 'Added songs: $songs, playlists: $playlists. Updated: $updated. Skipped (same name): $skipped.';
  }

  @override
  String get lightTheme => 'Light';

  @override
  String get loading => 'Loading...';

  @override
  String get microphonePermissionDenied =>
      'No access to the microphone - allow recording audio in the app settings';

  @override
  String get name => 'Name';

  @override
  String get nameIsRequired => 'Name is required';

  @override
  String get nextSong => 'Next song';

  @override
  String get noActiveInternetConnection => 'No active internet connection';

  @override
  String get noConnection => 'No connection';

  @override
  String get noPlaylists => 'Add your first playlist';

  @override
  String get noPlaylistsSelected => 'No playlists selected';

  @override
  String get noRecordings => 'No recordings available';

  @override
  String get noSearchResults => 'Nothing matches the search';

  @override
  String get noSongs => 'Add your first song';

  @override
  String get noSongsAssigned => 'No songs assigned';

  @override
  String get noSongsSelected => 'No songs selected';

  @override
  String get noTextToDisplay => 'No text to display';

  @override
  String numberOfConnectedDevices(Object number) {
    return 'Number of connected devices: $number';
  }

  @override
  String numberOfPlaylists(Object number) {
    return 'Number of playlists: $number';
  }

  @override
  String numberOfSongs(Object number) {
    return 'Number of songs: $number';
  }

  @override
  String get ok => 'Ok';

  @override
  String get oldest => 'Oldest';

  @override
  String get openSettings => 'Settings';

  @override
  String get parametersProvidedAreIncorrect =>
      'The parameters provided are incorrect';

  @override
  String get pause => 'Pause';

  @override
  String get play => 'Play';

  @override
  String get playerLoading => 'Loading player...';

  @override
  String get playlistNotFound =>
      'This playlist does not exist - it may have been deleted.';

  @override
  String get playlists => 'Playlists';

  @override
  String get playlistsToWhichSongHasBeenAdded =>
      'Playlists to which the song has been added';

  @override
  String get pleaseSelectOnlyOneListForPresentation =>
      'Please select only one list for presentation';

  @override
  String get pleaseSelectPlaylistForPresentation =>
      'Please select the playlist for presentation';

  @override
  String position(Object position) {
    return 'Position: $position';
  }

  @override
  String get presentationIsOnlyPossibleForOneList =>
      'Presentation is only possible for one playlist';

  @override
  String get presentationScreen => 'Presentation';

  @override
  String get presentationSettings => 'Presentation settings';

  @override
  String get previousSong => 'Previous song';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get quickSearch => 'Quick search';

  @override
  String get reconnecting => 'Connection lost - reconnecting…';

  @override
  String get record => 'Record';

  @override
  String get recordingInProgress => 'Recording in progress';

  @override
  String get recordingSaveError => 'Failed to save recording';

  @override
  String get recordingSaved => 'Recording saved';

  @override
  String get recordings => 'Recordings';

  @override
  String get recordingsList => 'Recordings list';

  @override
  String get removeAudioFile => 'Remove the audio file';

  @override
  String get removeFromPlaylist => 'Remove from the playlist';

  @override
  String get removingSongFromPlaylist => 'Removing a song from a playlist';

  @override
  String get replace => 'Replace';

  @override
  String get replaceSongText => 'Replace the song text?';

  @override
  String get replaceSongTextDescription =>
      'The found text replaces the current one, and the title and author change to the found ones.';

  @override
  String get reuseThisAddress => 'Reuse this address?';

  @override
  String get save => 'Save';

  @override
  String get saveAndContinue => 'Save and continue';

  @override
  String get saveAndExit => 'Save and exit';

  @override
  String get saveAndLunchPresentation => 'Save and launch presentation';

  @override
  String get saveFailed => 'Could not save the changes';

  @override
  String get saveRecordingBeforeLeaving =>
      'Save the take before leaving? A discarded take is deleted.';

  @override
  String get savedSuccessfully => 'Saved successfully';

  @override
  String get scanQrCode => 'Scan the server QR code';

  @override
  String get search => 'Search';

  @override
  String get searchInProgress => 'Search in progress';

  @override
  String get searching => 'Searching';

  @override
  String get selectSong => 'Select a song';

  @override
  String get serverDown => 'Server down';

  @override
  String get serverSettings => 'Server settings';

  @override
  String get serverStartFailed =>
      'The server could not be started. Check the network connection and try again.';

  @override
  String get serverWaitingForNetwork =>
      'No Wi-Fi or hotspot. The server will start by itself once the network is back.';

  @override
  String get settingsHaveBeenSaved => 'The settings have been saved';

  @override
  String get showText => 'Show text';

  @override
  String get singersAssistant => 'Singer assistant';

  @override
  String get songNotFound =>
      'This song does not exist - it may have been deleted.';

  @override
  String get songSelection => 'Song selection';

  @override
  String get songsAddedToPlaylist => 'Songs added to playlist';

  @override
  String get songsList => 'Songs list';

  @override
  String get sortBy => 'Sort by';

  @override
  String get startServer => 'Start server';

  @override
  String get startupFailed => 'The app could not start';

  @override
  String get startupFailedDescription =>
      'The saved data could not be loaded. Try again; if that does not help, restart the phone or free up some storage.';

  @override
  String get stop => 'Stop';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get stopServer => 'Stop server';

  @override
  String get systemTheme => 'System';

  @override
  String get termsAndConditions => 'Terms and conditions';

  @override
  String get text => 'Text';

  @override
  String get textFound => 'Text found';

  @override
  String get textIsRequired => 'Text is required';

  @override
  String get theAddressOfTheLastServerUsedIs =>
      'The address of the last server used is:';

  @override
  String get thePlaylistDoesNotContainAnySongs =>
      'The playlist does not contain any songs';

  @override
  String get theValueEnteredIsNotNumber => 'The value entered is not a number';

  @override
  String get theme => 'Theme:';

  @override
  String get thereIsAlreadyPlaylistWithThisName =>
      'There is already a playlist with this name';

  @override
  String get thereIsAlreadySongWithThisTitle =>
      'There is already a song with this title';

  @override
  String get thereWasProblemWithConnection =>
      'There was a problem with the connection';

  @override
  String get thisWillBeTheFontSize => 'This will be the font size';

  @override
  String get title => 'Title';

  @override
  String get titleIsRequired => 'Title is required';

  @override
  String get toAddToPlaylistSelectSongs =>
      'To add to the playlist you need to select songs.';

  @override
  String get toCreatePlaylistYouNeedToSelectSongs =>
      'To create a playlist you need to select songs.';

  @override
  String get toExistingPlaylist => 'To existing playlist';

  @override
  String get toNewPlaylist => 'Create new playlist';

  @override
  String get toRunPresentationSelectSongs =>
      'To start presentation you need to select songs.';

  @override
  String get toSearchForTextYouNeedAtLeastTitleOrAuthor =>
      'To search for a text you need at least the title or author';

  @override
  String get tooManyMatchingArtistsFoundPleaseSpecifyArtistName =>
      'Too many matching artists found, please specify the artist name';

  @override
  String get tryAgain => 'Try again';

  @override
  String get unexpectedSearchError =>
      'An unexpected error occurred while searching. Please try again.';

  @override
  String get unsavedChanges => 'Unsaved changes';

  @override
  String get unsavedChangesInPlaylist =>
      'There are unsaved changes in the playlist. Do you want to save them before starting the presentation?';

  @override
  String get unsavedChangesInSong =>
      'There are unsaved changes in the song. Do you want to save them before adding it to a playlist?';

  @override
  String get wifiHotspotDisabled => 'Wifi hotspot disabled';

  @override
  String get yes => 'Yes';

  @override
  String get youMustMarkSongsToBeDeleted =>
      'You must mark the songs to be deleted';

  @override
  String get youShouldMarkThePlaylistsToBeDeleted =>
      'You should mark the playlists to be deleted';

  @override
  String get yourPrivacyChoicesHaveBeenUpdated =>
      'Your privacy choices have been updated';
}
