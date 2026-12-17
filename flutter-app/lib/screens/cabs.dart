import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'home.dart' show push;
import 'login.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
num _n(Object? v) => v is num ? v : 0;

const _types = <(String, String)>[
  ('all', 'All'),
  ('hatchback', 'Hatchback'),
  ('sedan', 'Sedan'),
  ('suv', 'SUV'),
  ('tempo', 'Tempo'),
  ('luxury', 'Luxury')
];

/// Book a car with a verified local driver (the website's /cars).
class CabsScreen extends StatefulWidget {
  const CabsScreen({super.key});
  @override
  State<CabsScreen> createState() => _CabsScreenState();
}

class _CabsScreenState extends State<CabsScreen> {
  String _type = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a car'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.receipt_long_rounded),
            label: const Text('My bookings'),
            onPressed: () async {
              if (await requireSignIn(context,
                      reason: 'Sign in to see your bookings.') &&
                  context.mounted) {
                push(context, const CabBookingsScreen());
              }
            },
          ),
        ],
      ),
      body: AsyncView<List<Map<String, dynamic>>>(
        load: () async =>
            _maps((await Api.instance.get('/api/cars'))['vehicles']),
        builder: (context, all, reload) {
          final cars = _type == 'all'
              ? all
              : all.where((v) => v['type'] == _type).toList();
          return Column(children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [
                  for (final (id, label) in _types) ...[
                    ChoiceChip(
                        label: Text(label),
                        selected: _type == id,
                        onSelected: (_) => setState(() => _type = id)),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: cars.isEmpty
                  ? const EmptyView(
                      icon: Icons.directions_car_outlined,
                      title: 'No cars available right now',
                      message: 'Please check again later.')
                  : RefreshIndicator(
                      onRefresh: reload,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: cars.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _CarCard(car: cars[i]),
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({required this.car});
  final Map<String, dynamic> car;

  @override
  Widget build(BuildContext context) {
    final c = car;
    final rating = (c['avgRating'] as num?)?.toDouble();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 150,
          child: c['photoUrl'] != null
              ? AnyImage('${c['photoUrl']}')
              : Container(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: context.c.heroGradient)),
                  child: const Icon(Icons.directions_car_filled_rounded,
                      color: Colors.white, size: 64),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text('${c['makeModel']}',
                      style: Theme.of(context).textTheme.titleLarge)),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('₹${c['ratePerKm']}/km',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: Theme.of(context).colorScheme.primary)),
                if (_n(c['baseFare']) > 0)
                  Text('+ ${rupees(_n(c['baseFare']).round())} base',
                      style: const TextStyle(fontSize: 11, color: Brand.muted)),
              ]),
            ]),
            const SizedBox(height: 4),
            Text('${c['driverName']} · ${c['city']}',
                style: const TextStyle(color: Brand.muted)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Pill(titleCase('${c['type']}')),
              Pill('${c['seats']} seats', icon: Icons.event_seat_outlined),
              if (c['ac'] == true)
                const Pill('AC', icon: Icons.ac_unit_rounded),
              if (c['colour'] != null) Pill('${c['colour']}'),
              if (rating != null)
                Pill('★ ${rating.toStringAsFixed(1)} (${c['ratingCount']})'),
              if (_n(c['trips']) > 0) Pill('${c['trips']} trips'),
            ]),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                if (!await requireSignIn(context,
                    reason: 'Sign in to book a car.')) {
                  return;
                }
                if (context.mounted) push(context, BookCarScreen(car: c));
              },
              child: const Text('Book this car'),
            ),
          ]),
        ),
      ]),
    );
  }
}

class BookCarScreen extends StatefulWidget {
  const BookCarScreen({super.key, required this.car});
  final Map<String, dynamic> car;
  @override
  State<BookCarScreen> createState() => _BookCarScreenState();
}

