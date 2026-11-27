import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/notification_controller.dart';
import '../../widgets/pill_nav_bar.dart';
import '../explore/explore_page.dart';
import '../following/following_page.dart';
import '../home/home_page.dart';
import '../library/saved_page.dart';
import '../me/me_page.dart';

/// Root tabs. Tabs are built lazily on first visit and kept alive, so
/// switching preserves scroll position. Switching plays a short fade-through.
class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;
  final _visited = <int>{0};

  static const _items = [
    PillNavItem(Icons.home_outlined, Icons.home_rounded, 'হোম'),
    PillNavItem(Icons.explore_outlined, Icons.explore_rounded, 'এক্সপ্লোর'),
    PillNavItem(
      Icons.dynamic_feed_outlined,
      Icons.dynamic_feed_rounded,
      'ফলোয়িং',
    ),
    PillNavItem(
      Icons.bookmark_border_rounded,
      Icons.bookmark_rounded,
      'সংরক্ষিত',
    ),
    PillNavItem(Icons.person_outline_rounded, Icons.person_rounded, 'আমি'),
  ];

  Widget _page(int i) => switch (i) {
    0 => const HomePage(),
    1 => const ExplorePage(),
    2 => const FollowingPage(),
    3 => const SavedPage(),
    _ => const MePage(),
  };

  @override
  void initState() {
    super.initState();
    // Ask for notification permission once, and open any article the app
    // was launched from — after the first frame so navigation is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<NotificationController>().onShellReady();
    });
  }

  void _select(int i) => setState(() {
    _index = i;
    _visited.add(i);
  });

  /// Re-tapping the active tab scrolls its primary list back to the top.
  void _reselect(int _) {
    final controller = _scrollTargets[_index];
    if (controller != null && controller.hasClients) {
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  final Map<int, ScrollController> _scrollTargets = {};

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on a non-home tab returns to Home instead of exiting.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        // Top inset applied once here so pinned headers in any tab can never
        // slide under the status bar.
        body: SafeArea(
          bottom: false,
          child: _FadeThroughStack(
            index: _index,
            children: [
              for (var i = 0; i < _items.length; i++)
                _visited.contains(i)
                    ? _TabScrollScope(
                        onController: (c) => _scrollTargets[i] = c,
                        child: _page(i),
                      )
                    : const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: PillNavBar(
          items: _items,
          index: _index,
          onChanged: _select,
          onReselect: _reselect,
        ),
      ),
    );
  }
}

/// Gives each tab its own PrimaryScrollController so "tap active tab to
/// scroll to top" works for any page that uses the primary controller.
class _TabScrollScope extends StatefulWidget {
  const _TabScrollScope({required this.child, required this.onController});
  final Widget child;
  final ValueChanged<ScrollController> onController;

  @override
  State<_TabScrollScope> createState() => _TabScrollScopeState();
}

class _TabScrollScopeState extends State<_TabScrollScope> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.onController(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PrimaryScrollController(controller: _controller, child: widget.child);
}

/// IndexedStack with a Material "fade through" when the index changes.
///
/// Every child is wrapped in the *same* widget types whether visible or not,
/// so element state (scroll offsets, loaded images) is never lost. Hidden
/// tabs are offstage with tickers disabled, so they cost nothing per frame.
class _FadeThroughStack extends StatefulWidget {
  const _FadeThroughStack({required this.index, required this.children});
  final int index;
  final List<Widget> children;

  @override
  State<_FadeThroughStack> createState() => _FadeThroughStackState();
}

class _FadeThroughStackState extends State<_FadeThroughStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, 0.015),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));

  static const _still = AlwaysStoppedAnimation<double>(1);
  static const _noSlide = AlwaysStoppedAnimation<Offset>(Offset.zero);

  @override
  void didUpdateWidget(_FadeThroughStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Offstage(
            offstage: i != widget.index,
            child: TickerMode(
              enabled: i == widget.index,
              child: FadeTransition(
                opacity: i == widget.index ? _fade : _still,
                child: SlideTransition(
                  position: i == widget.index ? _slide : _noSlide,
                  child: widget.children[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
