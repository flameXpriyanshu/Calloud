/// Names of the message "pipes" used to talk with the Android side (must match ChannelNames.kt).
class ChannelNames {
  ChannelNames._();

  /// Call actions such as answer, hang up, mute and speaker.
  static const String calls = 'calloud/calls';

  /// Phone data such as call history, contacts and blocked numbers.
  static const String data = 'calloud/data';

  /// System requests such as permissions and settings screens.
  static const String system = 'calloud/system';

  /// Live updates about calls.
  static const String callEvents = 'calloud/call_events';

  /// Requests from Android to open a screen.
  static const String navigationEvents = 'calloud/navigation_events';

  /// Android saying the call history, contacts or block list just changed.
  static const String dataEvents = 'calloud/data_events';
}
