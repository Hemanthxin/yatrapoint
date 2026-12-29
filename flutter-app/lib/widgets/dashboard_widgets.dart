import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

// Pieces of the website's dashboard (DesktopDashboard on a phone), ported
// with the same tokens: `display` (Fraunces) and `script` (Caveat) type,
// the topographic texture, the passport stamp and the fade-up entrance.

/// Fraunces "display" text, as the website's `.display` class.
TextStyle displayStyle(BuildContext context, double size,
        {Color? color,
        double height = 1.05,
        FontStyle? style,
        FontWeight weight = FontWeight.w600}) =>
    TextStyle(
      fontFamily: Brand.serif,
      fontWeight: weight,
      fontStyle: style,
      fontSize: size,
      height: height,
      letterSpacing: -0.025 * size,
      color: color ?? context.c.ink,
    );

/// Caveat "script" text, as the website's `.script` class.
TextStyle scriptStyle(BuildContext context, double size, {Color? color}) =>
    TextStyle(
      fontFamily: Brand.script,
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: 1,
      color: color ?? context.c.terra,
    );

/// A handwritten line tilted -2°, like `.script -rotate-2`.
class ScriptLine extends StatelessWidget {
  const ScriptLine(this.text, {super.key, required this.size, this.color});
  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -0.035,
        alignment: Alignment.centerLeft,
        child: Text(text, style: scriptStyle(context, size, color: color)),
      );
}

/// Fades up into place after [delay] (the website's FadeUp).
class FadeUp extends StatefulWidget {
  const FadeUp(
      {super.key,
      required this.child,
      this.delay = Duration.zero,
      this.dy = 16,
      this.duration = const Duration(milliseconds: 700)});
  final Widget child;
  final Duration delay;
  final double dy;
  final Duration duration;

  @override
  State<FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _t.value,
          child: Transform.translate(
              offset: Offset(0, widget.dy * (1 - _t.value)), child: child),
        ),
      );
}

/// Runs an animation after [delay] and hands its 0 → 1 progress to [builder].
class DelayedAnim extends StatefulWidget {
  const DelayedAnim(
      {super.key,
      required this.builder,
      this.delay = Duration.zero,
      this.duration = const Duration(milliseconds: 900),
      this.curve = Curves.easeOutCubic});
  final Widget Function(BuildContext context, double t) builder;
  final Duration delay;
  final Duration duration;
  final Curve curve;

  @override
  State<DelayedAnim> createState() => _DelayedAnimState();
}

class _DelayedAnimState extends State<DelayedAnim>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: widget.curve);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _t, builder: (ctx, _) => widget.builder(ctx, _t.value));
}

/// A whole number that counts up from zero when it first appears.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, required this.style});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text('${v.round()}', style: style),
      );
}

/// Topographic contour lines (the website's `.topo` / `.topo-dark` textures).
class TopoPainter extends CustomPainter {
  TopoPainter(this.color);
  final Color color;

  static const double tile = 600;

