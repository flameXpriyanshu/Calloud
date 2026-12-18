import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/system_repositories.dart';
import '../../call_logs/view/call_logs_screen.dart';
import '../../contacts/view/contacts_screen.dart';
import '../../dialer/view/dialer_screen.dart';
import '../../missed_calls/bloc/missed_calls_cubit.dart';
import '../../settings/view/settings_screen.dart';
import '../bloc/home_cubit.dart';
import '../widgets/swipe_tab_pages.dart';

/// Main screen with the four tabs: Keypad, Recents, Contacts and Settings.
/// Tap a tab at the bottom, or swipe left/right anywhere to move to the next tab.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<HomeCubit>().state;
    return PopScope(
      canPop: false,
      // Back on the main screen sends the app to the background (keeps it ready for the next call).
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<NavigationRepository>().moveToBackground();
      },
      child: Scaffold(
        body: const SwipeTabPages(pages: [DialerScreen(), CallLogsScreen(), ContactsScreen(), SettingsScreen()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          onDestinationSelected: (index) => context.read<HomeCubit>().select(HomeTab.values[index]),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dialpad_rounded), label: AppStrings.tabKeypad),
            NavigationDestination(icon: _RecentsTabIcon(), label: AppStrings.tabRecents),
            NavigationDestination(icon: Icon(Icons.contacts_rounded), label: AppStrings.tabContacts),
            NavigationDestination(icon: Icon(Icons.settings_rounded), label: AppStrings.tabSettings),
          ],
        ),
      ),
    );
  }
}

/// Recents tab icon with a red count of missed calls still waiting to be checked.
class _RecentsTabIcon extends StatelessWidget {
  const _RecentsTabIcon();

  @override
  Widget build(BuildContext context) {
    final waiting = context.select<MissedCallsCubit, int>((c) => c.state.waitingCount);
    return Badge(
      isLabelVisible: waiting > 0,
      backgroundColor: AppColors.reject,
      label: Text('$waiting'),
      child: const Icon(Icons.history_rounded),
    );
  }
}
