/// Fixed values that control app behaviour, kept in one place.
class AppConstants {
  AppConstants._();

  /// How many times the caller announcement is spoken.
  static const int announcementRepeatCount = 2;

  /// Pause between two announcements.
  static const Duration announcementGap = Duration(seconds: 2);

  /// Speaking speed for announcements (0 = slow, 0.5 = normal, 1 = fast).
  static const double speechRate = 0.5;

  /// Voice accents to try, best first: Indian English (Indian names sound natural), then UK and US English for phones without it.
  static const List<String> speechLocales = ['en-IN', 'en-GB', 'en-US'];

  /// Longest time a single announcement may take before we move on.
  static const Duration speechTimeout = Duration(seconds: 15);

  /// How many call history entries are loaded.
  static const int callLogLimit = 300;

  /// Most calls listed on one person's details page (incoming and outgoing together); older ones drop off.
  static const int maxCallsPerPerson = 50;

  /// How far (as a share of the track) the answer button must be swiped.
  static const double swipeAnswerThreshold = 0.7;

  /// Wait for Android to write the call history after a call ends.
  static const Duration callLogRefreshDelay = Duration(milliseconds: 1500);

  /// How long the Hold button shows the user's tap before falling back to the real state
  /// (the network normally confirms Hold or Resume within about a second).
  static const Duration holdConfirmWait = Duration(seconds: 6);

  /// Several changes to the call history or contacts arrive together; reload once after they settle.
  static const Duration dataChangeSettle = Duration(milliseconds: 300);

  /// Contacts can change many times in a row while they sync, so wait a little longer before reloading them.
  static const Duration contactsChangeSettle = Duration(seconds: 1);
}
