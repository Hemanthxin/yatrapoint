import 'package:flutter/material.dart';

import '../api/api.dart';
import '../config.dart';
import '../location.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'assistant.dart';
import 'login.dart';
import 'group_trips.dart';
import 'live_trip.dart';
import 'long_trips.dart';
import 'home.dart' show push;
import '../widgets/trip_story.dart';
import 'car_booking.dart';

// ─────────────────────────── Plan chooser ───────────────────────────

/// The sheet behind the dock's centre "Plan" button (the website's "Plan a trip").
void showPlanChooser(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) {
      void go(Widget screen) {
        Navigator.of(sheet).pop();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Plan a trip',
                  style: Theme.of(sheet).textTheme.headlineSmall),
              const SizedBox(height: 14),
              _ChooserOption(
                icon: Icons.account_balance_wallet_rounded,
                colors: context.c.accentGradient,
                title: 'Automatic Plan Generator',
                subtitle:
                    'Saafera builds the whole trip for you. Set a budget and go.',
                onTap: () => go(const PlannerScreen()),
              ),
              const SizedBox(height: 10),
              _ChooserOption(
                icon: Icons.groups_2_rounded,
                colors: const [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
                title: 'Manual Group Trip Planner',
                subtitle:
                    'Invite friends, suggest places, vote, then generate the trip together.',
                onTap: () async {
                  Navigator.of(sheet).pop();
                  if (await requireSignIn(context,
                          reason: 'Sign in to plan a trip with friends.') &&
                      context.mounted) {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const GroupTripsScreen()));
                  }
                },
              ),
              const SizedBox(height: 10),
              _ChooserOption(
                icon: Icons.route_rounded,
                colors: const [Color(0xFFEC4899), Color(0xFFDB2777)],
                title: 'Ready-made road trips',
                subtitle:
                    'Day-by-day itineraries from Bangalore across South India.',
                onTap: () => go(const LongTripStatesScreen()),
              ),
              const SizedBox(height: 10),
              _ChooserOption(
                icon: Icons.auto_awesome_rounded,
                colors: const [Color(0xFFF59E0B), Color(0xFFEA580C)],
                title: 'Ask Pip to plan',
                subtitle:
                    'Chat with the Saafera assistant about places, seasons and budgets.',
                onTap: () => go(const AssistantScreen()),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.auto_awesome,
                    size: 13, color: Theme.of(sheet).colorScheme.outline),
                const SizedBox(width: 6),
                Text('You can switch between them any time.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(sheet).colorScheme.outline)),
              ]),
            ],
          ),
        ),
      );
    },
  );
}

class _ChooserOption extends StatelessWidget {
  const _ChooserOption({
    required this.icon,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final List<Color> colors;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: colors.first.withAlpha(80),
                      blurRadius: 12,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12.5, color: context.c.muted, height: 1.4)),
                  ]),
            ),
            Icon(Icons.chevron_right_rounded, color: context.c.muted),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────── Planner form ───────────────────────────

class _Group {
  const _Group(this.label, this.emoji, this.osm);
  final String label;
  final String emoji;
  final List<String> osm;
}

// Same groups as the website's planner (src/lib/catalog/place-groups.ts).
const _groups = <_Group>[
  _Group('Temples', '🛕', ['temple']),
  _Group('Heritage', '🏯', ['monument', 'fort', 'tourist_attraction']),
  _Group('Viewpoints', '🌄', ['viewpoint']),
  _Group('Lakes', '💧', ['lake']),
  _Group('Parks', '🌳', ['park', 'garden']),
  _Group('Museums', '🏛️', ['museum']),
  _Group('Amusement', '🎢', ['amusement', 'zoo']),
  _Group('Markets', '🧺', ['marketplace']),
  _Group('Malls', '🛍️', ['mall']),
  _Group('Restaurants', '🍽️', ['restaurant']),
  _Group('Cafés', '☕', ['cafe']),
  _Group('Nightlife', '🍻', ['nightlife']),
  _Group('Cinema', '🎬', ['cinema', 'theatre']),
  _Group('Mosques', '🕌', ['mosque']),
  _Group('Churches', '⛪', ['church']),
  _Group('Gurudwaras', '🛐', ['gurudwara']),
];

