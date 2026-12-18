import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/setup_status.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/setup/bloc/setup_cubit.dart';
import 'package:calloud/features/setup/helpers/setup_steps.dart';

import '../helpers/test_helpers.dart';

class _MockSetupRepository extends Mock implements SetupRepository {}

void main() {
  late SetupCubit cubit;

  setUp(() {
    final settings = MockSettingsRepository();
    when(() => settings.setupSeen).thenReturn(false);
    cubit = SetupCubit(repository: _MockSetupRepository(), settings: settings);
  });

  tearDown(() => cubit.close());

  test('permissions come first, then the default Phone app, overlay, full screen and WhatsApp last', () {
    final titles = SetupSteps.build(const SetupState(), cubit).map((s) => s.title).toList();
    expect(titles, [
      AppStrings.stepPermissions,
      AppStrings.stepDefaultApp,
      AppStrings.stepOverlay,
      AppStrings.stepFullScreen,
      AppStrings.stepWhatsApp,
    ]);
  });

  test('Default Phone app and WhatsApp steps explain the Android block and offer Open App info', () {
    final steps = SetupSteps.build(const SetupState(status: SetupStatus()), cubit);
    final withAppInfo = steps.where((s) => s.onOpenAppInfo != null).map((s) => s.title).toList();
    expect(withAppInfo, [AppStrings.stepDefaultApp, AppStrings.stepWhatsApp]);
    for (final step in steps.where((s) => s.onOpenAppInfo != null)) {
      expect(step.extraHint, AppStrings.restrictedSettingsHint);
    }
  });
}
