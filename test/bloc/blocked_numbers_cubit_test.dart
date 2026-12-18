import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/utils/load_status.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('BlockedNumbersCubit', () {
    test('block then unblock updates the list and isBlocked straight away', () async {
      final repo = FakeBlockRepository();
      final cubit = BlockedNumbersCubit(repo);
      await cubit.load();
      expect(cubit.state.isBlocked('9876543210'), isFalse);

      expect(await cubit.block('+91 98765 43210'), BlockActionResult.success);
      expect(cubit.state.items, hasLength(1));
      expect(cubit.state.isBlocked('09876543210'), isTrue);

      expect(await cubit.unblock('+91 98765 43210'), BlockActionResult.success);
      expect(cubit.state.items, isEmpty);
      expect(cubit.state.isBlocked('9876543210'), isFalse);
      await cubit.close();
    });

    blocTest<BlockedNumbersCubit, BlockedNumbersState>(
      'shows permission message when the app is not the default Phone app',
      build: () {
        final repo = MockBlockRepository();
        when(repo.fetch).thenThrow(const PermissionDeniedException());
        return BlockedNumbersCubit(repo);
      },
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<BlockedNumbersState>().having((s) => s.status, 'status', LoadStatus.loading),
        isA<BlockedNumbersState>().having((s) => s.status, 'status', LoadStatus.permissionDenied),
      ],
    );

    test('blocking without default Phone app reports notDefaultApp', () async {
      final repo = MockBlockRepository();
      when(() => repo.block(any())).thenThrow(const PermissionDeniedException());
      final cubit = BlockedNumbersCubit(repo);
      expect(await cubit.block('123'), BlockActionResult.notDefaultApp);
      await cubit.close();
    });
  });
}
