/// Names of the app's screens (used for navigation and messages from Android).
class AppRoutes {
  AppRoutes._();

  static const String callSurface = '/call';
  static const String missedCalls = '/missed-calls';
  static const String blockedNumbers = '/blocked-numbers';
  static const String callDetails = '/call-details';
  static const String setup = '/setup';

  /// Screen names that Android sends (must match LaunchRoutes in ChannelNames.kt).
  static const String nativeIncomingCall = 'incoming_call';
  static const String nativeOngoingCall = 'ongoing_call';
  static const String nativeMissedCalls = 'missed_calls';
  static const String nativeDialpad = 'dialpad';
}