// Distance bands, as on the website: 0 = within 25 km, 25 = 25–50 km, …
const _bands = <(int, String)>[
  (0, 'Within 25 km'),
  (25, '25–50 km'),
  (50, '50–100 km'),
  (100, '100–200 km'),
  (200, '200 km+')
];
const _budgets = <int>[1500, 3000, 5000, 10000, 20000];
const _bengaluru = (12.9716, 77.5946);

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  int _budget = 3000;
  final _budgetText = TextEditingController(text: '3000');
  int _days = 1;
  int _people = 2;
  bool _car = true;
  int _band = 25;
  String _direction = 'any';
  int _stops = 5;
  bool _food = true;
  final Set<int> _picked = {0, 1, 2, 3};
  bool _busy = false;
  String _status = '';

  @override
  void dispose() {
    _budgetText.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_picked.isEmpty) {
      return toast(context, 'Pick at least one kind of place.');
    }
    if (_budget < 100) {
      return toast(context, 'Enter a budget of at least ₹100.');
    }
    if (!await requireSignIn(context,
        reason: 'Sign in to generate a trip plan.')) {
      return;
    }
    if (!mounted) return;

    setState(() {
      _busy = true;
      _status = 'Finding where you are…';
    });
    var start = _bengaluru;
    var usedLocation = true;
    try {
      final p = await currentPosition();
      start = (p.latitude, p.longitude);
    } catch (_) {
      usedLocation = false;
    }
    if (!mounted) return;
    setState(() => _status = 'Building your plan…');

    final reachKm = _band == 0 ? 25 : (_band >= 200 ? 500 : _band * 2);
    final hoursPerDay = _days > 1 && _band > 0 ? 15 : 9;
    final body = {
      'start': {'lat': start.$1, 'lng': start.$2},
      'totalBudget': _budget,
      'hours': (_days * hoursPerDay).clamp(6, 120),
      'people': _people,
      'vehicle': _car ? 'small_car' : 'bike',
      'mode': _car ? 'car' : 'bike',
      'categories': {for (final i in _picked) ..._groups[i].osm}.toList(),
      'includeFood': _food,
      'maxStops': _stops,
      'days': _days,
      'searchRadiusKm': reachKm,
      'minDistanceKm': _band,
      'direction': _direction,
    };
    try {
      final r = await Api.instance.post('/api/multi-stop/plan', body);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PlanResultScreen(
          plan: r,
          request: body,
          note: usedLocation
              ? null
              : 'Location was off, so this plan starts from Bengaluru.',
        ),
      ));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Plan a trip')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _busy ? null : _generate,
            child: _busy
                ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.2, color: Colors.white)),
                    const SizedBox(width: 12),
                    Text(_status),
                  ])
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        Icon(Icons.auto_awesome_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Generate my plan'),
                      ]),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
              'Tell us the basics. Saafera picks the places, orders the route and adds up the cost.',
              style: t.bodyMedium?.copyWith(color: Brand.muted)),
          _Section(
            title: 'Total budget',
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: _budgetText,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                    fontFamily: Brand.serif,
                    fontSize: 26,
                    fontWeight: FontWeight.w700),
                decoration:
                    const InputDecoration(prefixText: '₹ ', hintText: '3000'),
                onChanged: (v) => setState(() => _budget =
                    int.tryParse(v.replaceAll(RegExp(r'\D'), '')) ?? 0),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final b in _budgets)
                  ChoiceChip(
                    label: Text(rupees(b)),
                    selected: _budget == b,
                    onSelected: (_) => setState(() {
                      _budget = b;
                      _budgetText.text = '$b';
                    }),
                  ),
              ]),
            ]),
          ),
          _Section(
            title: 'Trip',
            child: Card(
              child: Column(children: [
                _Stepper(
                    label: 'Days',
                    icon: Icons.calendar_month_rounded,
                    value: _days,
                    min: 1,
                    max: 7,
                    onChanged: (v) => setState(() => _days = v)),
                const Divider(height: 1),
                _Stepper(
                    label: 'Travellers',
                    icon: Icons.group_rounded,
                    value: _people,
                    min: 1,
                    max: 12,
                    onChanged: (v) => setState(() => _people = v)),
                const Divider(height: 1),
                _Stepper(
                    label: 'Places to visit',
                    icon: Icons.place_rounded,
                    value: _stops,
                    min: 2,
                    max: 12,
                    onChanged: (v) => setState(() => _stops = v)),
              ]),
            ),
          ),
          _Section(
            title: 'Getting around',
            child: Row(children: [
              Expanded(
                  child: _BigToggle(
                      icon: Icons.directions_car_rounded,
                      label: 'Car',
                      active: _car,
                      onTap: () => setState(() => _car = true))),
              const SizedBox(width: 10),
              Expanded(
                  child: _BigToggle(
                      icon: Icons.two_wheeler_rounded,
                      label: 'Bike',
                      active: !_car,
                      onTap: () => setState(() => _car = false))),
            ]),
          ),
          _Section(
            title: 'How far from you',
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (km, label) in _bands)
                ChoiceChip(
                    label: Text(label),
                    selected: _band == km,
                    onSelected: (_) => setState(() => _band = km)),
            ]),
          ),
          _Section(
            title: 'Direction',
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (key, label) in const [
                ('any', 'Any way'),
                ('north', 'North'),
                ('south', 'South'),
                ('east', 'East'),
                ('west', 'West')
              ])
                ChoiceChip(
                    label: Text(label),
                    selected: _direction == key,
                    onSelected: (_) => setState(() => _direction = key)),
            ]),
          ),
          _Section(
            title: 'What do you enjoy?',
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < _groups.length; i++)
                FilterChip(
                  avatar: Text(_groups[i].emoji),
                  label: Text(_groups[i].label),
                  selected: _picked.contains(i),
                  showCheckmark: false,
                  onSelected: (on) =>
                      setState(() => on ? _picked.add(i) : _picked.remove(i)),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _food,
              onChanged: (v) => setState(() => _food = v),
              secondary: const Icon(Icons.restaurant_rounded),
              title: const Text('Include meals in the budget',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.my_location_rounded, size: 14, color: Brand.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text('The trip starts from your current location.',
                  style: t.bodySmall?.copyWith(color: Brand.muted)),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          child,
        ]),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper(
      {required this.label,
      required this.icon,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged});
  final String label;
  final IconData icon;
  final int value, min, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Icon(icon, size: 20, color: green),
        const SizedBox(width: 12),
        Expanded(
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600))),
        IconButton.outlined(
          tooltip: 'Fewer',
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 36,
          child: Text('$value',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        IconButton.outlined(
          tooltip: 'More',
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ]),
    );
  }
}

