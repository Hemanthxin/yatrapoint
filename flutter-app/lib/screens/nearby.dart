import 'package:flutter/material.dart';

import '../api/api.dart';
import '../location.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'bangalore.dart';
import 'day_trips.dart';
import 'destinations.dart';
import 'home.dart' show push;

// Live nearby places, like the website's dashboard "Nearby" widget: Saafera's
// own places within 30 km (/api/nearby-places) plus live OpenStreetMap spots
// within 6 km (/api/overpass/places), nearest first.

const _osmCategories =
    'restaurant,cafe,temple,church,mosque,park,garden,museum,viewpoint,lake,monument,fort,tourist_attraction,marketplace,mall,nightlife';

/// Filter chips: label and the words that match a place's kind/category.
const _filters = <(String, String, List<String>)>[
  ('All', '✨', []),
  (
    'Temples',
    '🛕',
    ['temple', 'spiritual', 'church', 'mosque', 'pilgrimage', 'worship']
  ),
  ('Food', '🍽️', ['restaurant', 'cafe', 'food', 'eat', 'fast_food']),
  ('Parks', '🌳', ['park', 'garden', 'lake', 'nature', 'viewpoint']),
  (
    'Heritage',
    '🏯',
    ['heritage', 'monument', 'fort', 'museum', 'palace', 'tourist_attraction']
  ),
  ('Shopping', '🛍️', ['mall', 'market', 'marketplace', 'shopping']),
  ('Nightlife', '🍻', ['nightlife', 'pub', 'bar']),
];

class NearPlace {
  NearPlace({
    required this.key,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
    required this.km,
    this.slug,
    this.source,
    this.imageUrl,
    this.area,
    this.rating,
    this.live = false,
  });
  final String key, name, category;
  final double lat, lng, km;
  final String? slug, source, imageUrl, area;
  final double? rating;
  final bool live;

  bool matches(List<String> words) {
    if (words.isEmpty) return true;
    final c = category.toLowerCase();
    return words.any(c.contains);
  }
}

/// Loads places around [lat],[lng]. Live map spots are a bonus: if that
/// service is down, Saafera's own places still show.
Future<List<NearPlace>> loadNearby(double lat, double lng) async {
  final results = await Future.wait([
    // The app's own lookup: photo links instead of megabytes of inline photos.
    Api.instance
        .get('/nearby', {'lat': lat, 'lng': lng, 'radiusKm': 30, 'limit': 40}),
    Api.instance.get('/api/overpass/places', {
      'lat': lat,
      'lng': lng,
      'radius': 6000,
      'categories': _osmCategories,
      'limit': 60
    }).catchError((Object _) => <String, dynamic>{}),
  ]);
  num n(Object? v) => v is num ? v : num.tryParse('$v') ?? 0;
  final out = <NearPlace>[];
  final seen = <String>{};
  for (final p
      in (results[0]['places'] as List? ?? const []).whereType<Map>()) {
    final name = '${p['name']}';
    seen.add(name.toLowerCase());
    out.add(NearPlace(
      key: 'c-${p['id']}',
      name: name,
      category: '${p['kind'] ?? p['category'] ?? ''}',
      lat: n(p['latitude']).toDouble(),
      lng: n(p['longitude']).toDouble(),
      km: n(p['distanceKm']).toDouble(),
      slug: p['slug'] as String?,
      source: p['source'] as String?,
      imageUrl: p['imageUrl'] as String?,
      area: p['area'] as String?,
      rating: (p['googleRating'] as num?)?.toDouble(),
    ));
  }
  for (final p
      in (results[1]['places'] as List? ?? const []).whereType<Map>()) {
    final name = '${p['name']}';
    if (name.isEmpty || seen.contains(name.toLowerCase())) continue;
    final plat = n(p['lat']).toDouble(), plng = n(p['lng']).toDouble();
    out.add(NearPlace(
      key: 'o-${p['osmId']}',
      name: name,
      category: '${p['category'] ?? ''}',
      lat: plat,
      lng: plng,
      km: distanceKm(lat, lng, plat, plng),
      imageUrl: p['imageUrl'] as String?,
      area:
          (p['tags'] is Map ? (p['tags'] as Map)['addrFull'] : null) as String?,
      live: true,
    ));
  }
  out.sort((a, b) => a.km.compareTo(b.km));
  return out;
}

void openNearPlace(BuildContext context, NearPlace p) {
  final slug = p.slug;
  if (!p.live && slug != null) {
    switch (p.source) {
      case 'destination':
        push(context, DestinationDetailScreen(slug: slug, title: p.name));
        return;
      case 'nearby':
        push(context, DayTripDetailScreen(slug: slug, title: p.name));
        return;
      case 'city':
        push(context, CityPlaceDetailScreen(slug: slug, title: p.name));
        return;
    }
  }
  openDirections(context, lat: p.lat, lng: p.lng, name: p.name);
}

