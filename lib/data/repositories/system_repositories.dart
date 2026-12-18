import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/phone_number_utils.dart';
import '../models/setup_status.dart';
import '../platform/native_data_api.dart';
import '../platform/native_system_api.dart';
import 'phone_data_repositories.dart';

/// Checks and requests everything the app needs (default Phone app, permissions, special access).
class SetupRepository {
  SetupRepository(this._api);
  final NativeSystemApi _api;

  Future<SetupStatus> status() async => SetupStatus.fromMap(await _api.setupStatus());

  Future<void> requestDefaultDialer() => _api.requestDefaultDialer();

  Future<SetupStatus> requestPermissions() async => SetupStatus.fromMap(await _api.requestRuntimePermissions());

  Future<void> openNotificationAccess() => _api.openNotificationAccessSettings();
  Future<void> openOverlaySettings() => _api.openOverlaySettings();
  Future<void> openFullScreenSettings() => _api.openFullScreenIntentSettings();
  Future<void> openAppSettings() => _api.openAppSettings();

  /// Helps the user get a speech engine (needed to hear caller announcements).
  Future<void> openSpeechSetup() async {
    try {
      await _api.openSpeechSetup();
    } on PlatformException {
      // Nothing could be opened.
    }
  }
}

/// Temporarily raises speech volume (and lowers the ringtone) during a caller announcement.
class AnnouncementAudioRepository {
  AnnouncementAudioRepository(this._api);
  final NativeSystemApi _api;

  /// Returns false when the phone is silent/vibrate and silent announcements are switched off.
  Future<bool> begin({required bool allowWhenSilent}) async {
    try {
      return await _api.beginAnnouncementAudio(allowWhenSilent: allowWhenSilent);
    } on PlatformException {
      return true;
    }
  }

  Future<void> end() async {
    try {
      await _api.endAnnouncementAudio();
    } on PlatformException {
      // Nothing to restore.
    }
  }
}

/// Messages from Android asking the app to open a screen, plus "send app to background".
class NavigationRepository {
  NavigationRepository(this._api);
  final NativeSystemApi _api;

  Stream<Map<String, dynamic>> get events => _api.navigationEvents();

  Future<void> moveToBackground() => _api.moveToBackground();
}

/// Things the user can do with any phone number besides calling: text it, open it in WhatsApp, copy or save it.
class PhoneActionsRepository {
  PhoneActionsRepository(this._system, this._data);
  final NativeSystemApi _system;
  final NativeDataApi _data;

  /// Opens the messages app with a new text to this number.
  Future<bool> sendMessage(String number) async {
    try {
      return await _system.sendSms(number);
    } on PlatformException {
      return false;
    }
  }

  /// Opens the contact for this number, or lets the user save it as a new or existing contact.
  Future<bool> openContactCard(String number) async {
    try {
      return await _system.openContactCard(number);
    } on PlatformException {
      return false;
    }
  }

  /// Opens the WhatsApp chat with this number.
  Future<WhatsAppOpenResult> openWhatsAppChat(String number, {String? name}) async {
    try {
      final result = await _data.openWhatsAppChat(name: name, number: number);
      return switch (result) {
        'chat' => WhatsAppOpenResult.chatOpened,
        'app' => WhatsAppOpenResult.appOpened,
        'not_installed' => WhatsAppOpenResult.notInstalled,
        _ => WhatsAppOpenResult.failed,
      };
    } on PlatformException {
      return WhatsAppOpenResult.failed;
    }
  }

  /// Puts the number on the clipboard so it can be pasted anywhere.
  Future<void> copy(String number) => Clipboard.setData(ClipboardData(text: number));

  /// The phone number on the clipboard (only dialable characters), or empty when there is none.
  Future<String> pastedNumber() async {
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
      final number = PhoneNumberUtils.dialable(text);
      return PhoneNumberUtils.digits(number).length >= 3 ? number : '';
    } on PlatformException {
      return '';
    }
  }
}

/// Small user settings saved on the phone.
class SettingsRepository {
  SettingsRepository(this._prefs);
  final SharedPreferences _prefs;

  static const String _announceKey = 'announce_callers';
  static const String _announceSilentKey = 'announce_when_silent';
  static const String _setupSeenKey = 'setup_seen';
  static const String _themeKey = 'theme_mode';

  bool get announceCallers => _prefs.getBool(_announceKey) ?? true;
  bool get announceWhenSilent => _prefs.getBool(_announceSilentKey) ?? false;
  bool get setupSeen => _prefs.getBool(_setupSeenKey) ?? false;

  /// Light or dark once the user picks one; until then the app follows the phone's own dark mode.
  ThemeMode get themeMode => switch (_prefs.getString(_themeKey)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setAnnounceCallers(bool value) => _prefs.setBool(_announceKey, value);
  Future<void> setAnnounceWhenSilent(bool value) => _prefs.setBool(_announceSilentKey, value);
  Future<void> markSetupSeen() => _prefs.setBool(_setupSeenKey, true);
  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);
}
