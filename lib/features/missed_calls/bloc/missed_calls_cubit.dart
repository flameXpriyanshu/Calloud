import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/missed_call.dart';
import '../../../data/repositories/call_repository.dart';
import '../../../data/repositories/phone_data_repositories.dart';
import '../../../data/repositories/system_repositories.dart';
import '../helpers/missed_call_grouper.dart';

/// What happened after tapping Call Back on a missed call.
enum CallBackResult { calling, whatsAppOpened, whatsAppOpenedWithoutChat, whatsAppMissing, failed }

/// The full-screen missed-call summary.
class MissedCallsState extends Equatable {
  const MissedCallsState({
    this.visible = false,
    this.isLoading = false,
    this.phoneGroups = const [],
    this.whatsAppGroups = const [],
    this.calledBackKeys = const {},
    this.openedFromBackground = false,
    this.waitingCount = 0,
  });

  final bool visible;
  final bool isLoading;
  final List<MissedCallGroup> phoneGroups;
  final List<MissedCallGroup> whatsAppGroups;

  /// Rows the user already called back (shown with a tick; the summary stays open).
  final Set<String> calledBackKeys;

  /// Opened by Android on unlock, so OK should send the user back to where they were.
  final bool openedFromBackground;

  /// Missed calls still listed because OK was not tapped yet (shown on the Recents tab).
  final int waitingCount;

  /// Total number of missed calls (not rows).
  int get total => [...phoneGroups, ...whatsAppGroups].fold(0, (sum, g) => sum + g.count);

  MissedCallsState copyWith({
    bool? visible,
    bool? isLoading,
    List<MissedCallGroup>? phoneGroups,
    List<MissedCallGroup>? whatsAppGroups,
    Set<String>? calledBackKeys,
    bool? openedFromBackground,
    int? waitingCount,
  }) => MissedCallsState(
    visible: visible ?? this.visible,
    isLoading: isLoading ?? this.isLoading,
    phoneGroups: phoneGroups ?? this.phoneGroups,
    whatsAppGroups: whatsAppGroups ?? this.whatsAppGroups,
    calledBackKeys: calledBackKeys ?? this.calledBackKeys,
    openedFromBackground: openedFromBackground ?? this.openedFromBackground,
    waitingCount: waitingCount ?? this.waitingCount,
  );

  @override
  List<Object?> get props => [
    visible,
    isLoading,
    phoneGroups,
    whatsAppGroups,
    calledBackKeys,
    openedFromBackground,
    waitingCount,
  ];
}

/// Loads missed calls, calls people back, and clears the list when the user taps OK.
class MissedCallsCubit extends Cubit<MissedCallsState> {
  MissedCallsCubit({
    required MissedCallRepository missedCalls,
    required CallRepository calls,
    required NavigationRepository navigation,
  }) : _missedCalls = missedCalls,
       _calls = calls,
       _navigation = navigation,
       super(const MissedCallsState());

  final MissedCallRepository _missedCalls;
  final CallRepository _calls;
  final NavigationRepository _navigation;

  // True while the user is away in WhatsApp calling someone back (the summary stays open for their return).
  bool _awayForCallBack = false;

  /// Shows the summary (does nothing if there are no missed calls).
  Future<void> open({bool fromBackground = false}) async {
    emit(state.copyWith(isLoading: true));
    try {
      final entries = await _missedCalls.fetch();
      if (isClosed) return;
      if (entries.isEmpty) {
        emit(const MissedCallsState());
        return;
      }
      emit(
        state.copyWith(
          visible: true,
          isLoading: false,
          phoneGroups: MissedCallGrouper.group(entries, MissedCallType.phone),
          whatsAppGroups: MissedCallGrouper.group(entries, MissedCallType.whatsApp),
          openedFromBackground: fromBackground || state.openedFromBackground,
          waitingCount: entries.length,
        ),
      );
      // Seen once is enough: unlocking the phone will not open the summary again for these calls.
      await _missedCalls.markSeen(entries);
    } catch (_) {
      if (!isClosed) emit(state.copyWith(isLoading: false));
    }
  }

  /// Re-reads how many missed calls are still waiting (for the Recents tab), without opening the summary.
  Future<void> refreshWaiting() async {
    try {
      final entries = await _missedCalls.fetch();
      if (!isClosed && !state.visible) emit(state.copyWith(waitingCount: entries.length));
    } catch (_) {
      // Keep the last known count.
    }
  }

  /// The app left the screen (Home, another app, screen off): close the summary but keep the calls.
  /// Not while the user is in WhatsApp calling someone back, so they come back to the summary.
  void onAppHidden() {
    if (state.visible && !_awayForCallBack) hide();
  }

  /// The app is back on screen.
  void onAppResumed() => _awayForCallBack = false;

  /// Calls back a phone caller, or opens the WhatsApp chat for a WhatsApp caller.
  Future<CallBackResult> callBack(MissedCallGroup group) async {
    final call = group.latest;
    CallBackResult result;
    if (call.type == MissedCallType.phone) {
      final number = call.number ?? '';
      result = number.isEmpty
          ? CallBackResult.failed
          : (await _calls.placeCall(number) == PlaceCallResult.success
                ? CallBackResult.calling
                : CallBackResult.failed);
    } else {
      // WhatsApp opens on top of the app; the summary must still be there when the user returns.
      _awayForCallBack = true;
      result = switch (await _missedCalls.openWhatsAppChat(call)) {
        WhatsAppOpenResult.chatOpened => CallBackResult.whatsAppOpened,
        WhatsAppOpenResult.appOpened => CallBackResult.whatsAppOpenedWithoutChat,
        WhatsAppOpenResult.notInstalled => CallBackResult.whatsAppMissing,
        WhatsAppOpenResult.failed => CallBackResult.failed,
      };
    }
    if (result == CallBackResult.failed || result == CallBackResult.whatsAppMissing) _awayForCallBack = false;
    if (result != CallBackResult.failed && result != CallBackResult.whatsAppMissing && !isClosed) {
      emit(state.copyWith(calledBackKeys: {...state.calledBackKeys, group.key}));
    }
    return result;
  }

  /// OK button: clears the missed calls and closes the summary.
  Future<void> dismissAndClear() async {
    final backToPreviousApp = state.openedFromBackground;
    emit(const MissedCallsState());
    await _missedCalls.clear();
    if (backToPreviousApp) await _navigation.moveToBackground();
  }

  /// Back button: hides the summary but keeps the missed calls for later (Recents shows how many are waiting).
  void hide() => emit(MissedCallsState(waitingCount: state.visible ? state.total : state.waitingCount));
}