class _BigToggle extends StatelessWidget {
  const _BigToggle(
      {required this.icon,
      required this.label,
      required this.active,
      required this.onTap});
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color:
              active ? green.withAlpha(26) : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: active
                  ? green
                  : Theme.of(context).dividerTheme.color ?? Brand.sand,
              width: active ? 1.6 : 1),
        ),
        child: Column(children: [
          Icon(icon, color: active ? green : Brand.muted, size: 28),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: active ? green : null)),
        ]),
      ),
    );
  }
}

// ─────────────────────────── Plan result ───────────────────────────

class PlanResultScreen extends StatefulWidget {
  const PlanResultScreen(
      {super.key, required this.plan, required this.request, this.note});
  final Json plan;
  final Json request;
  final String? note;
  @override
  State<PlanResultScreen> createState() => _PlanResultScreenState();
}

class _PlanResultScreenState extends State<PlanResultScreen> {
  late Json _plan = widget.plan;
  final List<Json> _seen = [];
  bool _busy = false;
  bool _story = false;

  @override
  void initState() {
    super.initState();
    // Same as the website: a generated plan shows up in trip history.
    Api.instance.rpc('longTrips.logTripHistory', [
      {
        'kind': 'budget-plan',
        'title':
            'Trip plan: ${_stops.length} places, ${rupees((_totals['cost'] as num? ?? 0).round())}'
      }
    ]).ignore();
  }

