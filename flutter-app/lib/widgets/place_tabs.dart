import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../api/api.dart';
import '../api/models.dart';
import '../location.dart';
import '../screens/home.dart' show push;
import '../screens/destinations.dart' show DestinationDetailScreen;
import '../theme.dart';
import '../util.dart';
import 'common.dart';
import 'dashboard_cards.dart';
import 'dashboard_widgets.dart';
import 'detail.dart';
import 'media.dart';

/// Distance and time by road from the traveller to a place.
class RouteInfo {
  RouteInfo(
      {required this.km,
      required this.minutes,
      required this.fromYou,
      required this.road});
  final double km;
  final int minutes;

  /// False when location is off and the distance is measured from Bengaluru.
  final bool fromYou;

  /// False when the routing service was unreachable and this is a straight-line estimate.
  final bool road;
}

Future<RouteInfo?> fetchRoute(Destination p) async {
  final lat = p.lat, lng = p.lng;
  if (lat == null || lng == null) return null;
  final from = await HomeLocation.get();
  final straight = distanceKm(from.lat, from.lng, lat, lng);
  try {
    final r = await http
        .get(Uri.parse(
            'https://router.project-osrm.org/route/v1/driving/${from.lng},${from.lat};$lng,$lat?overview=false'))
        .timeout(const Duration(seconds: 10));
    final route = (jsonDecode(r.body) as Map)['routes'] is List &&
            ((jsonDecode(r.body) as Map)['routes'] as List).isNotEmpty
        ? ((jsonDecode(r.body) as Map)['routes'] as List).first as Map
        : null;
    if (route != null) {
      return RouteInfo(
        km: (route['distance'] as num) / 1000,
        minutes: ((route['duration'] as num) / 60).round(),
        fromYou: from.real,
        road: true,
      );
    }
  } catch (_) {
    // Fall back to an estimate below.
  }
  final km = straight * 1.3;
  return RouteInfo(
      km: km, minutes: (km / 45 * 60).round(), fromYou: from.real, road: false);
}

enum _Tab { budget, eat, nearby, reviews, vlogs }

/// The website's place page tabs: Budget, Food & Shopping, Places nearby,
/// Reviews and Vlogs, plus the route from you.
class PlaceTabs extends StatefulWidget {
  const PlaceTabs(
      {super.key,
      required this.place,
      required this.nearby,
      required this.reviews});
  final Destination place;
  final List<Destination> nearby;

  /// The reviews section (it needs the page's reload), built by the page.
  final Widget reviews;

  @override
  State<PlaceTabs> createState() => _PlaceTabsState();
}

class _PlaceTabsState extends State<PlaceTabs> {
  _Tab _tab = _Tab.budget;
  RouteInfo? _route;
  bool _routeLoading = true;

  @override
  void initState() {
    super.initState();
    fetchRoute(widget.place).then((r) {
      if (mounted) {
        setState(() {
          _route = r;
          _routeLoading = false;
        });
      }
    });
  }

  static const _labels = <_Tab, (String, IconData)>{
    _Tab.budget: ('Budget', Icons.account_balance_wallet_outlined),
    _Tab.eat: ('Food & Shopping', Icons.restaurant_rounded),
    _Tab.nearby: ('Places nearby', Icons.place_outlined),
    _Tab.reviews: ('Reviews', Icons.star_outline_rounded),
    _Tab.vlogs: ('Vlogs', Icons.movie_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = widget.place;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final t in _Tab.values) ...[
              ChoiceChip(
                avatar: Icon(_labels[t]!.$2, size: 17),
                label: Text(_labels[t]!.$1),
                selected: _tab == t,
                showCheckmark: false,
                onSelected: (_) => setState(() => _tab = t),
              ),
              const SizedBox(width: 8),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: switch (_tab) {
              _Tab.budget =>
                BudgetPanel(place: p, route: _route, loading: _routeLoading),
              _Tab.eat => FoodShopPanel(place: p),
              _Tab.nearby => NearbyPlacesPanel(place: p, nearby: widget.nearby),
              _Tab.reviews => widget.reviews,
              _Tab.vlogs => VlogsPanel(place: p),
            },
          ),
        ),
        if (p.lat != null && p.lng != null) ...[
          const SizedBox(height: 16),
          RouteCard(place: p, route: _route, loading: _routeLoading),
        ],
        const SizedBox(height: 4),
        Divider(color: c.line, height: 28),
      ]),
    );
  }
}

// ───────────────────────────── Budget ─────────────────────────────

class _Vehicle {
  const _Vehicle(this.label, this.emoji, this.perKm);
  final String label, emoji;
  final double perKm;
}

