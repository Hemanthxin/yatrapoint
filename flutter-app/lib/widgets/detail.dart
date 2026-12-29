import 'package:flutter/material.dart';

import '../api/models.dart';
import '../theme.dart';
import 'common.dart';

/// Detail page frame: a big photo header (swipe for more photos), then content.
class DetailScaffold extends StatefulWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.children,
    this.gallery = const [],
    this.actions = const [],
    this.bottomBar,
  });
  final String title;
  final String subtitle;
  final String? imageUrl;
  final List<GalleryImage> gallery;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? bottomBar;

  @override
  State<DetailScaffold> createState() => _DetailScaffoldState();
}

class _DetailScaffoldState extends State<DetailScaffold> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final photos = <String>[
      if (widget.imageUrl != null) widget.imageUrl!,
      ...widget.gallery.map((g) => g.url).where((u) => u != widget.imageUrl),
    ];
    final t = Theme.of(context).textTheme;
    return Scaffold(
      bottomNavigationBar: widget.bottomBar,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            stretch: true,
            backgroundColor: Theme.of(context).colorScheme.surface,
            leading: const _CircleBack(),
            actions: widget.actions.map((a) => _CircleWrap(child: a)).toList(),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (photos.isEmpty)
                    const NetImage(null)
                  else
                    PageView.builder(
                      itemCount: photos.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => NetImage(photos[i]),
                    ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x66000000),
                            Colors.transparent,
                            Color(0x88000000)
                          ],
                          stops: [0, 0.4, 1],
                        ),
                      ),
                    ),
                  ),
                  if (photos.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          photos.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 6,
                            width: i == _page ? 18 : 6,
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? Colors.white
                                  : const Color(0x99FFFFFF),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: t.headlineLarge?.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.9,
                          height: 1.05)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined,
                          size: 16, color: Brand.muted),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(widget.subtitle,
                              style:
                                  t.bodyMedium?.copyWith(color: Brand.muted))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            sliver:
                SliverList(delegate: SliverChildListDelegate(widget.children)),
          ),
        ],
      ),
    );
  }
}

class _CircleBack extends StatelessWidget {
  const _CircleBack();
  @override
  Widget build(BuildContext context) => _CircleWrap(
        child: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      );
}

class _CircleWrap extends StatelessWidget {
  const _CircleWrap({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withAlpha(220),
            shape: BoxShape.circle,
          ),
          child: IconTheme(
              data:
                  IconThemeData(color: Theme.of(context).colorScheme.onSurface),
              child: child),
        ),
      );
}

/// A titled block on a detail page.
class DetailSection extends StatelessWidget {
  const DetailSection({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(top: 28),
      padding: const EdgeInsets.only(top: 14),
      width: double.infinity,
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.ink))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Row of big stat boxes (budget, days, distance…).
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.stats});
  final List<(String label, String value)> stats;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
          border: Border.symmetric(horizontal: BorderSide(color: c.line))),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < stats.length; i++)
            Expanded(
              child: Container(
                padding: EdgeInsets.fromLTRB(i == 0 ? 0 : 12, 14, 8, 14),
                decoration: i == 0
                    ? null
                    : BoxDecoration(
                        border: Border(left: BorderSide(color: c.line))),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stats[i].$2,
                          style: TextStyle(
                              fontFamily: Brand.serif,
                              fontWeight: FontWeight.w600,
                              fontSize: 19,
                              height: 1.1,
                              letterSpacing: -0.4,
                              color: c.ink)),
                      const SizedBox(height: 4),
                      Text(stats[i].$1,
                          style: TextStyle(fontSize: 11.5, color: c.muted)),
                    ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class BodyText extends StatelessWidget {
  const BodyText(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55));
}
