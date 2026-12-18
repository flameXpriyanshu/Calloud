/// Every piece of text shown or spoken by the app, kept in one place.
class AppStrings {
  AppStrings._();

  // ---------------------------------------------------------------- general
  static const String appName = 'Calloud';
  static const String tagline = 'Hear who\'s calling';
  static const String loading = 'Loading';
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String unknown = 'Unknown';
  static const String unknownCaller = 'Unknown caller';
  static const String privateNumber = 'Private number';
  static const String tryAgain = 'Try again';
  static const String somethingWentWrong = 'Something went wrong. Please try again.';
  static const String permissionMissing = 'Permission is missing. Open Settings > App setup to allow it.';

  // ---------------------------------------------------------------- tabs
  static const String tabKeypad = 'Keypad';
  static const String tabRecents = 'Recents';
  static const String tabContacts = 'Contacts';
  static const String tabSettings = 'Settings';

  // ---------------------------------------------------------------- call history
  static const String recentsTitle = 'Recents';
  static const String callBack = 'Call Back';
  static const String block = 'Block';
  static const String unblock = 'Unblock';
  static const String blockedBadge = 'Blocked';
  static const String noCallHistory = 'No calls yet';
  static const String noCallHistoryHint = 'Your call history will appear here.';
  static const String callTypeIncoming = 'Incoming';
  static const String callTypeOutgoing = 'Outgoing';
  static const String callTypeMissed = 'Missed';
  static const String callTypeDeclined = 'Declined';
  static const String callTypeBlocked = 'Blocked';
  static const String callTypeVoicemail = 'Voicemail';
  static const String callTypeOther = 'Call';
  static const String today = 'Today';
  static const String yesterday = 'Yesterday';
  static const String filterAll = 'All';
  static const String noMissedCallsInHistory = 'No missed calls';
  static const String noIncomingCalls = 'No incoming calls';
  static const String noOutgoingCalls = 'No outgoing calls';
  static const String filteredEmptyHint = 'Tap All to see every call.';
  static const String noMissedWhatsAppCalls = 'No missed WhatsApp calls';
  static const String noIncomingWhatsAppCalls = 'No incoming WhatsApp calls';
  static const String noOutgoingWhatsAppCalls = 'No outgoing WhatsApp calls';

  // ---------------------------------------------------------------- call details sheet
  static const String callDetails = 'Call details';
  static const String callHistoryHeading = 'Call history';
  static const String numbersHeading = 'Numbers';
  static const String noCallsWithNumber = 'No recent calls with this number.';

  /// "SIM 1 · Jio", or just "SIM 1" when the carrier is unknown.
  static String simLabel(int slot, String? carrier) {
    final sim = 'SIM $slot';
    if (carrier == null || carrier.toUpperCase() == sim) return sim;
    return '$sim · $carrier';
  }

  static String callsSummary(int count, String talkTime) {
    final calls = count == 1 ? '1 call' : '$count calls';
    return talkTime.isEmpty ? calls : '$calls · $talkTime talk time';
  }

  static const String actionCall = 'Call';
  static const String actionMessage = 'Message';
  static const String actionWhatsApp = 'WhatsApp';
  static const String actionCopy = 'Copy';
  static const String actionAddContact = 'Add contact';
  static const String actionOpenContact = 'Contact';
  static const String numberCopied = 'Number copied';
  static const String noMessagesApp = 'No messages app was found on this phone.';
  static const String contactsAppMissing = 'Could not open the contacts app.';

  // ---------------------------------------------------------------- blocking
  static const String blockDialogTitle = 'Block this number?';
  static const String unblockDialogTitle = 'Unblock this number?';
  static const String blockNotDefaultApp = 'Set this app as the default Phone app to block numbers.';
  static String blockDialogMessage(String who) =>
      '$who will not be able to call you. You can unblock it any time from Settings.';
  static String unblockDialogMessage(String who) => 'Calls from $who will ring on this phone again.';
  static String blockedMessage(String who) => '$who has been blocked';
  static String unblockedMessage(String who) => '$who has been unblocked';

  // ---------------------------------------------------------------- dialer
  static const String dialerHint = 'Enter a number';
  static const String deleteDigit = 'Delete';
  static const String dialerRedialHint = 'Tap Call to bring back the last number you called';
  static const String addToContacts = 'Add to contacts';
  static const String pasteNumber = 'Paste';
  static const String nothingToPaste = 'There is no phone number to paste.';

  // ---------------------------------------------------------------- contacts
  static const String searchContacts = 'Search contacts';
  static const String noContacts = 'No contacts found';
  static const String noContactsHint = 'Saved contacts with a phone number appear here.';
  static const String chooseNumber = 'Choose a number';
  static const String favourites = 'Favourites';
  static String contactsCount(int count) => count == 1 ? '1 contact' : '$count contacts';
  static String searchContactsCount(int count) => 'Search ${contactsCount(count)}';
  static const String contactDetails = 'Contact details';