  /// Saves the catalogue places of this plan as a trip plan on the profile.
  Future<void> _save() async {
    final ids = _stops
        .map((s) => '${s['id']}')
        .where((id) =>
            id.startsWith('dest:') ||
            id.startsWith('seed:') ||
            id.startsWith('nearby:'))
        .map((id) => id.substring(id.indexOf(':') + 1))
        .toSet()
        .toList();
    if (ids.isEmpty) {
      return toast(context,
          'These places are map spots that can\'t be saved. Try "New places".');
    }
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c =
            TextEditingController(text: 'Trip to ${_stops.first['name']}');
        return AlertDialog(
          title: const Text('Save trip'),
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
          'totalBudget': (widget.request['totalBudget'] as num)
              .round()
              .clamp(500, 10000000),
          'days': widget.request['days'] ?? 1,
          'travellers': widget.request['people'] ?? 1,
          'destinationIds': ids.take(20).toList(),
        }
      ]);
      if (mounted) toast(context, 'Saved to My profile › Trips');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  List<Json> get _stops => (_plan['stops'] as List? ?? const [])
      .whereType<Map>()
      .map((m) => Map<String, dynamic>.from(m))
      .toList();
  Json get _totals =>
      Map<String, dynamic>.from(_plan['totals'] as Map? ?? const {});

  num _n(Object? v) => v is num ? v : 0;

  Future<void> _regenerate() async {
    setState(() => _busy = true);
    for (final s in _stops) {
      _seen.insert(0,
          {'id': s['id'], 'name': s['name'], 'lat': s['lat'], 'lng': s['lng']});
    }
    try {
      final r = await Api.instance.post('/api/multi-stop/plan',
          {...widget.request, 'excludeStops': _seen.take(100).toList()});
      if (mounted) setState(() => _plan = r);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRoute() {
    final start = widget.request['start'] as Map;
    final origin = '${start['lat']},${start['lng']}';
    final pts = _stops.map((s) => '${s['lat']},${s['lng']}').toList();
    if (pts.isEmpty) return;
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': origin,
      'destination': origin,
      'waypoints': pts.take(9).join('|'),
      'travelmode': 'driving',
    });
    openUrl(context, url.toString());
  }

  void _share() {
    final lines = [
      'My Saafera trip plan',
      for (var i = 0; i < _stops.length; i++) '${i + 1}. ${_stops[i]['name']}',
      'Total: ${rupees(_n(_totals['cost']).round())}',
      kSiteUrl,
    ];
    shareText(lines.join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    final stops = _stops;
    final totals = _totals;
    final budget = _n(widget.request['totalBudget']).round();
    final cost = _n(totals['cost']).round();
    final warning = _plan['categoryWarning'] as String?;
    final green = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your plan'),
        actions: [
          IconButton(
              tooltip: 'Save trip',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _save),
          IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: _share)
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _regenerate,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh_rounded),
                label: const Text('New places'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: stops.isEmpty ? null : _openRoute,
                icon: const Icon(Icons.navigation_rounded),
                label: const Text('Start route'),
              ),
            ),
          ]),
        ),
      ),
      body: stops.isEmpty
          ? const EmptyView(
              icon: Icons.travel_explore_rounded,
              title: 'No plan fits these settings',
              message:
                  'Try a bigger budget, a wider distance or more interests.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                // Summary
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: context.c.heroGradient,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: Brand.shadow(1.2),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ESTIMATED TOTAL',
                            style: TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 11,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(rupees(cost),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: Brand.serif,
                                      fontSize: 36,
                                      fontWeight: FontWeight.w700,
                                      height: 1)),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('of ${rupees(budget)}',
                                    style: const TextStyle(
                                        color: Color(0xCCFFFFFF))),
                              ),
                            ]),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: budget == 0
                                ? 0
                                : (cost / budget).clamp(0, 1).toDouble(),
                            minHeight: 8,
                            backgroundColor: const Color(0x33FFFFFF),
                            color: cost > budget ? Brand.amber : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(children: [
                          _Stat('${stops.length}', 'places'),
                          _Stat('${_n(totals['distanceKm']).round()} km',
                              'route'),
                          _Stat(duration(_n(totals['durationMinutes']).round()),
                              'on the road'),
                          _Stat(rupees(_n(totals['perPersonCost']).round()),
                              'per person'),
                        ]),
                      ]),
                ),
                if (widget.note != null || warning != null) ...[
                  const SizedBox(height: 12),
                  _Notice(
                      text: [widget.note, warning]
                          .whereType<String>()
                          .join('\n')),
                ],
                const SizedBox(height: 16),
                // Cost breakdown
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (_n(totals['fuelTotal']) > 0)
                    Pill('Travel ${rupees(_n(totals['fuelTotal']).round())}',
                        icon: Icons.local_gas_station_rounded),
                  if (_n(totals['entryFeesTotal']) > 0)
                    Pill(
                        'Tickets ${rupees(_n(totals['entryFeesTotal']).round())}',
                        icon: Icons.confirmation_number_outlined),
                  if (_n(totals['foodTotal']) > 0)
                    Pill('Food ${rupees(_n(totals['foodTotal']).round())}',
                        icon: Icons.restaurant_rounded),
                  if (_n(totals['stayTotal']) > 0)
                    Pill('Stay ${rupees(_n(totals['stayTotal']).round())}',
                        icon: Icons.hotel_rounded),
                ]),
                const SizedBox(height: 16),
                BookCarButton(
                  passengers: (widget.request['people'] as num? ?? 2).toInt(),
                  source: CarSource(
                    kind: 'planner',
                    title: '${stops.length}-stop trip',
                    summary: ['Start', for (final s in stops) '${s['name']}', 'back'].join(' → '),
                    km: _n(totals['distanceKm']),
                    days: (widget.request['days'] as num? ?? 1).toInt(),
                    hours: (_n(totals['durationMinutes']) +
                            stops.fold<num>(0, (m, s) => m + _n(s['idealMinutes']))) /
                        60,
                  ),
                ),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                            value: false,
                            icon: Icon(Icons.route_rounded),
                            label: Text('Route')),
                        ButtonSegment(
                            value: true,
                            icon: Icon(Icons.auto_stories_rounded),
                            label: Text('Story')),
                      ],
                      selected: {_story},
                      onSelectionChanged: (s) =>
                          setState(() => _story = s.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Live track this trip',
                    icon: const Icon(Icons.radar_rounded),
                    onPressed: () => push(
                      context,
                      LiveTripScreen(
                        title: 'Live trip',
                        stops: [
                          for (final s in stops)
                            LiveStop(
                                name: '${s['name']}',
                                lat: _n(s['lat']).toDouble(),
                                lng: _n(s['lng']).toDouble()),
                        ],
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                if (_story)
                  TripStory(
                    stops: stops,
                    days: (widget.request['days'] as num? ?? 1).toInt(),
                    hours: widget.request['hours'] as num? ?? 9,
                    people: (widget.request['people'] as num? ?? 1).toInt(),
                    totalCost: _n(totals['cost']),
                    totalKm: _n(totals['distanceKm']),
                  )
                else ...[
                  const _RouteEnd(
                      label: 'Start from your location',
                      icon: Icons.trip_origin_rounded),
                  for (var i = 0; i < stops.length; i++)
                    _StopTile(index: i, stop: stops[i], green: green),
                  const _RouteEnd(
                      label: 'Back home', icon: Icons.home_rounded, last: true),
                ],
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14)),
          Text(label,
              style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 11)),
        ]),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final dark = context.c.isDark;
    final fg = dark ? const Color(0xFFFFB27A) : const Color(0xFF9A3412);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1A110A) : const Color(0xFFFFF7ED),
        border: Border.all(
            color: dark ? const Color(0xFF3A2414) : const Color(0xFFFED7AA)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: 18, color: fg),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12.5, color: fg, height: 1.4))),
      ]),
    );
  }
}

