import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/phone_number_utils.dart';
import '../../../data/repositories/call_repository.dart';

/// Holds the number typed on the keypad and starts the call.
class DialerCubit extends Cubit<String> {
  DialerCubit(this._calls) : super('');

  final CallRepository _calls;

  /// Adds one key (0-9, *, #, +) to the number.
  void press(String key) => emit(state + key);

  /// Removes the last character.
  void backspace() {
    if (state.isNotEmpty) emit(state.substring(0, state.length - 1));
  }

  void clear() => emit('');

  /// Fills the keypad with a number (e.g. from a tel: link).
  void setNumber(String number) => emit(PhoneNumberUtils.dialable(number));

  /// Calls the typed number; the keypad is cleared when the call starts.
  Future<PlaceCallResult?> call() async {
    final number = PhoneNumberUtils.dialable(state);
    if (number.isEmpty) return null;
    final result = await _calls.placeCall(number);
    if (result == PlaceCallResult.success) clear();
    return result;
  }
}
