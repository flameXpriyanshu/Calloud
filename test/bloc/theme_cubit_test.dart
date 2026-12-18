import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:calloud/core/theme/app_palette.dart';
import 'package:calloud/core/theme/app_theme.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/settings/bloc/theme_cubit.dart';

void main() {
  Future<SettingsRepository> settingsWith(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    return SettingsRepository(await SharedPreferences.getInstance());
  }

  test('nothing saved: the app follows the phone', () async {
    final cubit = ThemeCubit(await settingsWith({}));
    expect(cubit.state, ThemeMode.system);
    await cubit.close();
  });

  test('a saved choice is used on the next start', () async {
    expect(ThemeCubit(await settingsWith({'theme_mode': 'dark'})).state, ThemeMode.dark);
    expect(ThemeCubit(await settingsWith({'theme_mode': 'light'})).state, ThemeMode.light);
  });

  test('picking dark switches at once and is saved', () async {
    final settings = await settingsWith({});
    final cubit = ThemeCubit(settings);
    final done = cubit.setThemeMode(ThemeMode.dark);
    expect(cubit.state, ThemeMode.dark);
    await done;
    expect(settings.themeMode, ThemeMode.dark);
    await cubit.close();
  });

  test('each theme carries its own palette', () {
    expect(AppTheme.light().extension<AppPalette>(), AppPalette.light);
    expect(AppTheme.dark().extension<AppPalette>(), AppPalette.dark);
    expect(AppTheme.dark().brightness, Brightness.dark);
    expect(AppTheme.dark().scaffoldBackgroundColor, AppPalette.dark.background);
  });
}
