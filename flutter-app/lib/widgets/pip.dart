import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';

// Pip, the Saafera assistant's owl: the same drawing the website uses
// (journey/characters.tsx), without its rough-paper filter and wing animation.
const _owlSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 140 150">
<g stroke="#4a3220" stroke-width="2" stroke-linejoin="round">
<g>
<path d="M42 66C10 70 -2 100 10 126C26 122 44 108 50 92Z" fill="#6f5233"/>
<path d="M18 112l8 -10M28 106l8 -10" stroke="#9a7a52" stroke-width="2.4" fill="none"/>
</g>
<g>
<path d="M98 66C130 70 142 100 130 126C114 122 96 108 90 92Z" fill="#6f5233"/>
<path d="M122 112l-8 -10M112 106l-8 -10" stroke="#9a7a52" stroke-width="2.4" fill="none"/>
</g>
<ellipse cx="70" cy="86" rx="37" ry="43" fill="#9a7650"/>
<ellipse cx="70" cy="100" rx="24" ry="30" fill="#ead3a8" stroke="none"/>
<path d="M54 88q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M70 88q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M86 88q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M46 100q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M62 100q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M78 100q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M54 112q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M70 112q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M86 112q8 8 16 0" fill="none" stroke="#b8985f" stroke-width="2"/>
<path d="M40 54L36 28L58 46Z" fill="#7a5a3a"/>
<path d="M100 54L104 28L82 46Z" fill="#7a5a3a"/>
<circle cx="54" cy="64" r="19" fill="#fff3d6"/>
<circle cx="86" cy="64" r="19" fill="#fff3d6"/>
<circle cx="56" cy="65" r="9" fill="#2a170d" stroke="none"/>
<circle cx="84" cy="65" r="9" fill="#2a170d" stroke="none"/>
<circle cx="59" cy="62" r="2.6" fill="#fff" stroke="none"/>
<circle cx="87" cy="62" r="2.6" fill="#fff" stroke="none"/>
<path d="M70 72L63 82L70 90L77 82Z" fill="#f09a3a"/>
<path d="M70 118c-8 0 -14 4 -14 11h28c0 -7 -6 -11 -14 -11Z" fill="#8a5a2c"/>
<circle cx="70" cy="126" r="9.5" fill="#f1cf6a" stroke="#8a6a1c"/>
<path d="M54 128l-4 12m4 -12l0 12m4 -12l4 12M86 128l-4 12m4 -12l0 12m4 -12l4 12" stroke="#f09a3a" stroke-width="3" stroke-linecap="round" fill="none"/>
</g>
</svg>
''';

/// Pip the owl. [bob] floats it gently up and down, like the website's launcher.
class PipOwl extends StatefulWidget {
  const PipOwl({super.key, this.size = 48, this.bob = false});
  final double size;
  final bool bob;

  @override
  State<PipOwl> createState() => _PipOwlState();
}

class _PipOwlState extends State<PipOwl> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    if (widget.bob) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // The ₹ on Pip's coin is drawn as text, which the SVG renderer skips.
    final owl = SizedBox(
      width: s,
      height: s * 150 / 140,
      child: Stack(children: [
        SvgPicture.string(_owlSvg, width: s, height: s * 150 / 140),
        Positioned(
          left: 0,
          right: 0,
          top: s * 150 / 140 * (118.5 / 150),
          child: Center(
            child: Text('₹',
                style: TextStyle(
                    fontSize: s * 12 / 140 * 1.15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF7A5A10),
                    height: 1)),
          ),
        ),
      ]),
    );
    if (!widget.bob) return owl;
    return AnimatedBuilder(
      animation: _c,
      child: owl,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(
            offset: Offset(0, -3 * t),
            child: Transform.rotate(angle: (t - 0.5) * 0.06, child: child));
      },
    );
  }
}

/// The gold-ringed round badge that holds Pip (the launcher and the chat avatar).
class PipBadge extends StatelessWidget {
  const PipBadge(
      {super.key, this.size = 56, this.busy = false, this.bob = false});
  final double size;
  final bool busy;
  final bool bob;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
            colors: [Color(0xFFF6D56A), Color(0xFFE9A93C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFFE9A93C).withAlpha(busy ? 140 : 80),
              blurRadius: busy ? 18 : 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dark ? const Color(0xFF1A1208) : const Color(0xFFFFF6E0)),
        alignment: Alignment.center,
        child: PipOwl(size: size * 0.62, bob: bob || busy),
      ),
    );
  }
}

/// The floating launcher: Pip in a badge with a green "online" dot, and now and
/// then a speech bubble that floats out of it (the website's nudges).
class PipLauncher extends StatefulWidget {
  const PipLauncher({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  State<PipLauncher> createState() => _PipLauncherState();
}

class _PipLauncherState extends State<PipLauncher> {
  static const _nudges = [
    'Hoo! Need a trip idea?',
    'Ask me what’s near you ✨',
    'Stuck on the planner? I can help!',
    'Want a ready-made 2-day plan?'
  ];
  // Per run of the app: the bubble is an invitation, not a nag.
  static int _shown = 0;
  Timer? _timer;
  String? _nudge;

  @override
  void initState() {
    super.initState();
    _schedule(const Duration(seconds: 14));
  }

  void _schedule(Duration after) {
    _timer?.cancel();
    if (_shown >= 3) return;
    _timer = Timer(after, () {
      if (!mounted) return;
      setState(() => _nudge = _nudges[_shown % _nudges.length]);
      _shown++;
      _timer = Timer(const Duration(seconds: 5), () {
        if (!mounted) return;
        setState(() => _nudge = null);
        _schedule(const Duration(seconds: 70));
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                  position:
                      Tween(begin: const Offset(0.15, 0), end: Offset.zero)
                          .animate(anim),
                  child: child),
            ),
            child: _nudge == null
                ? const SizedBox.shrink()
                : GestureDetector(
                    key: ValueKey(_nudge),
                    onTap: widget.onOpen,
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      constraints: const BoxConstraints(maxWidth: 210),
                      decoration: BoxDecoration(
                        color:
                            c.isDark ? const Color(0xFF161616) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.line),
                        boxShadow: Brand.shadow(1.2),
                      ),
                      child: Text(_nudge!,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: c.ink)),
                    ),
                  ),
          ),
          Semantics(
            button: true,
            label: 'Chat with the Saafera Assistant',
            child: GestureDetector(
              onTap: widget.onOpen,
              child: Stack(clipBehavior: Clip.none, children: [
                const PipBadge(size: 58, bob: true),
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF22C55E),
                      border: Border.all(
                          color: c.isDark ? Colors.black : Colors.white,
                          width: 2),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]);
  }
}

/// Sparkles around the owl on the chat's empty screen.
class PipSparkles extends StatefulWidget {
  const PipSparkles({super.key, required this.child});
  final Widget child;
  @override
  State<PipSparkles> createState() => _PipSparklesState();
}

class _PipSparklesState extends State<PipSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) {
        double fade(double phase) =>
            (math.sin((_c.value + phase) * math.pi * 2) * 0.5 + 0.5);
        return Stack(alignment: Alignment.center, children: [
          Positioned(
              left: 8,
              top: 10,
              child: Opacity(
                  opacity: fade(0),
                  child: const Text('✦',
                      style:
                          TextStyle(fontSize: 16, color: Color(0xFFE9A93C))))),
          Positioned(
              right: 4,
              top: 24,
              child: Opacity(
                  opacity: fade(.33),
                  child: const Text('✧',
                      style:
                          TextStyle(fontSize: 20, color: Color(0xFFE9A93C))))),
          Positioned(
              right: 18,
              bottom: 6,
              child: Opacity(
                  opacity: fade(.66),
                  child: const Text('✦',
                      style:
                          TextStyle(fontSize: 14, color: Color(0xFFE9A93C))))),
          child!,
        ]);
      },
    );
  }
}