String kmLabel(double km) => km < 1
    ? '${(km * 1000).round()} m'
    : '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';

class LiveNearbyScreen extends StatefulWidget {
  const LiveNearbyScreen({super.key});
  @override
  State<LiveNearbyScreen> createState() => _LiveNearbyScreenState();
}

class _LiveNearbyScreenState extends State<LiveNearbyScreen> {
  List<NearPlace>? _places;
  String? _error;
  String? _where;
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final p = await currentPosition();
      final places = await loadNearby(p.latitude, p.longitude);
      String? where;
      try {
        final w = await Api.instance
            .rpc('geo.reverseGeocode', [p.latitude, p.longitude]);
        if (w is String && w.isNotEmpty) where = w;
      } catch (_) {}
      if (mounted) {
        setState(() {
          _places = places;
          _where = where;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final places = _places;
    final words = _filters[_filter].$3;
    final shown =
        places?.where((p) => p.matches(words)).toList() ?? const <NearPlace>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Live nearby'), actions: [
        IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.my_location_rounded),
            onPressed: () {
              setState(() => _places = null);
              _load();
            }),
      ]),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : places == null
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text('Finding places around you…'),
                  ]),
                )
              : Column(children: [
                  if (_where != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      child: Row(children: [
                        Icon(Icons.near_me_rounded,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text('Near $_where',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Brand.muted))),
                      ]),
                    ),
                  SizedBox(
                    height: 46,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          ChoiceChip(
                            avatar: Text(_filters[i].$2),
                            label: Text(_filters[i].$1),
                            selected: _filter == i,
                            onSelected: (_) => setState(() => _filter = i),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: shown.isEmpty
                        ? const EmptyView(
                            icon: Icons.location_searching_rounded,
                            title: 'Nothing found nearby',
                            message: 'Try another category.')
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: shown.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) => NearTile(place: shown[i]),
                            ),
                          ),
                  ),
                ]),
    );
  }
}

class NearTile extends StatelessWidget {
  const NearTile({super.key, required this.place});
  final NearPlace place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openNearPlace(context, p),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            p.imageUrl != null
                ? AnyImage(p.imageUrl, width: 76, height: 76, radius: 12)
                : Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                        color:
                            Theme.of(context).colorScheme.primary.withAlpha(26),
                        borderRadius: BorderRadius.circular(3)),
                    child: Icon(Icons.place_rounded,
                        color: Theme.of(context).colorScheme.primary, size: 30),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15)),
                    if (p.area != null && p.area!.isNotEmpty)
                      Text(p.area!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Brand.muted, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Pill(kmLabel(p.km), icon: Icons.near_me_rounded),
                      if (p.category.isNotEmpty) Pill(titleCase(p.category)),
                      if (p.rating != null)
                        Pill('★ ${p.rating!.toStringAsFixed(1)}'),
                      if (p.live)
                        const Pill('Live map', icon: Icons.public_rounded),
                    ]),
                  ]),
            ),
            IconButton(
              tooltip: 'Directions',
              icon: const Icon(Icons.directions_outlined),
              onPressed: () =>
                  openDirections(context, lat: p.lat, lng: p.lng, name: p.name),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Home-screen strip: the closest places right now, with "See all".
class NearbyStrip extends StatefulWidget {
  const NearbyStrip({super.key});
  @override
  State<NearbyStrip> createState() => _NearbyStripState();
}

class _NearbyStripState extends State<NearbyStrip> {
  List<NearPlace>? _places;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await currentPosition();
      final places = await loadNearby(p.latitude, p.longitude);
      if (mounted) setState(() => _places = places.take(12).toList());
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final places = _places;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader('Live nearby',
          subtitle: 'Places around you right now',
          onSeeAll: () => push(context, const LiveNearbyScreen())),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.location_off_outlined),
              title: const Text('Turn on location to see places near you'),
              trailing: TextButton(
                onPressed: () {
                  setState(() => _error = null);
                  _load();
                },
                child: const Text('Retry'),
              ),
            ),
          ),
        )
      else if (places == null)
        const SizedBox(
            height: 120, child: Center(child: CircularProgressIndicator()))
      else if (places.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('No places found near you yet.'))
      else
        Rail(height: 200, children: [
          for (final p in places)
            RailCard(
              width: 170,
              title: p.name,
              subtitle:
                  '${kmLabel(p.km)} away${p.category.isNotEmpty ? ' · ${titleCase(p.category)}' : ''}',
              imageUrl: p.imageUrl,
              badge: p.live ? 'Live' : null,
              onTap: () => openNearPlace(context, p),
            ),
        ]),
    ]);
  }
}
