import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';

class StaysScreen extends StatefulWidget {
  const StaysScreen({super.key});
  @override
  State<StaysScreen> createState() => _StaysScreenState();
}

class _StaysScreenState extends State<StaysScreen> {
  final _items = <Hotel>[];
  final _scroll = ScrollController();
  List<String> _cities = [];
  String? _city;
  String _sort = 'popular';
  String _q = '';
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  int _request = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        _more();
      }
    });
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _page = 1;
    _hasMore = true;
    _items.clear();
    await _fetch();
  }

  Future<void> _more() async {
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
      final r = await Api.instance.get(
          '/hotels', {'page': _page, 'city': _city, 'sort': _sort, 'q': _q});
      if (!mounted || id != _request) return;
      setState(() {
        _items.addAll(listOf(r['items'], Hotel.fromJson));
        _hasMore = r['hasMore'] == true;
        if (r['cities'] is List) {
          _cities = (r['cities'] as List)
              .whereType<Map>()
              .map((m) => m['city'])
              .whereType<String>()
              .toList();
        }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stays'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (v) {
              setState(() => _sort = v);
              _reload();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'popular', child: Text('Most reviewed')),
              PopupMenuItem(value: 'price', child: Text('Price: low to high')),
              PopupMenuItem(value: '-price', child: Text('Price: high to low')),
              PopupMenuItem(value: 'rating', child: Text('Top rated')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                  hintText: 'Hotel name or area',
                  prefixIcon: Icon(Icons.search_rounded)),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), () {
                  _q = v.trim();
                  _reload();
                });
              },
            ),
          ),
          if (_cities.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ChoiceChip(
                    label: const Text('All cities'),
                    selected: _city == null,
                    onSelected: (_) {
                      setState(() => _city = null);
                      _reload();
                    },
                  ),
                  for (final c in _cities) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(c),
                      selected: _city == c,
                      onSelected: (on) {
                        setState(() => _city = on ? c : null);
                        _reload();
                      },
                    ),
                  ],
                ],
              ),
            ),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _list() {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return ErrorView(message: _error!, onRetry: _reload);
    }
    if (_items.isEmpty) {
      return const EmptyView(
          icon: Icons.hotel_outlined, title: 'No stays found');
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i == _items.length) {
            if (_error != null) {
              return TextButton(
                  onPressed: _more,
                  child: const Text('Could not load more. Retry'));
            }
            return _hasMore
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()))
                : const SizedBox.shrink();
          }
          return _HotelCard(hotel: _items[i]);
        },
      ),
    );
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard({required this.hotel});
  final Hotel hotel;

  @override
  Widget build(BuildContext context) {
    final h = hotel;
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(h.name,
                      style:
                          t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(rupees(h.pricePerNight),
                        style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.primary)),
                    const Text('per night',
                        style: TextStyle(fontSize: 11, color: Brand.muted)),
                  ],
                ),
              ],
            ),
            if (h.location.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(h.location,
                  style: t.bodySmall?.copyWith(color: Brand.muted)),
            ],
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (h.rating != null)
                Pill(
                    '★ ${h.rating!.toStringAsFixed(1)}${h.reviews != null ? ' (${h.reviews})' : ''}'),
              if (h.starRating != null && h.starRating! > 0)
                Pill('${h.starRating}-star'),
              if (h.propertyType != null) Pill(h.propertyType!),
              if (h.roomType != null) Pill(h.roomType!),
            ]),
            if (h.nearestLandmark != null) ...[
              const SizedBox(height: 8),
              Text('Near ${h.nearestLandmark}', style: t.bodySmall),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('View on map'),
                onPressed: () => openDirections(context,
                    lat: h.lat, lng: h.lng, name: '${h.name}, ${h.city ?? ''}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
