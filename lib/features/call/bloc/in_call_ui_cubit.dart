import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'call_cubit.dart';
import 'call_state.dart';

/// Screen-only details of the call screen (minimised? keypad open? digits typed? incoming call hidden?).
class InCallUiState extends Equatable {
  const InCallUiState({
    this.minimized = false,
    this.keypadVisible = false,
    this.typedDigits = '',
    this.hiddenRingingKey = '',
  });

  /// The user left the call screen (e.g. to add a call) while the call continues.
  final bool minimized;
  final bool keypadVisible;
  final String typedDigits;

  /// The ringing call the user chose to hide (empty when none); it keeps ringing in the background.
  final String hiddenRingingKey;

  InCallUiState copyWith({bool? minimized, bool? keypadVisible, String? typedDigits, String? hiddenRingingKey}) =>
      InCallUiState(
        minimized: minimized ?? this.minimized,
        keypadVisible: keypadVisible ?? this.keypadVisible,
        typedDigits: typedDigits ?? this.typedDigits,
        hiddenRingingKey: hiddenRingingKey ?? this.hiddenRingingKey,
      );

  @override
  List<Object?> get props => [minimized, keypadVisible, typedDigits, hiddenRingingKey];
}

/// Manages the call screen's own UI state and resets it when calls come and go.
class InCallUiCubit extends Cubit<InCallUiState> {
  InCallUiCubit(CallCubit callCubit) : _callCubit = callCubit, super(const InCallUiState()) {
    _knownCallIds = _ids(callCubit.state);
    _subscription = callCubit.stream.listen(_onCallsChanged);
  }

  final CallCubit _callCubit;
  StreamSubscription<CallState>? _subscription;
  Set<String> _knownCallIds = const {};

  /// Which calls are ringing right now, as one key ('' when nothing rings).
  static String ringingKey(CallState calls) {
    final phone = calls.ringingCall;
    final whatsApp = calls.whatsAppCall;
    if (phone == null && whatsApp == null) return '';
    return '${phone?.id ?? ''}|${whatsApp == null ? '' : 'wa:${whatsApp.id}'}';
  }

  /// True while the user has hidden the call that is ringing now.
  static bool isRingingHidden(CallState calls, InCallUiState ui) {
    final key = ringingKey(calls);
    return key.isNotEmpty && key == ui.hiddenRingingKey;
  }

  /// The incoming screen can be hidden when nothing else is in progress (not during call waiting).
  static bool canHideRinging(CallState calls) => calls.hasRingingCall && calls.liveCalls.isEmpty;

  /// True when the full call screen should be on top.
  static bool shouldShowCallScreen(CallState calls, InCallUiState ui) {
    if (calls.hasRingingCall) return !isRingingHidden(calls, ui);
    return calls.hasPhoneCalls && !ui.minimized;
  }

  /// True when the "return to your call" bar should show at the top of the app.
  static bool shouldShowReturnBanner(CallState calls, InCallUiState ui) {
    if (shouldShowCallScreen(calls, ui)) return false;
    return isRingingHidden(calls, ui) || (ui.minimized && calls.liveCalls.isNotEmpty);
  }

  void _onCallsChanged(CallState calls) {
    if (!calls.hasPhoneCalls && !calls.hasRingingCall) {
      _knownCallIds = const {};
      if (state != const InCallUiState()) emit(const InCallUiState());
      return;
    }
    final ids = _ids(calls);
    final hasNewCall = ids.difference(_knownCallIds).isNotEmpty;
    _knownCallIds = ids;
    final key = ringingKey(calls);
    final hiddenStillRinging = key.isNotEmpty && key == state.hiddenRingingKey;
    // A new call, or a ringing call the user did not hide, always brings the call screen back.
    if (state.minimized && (hasNewCall || (calls.hasRingingCall && !hiddenStillRinging))) {
      emit(state.copyWith(minimized: false, keypadVisible: false, hiddenRingingKey: ''));
    } else if (state.hiddenRingingKey.isNotEmpty && !hiddenStillRinging) {
      // The hidden call stopped ringing (answered, declined or missed).
      emit(state.copyWith(hiddenRingingKey: ''));
    }
  }

  /// Hides the call screen so the user can use the rest of the app (the call keeps going).
  void minimize() => emit(state.copyWith(minimized: true, keypadVisible: false));

  /// Hides the incoming screen without answering: the call keeps ringing, and Android goes back to the app the
  /// user was using (e.g. a game) when the call opened this one. A banner and a notification bring it back.
  Future<void> hideIncoming() async {
    final calls = _callCubit.state;
    if (!canHideRinging(calls)) return;
    final key = ringingKey(calls);
    emit(state.copyWith(minimized: true, keypadVisible: false, hiddenRingingKey: key));
    await _callCubit.hideIncomingScreen();
  }

  /// Brings the call screen back.
  void restore() => emit(state.copyWith(minimized: false, hiddenRingingKey: ''));

  void toggleKeypad() => emit(state.copyWith(keypadVisible: !state.keypadVisible));

  /// Remembers a digit pressed on the in-call keypad (shown above the keys).
  void addDigit(String digit) => emit(state.copyWith(typedDigits: state.typedDigits + digit));

  static Set<String> _ids(CallState calls) => {
    ...calls.calls.map((c) => c.id),
    if (calls.whatsAppCall != null) 'wa:${calls.whatsAppCall!.id}',
  };

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
