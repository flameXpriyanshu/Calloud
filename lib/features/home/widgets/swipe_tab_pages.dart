import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/home_cubit.dart';

/// The home tabs side by side: swipe left/right to move between them, and a tapped tab jumps straight to its page.
/// The open tab is always stored in HomeCubit, so the bottom bar and the pages can never disagree.
class SwipeTabPages extends StatefulWidget {
  const SwipeTabPages({super.key, required this.pages});

  /// One page per [HomeTab], in the same order.
  final List<Widget> pages;

  @override
  State<SwipeTabPages> createState() => _SwipeTabPagesState();
}

class _SwipeTabPagesState extends State<SwipeTabPages> {
  // Moves the pages; it starts on whichever tab is open.
  late final PageController _pages = PageController(initialPage: context.read<HomeCubit>().state.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  // A tab was tapped (or opened by the app, e.g. "Add call"): jump straight to its page.
  void _showTab(HomeTab tab) {
    if (!_pages.hasClients) return;
    final current = _pages.page?.round() ?? _pages.initialPage;
    if (current != tab.index) _pages.jumpToPage(tab.index);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeCubit, HomeTab>(
      listener: (_, tab) => _showTab(tab),
      child: PageView(
        controller: _pages,
        // A swipe that settles on another page selects that tab.
        onPageChanged: (index) => context.read<HomeCubit>().select(HomeTab.values[index]),
        children: [for (final page in widget.pages) _KeepAlive(child: page)],
      ),
    );
  }
}

/// Keeps a tab alive after it is swiped away, so its scroll position and typed number are not lost.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
