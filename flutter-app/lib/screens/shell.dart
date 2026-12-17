import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/pip.dart';
import 'assistant.dart';

import 'destinations.dart';
import 'home.dart';
import 'planner.dart';
import 'community.dart';
import 'more.dart';

/// Main screen with the floating dock (same as saafera.com on a phone):
/// Home · Explore · [Plan] · Community · More. Each tab keeps its own back stack.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

/// Counts the screens pushed on a tab, so the floating owl can hide on deeper pages.
class _DepthObserver extends NavigatorObserver {
  _DepthObserver(this.depth);
  final ValueNotifier<int> depth;

  void _set(int v) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => depth.value = v);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(depth.value + 1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(depth.value - 1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(depth.value - 1);
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final _keys = List.generate(4, (_) => GlobalKey<NavigatorState>());
  final _depths = List.generate(4, (_) => ValueNotifier<int>(0));
  late final _observers = [for (final d in _depths) _DepthObserver(d)];

  static const _roots = <Widget>[
    HomeScreen(),
    DestinationsScreen(),
    CommunityScreen(),
    MoreScreen(),
  ];

  void _select(int i) {
    if (i == _index) {
      _keys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  void _plan() {
    final nav = _keys[_index].currentState;
    if (nav != null) showPlanChooser(nav.context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _keys[_index].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_index != 0) {
          setState(() => _index = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: Stack(children: [
          IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < _roots.length; i++)
                Navigator(
                  key: _keys[i],
                  observers: [_observers[i]],
                  onGenerateRoute: (_) =>
                      MaterialPageRoute(builder: (_) => _roots[i]),
                ),
            ],
          ),
          // Pip, the assistant, floats on every main screen like on the website.
          Positioned(
            right: 14,
            bottom: 10,
            child: ValueListenableBuilder<int>(
              valueListenable: _depths[_index],
              builder: (context, depth, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: depth > 1
                    ? const SizedBox.shrink()
                    : PipLauncher(onOpen: () => openAssistant(context)),
              ),
            ),
          ),
        ]),
        bottomNavigationBar:
            _Dock(index: _index, onSelect: _select, onPlan: _plan),
      ),
    );
  }
}

class _Dock extends StatelessWidget {
  const _Dock(
      {required this.index, required this.onSelect, required this.onPlan});
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 64 + 12 + bottom + 22,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 12 + bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x5502061A),
                            blurRadius: 50,
                            offset: Offset(0, 18),
                            spreadRadius: -12)
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xE60A0A0A)
                                : const Color(0xE6FFFFFF),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                                color: dark
                                    ? const Color(0xFF262626)
                                    : const Color(0x99FFFFFF)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(children: [
                            _Tab(
                                icon: Icons.home_rounded,
                                label: 'Home',
                                active: index == 0,
                                onTap: () => onSelect(0)),
                            _Tab(
                                icon: Icons.explore_outlined,
                                label: 'Explore',
                                active: index == 1,
                                onTap: () => onSelect(1)),
                            const SizedBox(width: 76),
                            _Tab(
                                icon: Icons.groups_outlined,
                                label: 'Community',
                                active: index == 2,
                                onTap: () => onSelect(2)),
                            _Tab(
                                icon: Icons.menu_rounded,
                                label: 'More',
                                active: index == 3,
                                onTap: () => onSelect(3)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Raised, glowing centre "Plan" button.
          Positioned(
              bottom: 12 + bottom + 6, child: _PlanButton(onTap: onPlan)),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(
      {required this.icon,
      required this.label,
      required this.active,
      required this.onTap});
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    const muted = Color(0xFF94A3B8);
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Stack(alignment: Alignment.center, children: [
            Positioned(
              top: 6,
              child: AnimatedScale(
                scale: active ? 1 : 0.5,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    height: 36,
                    width: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [green.withAlpha(46), green.withAlpha(20)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedSlide(
                offset: Offset(0, active ? -0.06 : 0),
                duration: const Duration(milliseconds: 300),
                child: Icon(icon, size: 21, color: active ? green : muted),
              ),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? green : muted,
                  )),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PlanButton extends StatefulWidget {
  const _PlanButton({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_PlanButton> createState() => _PlanButtonState();
}

class _PlanButtonState extends State<_PlanButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);
  bool _down = false;

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = Theme.of(context).scaffoldBackgroundColor;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final label = dark ? context.c.terra : const Color(0xFF047857);
    // Green on Light; the orange accent on the black Dark theme.
    final gradient = dark
        ? [context.c.terra, const Color(0xFFD9692E)]
        : const [Color(0xFF10B981), Color(0xFF16A34A)];
    final glow = dark ? context.c.terra : const Color(0xFF10B981);
    final iconColor = dark ? Colors.black : Colors.white;
    return Semantics(
      button: true,
      label: 'Plan a trip',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _glow,
            builder: (_, child) => AnimatedScale(
              scale: _down ? 0.94 : 1,
              duration: const Duration(milliseconds: 100),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                  border: Border.all(color: ring, width: 5),
                  boxShadow: [
                    BoxShadow(
                      color: glow.withAlpha((70 + 70 * _glow.value).round()),
                      blurRadius: 14 + 12 * _glow.value,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
            child: Icon(Icons.account_balance_wallet_rounded,
                color: iconColor, size: 24),
          ),
          const SizedBox(height: 2),
          Text('Plan',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800, color: label)),
        ]),
      ),
    );
  }
}
