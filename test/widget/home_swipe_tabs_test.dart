import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/features/home/bloc/home_cubit.dart';
import 'package:calloud/features/home/widgets/swipe_tab_pages.dart';

import '../helpers/test_helpers.dart';

void main() {
  // The home tabs with simple stand-in pages; returns the tab cubit so the test can read and change the open tab.
  Future<HomeCubit> showTabs(WidgetTester tester) async {
    final cubit = HomeCubit(); // starts on Recents
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: wrapScreen(
          const Scaffold(
            body: SwipeTabPages(
              pages: [Text('Keypad page'), Text('Recents page'), Text('Contacts page'), Text('Settings page')],
            ),
          ),
        ),
      ),
    );
    return cubit;
  }

  testWidgets('swiping left and right moves between tabs and updates the open tab', (tester) async {
    final cubit = await showTabs(tester);
    expect(find.text('Recents page'), findsOneWidget);

    await tester.fling(find.text('Recents page'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Contacts page'), findsOneWidget);
    expect(cubit.state, HomeTab.contacts);

    await tester.fling(find.text('Contacts page'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Recents page'), findsOneWidget);
    expect(cubit.state, HomeTab.recents);
    await cubit.close();
  });

  testWidgets('tapping a tab (or the app opening one) jumps straight to that page', (tester) async {
    final cubit = await showTabs(tester);

    cubit.select(HomeTab.settings);
    await tester.pumpAndSettle();
    expect(find.text('Settings page'), findsOneWidget);
    expect(cubit.state, HomeTab.settings);

    cubit.select(HomeTab.keypad);
    await tester.pumpAndSettle();
    expect(find.text('Keypad page'), findsOneWidget);
    expect(cubit.state, HomeTab.keypad);
    await cubit.close();
  });

  testWidgets('a short drag that does not reach the next page snaps back and keeps the tab', (tester) async {
    final cubit = await showTabs(tester);
    await tester.drag(find.text('Recents page'), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(find.text('Recents page'), findsOneWidget);
    expect(cubit.state, HomeTab.recents);
    await cubit.close();
  });
}
