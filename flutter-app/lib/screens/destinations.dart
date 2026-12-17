import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../config.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/detail.dart';
import 'home.dart' show push;
import 'login.dart';
import 'nearby.dart';
import 'trip_cart.dart';
import '../widgets/media.dart';

const _categories = <(String, String)>[
  ('pilgrimage', '🛕 Pilgrimage'),
  ('adventure', '🏔️ Adventure'),
  ('beach', '🏖️ Beach'),
  ('hill_station', '⛰️ Hill station'),
  ('heritage', '🏯 Heritage'),
  ('wildlife', '🐅 Wildlife'),
];

const _budgets = <int>[1000, 2000, 3000, 5000];

class DestinationsScreen extends StatefulWidget {
  const DestinationsScreen(
      {super.key,
      this.category,
      this.hidden = false,
      this.title,
      this.initialQuery,
      this.initialState});
  final String? category;
  final bool hidden;
  final String? title;

  /// Opens with this text already searched (the dashboard search box).
  final String? initialQuery;

  /// Opens filtered to this state (the dashboard's "Popular in Karnataka").
  final String? initialState;

  @override
  State<DestinationsScreen> createState() => _DestinationsScreenState();
}

class _DestinationsScreenState extends State<DestinationsScreen> {
  final _items = <Destination>[];
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  List<String> _states = [];
  String? _category;
  String? _state;
  int? _maxBudget;
  int _page = 1;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _category = widget.category;
    _state = widget.initialState;
    _search.text = widget.initialQuery ?? '';
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        _loadMore();
      }
    });
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _page = 1;
    _hasMore = true;
    _items.clear();
    await _fetch();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore || _error != null) return;
    _page++;
    await _fetch();
  }

  Future<void> _fetch() async {
    final id = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('/destinations', {
        'page': _page,
        'category': _category,
        'state': _state,
        'maxBudget': _maxBudget,
        'q': _search.text.trim(),
        'hidden': widget.hidden ? '1' : null,
      });
      if (!mounted || id != _request) return;
      setState(() {
        _items.addAll(listOf(r['items'], Destination.fromJson));
        _total = (r['total'] as num?)?.toInt() ?? _items.length;
        _hasMore = r['hasMore'] == true;
        if (r['states'] is List) _states = stringsOf(r['states']);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _request) return;
      setState(() {
        _error = '$e';
        _loading = false;
        if (_page > 1) _page--;
      });
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  Future<void> _pickState() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) => ListView(
          controller: controller,
          children: [
            ListTile(
                title: const Text('All states'),
                onTap: () => Navigator.pop(ctx, '')),
            for (final s in _states)
              ListTile(
                title: Text(s),
                trailing: s == _state ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(ctx, s),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() => _state = picked.isEmpty ? null : picked);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        title: Text(widget.title ?? 'Explore India'),
        actions: [
          IconButton(
            tooltip: 'Live nearby',
            icon: const Icon(Icons.radar_rounded),
            onPressed: () => push(context, const LiveNearbyScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.category == null && !widget.hidden) const _NearbyBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name, state or district',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          _reload();
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  avatar: const Icon(Icons.near_me_rounded, size: 18),
                  label: const Text('Near me'),
                  onPressed: () => push(context, const LiveNearbyScreen()),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.map_outlined, size: 18),
                  label: Text(_state ?? 'State'),
                  selected: _state != null,
                  onSelected: (_) => _pickState(),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  onSelected: (v) {
                    setState(() => _maxBudget = v == 0 ? null : v);
                    _reload();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 0, child: Text('Any budget')),
                    for (final b in _budgets)
                      PopupMenuItem(
                          value: b, child: Text('Up to ${rupees(b)}/day')),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.currency_rupee_rounded, size: 18),
                    label: Text(_maxBudget == null
                        ? 'Budget'
                        : '≤ ${rupees(_maxBudget)}'),
                    backgroundColor: _maxBudget != null
                        ? Theme.of(context).colorScheme.secondaryContainer
                        : null,
                  ),
                ),
                for (final (slug, label) in _categories) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(label),
                    selected: _category == slug,
                    onSelected: (on) {
                      setState(() => _category = on ? slug : null);
                      _reload();
                    },
                  ),
                ],
              ],
            ),
          ),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return ErrorView(message: _error!, onRetry: _reload);
    }
    if (_items.isEmpty) {
      return const EmptyView(
        icon: Icons.travel_explore_rounded,
        title: 'No places match',
        message: 'Try a different search or clear a filter.',
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _items.length + 2,
        separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text('$_total places',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: Brand.muted));
          }
          if (i == _items.length + 1) {
            if (_error != null) {
              return TextButton(
                  onPressed: _loadMore,
                  child: const Text('Could not load more. Retry'));
            }
            return _hasMore
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()))
                : const SizedBox.shrink();
          }
          final d = _items[i - 1];
          return DestinationTile(destination: d);
        },
      ),
    );
  }
}

