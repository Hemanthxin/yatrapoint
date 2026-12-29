import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/pip.dart';
import 'assistant.dart';

import 'destinations.dart';
import 'home.dart';
import 'planner.dart';
import 'car_booking.dart';
import 'more.dart';

/// Main screen with the floating dock (same as saafera.com on a phone):
/// Home · Explore · [Plan] · Cars · More. Each tab keeps its own back stack.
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
    CarBookingsTab(),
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
    final c = context.c;
    return SizedBox(
      height: 62 + bottom + 9,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 62 + bottom,
            padding: EdgeInsets.only(left: 8, right: 8, bottom: bottom),
            decoration: BoxDecoration(
              color: c.isDark ? Colors.black : c.paper,
              border: Border(top: BorderSide(color: c.isDark ? c.line : c.ink)),
            ),
            child: Row(children: [
              _Tab(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  active: index == 0,
                  onTap: () => onSelect(0)),
              _Tab(
                  icon: Icons.explore_outlined,
                  label: 'Explore',
                  active: index == 1,
                  onTap: () => onSelect(1)),
              const SizedBox(width: 84),
              _Tab(
                  icon: Icons.directions_car_outlined,
                  label: 'Cars',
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
        Positioned(
            left: 0,
            right: 0,
            bottom: 14 + bottom,
            child: Center(child: _PlanButton(onTap: onPlan))),
      ]),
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
    final c = context.c;
    final color = active ? c.ink : c.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 40,
          child: Stack(alignment: Alignment.center, children: [
            // The accent rule grows out from the centre of the active tab.
            Positioned(
              top: -1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                height: 3,
                width: active ? 36 : 0,
                color: c.terra,
              ),
            ),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: color)),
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

class _PlanButtonState extends State<_PlanButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // A physical key: it sits on a solid edge and sinks onto it when pressed.
    final edge = c.isDark ? const Color(0xFF8A4520) : const Color(0xFF74290D);
    return Semantics(
      button: true,
      label: 'Plan a trip',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 76,
          height: 56,
          transform: Matrix4.translationValues(0, _down ? 4 : 0, 0),
          decoration: BoxDecoration(
            color: c.terra,
            borderRadius: BorderRadius.circular(Brand.corner),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0, _down ? 0 : 4)),
            ],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.route_outlined, color: c.onAccent, size: 22),
            const SizedBox(height: 2),
            Text('Plan',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.onAccent)),
          ]),
        ),
      ),
    );
  }
}