class _BookCarScreenState extends State<BookCarScreen> {
  final _pickup = TextEditingController();
  final _drop = TextEditingController();
  final _note = TextEditingController();
  DateTime _when = DateTime.now().add(const Duration(hours: 1));
  int _pax = 1;
  Map<String, dynamic>? _quote;
  bool _busy = false;

  @override
  void dispose() {
    _pickup.dispose();
    _drop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final r = await Api.instance.post('/api/cars/quote', {
        'vehicleId': widget.car['id'],
        'pickupText': _pickup.text.trim(),
        'dropText': _drop.text.trim()
      });
      if (mounted) setState(() => _quote = _map(r['quote']));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _book() async {
    final q = _quote;
    setState(() => _busy = true);
    try {
      await Api.instance.post('/api/cars/book', {
        'vehicleId': widget.car['id'],
        'pickupText': _pickup.text.trim(),
        'dropText': _drop.text.trim(),
        'pickupPlace': q?['pickup'],
        'dropPlace': q?['drop'],
        'pickupAt': _when.toUtc().toIso8601String(),
        'passengers': _pax,
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      });
      if (!mounted) return;
      toast(context, 'Request sent to ${widget.car['driverName']}');
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const CabBookingsScreen()));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _quote;
    final c = widget.car;
    final l = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Book ${c['makeModel']}')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _busy ? null : (q == null ? _check : _book),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white))
                : Text(q == null
                    ? 'Check price'
                    : 'Send booking request · ${rupees(_n(q['fare']).round())}'),
          ),
        ),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _pickup,
          onChanged: (_) => setState(() => _quote = null),
          decoration: const InputDecoration(
              hintText: 'Pickup location',
              prefixIcon: Icon(Icons.trip_origin_rounded)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _drop,
          onChanged: (_) => setState(() => _quote = null),
          decoration: const InputDecoration(
              hintText: 'Where are you going?',
              prefixIcon: Icon(Icons.place_rounded)),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text(
                  '${l.formatMediumDate(_when)}, ${l.formatTimeOfDay(TimeOfDay.fromDateTime(_when))}'),
              subtitle: const Text('Pickup time'),
              onTap: () async {
                final d = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 60)),
                    initialDate: _when);
                if (d == null || !context.mounted) return;
                final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(_when));
                if (t == null) return;
                setState(() =>
                    _when = DateTime(d.year, d.month, d.day, t.hour, t.minute));
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.group_rounded),
              title: const Text('Passengers'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    onPressed: _pax > 1 ? () => setState(() => _pax--) : null,
                    icon: const Icon(Icons.remove_circle_outline)),
                Text('$_pax',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
                IconButton(
                    onPressed: _pax < _n(c['seats'])
                        ? () => setState(() => _pax++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        TextField(
            controller: _note,
            maxLength: 300,
            decoration: const InputDecoration(
                hintText: 'Note for the driver (optional)')),
        if (q != null) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('We understood',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    InfoTile(
                        icon: Icons.trip_origin_rounded,
                        label: 'Pickup',
                        value: '${_map(q['pickup'])['label']}'),
                    InfoTile(
                        icon: Icons.place_rounded,
                        label: 'Drop',
                        value: '${_map(q['drop'])['label']}'),
                    InfoTile(
                        icon: Icons.route_rounded,
                        label: 'Distance',
                        value: '${_n(q['distanceKm']).round()} km'),
                    InfoTile(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Estimated fare',
                        value: rupees(_n(q['fare']).round())),
                    const SizedBox(height: 6),
                    const Text(
                        'If a place looks wrong, edit it above and check again.',
                        style: TextStyle(color: Brand.muted, fontSize: 12.5)),
                  ]),
            ),
          ),
        ],
      ]),
    );
  }
}

class CabBookingsScreen extends StatefulWidget {
  const CabBookingsScreen({super.key});
  @override
  State<CabBookingsScreen> createState() => _CabBookingsScreenState();
}