// The website's rates (src/lib/budget.ts), per km, fuel and minor wear.
const _vehicles = <_Vehicle>[
  _Vehicle('Bike', '🏍️', 2.5),
  _Vehicle('Hatchback', '🚗', 7),
  _Vehicle('Sedan', '🚘', 9),
  _Vehicle('SUV', '🚙', 12),
  _Vehicle('Taxi', '🚕', 18),
];

/// The live budget: pick a vehicle, party size and food allowance.
class BudgetPanel extends StatefulWidget {
  const BudgetPanel(
      {super.key,
      required this.place,
      required this.route,
      required this.loading});
  final Destination place;
  final RouteInfo? route;
  final bool loading;

  @override
  State<BudgetPanel> createState() => _BudgetPanelState();
}

class _BudgetPanelState extends State<BudgetPanel> {
  int _vehicle = 1; // Hatchback, like the website
  int _people = 1;
  int _food = 350;
  int _ticket = 0;
  late final _foodText = TextEditingController(text: '350');

  @override
  void dispose() {
    _foodText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = widget.place;
    final accent = Theme.of(context).colorScheme.primary;
    final options = p.ticketOptions;
    final entry = options.isNotEmpty
        ? options[_ticket.clamp(0, options.length - 1)].price
        : (p.entryFees ?? 0);
    final km = widget.route?.km;
    final roundTrip = km == null ? null : km * 2;
    final fuel = roundTrip == null
        ? null
        : (roundTrip * _vehicles[_vehicle].perKm).round();
    final entryTotal = entry * _people;
    final foodTotal = _food * _people;
    const parking = 50;
    final misc = 100 * _people;
    final total = (fuel ?? 0) + entryTotal + foodTotal + parking + misc;
    final perPerson = (total / (_people < 1 ? 1 : _people)).round();

    Widget row(String label, String value, {bool bold = false, Color? tone}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Expanded(
                child: Text(label,
                    style: TextStyle(
                        color: bold ? c.ink : c.soft,
                        fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: tone ?? c.ink,
                    fontSize: bold ? 18 : 14)),
          ]),
        );

    return DashCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.bolt_rounded, size: 18, color: accent),
          const SizedBox(width: 6),
          Text('Live trip budget',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: c.ink)),
        ]),
        const SizedBox(height: 4),
        Text(
            'A day out from ${widget.route?.fromYou == true ? 'where you are' : 'Bengaluru'}, updated as you change anything.',
            style: TextStyle(fontSize: 12.5, color: c.muted)),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _vehicles.length; i++)
            ChoiceChip(
              label: Text('${_vehicles[i].emoji} ${_vehicles[i].label}'),
              selected: _vehicle == i,
              showCheckmark: false,
              onSelected: (_) => setState(() => _vehicle = i),
            ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(4)),
              child: Row(children: [
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        _people > 1 ? () => setState(() => _people--) : null,
                    icon: const Icon(Icons.remove_rounded, size: 18)),
                Expanded(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$_people',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('People',
                      style: TextStyle(fontSize: 10.5, color: c.muted)),
                ])),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        _people < 20 ? () => setState(() => _people++) : null,
                    icon: const Icon(Icons.add_rounded, size: 18)),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _foodText,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Food / person', prefixText: '₹ ', isDense: true),
              onChanged: (v) => setState(() =>
                  _food = int.tryParse(v.replaceAll(RegExp(r'\D'), '')) ?? 0),
            ),
          ),
        ]),
        if (options.length > 1) ...[
          const SizedBox(height: 12),
          Text('Ticket',
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: c.soft)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < options.length; i++)
              ChoiceChip(
                label:
                    Text('${options[i].label} · ${rupees(options[i].price)}'),
                selected: _ticket == i,
                showCheckmark: false,
                onSelected: (_) => setState(() => _ticket = i),
              ),
          ]),
        ],
        const SizedBox(height: 10),
        Divider(color: c.line),
        if (widget.loading && widget.route == null)
          row('Fuel', 'Working out the route…')
        else if (fuel == null)
          row('Fuel', 'Location unknown')
        else
          row('Fuel (${roundTrip!.round()} km round trip${widget.route!.road ? '' : ', estimate'})',
              rupees(fuel)),
        row('Entry × $_people', rupees(entryTotal)),
        row('Food', rupees(foodTotal)),
        row('Parking', rupees(parking)),
        row('Misc × $_people', rupees(misc)),
        Divider(color: c.line),
        row('Total', rupees(total), bold: true, tone: accent),
        row('Per person', rupees(perPerson)),
      ]),
    );
  }
}

// ───────────────────────────── Food & shopping ─────────────────────────────

class _Poi {
  _Poi(this.key, this.name, this.category, this.lat, this.lng, this.km,
      {this.imageUrl, this.note});
  final String key, name, category;
  final double lat, lng, km;
  final String? imageUrl, note;
}

