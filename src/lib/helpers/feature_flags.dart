/// Features that are in the code but switched off.
abstract final class FeatureFlags {
  /// Playing and downloading a song's audio from a link (YouTube or a direct
  /// `https` address). Off because of YouTube's terms of service and the
  /// Google Play policies - only a file picked on the device can be used.
  /// Links already saved in songs are kept, but not shown or played.
  ///
  /// When it is turned on again, `helpAudioPlaybackDescription` has to
  /// mention links too.
  static const audioLinks = false;
}
