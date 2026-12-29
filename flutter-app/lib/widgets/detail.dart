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
                      style: t.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800, height: 1.15)),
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
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                decoration: BoxDecoration(
                  color: scheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(stats[i].$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: scheme.primary)),
                    const SizedBox(height: 2),
                    Text(stats[i].$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 11.5, color: Brand.muted)),
                  ],
                ),
              ),
            ),
          ],
        ],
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
