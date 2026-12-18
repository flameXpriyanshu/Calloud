import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/app_routes.dart';
import '../data/repositories/phone_data_repositories.dart';
import '../data/repositories/system_repositories.dart';
import '../features/blocking/bloc/blocked_numbers_cubit.dart';
import '../features/call/bloc/call_cubit.dart';
import '../features/call/bloc/call_state.dart';
import '../features/call/bloc/in_call_ui_cubit.dart';
import '../features/call/view/call_surface_screen.dart';
import '../features/call_logs/bloc/call_logs_cubit.dart';
import '../features/contacts/bloc/contacts_cubit.dart';
import '../features/dialer/bloc/dialer_cubit.dart';
import '../features/home/bloc/home_cubit.dart';
import '../features/missed_calls/bloc/missed_calls_cubit.dart';
import '../features/missed_calls/view/missed_calls_screen.dart';
import '../features/settings/bloc/settings_cubit.dart';
import '../features/setup/bloc/setup_cubit.dart';

/// Wraps every page: opens/closes the call and missed-call screens, handles Android's
/// "open this screen" messages, and refreshes data when the app comes back to the front.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

// Note: this State never calls setState; it only remembers which pages it has opened.
class _AppShellState extends State<AppShell> {
  Route<void>? _callRoute;
  Route<void>? _missedRoute;
  StreamSubscription<Map<String, dynamic>>? _navigationSubscription;
  StreamSubscription<PhoneDataChange>? _dataSubscription;
  // One short wait per kind of change, so a burst of changes causes a single reload.
  final Map<PhoneDataChange, Timer> _pendingReloads = {};
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _navigationSubscription = context.read<NavigationRepository>().events.listen(_onNavigationEvent);
    _dataSubscription = context.read<PhoneDataChanges>().changes.listen(_onPhoneDataChanged);
    _lifecycle = AppLifecycleListener(onResume: _onResume, onHide: _onHide);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncCallRoute());
  }

  @override
  void dispose() {
    _navigationSubscription?.cancel();
    _dataSubscription?.cancel();
    for (final timer in _pendingReloads.values) {
      timer.cancel();
    }
    _lifecycle?.dispose();
    super.dispose();
  }

  NavigatorState? get _navigator => widget.navigatorKey.currentState;

  // ---------------------------------------------------------------- data refresh

  void _onResume() {
    context.read<MissedCallsCubit>().onAppResumed();
    context.read<SetupCubit>().refresh();
    // The user may have just installed a speech engine from the Settings warning.
    context.read<SettingsCubit>().checkSpeechEngine();
    _loadPhoneData();
  }

  // Leaving the app closes the missed-call summary (the calls stay listed in Recents until OK).
  void _onHide() => context.read<MissedCallsCubit>().onAppHidden();

  // How many WhatsApp missed calls the summary holds.
  static int _whatsAppMissed(MissedCallsState state) => state.whatsAppGroups.fold(0, (sum, g) => sum + g.count);

  // Loads the lists that need permissions (skipped until they are granted).
  void _loadPhoneData() {
    context.read<MissedCallsCubit>().refreshWaiting();
    final status = context.read<SetupCubit>().state.status;
    if (status.runtimePermissionsGranted) {
      context.read<CallLogsCubit>().load();
      context.read<ContactsCubit>().load();
    }
    if (status.isDefaultDialer) context.read<BlockedNumbersCubit>().load();
    // From now on Android reports every change, so the lists stay current without pulling to refresh.
    context.read<PhoneDataChanges>().watch();
  }

  // The call history, contacts or block list just changed (a call ended, a contact was saved...):
  // reload the lists that show it once the burst of changes settles.
  void _onPhoneDataChanged(PhoneDataChange change) {
    _pendingReloads.remove(change)?.cancel();
    final wait = change == PhoneDataChange.contacts ? AppConstants.contactsChangeSettle : AppConstants.dataChangeSettle;
    _pendingReloads[change] = Timer(wait, () {
      _pendingReloads.remove(change);
      if (mounted) _reloadAfterChange(change);
    });
  }

  void _reloadAfterChange(PhoneDataChange change) {
    final status = context.read<SetupCubit>().state.status;
    switch (change) {
      case PhoneDataChange.callLog:
      case PhoneDataChange.whatsAppCalls:
        if (status.runtimePermissionsGranted) context.read<CallLogsCubit>().load();
        context.read<MissedCallsCubit>().refreshWaiting();
      case PhoneDataChange.contacts:
        // Names in Recents come from contacts too.
        if (status.runtimePermissionsGranted) {
          context.read<ContactsCubit>().load();
          context.read<CallLogsCubit>().load();
        }
      case PhoneDataChange.blocked:
        if (status.isDefaultDialer) context.read<BlockedNumbersCubit>().load();
    }
  }

  // ---------------------------------------------------------------- Android messages

  void _onNavigationEvent(Map<String, dynamic> event) {
    switch (event['route']) {
      case AppRoutes.nativeMissedCalls:
        context.read<MissedCallsCubit>().open(fromBackground: event['fromBackground'] == true);
      case AppRoutes.nativeDialpad:
        final number = event['number']?.toString() ?? '';
        context.read<HomeCubit>().select(HomeTab.keypad);
        if (number.isNotEmpty) context.read<DialerCubit>().setNumber(number);
      case AppRoutes.nativeIncomingCall:
      case AppRoutes.nativeOngoingCall:
        context.read<InCallUiCubit>().restore();
    }
  }

  // ---------------------------------------------------------------- full-screen pages

  // Opens or closes the call page so it always matches the real call state.
  void _syncCallRoute() {
    final navigator = _navigator;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncCallRoute());
      return;
    }
    final shouldShow = InCallUiCubit.shouldShowCallScreen(
      context.read<CallCubit>().state,
      context.read<InCallUiCubit>().state,
    );
    if (shouldShow && _callRoute == null) {
      final route = PageRouteBuilder<void>(
        settings: const RouteSettings(name: AppRoutes.callSurface),
        pageBuilder: (_, _, _) => const CallSurfaceScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      );
      _callRoute = route;
      navigator.push(route);
    } else if (!shouldShow && _callRoute != null) {
      _removeRoute(navigator, _callRoute!);
      _callRoute = null;
      _syncMissedRoute();
    }
  }

  // Opens or closes the missed-call summary (never on top of a call).
  void _syncMissedRoute() {
    final navigator = _navigator;
    if (navigator == null) return;
    final visible = context.read<MissedCallsCubit>().state.visible;
    if (visible && _missedRoute == null && _callRoute == null) {
      final route = MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.missedCalls),
        builder: (_) => const MissedCallsScreen(),
      );
      _missedRoute = route;
      navigator.push(route);
    } else if (!visible && _missedRoute != null) {
      _removeRoute(navigator, _missedRoute!);
      _missedRoute = null;
    }
  }

  void _removeRoute(NavigatorState navigator, Route<void> route) {
    if (!route.isActive) return;
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CallCubit, CallState>(listener: (_, _) => _syncCallRoute()),
        BlocListener<InCallUiCubit, InCallUiState>(listener: (_, _) => _syncCallRoute()),
        BlocListener<MissedCallsCubit, MissedCallsState>(
          listenWhen: (previous, current) => previous.visible != current.visible,
          listener: (_, _) => _syncMissedRoute(),
        ),
        // When the last call (phone or WhatsApp) ends, reload the history so the new call shows up.
        BlocListener<CallCubit, CallState>(
          listenWhen: (previous, current) =>
              (previous.hasPhoneCalls && !current.hasPhoneCalls) ||
              (previous.whatsAppCall != null && current.whatsAppCall == null),
          listener: (context, _) {
            final callLogs = context.read<CallLogsCubit>();
            Future<void>.delayed(AppConstants.callLogRefreshDelay, () {
              if (!callLogs.isClosed) callLogs.load();
            });
          },
        ),
        // A WhatsApp call counts as missed a moment after it stops ringing; show it in Recents too.
        BlocListener<MissedCallsCubit, MissedCallsState>(
          listenWhen: (previous, current) => _whatsAppMissed(current) > _whatsAppMissed(previous),
          listener: (context, _) => context.read<CallLogsCubit>().load(),
        ),
        // Load the lists as soon as permissions are granted.
        BlocListener<SetupCubit, SetupState>(
          listenWhen: (previous, current) =>
              previous.status.runtimePermissionsGranted != current.status.runtimePermissionsGranted ||
              previous.status.isDefaultDialer != current.status.isDefaultDialer ||
              (previous.isLoading && !current.isLoading),
          listener: (_, _) => _loadPhoneData(),
        ),
      ],
      child: BlocBuilder<InCallUiCubit, InCallUiState>(
        buildWhen: (previous, current) =>
            previous.minimized != current.minimized || previous.hiddenRingingKey != current.hiddenRingingKey,
        builder: (context, ui) {
          final showBanner = context.select<CallCubit, bool>((c) => InCallUiCubit.shouldShowReturnBanner(c.state, ui));
          return Column(
            children: [
              if (showBanner) const ReturnToCallBanner(),
              Expanded(
                key: const ValueKey('app-navigator'),
                child: MediaQuery.removePadding(context: context, removeTop: showBanner, child: widget.child),
              ),
            ],
          );
        },
      ),
    );
  }
}
