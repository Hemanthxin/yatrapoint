import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../location.dart';
import '../state/auth.dart';
import '../state/cart.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'home.dart' show push;
import 'login.dart';
import 'live_trip.dart';
import 'planner.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
num _n(Object? v) => v is num ? v : 0;

/// "Add to trip" button used on destination and day-trip pages.
class CartButton extends StatelessWidget {
  const CartButton(
      {super.key,
      required this.id,
      required this.name,
      this.subtitle = '',
      this.kind = 'destination'});
  final String id, name, subtitle, kind;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final added = cart.contains(id);
    return OutlinedButton.icon(
      icon: Icon(
          added ? Icons.check_circle_rounded : Icons.add_shopping_cart_rounded),
      label: Text(added ? 'In trip cart' : 'Add to trip'),
      onPressed: () async {
        final now = await cart.toggle(
            id: id, name: name, subtitle: subtitle, kind: kind);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(now
                ? '$name added to your trip cart'
                : '$name removed from your trip cart'),
            action: now
                ? SnackBarAction(
                    label: 'View cart',
                    onPressed: () => push(context, const TripCartScreen()))
                : null,
          ));
      },
    );
  }
}

class TripCartScreen extends StatefulWidget {
  const TripCartScreen({super.key});
  @override
  State<TripCartScreen> createState() => _TripCartScreenState();
}

class _TripCartScreenState extends State<TripCartScreen> {
  List<Map<String, dynamic>>? _stops;
  (double, double) _origin = (12.9716, 77.5946);
  bool _located = false;
  bool _loading = false;
  String _sig = '';

  @override
  void initState() {
    super.initState();
    currentPosition().then((p) {
      if (mounted) {
        setState(() {
          _origin = (p.latitude, p.longitude);
          _located = true;
        });
      }
    }).catchError((Object _) {});
  }