  Path _wave(double y, {required bool second}) {
    final p = Path();
    if (!second) {
      final d = y - 120;
      p.moveTo(-40, 120 + d);
      p.cubicTo(40, 60 + d, 120, 160 + d, 200, 110 + d);
      p.cubicTo(280, 60 + d, 350, 20 + d, 430, 80 + d);
      p.cubicTo(510, 140 + d, 560, 120 + d, 640, 80 + d);
    } else {
      final d = y - 330;
      p.moveTo(-40, 330 + d);
      p.cubicTo(50, 370 + d, 110, 280 + d, 200, 310 + d);
      p.cubicTo(290, 340 + d, 360, 390 + d, 440, 340 + d);
      p.cubicTo(520, 290 + d, 550, 280 + d, 640, 320 + d);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addPath(_wave(120, second: false), Offset.zero)
      ..addPath(_wave(160, second: false), Offset.zero)
      ..addPath(_wave(200, second: false), Offset.zero)
      ..addPath(_wave(330, second: true), Offset.zero)
      ..addPath(_wave(370, second: true), Offset.zero)
      ..addPath(_wave(410, second: true), Offset.zero)
      ..addPath(_wave(450, second: true), Offset.zero)
      ..addOval(Rect.fromCenter(
          center: const Offset(450, 540), width: 180, height: 80))
      ..addOval(Rect.fromCenter(
          center: const Offset(450, 540), width: 260, height: 124));
    for (double y = 0; y < size.height; y += tile) {
      for (double x = 0; x < size.width; x += tile) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPath(path, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(TopoPainter old) => old.color != color;
}

/// Fills its parent with the topographic texture behind [child].
class Topo extends StatelessWidget {
  const Topo({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: TopoPainter(color), child: child);
}

/// The round "passport stamp": lettering spinning slowly around a compass.
class StampBadge extends StatefulWidget {
  const StampBadge({super.key, required this.size});
  final double size;

  @override
  State<StampBadge> createState() => _StampBadgeState();
}

class _StampBadgeState extends State<StampBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 28))
        ..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = widget.size;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.forest,
        border: c.isDark ? Border.all(color: c.line) : null,
        boxShadow: const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 12))
        ],
      ),
      child: Stack(alignment: Alignment.center, children: [
        RotationTransition(
          turns: _spin,
          child: CustomPaint(
            size: Size(s, s),
            painter:
                _RingTextPainter('EXPLORE · INDIA · WITH · SAAFERA ·', c.cream),
          ),
        ),
        Container(
          width: s * 0.38,
          height: s * 0.38,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.terra),
          child: Icon(Icons.explore_rounded, size: s * 0.19, color: c.onAccent),
        ),
      ]),
    );
  }
}

class _RingTextPainter extends CustomPainter {
  _RingTextPainter(this.text, this.color);
  final String text;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width * 0.38;
    final fontSize = size.width * 0.086;
    final spacing = size.width * 0.026;
    final center = Offset(size.width / 2, size.height / 2);

    final painters = [
      for (final ch in text.characters)
        TextPainter(
          text: TextSpan(
              text: ch,
              style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontFamily: 'Inter')),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];

    // Start at 9 o'clock and run clockwise over the top, like the SVG textPath.
    var phi = math.pi;
    for (final tp in painters) {
      final step = (tp.width + spacing) / r;
      final mid = phi + step / 2;
      canvas.save();
      canvas.translate(
          center.dx + r * math.cos(mid), center.dy + r * math.sin(mid));
      canvas.rotate(mid + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height * 0.85));
      canvas.restore();
      phi += step;
    }
  }

  @override
  bool shouldRepaint(_RingTextPainter old) =>
      old.color != color || old.text != text;
}

/// Section heading: script line, display title, "View all" with a circle arrow.
class SectionHead extends StatelessWidget {
  const SectionHead(
      {super.key,
      required this.script,
      required this.title,
      required this.emphasis,
      this.onViewAll});
  final String script;
  final String title;
  final String emphasis;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ScriptLine(script, size: 20.8),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: '$title '),
                TextSpan(
                    text: emphasis,
                    style: displayStyle(context, 27.2,
                        height: 1, style: FontStyle.italic, color: c.terra)),
              ]),
              style: displayStyle(context, 27.2, height: 1),
            ),
          ]),
        ),
        if (onViewAll != null)
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onViewAll,
            child: Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('View all',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                      decoration: TextDecoration.underline,
                      decorationColor: c.ink.withAlpha(120),
                    )),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: c.isDark ? c.sand : c.ink),
                  child: Icon(Icons.arrow_forward_rounded,
                      size: 16, color: c.isDark ? c.ink : Colors.white),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// A rounded card on the page: the website's `.card` (surface + hairline border).
class DashCard extends StatelessWidget {
  const DashCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20),
      this.radius = 24,
      this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}