class _RouteEnd extends StatelessWidget {
  const _RouteEnd({required this.label, required this.icon, this.last = false});
  final String label;
  final IconData icon;
  final bool last;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 4),
        child: Row(children: [
          SizedBox(width: 36, child: Icon(icon, color: Brand.muted, size: 20)),
          const SizedBox(width: 10),
          Text(label,
              style: const TextStyle(
                  color: Brand.muted, fontWeight: FontWeight.w600)),
        ]),
      );
}

class _StopTile extends StatelessWidget {
  const _StopTile(
      {required this.index, required this.stop, required this.green});
  final int index;
  final Json stop;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final images = (stop['images'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => m['url'])
        .whereType<String>()
        .toList();
    final image = (stop['imageUrl'] as String?) ??
        (images.isNotEmpty ? images.first : null);
    final km = (stop['arrivalKmFromPrev'] as num?)?.round() ?? 0;
    final mins = (stop['arrivalMinutesFromPrev'] as num?)?.round() ?? 0;
    final cost = (stop['stopCost'] as num?)?.round() ?? 0;
    final stay = (stop['idealMinutes'] as num?)?.round() ?? 0;
    final rating = (stop['rating'] as num?)?.toDouble();
    final closed = stop['businessStatus'] == 'CLOSED_TEMPORARILY';
    final lat = (stop['lat'] as num?)?.toDouble();
    final lng = (stop['lng'] as num?)?.toDouble();

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 36,
          child: Column(children: [
            Expanded(child: Container(width: 2, color: green.withAlpha(60))),
            CircleAvatar(
              radius: 15,
              backgroundColor: green,
              child: Text('${index + 1}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13)),
            ),
            Expanded(
                flex: 4,
                child: Container(width: 2, color: green.withAlpha(60))),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => openDirections(context,
                    lat: lat, lng: lng, name: '${stop['name']}'),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (image != null) NetImage(image, height: 130),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text('${stop['name']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5)),
                                ),
                                if (rating != null) RatingBadge(rating: rating),
                              ]),
                              const SizedBox(height: 4),
                              Text(
                                  '${km > 0 ? '$km km · ${duration(mins)} drive · ' : ''}${titleCase('${stop['category']}')}',
                                  style: const TextStyle(
                                      color: Brand.muted, fontSize: 12.5)),
                              const SizedBox(height: 8),
                              Wrap(spacing: 6, runSpacing: 6, children: [
                                if (stay > 0)
                                  Pill('${duration(stay)} here',
                                      icon: Icons.schedule_rounded),
                                Pill(cost > 0 ? rupees(cost) : 'Free',
                                    icon: Icons.currency_rupee_rounded),
                                if (closed)
                                  const Pill('Temporarily closed',
                                      icon: Icons.warning_amber_rounded),
                              ]),
                            ]),
                      ),
                    ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
