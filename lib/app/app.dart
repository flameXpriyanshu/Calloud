import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_strings.dart';
import '../core/responsive/responsive.dart';
import '../core/theme/app_theme.dart';
import '../features/blocking/bloc/blocked_numbers_cubit.dart';
import '../features/call/bloc/call_cubit.dart';
import '../features/call/bloc/in_call_ui_cubit.dart';
import '../features/call_logs/bloc/call_logs_cubit.dart';
import '../features/contacts/bloc/contacts_cubit.dart';
import '../features/dialer/bloc/dialer_cubit.dart';
import '../features/home/bloc/home_cubit.dart';
import '../features/incoming_call/bloc/announcement_cubit.dart';
import '../features/missed_calls/bloc/missed_calls_cubit.dart';
import '../features/settings/bloc/settings_cubit.dart';
import '../features/settings/bloc/theme_cubit.dart';
import '../features/setup/bloc/setup_cubit.dart';
import 'app_dependencies.dart';
import 'app_root_gate.dart';
import 'app_shell.dart';

/// Top of the app: creates all Cubits once and builds the themed MaterialApp.
class DialerApp extends StatelessWidget {
  DialerApp({super.key, required this.dependencies});

  final AppDependencies dependencies;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    // Size everything to this phone's screen before building the theme.
    Responsive.init(MediaQuery.sizeOf(context));
    final d = dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: d.navigationRepository),
        RepositoryProvider.value(value: d.phoneDataChanges),
        RepositoryProvider.value(value: d.callRepository),
        RepositoryProvider.value(value: d.phoneActionsRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit(d.settingsRepository)),
          BlocProvider(create: (_) => CallCubit(d.callRepository), lazy: false),
          BlocProvider(create: (c) => InCallUiCubit(c.read<CallCubit>()), lazy: false),
          BlocProvider(
            lazy: false,
            create: (c) => AnnouncementCubit(
              callCubit: c.read<CallCubit>(),
              tts: d.ttsService,
              audio: d.announcementAudioRepository,
              settings: d.settingsRepository,
            ),
          ),
          BlocProvider(
            lazy: false,
            create: (_) => SetupCubit(repository: d.setupRepository, settings: d.settingsRepository)..refresh(),
          ),
          BlocProvider(create: (_) => HomeCubit()),
          BlocProvider(create: (_) => DialerCubit(d.callRepository)),
          BlocProvider(create: (_) => CallLogsCubit(d.callLogRepository)),
          BlocProvider(create: (_) => ContactsCubit(d.contactsRepository)),
          BlocProvider(create: (_) => BlockedNumbersCubit(d.blockRepository)),
          BlocProvider(
            create: (_) => MissedCallsCubit(
              missedCalls: d.missedCallRepository,
              calls: d.callRepository,
              navigation: d.navigationRepository,
            ),
          ),
          BlocProvider(
            create: (_) => SettingsCubit(
              settings: d.settingsRepository,
              setup: d.setupRepository,
              tts: d.ttsService,
              audio: d.announcementAudioRepository,
            ),
          ),
        ],
        // Rebuilt only when the light / dark choice changes; the open screens stay where they are.
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: _navigatorKey,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            // Keeps text readable but stops very large system fonts from breaking layouts.
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.3,
              child: AppShell(navigatorKey: _navigatorKey, child: child ?? const SizedBox.shrink()),
            ),
            home: const AppRootGate(),
          ),
        ),
      ),
    );
  }
}
