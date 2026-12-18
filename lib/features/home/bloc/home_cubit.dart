import 'package:flutter_bloc/flutter_bloc.dart';

/// The bottom tabs of the home screen.
enum HomeTab { keypad, recents, contacts, settings }

/// Remembers which bottom tab is open.
class HomeCubit extends Cubit<HomeTab> {
  HomeCubit() : super(HomeTab.recents);

  void select(HomeTab tab) {
    if (tab != state) emit(tab);
  }
}
