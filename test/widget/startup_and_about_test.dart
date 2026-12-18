import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/app/startup_view.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/widgets/app_loader.dart';
import 'package:calloud/core/widgets/app_logo.dart';
import 'package:calloud/features/settings/view/privacy_screen.dart';

import '../helpers/test_helpers.dart';

void main() {
  testWidgets('start-up screen shows the logo, name, tagline and a loader', (tester) async {
    await tester.pumpWidget(wrapScreen(const StartupView()));
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.tagline), findsOneWidget);
    expect(find.byType(AppLoader), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.loading), findsOneWidget);
  });

  testWidgets('privacy page lists every section and point', (tester) async {
    usePhoneScreen(tester, height: 3000);
    await tester.pumpWidget(wrapScreen(const PrivacyScreen()));
    for (final section in AppStrings.privacySections) {
      expect(find.text(section.title.toUpperCase()), findsOneWidget);
      for (final point in section.points) {
        expect(find.text(point), findsOneWidget);
      }
    }
  });

  test('the Poppins licence ships with the app (the font\'s licence requires it)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final licence = await rootBundle.loadString('assets/fonts/OFL.txt');
    expect(licence, contains('The Poppins Project Authors'));
    expect(licence, contains('SIL OPEN FONT LICENSE Version 1.1'));
  });
}
