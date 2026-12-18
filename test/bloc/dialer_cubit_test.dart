import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/features/dialer/bloc/dialer_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  test('typing, backspace and calling clears the keypad on success', () async {
    final repo = MockCallRepository();
    when(() => repo.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    final cubit = DialerCubit(repo);

    for (final key in ['9', '8', '7', '6']) {
      cubit.press(key);
    }
    cubit.backspace();
    expect(cubit.state, '987');

    expect(await cubit.call(), PlaceCallResult.success);
    verify(() => repo.placeCall('987')).called(1);
    expect(cubit.state, '');
    await cubit.close();
  });

  test('empty keypad does not place a call and tel: links are cleaned', () async {
    final repo = MockCallRepository();
    final cubit = DialerCubit(repo);
    expect(await cubit.call(), isNull);
    verifyNever(() => repo.placeCall(any()));
    cubit.setNumber('+91 (98765) 43210');
    expect(cubit.state, '+919876543210');
    await cubit.close();
  });
}