  // ---------------------------------------------------------------- incoming call
  static const String incomingPhoneCall = 'Incoming phone call';
  static const String incomingWhatsAppCall = 'Incoming WhatsApp call';
  static const String incomingWhatsAppVideoCall = 'Incoming WhatsApp video call';
  static const String swipeToAnswer = 'Swipe right to answer';
  static const String volumeUpHint = 'or press Volume Up';
  static const String answer = 'Answer';
  static const String reject = 'Reject';
  static const String holdAndAnswer = 'Hold & Answer';
  static const String endAndAnswer = 'End & Answer';
  static const String callWaiting = 'Call waiting';
  static const String hideIncoming = 'Hide';
  static const String silenceRinging = 'Silence';
  static const String silenced = 'Silenced';
  static const String replyWithMessage = 'Message';
  static const String quickReplyTitle = 'Decline and send a message';
  static const String quickReplyHint = 'The call is declined and the caller gets this text message (SMS).';
  static const List<String> quickReplies = [
    "Can't talk now. I'll call you back soon.",
    "I'm driving. I'll call you back.",
    "I'm in a meeting. I'll call you later.",
    'Please send me a message.',
  ];
  static const String writeOwnMessage = 'Write your own…';
  static const String messageHint = 'Your message';
  static const String send = 'Send';

  // ---------------------------------------------------------------- announcement (spoken)
  static const String announcePhonePrefix = 'Phone call from';
  static const String announceWhatsAppPrefix = 'WhatsApp call from';
  static const String announcePrivateNumber = 'private number';
  static const String announcePlus = 'plus';

  /// Each digit as a spoken word (position = digit), so "0" is said as "zero", never "O".
  static const List<String> announceDigitWords = [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
  ];
  static const String testCallerName = 'Test Caller';

  // ---------------------------------------------------------------- ongoing call
  static const String statusCalling = 'Calling…';
  static const String statusConnecting = 'Connecting…';
  static const String statusRinging = 'Ringing…';
  static const String statusOnHold = 'On hold';
  static const String statusEnding = 'Ending call…';
  static const String statusEnded = 'Call ended';
  static const String chooseSim = 'Choose a SIM for this call';
  static const String mute = 'Mute';
  static const String speaker = 'Speaker';
  static const String keypad = 'Keypad';
  static const String hold = 'Hold';
  static const String addCall = 'Add call';
  static const String merge = 'Merge';
  static const String merging = 'Merging…';
  static const String holding = 'Holding…';
  static const String resuming = 'Resuming…';
  static const String swap = 'Swap';
  static const String bluetooth = 'Bluetooth';
  static const String hideKeypad = 'Hide keypad';
  static const String conferenceCall = 'Conference call';
  static const String returnToCall = 'Tap to return to your call';
  static String returnToIncomingCall(String who) => 'Incoming call: $who · Tap to see it';
  static String onHoldWith(String who) => 'On hold: $who';
  static String otherCallWith(String who, String status) => '$who · $status';
  static const String statusInCall = 'In call';
  static String participants(int count) => '$count people';

  // ---------------------------------------------------------------- missed calls
  static const String missedCallsTitle = 'Missed calls';
  static const String phoneCallsSection = 'Phone calls';
  static const String whatsAppCallsSection = 'WhatsApp calls';
  static const String historyPhone = 'Phone';
  static const String historyWhatsApp = 'WhatsApp';
  static const String sourcePhoneCall = 'Phone call';
  static const String sourceWhatsAppCall = 'WhatsApp call';
  static String sourceCount(int count, {required bool whatsApp}) =>
      '$count ${whatsApp ? historyWhatsApp : historyPhone}';
  static const String noWhatsAppHistory = 'No WhatsApp calls yet';
  static const String noWhatsAppHistoryHint =
      'WhatsApp calls appear here once Notification access is on (Settings > App setup).';
  static const String calledBack = 'Called';
  static const String whatsAppNotInstalled = 'WhatsApp is not installed on this phone.';
  static const String whatsAppOpenedWithoutChat = 'WhatsApp opened. Find the chat to call back.';
  static const String noMissedCalls = 'No missed calls';
  static String missedCallsTotal(int count) => count == 1 ? '1 missed call' : '$count missed calls';
  static String lastMissedAt(String when) => 'Last: $when';
  static const String seeAllMissedCalls = 'See every missed call';
  static String missedCallsWaiting(int count) => count == 1 ? '1 missed call to check' : '$count missed calls to check';
  static const String view = 'View';

