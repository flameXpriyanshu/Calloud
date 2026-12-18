import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/home/view/home_screen.dart';
import '../features/setup/bloc/setup_cubit.dart';
import '../features/setup/view/setup_screen.dart';
import 'startup_view.dart';

/// Shows the setup checklist until the app has what it needs, then the home screen.
class AppRootGate extends StatelessWidget {
  const AppRootGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SetupCubit, SetupState>(
      buildWhen: (previous, current) =>
          previous.isLoading != current.isLoading || previous.canUseApp != current.canUseApp,
      builder: (context, state) {
        // The logo and name, continuing the Android splash screen, while the start-up check runs.
        if (state.isLoading) return const StartupView();
        return state.canUseApp ? const HomeScreen() : const SetupScreen();
      },
    );
  }
}