class _CabBookingsScreenState extends State<CabBookingsScreen> {
  Key _key = UniqueKey();
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Bookings change as the driver responds; refresh like the website does.
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _key = UniqueKey());
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _post(String id, Map<String, Object?> body) async {
    try {
      await Api.instance.post('/api/cars/bookings/$id', body);
      if (mounted) setState(() => _key = UniqueKey());
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  static const _labels = {
    'requested': ('Waiting for driver', Colors.orange),
    'accepted': ('Confirmed', Brand.green),
    'arrived': ('Driver has arrived', Brand.green),
    'started': ('On the way', Colors.blue),
    'completed': ('Completed', Colors.grey),
    'declined': ('Declined', Colors.redAccent),
    'cancelled': ('Cancelled', Colors.grey),
    'expired': ('No reply, request lapsed', Colors.grey),
  };

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My car bookings')),
      body: AsyncView<List<Map<String, dynamic>>>(
        key: _key,
        load: () async =>
            _maps((await Api.instance.get('/api/cars/bookings'))['bookings']),
        builder: (context, rows, reload) => rows.isEmpty
            ? const EmptyView(
                icon: Icons.receipt_long_outlined, title: 'No bookings yet')
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final b = rows[i];
                  final status = '${b['status']}';
                  final (label, color) =
                      _labels[status] ?? (titleCase(status), Colors.grey);
                  final when = DateTime.tryParse('${b['pickupAt']}')?.toLocal();
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(
                                      '${b['makeModel']} · ${b['plate']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800))),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: color.withAlpha(30),
                                    borderRadius: BorderRadius.circular(20)),
                                child: Text(label,
                                    style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            Text('${b['pickupText']}  →  ${b['dropText']}'),
                            const SizedBox(height: 4),
                            Text(
                              '${when == null ? '' : '${l.formatMediumDate(when)}, ${l.formatTimeOfDay(TimeOfDay.fromDateTime(when))} · '}'
                              '${b['passengers']} passengers · ${rupees(_n(b['fare']).round())}',
                              style: const TextStyle(
                                  color: Brand.muted, fontSize: 13),
                            ),
                            if (status == 'accepted' ||
                                status == 'arrived') ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withAlpha(24),
                                    borderRadius: BorderRadius.circular(14)),
                                child: Column(children: [
                                  Text('${b['otp']}',
                                      style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 8)),
                                  Text(
                                      status == 'arrived'
                                          ? 'Your driver is waiting. Tell them this code.'
                                          : 'Give this code to the driver when you board.',
                                      textAlign: TextAlign.center),
                                ]),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.call_rounded),
                                label: Text('Call ${b['driverName']}'),
                                onPressed: () =>
                                    openUrl(context, 'tel:${b['driverPhone']}'),
                              ),
                            ],
                            if (status == 'completed') ...[
                              const SizedBox(height: 10),
                              b['rating'] != null
                                  ? Text(
                                      'You rated this trip ${'★' * _n(b['rating']).toInt()}',
                                      style:
                                          const TextStyle(color: Brand.amber))
                                  : Row(children: [
                                      const Text('Rate this trip: '),
                                      for (var s = 1; s <= 5; s++)
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => _post('${b['id']}',
                                              {'action': 'rate', 'rating': s}),
                                          icon: const Icon(
                                              Icons.star_outline_rounded,
                                              color: Brand.amber),
                                        ),
                                    ]),
                            ],
                            if (status == 'requested' || status == 'accepted')
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                      foregroundColor: Colors.redAccent),
                                  onPressed: () async {
                                    final yes = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title:
                                            const Text('Cancel this booking?'),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('Keep')),
                                          FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child:
                                                  const Text('Cancel booking')),
                                        ],
                                      ),
                                    );
                                    if (yes == true) {
                                      _post('${b['id']}', {'action': 'cancel'});
                                    }
                                  },
                                  child: const Text('Cancel booking'),
                                ),
                              ),
                          ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