  // ---------------------------------------------------------------- settings
  static const String settingsTitle = 'Settings';
  static const String blockingSection = 'Blocking';
  static const String blockedNumbersTitle = 'Blocked contacts & numbers';
  static String blockedNumbersCount(int count) =>
      count == 0 ? 'Nobody is blocked' : (count == 1 ? '1 blocked number' : '$count blocked numbers');
  static const String noBlockedNumbers = 'No blocked numbers';
  static const String noBlockedNumbersHint = 'Numbers you block from Recents appear here.';
  static const String blockANumber = 'Block a number';
  static const String phoneNumberLabel = 'Phone number';
  static const String announcementSection = 'Call announcement';
  static const String announceCallers = 'Announce callers';
  static const String announceCallersHint = 'Speak the caller\'s name when a call arrives';
  static const String announceWhenSilent = 'Announce in silent / vibrate mode';
  static const String announceWhenSilentHint = 'Speak even when the ringer is off';
  static const String testAnnouncement = 'Test announcement';
  static const String testAnnouncementHint = 'Hear how an incoming call will sound';
  static const String speechEngineMissing = 'No speech engine on this phone';
  static const String speechEngineMissingHint =
      'Callers cannot be announced. Tap to install "Speech Services by Google" (free), then come back.';
  static const String appearanceSection = 'Appearance';
  static const String darkTheme = 'Dark theme';
  static const String darkThemeHint = 'Dark screens, easier on the eyes at night';
  static const String setupSection = 'App setup';
  static const String setupTile = 'Permissions & phone app';
  static const String setupTileHint = 'Check what the app is allowed to do';
  static const String aboutSection = 'About';
  static const String versionNumber = '1.2.0';
  static const String version = 'Version $versionNumber';
  static const String legalese = '© 2026 Visio Apps';
  static const String licensesTitle = 'Open-source licenses';
  static const String licensesHint = 'Font and libraries used in this app';

  // ---------------------------------------------------------------- privacy (a short version of docs/privacy_policy.html; keep them in step)
  static const String privacyTitle = 'Privacy';
  static const String privacyHint = 'No internet, no tracking: your data stays on this phone';
  static const List<({String title, List<String> points})> privacySections = [
    (
      title: 'In short',
      points: [
        'The app has no internet access. It cannot send your information to us or to anyone else.',
        'It has no accounts, ads, analytics or tracking.',
        'What it reads and saves stays in the app\'s private storage on your phone.',
      ],
    ),
    (
      title: 'What the app uses and why',
      points: [
        'Contacts: to show and speak callers\' names and to let you search your contacts. '
            'The app does not change your contacts.',
        'Call history: to show Recents and your missed calls. After you have seen missed calls, '
            'the app marks them as read.',
        'Phone: to make, answer and manage calls and to let you choose a SIM. As your default Phone app, '
            'it also uses Android\'s blocked-number list to block and unblock the numbers you choose.',
        'Notification access (optional): to notice incoming, ongoing and missed WhatsApp calls, so they '
            'can be announced and answered here. WhatsApp messages and other apps\' notifications are ignored.',
        'Display over other apps and full-screen alerts: to show the call screen when a call arrives, '
            'including on the lock screen.',
        'Speech: the caller\'s name is spoken by your phone\'s text-to-speech engine, using an offline '
            'voice when your phone has one.',
      ],
    ),
    (
      title: 'What the app saves on your phone',
      points: [
        'Your settings, such as whether callers are announced and whether the light or dark theme is used.',
        'A list of up to 200 recent WhatsApp calls, because WhatsApp does not share its call list with other apps.',
        'Missed calls you have not looked at yet, until you tap OK on the missed-call summary.',
        'Uninstalling the app, or clearing its storage, deletes all of this.',
      ],
    ),
    (title: 'Sharing', points: ['We do not receive, sell or share any of your information.']),
  ];

  // ---------------------------------------------------------------- setup
  static const String setupTitle = 'Set up your dialer';
  static const String setupSubtitle = 'A few permissions are needed so the app can handle your calls.';
  static const String required = 'Required';
  static const String recommended = 'Recommended';
  static const String allow = 'Allow';
  static const String done = 'Done';
  static const String openSettings = 'Open settings';
  static const String continueLabel = 'Continue';
  static const String completeRequiredSteps = 'Please finish the required steps to continue.';
  static const String stepDefaultApp = 'Default Phone app';
  static const String stepDefaultAppHint = 'Lets the app show calls, block numbers and use call controls.';
  static const String stepPermissions = 'Phone, contacts, call history & notifications';
  static const String stepPermissionsHint = 'Needed to make calls, show names and list your call history.';
  static const String stepWhatsApp = 'WhatsApp call detection';
  static const String stepWhatsAppHint =
      'Turn on Notification access so WhatsApp calls are announced and can be answered here.';
  static const String restrictedSettingsHint =
      'If Android says this is blocked: tap Open App info, then ⋮ (top right) > Allow restricted settings. '
      'That only lets you turn this on for Calloud. Then come back and tap Allow.';
  static const String openAppInfo = 'Open App info';
  static const String stepOverlay = 'Show call screens over other apps';
  static const String stepOverlayHint = 'Lets WhatsApp calls and the missed-call summary open full screen.';
  static const String stepFullScreen = 'Full-screen call alerts';
  static const String stepFullScreenHint = 'Shows the call screen on top of the lock screen.';
  static const String vivoHint = 'Calls not showing? In App info, allow pop-ups and lock screen display.';
}
