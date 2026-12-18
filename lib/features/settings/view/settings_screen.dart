import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/section_header.dart';
import '../../blocking/bloc/blocked_numbers_cubit.dart';
import '../../setup/view/setup_screen.dart';
import '../bloc/settings_cubit.dart';
import '../bloc/theme_cubit.dart';
import '../widgets/settings_card.dart';
import 'blocked_numbers_screen.dart';
import 'privacy_screen.dart';

/// Settings tab: blocked numbers, announcement options, light / dark theme, app setup, privacy and licences.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settingsTitle)),
      body: ListView(
        padding: EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          const SectionHeader(title: AppStrings.blockingSection),
          SettingsCard(
            children: [
              BlocBuilder<BlockedNumbersCubit, BlockedNumbersState>(
                builder: (context, state) => ListTile(
                  leading: const Icon(Icons.block_rounded, color: AppColors.reject),
                  title: const Text(AppStrings.blockedNumbersTitle),
                  subtitle: Text(AppStrings.blockedNumbersCount(state.items.length)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BlockedNumbersScreen())),
                ),
              ),
            ],
          ),
          const SectionHeader(title: AppStrings.announcementSection),
          SettingsCard(
            children: [
              BlocBuilder<SettingsCubit, SettingsState>(
                builder: (context, state) => Column(
                  children: [
                    // Only on phones with no speech engine: explains why nothing is heard and offers the fix.
                    if (state.speechEngineMissing)
                      ListTile(
                        leading: const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                        title: const Text(AppStrings.speechEngineMissing),
                        subtitle: const Text(AppStrings.speechEngineMissingHint),
                        trailing: const Icon(Icons.open_in_new_rounded),
                        onTap: context.read<SettingsCubit>().openSpeechSetup,
                      ),
                    SwitchListTile(
                      secondary: const Icon(Icons.record_voice_over_rounded),
                      title: const Text(AppStrings.announceCallers),
                      subtitle: const Text(AppStrings.announceCallersHint),
                      value: state.announceCallers,
                      onChanged: context.read<SettingsCubit>().setAnnounceCallers,
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.vibration_rounded),
                      title: const Text(AppStrings.announceWhenSilent),
                      subtitle: const Text(AppStrings.announceWhenSilentHint),
                      value: state.announceWhenSilent,
                      onChanged: state.announceCallers ? context.read<SettingsCubit>().setAnnounceWhenSilent : null,
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: const Text(AppStrings.testAnnouncement),
                subtitle: const Text(AppStrings.testAnnouncementHint),
                onTap: context.read<SettingsCubit>().playTestAnnouncement,
              ),
            ],
          ),
          const SectionHeader(title: AppStrings.appearanceSection),
          SettingsCard(
            children: [
              // Shows the theme on screen right now (also when it still follows the phone).
              BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, _) => SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text(AppStrings.darkTheme),
                  subtitle: const Text(AppStrings.darkThemeHint),
                  value: Theme.of(context).brightness == Brightness.dark,
                  onChanged: (on) => context.read<ThemeCubit>().setThemeMode(on ? ThemeMode.dark : ThemeMode.light),
                ),
              ),
            ],
          ),
          const SectionHeader(title: AppStrings.setupSection),
          SettingsCard(
            children: [
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text(AppStrings.setupTile),
                subtitle: const Text(AppStrings.setupTileHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => const SetupScreen(showContinue: false))),
              ),
            ],
          ),
          const SectionHeader(title: AppStrings.aboutSection),
          SettingsCard(
            children: [
              ListTile(
                // Same width as the icons in the rows below, so every title lines up.
                leading: const AppLogo(size: 24),
                title: const Text(AppStrings.appName),
                subtitle: const Text(AppStrings.version),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text(AppStrings.privacyTitle),
                subtitle: const Text(AppStrings.privacyHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text(AppStrings.licensesTitle),
                subtitle: const Text(AppStrings.licensesHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppStrings.appName,
                  applicationVersion: AppStrings.versionNumber,
                  applicationIcon: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: AppLogo(size: AppSpacing.avatarDetails),
                  ),
                  applicationLegalese: AppStrings.legalese,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