  Future<void> _resolve(List<Map<String, String>> items) async {
    setState(() => _loading = true);
    try {
      final r = await Api.instance.rpc('tripCart.resolveTripStops', [items]);
      if (mounted) setState(() => _stops = _maps(r));
    } catch (e) {
      if (mounted) {
        setState(() => _stops = []);
        toast(context, '$e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Nearest-first route from the traveller, same as the website.
  List<Map<String, dynamic>> _ordered() {
    final all = _stops ?? const [];
    final located = all.where((s) => s['unlocated'] != true).toList();
    final unlocated = all.where((s) => s['unlocated'] == true).toList();
    final route = <Map<String, dynamic>>[];
    var cur = _origin;
    while (located.isNotEmpty) {
      located.sort((a, b) => distanceKm(
              cur.$1, cur.$2, _n(a['lat']).toDouble(), _n(a['lng']).toDouble())
          .compareTo(distanceKm(cur.$1, cur.$2, _n(b['lat']).toDouble(),
              _n(b['lng']).toDouble())));
      final next = located.removeAt(0);
      route.add(next);
      cur = (_n(next['lat']).toDouble(), _n(next['lng']).toDouble());
    }
    return [...route, ...unlocated];
  }

  String _mapsUrl(List<Map<String, dynamic>> stops) {
    final o = '${_origin.$1},${_origin.$2}';
    final pts = stops
        .where((s) => s['unlocated'] != true)
        .map((s) => '${s['lat']},${s['lng']}')
        .toList();
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': o,
      'destination': o,
      'travelmode': 'driving',
      if (pts.isNotEmpty) 'waypoints': pts.take(9).join('|'),
    }).toString();
  }

  Future<void> _saveAsPlan(List<Map<String, dynamic>> stops) async {
    if (!await requireSignIn(context, reason: 'Sign in to save this trip.')) {
      return;
    }
    final ids = stops
        .map((s) => '${s['id']}')
        .where((id) => id.startsWith('dest-') || id.startsWith('nearby-'))
        .map((id) => id.substring(id.indexOf('-') + 1))
        .toList();
    if (ids.isEmpty) {
      if (mounted) {
        toast(context, 'Add a destination or day trip to save a trip plan.');
      }
      return;
    }
    final days = stops
        .fold<int>(0, (a, s) => a + _n(s['recommendedDays']).toInt())
        .clamp(1, 60);
    final budget = stops
        .fold<num>(
            0,
            (a, s) =>
                a +
                _n(s['budgetPerDay']) *
                    (_n(s['recommendedDays']) == 0
                        ? 1
                        : _n(s['recommendedDays'])))
        .round();
    if (!mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController(
            text:
                'My trip: ${stops.first['name']}${stops.length > 1 ? ' + ${stops.length - 1} more' : ''}');
        return AlertDialog(
          title: const Text('Save trip plan'),
          content: TextField(
              controller: c,
              decoration: const InputDecoration(hintText: 'Trip name')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: const Text('Save')),
          ],
        );
      },
    );
    if (name == null || name.isEmpty) return;
    try {
      await Api.instance.rpc('tripPlans.saveTripPlan', [
        {
          'name': name,
          'totalBudget': budget.clamp(500, 10000000),
          'days': days,
          'travellers': 1,
          'destinationIds': ids.take(20).toList()
        },
      ]);
      if (mounted) toast(context, 'Saved to My trips');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final sig = cart.items.map((i) => i['id']).join('|');
    if (sig != _sig) {
      _sig = sig;
      if (cart.items.isEmpty) {
        _stops = [];
      } else {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _resolve(List.of(cart.items)));
      }
    }
    final stops = _ordered();
    final located = stops.where((s) => s['unlocated'] != true).toList();
    var km = 0.0;
    var cur = _origin;
    for (final s in located) {
      km += distanceKm(
          cur.$1, cur.$2, _n(s['lat']).toDouble(), _n(s['lng']).toDouble());
      cur = (_n(s['lat']).toDouble(), _n(s['lng']).toDouble());
    }
    if (located.isNotEmpty) {
      km += distanceKm(cur.$1, cur.$2, _origin.$1, _origin.$2);
    }
    final fees = stops.fold<num>(0, (a, s) => a + _n(s['entryFee']));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip cart'),
        actions: [
          if (located.isNotEmpty)
            IconButton(
              tooltip: 'Live track',
              icon: const Icon(Icons.radar_rounded),
              onPressed: () => push(
                context,
                LiveTripScreen(
                  title: 'Live trip',
                  stops: [
                    for (final s in located)
                      LiveStop(
                          name: '${s['name']}',
                          lat: _n(s['lat']).toDouble(),
                          lng: _n(s['lng']).toDouble())
                  ],
                ),
              ),
            ),
          if (cart.items.isNotEmpty)
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => shareText(
                '🧳 My Saafera trip: ${stops.length} stops\n${[
                  for (var i = 0; i < stops.length; i++)
                    '${i + 1}. ${stops[i]['name']}'
                ].join('\n')}'
                '${located.isNotEmpty ? '\n\nRoute in Google Maps:\n${_mapsUrl(stops)}' : ''}\n\nPlanned with Saafera',
              ),
            ),
          if (cart.items.isNotEmpty)
            IconButton(
                tooltip: 'Clear cart',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () => cart.clear()),
        ],
      ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Save trip'),
                      onPressed:
                          stops.isEmpty ? null : () => _saveAsPlan(stops),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.navigation_rounded),
                      label: const Text('Start route'),
                      onPressed: located.isEmpty
                          ? null
                          : () => openUrl(context, _mapsUrl(stops)),
                    ),
                  ),
                ]),
              ),
            ),
      body: cart.items.isEmpty
          ? EmptyView(
              icon: Icons.luggage_outlined,
              title: 'Your trip cart is empty',
              message:
                  'Tap "Add to trip" on any destination or day trip to collect places, then plan one route through them.',
              action: FilledButton.tonal(
                onPressed: () => push(context, const PlannerScreen()),
                child: const Text('Or let Saafera plan it'),
              ),
            )
          : _loading && _stops == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        Expanded(child: _Fig('${stops.length}', 'stops')),
                        Expanded(child: _Fig('${km.round()} km', 'round trip')),
                        Expanded(
                            child: _Fig(rupees(fees.round()), 'entry fees')),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                      _located
                          ? 'Route starts from your location, nearest stop first.'
                          : 'Turn on location to start the route from where you are.',
                      style:
                          const TextStyle(color: Brand.muted, fontSize: 12.5)),
                  const SizedBox(height: 12),
                  for (var i = 0; i < stops.length; i++)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: stops[i]['unlocated'] == true
                              ? Colors.grey
                              : Theme.of(context).colorScheme.primary,
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800)),
                        ),
                        title: Text('${stops[i]['name']}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          if ('${stops[i]['label'] ?? ''}'.isNotEmpty)
                            '${stops[i]['label']}',
                          if (stops[i]['closed'] == true) 'Permanently closed',
                          if (stops[i]['unlocated'] == true)
                            "Couldn't find it on the map",
                        ].join(' · ')),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => cart.remove('${stops[i]['id']}'),
                        ),
                      ),
                    ),
                  if (!context.read<AuthState>().signedIn)
                    const Text('Sign in to save this trip to your profile.',
                        style: TextStyle(color: Brand.muted)),
                ]),
    );
  }
}

class _Fig extends StatelessWidget {
  const _Fig(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: TextStyle(
                fontFamily: Brand.serif,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary)),
        Text(label, style: const TextStyle(fontSize: 12, color: Brand.muted)),
      ]);
}

// Re-exported for screens that only need the map helper.
Map<String, dynamic> cartMap(Object? v) => _map(v);