const _foodKinds = ['restaurant', 'cafe', 'fast_food'];
const _shopKinds = ['mall', 'marketplace', 'market'];

/// Food and shopping around the place: Saafera's own list, topped up from live
/// map data (the same sources as the website).
class FoodShopPanel extends StatefulWidget {
  const FoodShopPanel({super.key, required this.place});
  final Destination place;
  @override
  State<FoodShopPanel> createState() => _FoodShopPanelState();
}

class _FoodShopPanelState extends State<FoodShopPanel> {
  bool _shopping = false;
  List<_Poi> _food = [];
  List<_Poi> _shop = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  double _num(Object? v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  List<_Poi> _parse(Object? list, double lat, double lng,
      {bool seeded = false}) {
    if (list is! List) return [];
    return [
      for (final m in list.whereType<Map>())
        if ('${m['name']}'.isNotEmpty)
          _Poi(
            '${m['osmId']}',
            '${m['name']}',
            '${m['category']}',
            _num(m['lat']),
            _num(m['lng']),
            distanceKm(lat, lng, _num(m['lat']), _num(m['lng'])),
            imageUrl: m['imageUrl'] as String?,
            note: [
              if (m['tags'] is Map && (m['tags'] as Map)['cuisine'] != null)
                '${(m['tags'] as Map)['cuisine']}'.replaceAll(';', ', '),
              if (m['tags'] is Map && (m['tags'] as Map)['addrFull'] != null)
                '${(m['tags'] as Map)['addrFull']}',
            ].where((s) => s.isNotEmpty).join(' · '),
          ),
    ];
  }

  List<_Poi> _merge(List<_Poi> base, List<_Poi> extra) {
    final seen = {
      for (final p in base)
        '${p.name.toLowerCase()}@${p.lat.toStringAsFixed(4)},${p.lng.toStringAsFixed(4)}'
    };
    final out = [...base];
    for (final p in extra) {
      final k =
          '${p.name.toLowerCase()}@${p.lat.toStringAsFixed(4)},${p.lng.toStringAsFixed(4)}';
      if (seen.add(k)) out.add(p);
    }
    return out..sort((a, b) => a.km.compareTo(b.km));
  }

  Future<void> _load() async {
    final lat = widget.place.lat, lng = widget.place.lng;
    if (lat == null || lng == null) {
      setState(() {
        _loading = false;
        _error = 'This place has no map position yet.';
      });
      return;
    }
    List<_Poi> seededFood = [], seededShop = [];
    try {
      final r = await Api.instance
          .get('/poi', {'lat': lat, 'lng': lng, 'radiusKm': 5});
      seededFood = _parse(r['food'], lat, lng, seeded: true);
      seededShop = _parse(r['shopping'], lat, lng, seeded: true);
      if (mounted)
        setState(() {
          _food = seededFood;
          _shop = seededShop;
        });
    } catch (_) {
      // The live lookup below can still fill the lists.
    }
    try {
      final r = await Api.instance.get('/api/overpass/places', {
        'lat': lat,
        'lng': lng,
        'radius': 2000,
        'categories': [..._foodKinds, 'mall', 'marketplace'].join(','),
        'limit': 60,
      });
      final live = _parse(r['places'], lat, lng);
      if (mounted) {
        setState(() {
          _food = _merge(seededFood,
              live.where((p) => _foodKinds.contains(p.category)).toList());
          _shop = _merge(seededShop,
              live.where((p) => _shopKinds.contains(p.category)).toList());
        });
      }
    } catch (_) {
      if (mounted && _food.isEmpty && _shop.isEmpty)
        setState(() => _error = 'Couldn’t load these right now.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final list = _shopping ? _shop : _food;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
              value: false,
              icon: const Icon(Icons.restaurant_rounded, size: 18),
              label: Text('Food (${_food.length})')),
          ButtonSegment(
              value: true,
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: Text('Shopping (${_shop.length})')),
        ],
        selected: {_shopping},
        onSelectionChanged: (s) => setState(() => _shopping = s.first),
      ),
      const SizedBox(height: 12),
      if (_loading && list.isEmpty)
        const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()))
      else if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(_error ?? 'Nothing found within 2 km.',
              textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
        )
      else
        for (final p in list.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ListCard(
              title: p.name,
              subtitle:
                  p.note?.isNotEmpty == true ? p.note! : titleCase(p.category),
              imageUrl: p.imageUrl,
              meta: [kmLabelShort(p.km), titleCase(p.category)],
              trailing: const Icon(Icons.directions_outlined),
              onTap: () =>
                  openDirections(context, lat: p.lat, lng: p.lng, name: p.name),
            ),
          ),
    ]);
  }
}

String kmLabelShort(double km) => km < 1
    ? '${(km * 1000).round()} m'
    : '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';