class DestinationTile extends StatelessWidget {
  const DestinationTile({super.key, required this.destination, this.trailing});
  final Destination destination;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final d = destination;
    return ListCard(
      title: d.name,
      subtitle: d.shortDescription.isNotEmpty ? d.shortDescription : d.location,
      imageUrl: d.imageUrl,
      trailing: trailing,
      meta: [
        d.location,
        '${rupees(d.budgetPerDay)}/day',
        if (d.rating != null) '★ ${d.rating!.toStringAsFixed(1)}',
      ].where((s) => s.isNotEmpty).toList(),
      onTap: () =>
          push(context, DestinationDetailScreen(slug: d.slug, title: d.name)),
    );
  }
}

class DestinationDetailScreen extends StatefulWidget {
  const DestinationDetailScreen(
      {super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  @override
  State<DestinationDetailScreen> createState() =>
      _DestinationDetailScreenState();
}

class _DestinationDetailScreenState extends State<DestinationDetailScreen> {
  bool? _favorite;
  bool _saving = false;

  Future<void> _toggleFavorite(String id) async {
    if (!await requireSignIn(context,
        reason: 'Sign in to save places you like.')) {
      return;
    }
    setState(() => _saving = true);
    try {
      final r = await Api.instance.post('/favorites', {'destinationId': id});
      if (!mounted) return;
      setState(() => _favorite = r['favorite'] == true);
      toast(context,
          _favorite! ? 'Saved to your places' : 'Removed from saved places');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<Json>(
      title: widget.title,
      load: () =>
          Api.instance.get('/destinations/${Uri.encodeComponent(widget.slug)}'),
      builder: (context, data, reload) {
        final d = Destination.fromJson(data['place'] as Map<String, dynamic>);
        final fav = _favorite ?? data['favorite'] == true;
        final gallery = GalleryImage.listFrom(data['gallery']);
        final reviews =
            (data['reviews'] as Map?)?.cast<String, dynamic>() ?? const {};
        final reviewItems = listOf(reviews['items'], Review.fromJson);
        final nearby = listOf(data['nearby'], Destination.fromJson);
        final t = Theme.of(context).textTheme;

        return DetailScaffold(
          title: d.name,
          subtitle: d.location,
          imageUrl: d.imageUrl,
          gallery: gallery,
          actions: [
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => shareText(
                  '${d.name}, ${d.state}\n$kSiteUrl/destinations/${d.slug}'),
            ),
            IconButton(
              tooltip: fav ? 'Remove from saved' : 'Save',
              icon: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: fav ? Colors.redAccent : null),
              onPressed: _saving ? null : () => _toggleFavorite(d.id),
            ),
          ],
          bottomBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Directions'),
                      onPressed: () => openDirections(context,
                          lat: d.lat,
                          lng: d.lng,
                          name: '${d.name}, ${d.state}'),
                    ),
                  ),
                  if (d.bookingUrl != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.confirmation_number_outlined),
                        label: const Text('Book tickets'),
                        onPressed: () => openUrl(context, d.bookingUrl!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(titleCase(d.category)),
              if (d.placeType != null) Pill(d.placeType!),
              if (d.isHidden)
                const Pill('Hidden gem', icon: Icons.diamond_outlined),
              if (d.rating != null)
                RatingBadge(rating: d.rating!, count: d.ratingCount),
            ]),
            StatRow(stats: [
              ('Budget per day', rupees(d.budgetPerDay)),
              (
                'Suggested stay',
                '${d.recommendedDays} ${d.recommendedDays == 1 ? 'day' : 'days'}'
              ),
              ('Entry (adult)', rupees(d.entryFees ?? 0)),
            ]),
            const SizedBox(height: 14),
            CartButton(
                id: 'dest-${d.id}',
                name: d.name,
                subtitle: d.location,
                kind: 'destination'),
            if ((d.description ?? d.shortDescription).isNotEmpty)
              DetailSection(
                  title: 'About',
                  child: BodyText(d.description ?? d.shortDescription)),
            DetailSection(
              title: 'Good to know',
              child: Column(children: [
                if (d.openingTimings != null)
                  InfoTile(
                      icon: Icons.schedule_rounded,
                      label: 'Timings',
                      value: d.openingTimings!),
                if (d.bestMonths != null)
                  InfoTile(
                      icon: Icons.wb_sunny_outlined,
                      label: 'Best time to visit',
                      value: d.bestMonths!),
                if (d.entryFeesChild != null)
                  InfoTile(
                      icon: Icons.child_care_rounded,
                      label: 'Entry (child)',
                      value: rupees(d.entryFeesChild)),
                if (d.entryFeesForeigner != null)
                  InfoTile(
                      icon: Icons.public_rounded,
                      label: 'Entry (foreign visitor)',
                      value: rupees(d.entryFeesForeigner)),
                for (final o in d.ticketOptions)
                  InfoTile(
                      icon: Icons.confirmation_number_outlined,
                      label: o.label,
                      value: rupees(o.price)),
              ]),
            ),
            if (d.visitorGuidelines != null)
              DetailSection(
                  title: 'Know before you go',
                  child: BodyText(d.visitorGuidelines!)),
            DetailSection(
              title: 'Reviews',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (reviewItems.isEmpty)
                    Text('No reviews yet. Be the first to review.',
                        style: t.bodyMedium?.copyWith(color: Brand.muted))
                  else ...[
                    RatingBadge(
                      rating: (reviews['average'] as num?)?.toDouble() ?? 0,
                      count: (reviews['count'] as num?)?.toInt(),
                    ),
                    const SizedBox(height: 8),
                    for (final r in reviewItems.take(30))
                      ReviewTile(
                        review: r,
                        onDelete: r.mine
                            ? () async {
                                try {
                                  await Api.instance
                                      .rpc('reviews.deleteReview', [r.id]);
                                  reload();
                                } catch (e) {
                                  if (context.mounted) toast(context, '$e');
                                }
                              }
                            : null,
                      ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.rate_review_outlined),
                    label: Text(reviewItems.any((r) => r.mine)
                        ? 'Edit your review'
                        : 'Write a review'),
                    onPressed: () async {
                      if (!await requireSignIn(context,
                          reason: 'Sign in to write a review.')) {
                        return;
                      }
                      if (!context.mounted) return;
                      final mine = reviewItems.where((r) => r.mine).firstOrNull;
                      final saved = await showModalBottomSheet<bool>(
                        context: context,
                        isScrollControlled: true,
                        useRootNavigator: true,
                        showDragHandle: true,
                        builder: (_) =>
                            ReviewComposer(placeId: d.id, existing: mine),
                      );
                      if (saved == true) reload();
                    },
                  ),
                ],
              ),
            ),
            if (nearby.isNotEmpty)
              DetailSection(
                title: 'Nearby places',
                child: SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: nearby.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => RailCard(
                      width: 170,
                      title: nearby[i].name,
                      subtitle: nearby[i].district ?? nearby[i].state,
                      imageUrl: nearby[i].imageUrl,
                      onTap: () => push(
                          context,
                          DestinationDetailScreen(
                              slug: nearby[i].slug, title: nearby[i].name)),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review, this.onDelete});
  final Review review;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final r = review;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            UserAvatar(image: r.authorImage, name: r.authorName, size: 32),
            const SizedBox(width: 10),
            Expanded(
                child: Text(r.authorName,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
            Row(
              children: List.generate(
                5,
                (i) => Icon(
                    i < r.rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 16,
                    color: Brand.amber),
              ),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Delete your review',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onDelete,
              ),
          ]),
          if (r.body.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 6), child: Text(r.body)),
          if (r.images.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: r.images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) =>
                      NetImage(r.images[i], width: 72, height: 72, radius: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Write or edit your review: 1–5 stars, a few words and up to 3 photos
/// (same limits as the website).
class ReviewComposer extends StatefulWidget {
  const ReviewComposer({super.key, required this.placeId, this.existing});
  final String placeId;
  final Review? existing;

  @override
  State<ReviewComposer> createState() => _ReviewComposerState();
}

class _ReviewComposerState extends State<ReviewComposer> {
  late int _rating = widget.existing?.rating ?? 0;
  late final _body = TextEditingController(text: widget.existing?.body ?? '');
  // Kept photos are referred to by their position; new ones carry data.
  late final List<Map<String, Object>> _photos = [
    for (var i = 0; i < (widget.existing?.images.length ?? 0); i++)
      {'keep': i, 'url': widget.existing!.images[i]},
  ];
  bool _busy = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rating == 0) return toast(context, 'Tap the stars to rate it.');
    setState(() => _busy = true);
    try {
      await Api.instance.rpc('reviews.saveReview', [
        widget.placeId,
        _rating,
        _body.text.trim(),
        [
          for (final p in _photos)
            p.containsKey('keep') ? {'keep': p['keep']} : {'data': p['data']}
        ],
      ]);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                widget.existing == null ? 'Write a review' : 'Edit your review',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i star${i == 1 ? '' : 's'}',
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(
                      i <= _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Brand.amber,
                      size: 38),
                ),
            ]),
            const SizedBox(height: 8),
            TextField(
              controller: _body,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  hintText: 'What should other travellers know?'),
            ),
            SizedBox(
              height: 84,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < _photos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(children: [
                      AnyImage('${_photos[i]['url'] ?? _photos[i]['data']}',
                          width: 84, height: 84, radius: 12),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: GestureDetector(
                          onTap: () => setState(() => _photos.removeAt(i)),
                          child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Color(0x99000000),
                              child: Icon(Icons.close,
                                  size: 13, color: Colors.white)),
                        ),
                      ),
                    ]),
                  ),
                if (_photos.length < 3)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final p = await pickPhotos(
                          max: 3 - _photos.length, maxDim: 1024, quality: 72);
                      if (p.isNotEmpty) {
                        setState(
                            () => _photos.addAll(p.map((d) => {'data': d})));
                      }
                    },
                    child: Container(
                      width: 84,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Theme.of(context).dividerTheme.color ??
                                Brand.sand,
                            width: 1.4),
                      ),
                      child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined),
                            SizedBox(height: 4),
                            Text('Photo', style: TextStyle(fontSize: 12)),
                          ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Post review')),
          ]),
    );
  }
}

/// Explore tab: a prominent way into live nearby places.
class _NearbyBanner extends StatelessWidget {
  const _NearbyBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => push(context, const LiveNearbyScreen()),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: context.c.heroGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
            ),
            padding: const EdgeInsets.all(14),
            child: const Row(children: [
              CircleAvatar(
                  backgroundColor: Color(0x33FFFFFF),
                  child: Icon(Icons.radar_rounded, color: Colors.white)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Live nearby places',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15)),
                      Text('Temples, food, parks and more around you right now',
                          style: TextStyle(
                              color: Color(0xD9FFFFFF), fontSize: 12.5)),
                    ]),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.white),
            ]),
          ),
        ),
      ),
    );
  }
}
