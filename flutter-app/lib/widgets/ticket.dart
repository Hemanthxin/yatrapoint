import 'package:flutter/material.dart';

import '../theme.dart';

const _tearGap = 28.0;
const _radius = 26.0;
const _hole = 13.0;

/// A boarding-pass card: a stub on top, a punched tear line, then the body.
class Ticket extends StatefulWidget {
  const Ticket({super.key, required this.stub, required this.body});
  final Widget stub;
  final Widget body;

  @override
  State<Ticket> createState() => _TicketState();
}

class _TicketState extends State<Ticket> {
  final _stubKey = GlobalKey();
  double? _tear;

  void _measure() {
    if (!mounted) return;
    final box = _stubKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final y = box.size.height + _tearGap / 2;
    if (_tear != y) setState(() => _tear = y);
  }

  @override
  Widget build(BuildContext context) {
    // The tear line sits under the stub, whose height depends on text size.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final card = Theme.of(context).cardTheme.color ?? Colors.white;
    return PhysicalShape(
      clipper: _TicketClipper(_tear),
      color: card,
      elevation: 10,
      shadowColor: const Color(0x553B2F1A),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KeyedSubtree(key: _stubKey, child: widget.stub),
          SizedBox(
            height: _tearGap,
            child: CustomPaint(
                painter: _DashPainter(
                    Theme.of(context).dividerTheme.color ?? Brand.sand)),
          ),
          widget.body,
        ],
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  _TicketClipper(this.tear);
  final double? tear;

  @override
  Path getClip(Size size) {
    final outer = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(_radius)));
    if (tear == null) return outer;
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, tear!), radius: _hole))
      ..addOval(
          Rect.fromCircle(center: Offset(size.width, tear!), radius: _hole));
    return Path.combine(PathOperation.difference, outer, holes);
  }

  @override
  bool shouldReclip(_TicketClipper old) => old.tear != tear;
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dash = 7.0, gap = 6.0, inset = _hole + 10;
    final y = size.height / 2;
    for (var x = inset; x < size.width - inset; x += dash + gap) {
      canvas.drawLine(Offset(x, y),
          Offset((x + dash).clamp(0.0, size.width - inset), y), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Small-caps label over a big serif value, like the fields on a boarding pass.
class TicketField extends StatelessWidget {
  const TicketField(
      {super.key, required this.label, required this.value, this.end = false});
  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 10.5,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: Brand.muted)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontFamily: Brand.serif,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.05)),
      ],
    );
  }
}