// ───────────────────────────── Nearby places ─────────────────────────────

class NearbyPlacesPanel extends StatelessWidget {
  const NearbyPlacesPanel(
      {super.key, required this.place, required this.nearby});
  final Destination place;
  final List<Destination> nearby;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (nearby.isEmpty) {
      return Padding(
          padding: const EdgeInsets.all(20),
          child: Text('No other places nearby yet.',
              textAlign: TextAlign.center, style: TextStyle(color: c.muted)));
    }
    final rows = [
      for (final n in nearby)
        (
          n,
          place.lat != null &&
                  place.lng != null &&
                  n.lat != null &&
                  n.lng != null
              ? distanceKm(place.lat!, place.lng!, n.lat!, n.lng!)
              : null
        ),
    ]..sort((a, b) => (a.$2 ?? 1e9).compareTo(b.$2 ?? 1e9));
    return Column(children: [
      for (final (n, km) in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ListCard(
            title: n.name,
            subtitle:
                n.shortDescription.isNotEmpty ? n.shortDescription : n.location,
            imageUrl: n.imageUrl,
            meta: [
              if (km != null) '${kmLabelShort(km)} away',
              titleCase(n.category),
              n.location
            ].where((s) => s.isNotEmpty).toList(),
            onTap: () => push(
                context, DestinationDetailScreen(slug: n.slug, title: n.name)),
          ),
        ),
    ]);
  }
}

// ───────────────────────────── Vlogs ─────────────────────────────

/// Real searches for this exact place, honest about where the videos come from.
class VlogsPanel extends StatelessWidget {
  const VlogsPanel({super.key, required this.place});
  final Destination place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final where = p.district ?? p.state;
    final items = [
      (
        'Watch on YouTube',
        'Travel vlogs and walkthroughs',
        'https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent('${p.name} $where travel vlog')}'
      ),
      (
        'Watch Shorts',
        'Quick clips of this place',
        'https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent('${p.name} shorts')}&sp=EgIYAQ%3D%3D'
      ),
    ];
    return Column(children: [
      for (final (label, sub, url) in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ListCard(
            leading: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: const Color(0x1FE11D48),
                  borderRadius: BorderRadius.circular(4)),
              child: const Icon(Icons.play_circle_outline_rounded,
                  color: Color(0xFFE11D48), size: 28),
            ),
            title: label,
            subtitle: sub,
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => openUrl(context, url),
          ),
        ),
    ]);
  }
}

// ───────────────────────────── Route from you ─────────────────────────────

class RouteCard extends StatelessWidget {
  const RouteCard(
      {super.key,
      required this.place,
      required this.route,
      required this.loading});
  final Destination place;
  final RouteInfo? route;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final accent = Theme.of(context).colorScheme.primary;
    Widget cell(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: c.cream,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(4)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label.toUpperCase(),
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .5,
                      color: c.muted)),
              const SizedBox(height: 2),
              Text(value,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: c.ink)),
            ]),
          ),
        );
    final r = route;
    return DashCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.navigation_rounded, size: 18, color: accent),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  'Route from ${r?.fromYou == false ? 'Bengaluru' : 'you'}',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.ink))),
          TextButton.icon(
            onPressed: () => openDirections(context,
                lat: place.lat,
                lng: place.lng,
                name: '${place.name}, ${place.state}'),
            icon: const Icon(Icons.open_in_new_rounded, size: 14),
            label: const Text('Directions'),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          cell(
              r?.road == false ? 'By road (est.)' : 'By road',
              loading && r == null
                  ? '…'
                  : (r == null ? '—' : kmLabelShort(r.km))),
          const SizedBox(width: 8),
          cell(
              'Drive time',
              loading && r == null
                  ? '…'
                  : (r == null ? '—' : duration(r.minutes))),
        ]),
        if (r != null && !r.fromYou) ...[
          const SizedBox(height: 8),
          Text('Turn on location to measure from where you are.',
              style: TextStyle(fontSize: 11.5, color: c.muted)),
        ],
      ]),
    );
  }
}

// Re-exported so the page can show the same photo viewer for gallery taps.
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({super.key, required this.urls, this.index = 0});
  final List<String> urls;
  final int index;
  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final _page = PageController(initialPage: widget.index);
  late int _i = widget.index;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text('${_i + 1} / ${widget.urls.length}',
              style: const TextStyle(color: Colors.white, fontSize: 16)),
        ),
        body: PageView.builder(
          controller: _page,
          itemCount: widget.urls.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child:
                  Center(child: AnyImage(widget.urls[i], fit: BoxFit.contain))),
        ),
      );
}

/// A small helper so a section title reads the same as the rest of the page.
Widget placeSectionTitle(String t) =>
    DetailSection(title: t, child: const SizedBox.shrink());
