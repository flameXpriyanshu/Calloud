import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/system_repositories.dart';

/// The app-wide light / dark choice. It sits above MaterialApp, so a change repaints every screen at once,
/// without closing the screen the user is on (not even an ongoing call).
///
/// Starts as [ThemeMode.system] (follow the phone) until the user picks Light or Dark in Settings.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._settings) : super(_settings.themeMode);

  final SettingsRepository _settings;

  /// Switches right away (no wait for the disk), then saves the choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _settings.setThemeMode(mode);
  }
}
