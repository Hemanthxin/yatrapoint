import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../config.dart';
import '../location.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'home.dart' show push;
import 'login.dart';
import 'social.dart';
import 'car_booking.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
num _n(Object? v) => v is num ? v : 0;

const _vehicles = <(String, String, IconData)>[
  ('bike', 'Bike', Icons.two_wheeler_rounded),
  ('small_car', 'Hatchback', Icons.directions_car_rounded),
  ('sedan', 'Sedan', Icons.directions_car_filled_rounded),
  ('suv', 'SUV', Icons.airport_shuttle_rounded),
  ('cab', 'Taxi', Icons.local_taxi_rounded),
];

// ───────────────────────────── My group trips ─────────────────────────────

class GroupTripsScreen extends StatefulWidget {
  const GroupTripsScreen({super.key});
  @override
  State<GroupTripsScreen> createState() => _GroupTripsScreenState();
}

class _GroupTripsScreenState extends State<GroupTripsScreen> {
  Key _key = UniqueKey();

  Future<void> _join() async {
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController();
        return AlertDialog(
          title: const Text('Join a group trip'),
          content: TextField(
            controller: c,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'Invite code'),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: const Text('Join')),
          ],
        );
      },
    );
    if (code == null || code.isEmpty || !mounted) return;
    try {
      final r = _map(
          await Api.instance.rpc('groupTrips.joinGroupTripByCode', [code]));
      if (!mounted) return;
      setState(() => _key = UniqueKey());
      push(context, GroupTripHubScreen(code: '${r['joinCode'] ?? code}'));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group trips')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: _join,
                    icon: const Icon(Icons.key_rounded),
                    label: const Text('Join with code'))),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () async {
                  if (!await requireSignIn(context,
                      reason: 'Sign in to plan a trip with friends.')) {
                    return;
                  }
                  if (!context.mounted) return;
                  final code = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                          builder: (_) => const NewGroupTripScreen()));
                  if (code != null && context.mounted) {
                    setState(() => _key = UniqueKey());
                    push(context, GroupTripHubScreen(code: code));
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('New trip'),
              ),
            ),
          ]),
        ),
      ),
      body: AsyncView<List<Map<String, dynamic>>>(
        key: _key,
        load: () async => _maps(await Api.instance.rpc('q.myGroupTrips')),
        builder: (context, trips, reload) => trips.isEmpty
            ? const EmptyView(
                icon: Icons.groups_2_outlined,
                title: 'Plan a trip together',
                message:
                    'Invite friends, suggest places, vote, then Saafera builds the itinerary for the whole group.',
              )
            : RefreshIndicator(
                onRefresh: reload,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: trips.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = trips[i];
                    return ListCard(
                      leading: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)]),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.groups_2_rounded,
                            color: Colors.white, size: 30),
                      ),
                      title: '${t['name']}',
                      subtitle: '${t['destinationLabel']}',
                      meta: [
                        '${t['memberCount'] ?? 1} members',
                        '${t['days']} days',
                        if (t['startDate'] != null) '${t['startDate']}',
                        t['status'] == 'finalized'
                            ? 'Itinerary ready'
                            : 'Planning',
                      ],
                      onTap: () async {
                        await push(context,
                            GroupTripHubScreen(code: '${t['joinCode']}'));
                        reload();
                      },
                    );
                  },
                ),
              ),
      ),
    );
  }
}

// ───────────────────────────── New trip ─────────────────────────────

class NewGroupTripScreen extends StatefulWidget {
  const NewGroupTripScreen({super.key});
  @override
  State<NewGroupTripScreen> createState() => _NewGroupTripScreenState();
}

class _NewGroupTripScreenState extends State<NewGroupTripScreen> {
  final _name = TextEditingController();
  final _start = TextEditingController();
  final _budget = TextEditingController(text: '20000');
  (double, double)? _coords;
  List<String> _states = [];
  List<String> _districts = [];
  String _state = '';
  String _district = '';
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now().add(const Duration(days: 2));
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _travellers = 4;
  String _vehicle = 'suv';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Api.instance.rpc('areas.listStatesAction').then((r) {
      if (mounted && r is List) {
        setState(() => _states = r.whereType<String>().toList());
      }
    }).ignore();
  }

  @override
  void dispose() {
    _name.dispose();
    _start.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickState(String s) async {
    setState(() {
      _state = s;
      _district = '';
      _districts = [];
    });
    if (s.isEmpty) return;
    try {
      final r = await Api.instance.rpc('groupTrips.listDistrictsForState', [s]);
      if (mounted && r is List) {
        setState(() => _districts = r.whereType<String>().toList());
      }
    } catch (_) {}
  }

  Future<void> _here() async {
    try {
      final p = await currentPosition();
      _coords = (p.latitude, p.longitude);
      final name = await Api.instance
          .rpc('geo.reverseGeocode', [p.latitude, p.longitude]);
      if (mounted) {
        setState(() => _start.text =
            name is String && name.isNotEmpty ? name : 'My location');
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String _hm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _create() async {
    if (_name.text.trim().length < 2) {
      return toast(context, 'Give the trip a name.');
    }
    if (_start.text.trim().length < 2) {
      return toast(context, 'Where does the group start from?');
    }
    final budget =
        int.tryParse(_budget.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (budget < 500) return toast(context, 'Budget must be at least ₹500.');
    setState(() => _busy = true);
    try {
      if (_coords == null) {
        final hits =
            await Api.instance.rpc('geo.searchLocation', [_start.text.trim()]);
        if (hits is List && hits.isNotEmpty) {
          final h = _map(hits.first);
          final lat = (h['lat'] as num?)?.toDouble();
          final lng =
              (h['lng'] as num?)?.toDouble() ?? (h['lon'] as num?)?.toDouble();
          if (lat != null && lng != null) _coords = (lat, lng);
        }
      }
      final days = _to.difference(_from).inDays + 1;
      final r = _map(await Api.instance.rpc('groupTrips.createGroupTrip', [
        {
          'name': _name.text.trim(),
          'startLabel': _start.text.trim(),
          if (_coords != null) 'startLatitude': _coords!.$1,
          if (_coords != null) 'startLongitude': _coords!.$2,
          'destinationState': _state,
          if (_district.isNotEmpty) 'destinationDistrict': _district,
          'destinationLabel': _district.isNotEmpty
              ? '$_district, $_state'
              : (_state.isNotEmpty ? _state : 'To be decided'),
          'startDate': _iso(_from),
          'endDate': _iso(_to),
          if (_startTime != null) 'startTime': _hm(_startTime!),
          if (_endTime != null) 'endTime': _hm(_endTime!),
          'days': days.clamp(1, 30),
          'travellers': _travellers,
          'totalBudget': budget,
          'vehicle': _vehicle,
        }
      ]));
      if (mounted) Navigator.of(context).pop(r['joinCode'] as String?);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = _to.difference(_from).inDays + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('New group trip')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
              onPressed: _busy ? null : _create,
              child: const Text('Create trip and get invite code')),
        ),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
                hintText: 'Trip name, e.g. Coorg with college friends')),
        const SizedBox(height: 12),
        TextField(
          controller: _start,
          onChanged: (_) => _coords = null,
          decoration: InputDecoration(
            hintText: 'Starting from',
            prefixIcon: const Icon(Icons.trip_origin_rounded),
            suffixIcon: IconButton(
                tooltip: 'Use my location',
                icon: const Icon(Icons.my_location_rounded),
                onPressed: _here),
          ),
        ),
        const SizedBox(height: 18),
        Text('Where to (optional)',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _state.isEmpty ? null : _state,
          isExpanded: true,
          decoration: const InputDecoration(hintText: 'State: decide together'),
          items: [
            const DropdownMenuItem(value: '', child: Text('Decide together')),
            for (final s in _states) DropdownMenuItem(value: s, child: Text(s)),
          ],
          onChanged: (v) => _pickState(v ?? ''),
        ),
        if (_districts.isNotEmpty) ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _district.isEmpty ? null : _district,
            isExpanded: true,
            decoration: const InputDecoration(hintText: 'District (optional)'),
            items: [
              const DropdownMenuItem(
                  value: '', child: Text('Anywhere in the state')),
              for (final d in _districts)
                DropdownMenuItem(value: d, child: Text(d)),
            ],
            onChanged: (v) => setState(() => _district = v ?? ''),
          ),
        ],
        const SizedBox(height: 18),
        Text('When', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.date_range_rounded),
              title: Text('${_iso(_from)}  →  ${_iso(_to)}'),
              subtitle: Text('$days ${days == 1 ? 'day' : 'days'}'),
              onTap: () async {
                final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                  initialDateRange: DateTimeRange(start: _from, end: _to),
                );
                if (r != null) {
                  setState(() {
                    _from = r.start;
                    _to = r.end.difference(r.start).inDays > 29
                        ? r.start.add(const Duration(days: 29))
                        : r.end;
                  });
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: Text(_startTime == null
                  ? 'Daily start time (optional)'
                  : 'Starts ${_startTime!.format(context)}'),
              onTap: () async {
                final t = await showTimePicker(
                    context: context,
                    initialTime:
                        _startTime ?? const TimeOfDay(hour: 8, minute: 0));
                if (t != null) setState(() => _startTime = t);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.nights_stay_outlined),
              title: Text(_endTime == null
                  ? 'Daily end time (optional)'
                  : 'Ends ${_endTime!.format(context)}'),
              onTap: () async {
                final t = await showTimePicker(
                    context: context,
                    initialTime:
                        _endTime ?? const TimeOfDay(hour: 19, minute: 0));
                if (t != null) setState(() => _endTime = t);
              },
            ),
          ]),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
              child: Text('Travellers',
                  style: Theme.of(context).textTheme.titleMedium)),
          IconButton.outlined(
              onPressed:
                  _travellers > 1 ? () => setState(() => _travellers--) : null,
              icon: const Icon(Icons.remove)),
          SizedBox(
              width: 40,
              child: Text('$_travellers',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800))),
          IconButton.outlined(
              onPressed:
                  _travellers < 30 ? () => setState(() => _travellers++) : null,
              icon: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _budget,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              prefixText: '₹ ', hintText: 'Total budget for the group'),
        ),
        const SizedBox(height: 18),
        Text('Vehicle', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (id, label, icon) in _vehicles)
            ChoiceChip(
                avatar: Icon(icon, size: 18),
                label: Text(label),
                selected: _vehicle == id,
                onSelected: (_) => setState(() => _vehicle = id)),
        ]),
      ]),
    );
  }
}

// ───────────────────────────── Trip hub ─────────────────────────────

class GroupTripHubScreen extends StatefulWidget {
  const GroupTripHubScreen({super.key, required this.code});
  final String code;
  @override
  State<GroupTripHubScreen> createState() => _GroupTripHubScreenState();
}

class _GroupTripHubScreenState extends State<GroupTripHubScreen> {
  Key _key = UniqueKey();
  void _refresh() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) {
    return AsyncView<Map<String, dynamic>>(
      key: _key,
      title: 'Group trip',
      load: () async =>
          _map(await Api.instance.rpc('q.groupTrip', [widget.code])),
      builder: (context, data, reload) {
        if (data['member'] != true) {
          return _JoinScreen(trip: _map(data['trip']), onJoined: _refresh);
        }
        final trip = _map(data['trip']);
        final isAdmin = data['role'] == 'admin';
        final tabs = <(String, IconData, Widget)>[
          (
            'Members',
            Icons.people_alt_outlined,
            _MembersTab(data: data, isAdmin: isAdmin, onChange: _refresh)
          ),
          (
            'Add places',
            Icons.add_location_alt_outlined,
            _AddPlacesTab(data: data, onChange: _refresh)
          ),
          (
            'Vote',
            Icons.how_to_vote_outlined,
            _VoteTab(data: data, decide: false, onChange: _refresh)
          ),
          if (isAdmin)
            (
              'Decide',
              Icons.fact_check_outlined,
              _VoteTab(data: data, decide: true, onChange: _refresh)
            ),
          (
            'Itinerary',
            Icons.map_outlined,
            _ItineraryTab(data: data, isAdmin: isAdmin, onChange: _refresh)
          ),
        ];
        return DefaultTabController(
          length: tabs.length,
          child: Scaffold(
            appBar: AppBar(
              title: Text('${trip['name']}'),
              actions: [
                IconButton(
                  tooltip: 'Invite',
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  onPressed: () => _invite(trip),
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  for (final (label, icon, _) in tabs)
                    Tab(icon: Icon(icon, size: 20), text: label)
                ],
              ),
            ),
            body: TabBarView(children: [for (final (_, __, w) in tabs) w]),
          ),
        );
      },
    );
  }
}

void _invite(Map<String, dynamic> trip) {
  shareText(
      'Join my Saafera group trip "${trip['name']}"!\nInvite code: ${trip['joinCode']}\n$kSiteUrl/join/${trip['joinCode']}');
}

class _JoinScreen extends StatefulWidget {
  const _JoinScreen({required this.trip, required this.onJoined});
  final Map<String, dynamic> trip;
  final VoidCallback onJoined;
  @override
  State<_JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<_JoinScreen> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Group trip')),
        body: EmptyView(
          icon: Icons.groups_2_rounded,
          title: '${widget.trip['name']}',
          message:
              '${widget.trip['memberCount']} travellers are planning this trip. Join to suggest places and vote.',
          action: FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await Api.instance.rpc('groupTrips.joinGroupTripByCode',
                          [widget.trip['joinCode']]);
                      widget.onJoined();
                    } catch (e) {
                      if (context.mounted) toast(context, '$e');
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: const Text('Join this trip'),
          ),
        ),
      );
}

class _MembersTab extends StatelessWidget {
  const _MembersTab(
      {required this.data, required this.isAdmin, required this.onChange});
  final Map<String, dynamic> data;
  final bool isAdmin;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final trip = _map(data['trip']);
    final members = _maps(data['members']);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${trip['destinationLabel']}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Pill('From ${trip['startLabel']}',
                  icon: Icons.trip_origin_rounded),
              if (trip['startDate'] != null)
                Pill('${trip['startDate']} → ${trip['endDate'] ?? ''}',
                    icon: Icons.date_range_rounded),
              Pill('${trip['days']} days'),
              Pill('${trip['travellers']} travellers'),
              Pill('Budget ${rupees(_n(trip['totalBudget']).round())}'),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: ListTile(
          leading: const Icon(Icons.key_rounded),
          title: Text('Invite code: ${trip['joinCode']}',
              style: const TextStyle(
                  fontWeight: FontWeight.w800, letterSpacing: 1)),
          subtitle: const Text('Share it so friends can join'),
          trailing: FilledButton.tonal(
              onPressed: () => _invite(trip), child: const Text('Invite')),
        ),
      ),
      const SizedBox(height: 14),
      Text('${members.length} members',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6),
      for (final m in members)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: UserAvatar(
              image: m['image'] as String?, name: m['name'] as String?),
          title: Text('${m['name'] ?? 'Traveller'}'),
          trailing: m['role'] == 'admin'
              ? const Pill('Organiser', icon: Icons.star_rounded)
              : null,
          onTap: () =>
              push(context, PublicProfileScreen(userId: '${m['userId']}')),
        ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
        icon:
            Icon(isAdmin ? Icons.delete_outline_rounded : Icons.logout_rounded),
        label: Text(isAdmin ? 'Delete trip' : 'Leave trip'),
        onPressed: () async {
          final yes = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(isAdmin
                  ? 'Delete this trip for everyone?'
                  : 'Leave this trip?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(isAdmin ? 'Delete' : 'Leave')),
              ],
            ),
          );
          if (yes != true || !context.mounted) return;
          try {
            await Api.instance.rpc(
                isAdmin
                    ? 'groupTrips.deleteGroupTrip'
                    : 'groupTrips.leaveGroupTrip',
                [trip['id']]);
            if (context.mounted) Navigator.of(context).pop();
          } catch (e) {
            if (context.mounted) toast(context, '$e');
          }
        },
      ),
    ]);
  }
}

class _AddPlacesTab extends StatefulWidget {
  const _AddPlacesTab({required this.data, required this.onChange});
  final Map<String, dynamic> data;
  final VoidCallback onChange;
  @override
  State<_AddPlacesTab> createState() => _AddPlacesTabState();
}

class _AddPlacesTabState extends State<_AddPlacesTab> {
  Timer? _debounce;
  List<Map<String, dynamic>>? _hits;
  final Set<String> _adding = {};

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) return setState(() => _hits = null);
    try {
      final r = await Api.instance
          .rpc('groupTrips.searchPlacesForGroupTrip', [q.trim()]);
      if (mounted) setState(() => _hits = _maps(r));
    } catch (_) {}
  }

  Future<void> _add(String placeId) async {
    setState(() => _adding.add(placeId));
    try {
      await Api.instance.rpc('groupTrips.suggestPlace',
          [_map(widget.data['trip'])['id'], placeId]);
      if (mounted) toast(context, 'Suggested to the group');
      widget.onChange();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _adding.remove(placeId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggested = _maps(widget.data['suggestions'])
        .map((s) => _map(s['place'])['id'])
        .toSet();
    final popular = _maps(widget.data['popularPlaces']);
    final list = _hits ?? popular;
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(
        decoration: const InputDecoration(
            hintText: 'Search any place to suggest',
            prefixIcon: Icon(Icons.search_rounded)),
        onChanged: (v) {
          _debounce?.cancel();
          _debounce =
              Timer(const Duration(milliseconds: 350), () => _search(v));
        },
      ),
      const SizedBox(height: 12),
      Text(_hits == null ? 'Popular here' : 'Results',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final p in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ListCard(
            title: '${p['name']}',
            subtitle: '${p['shortDescription'] ?? ''}',
            imageUrl: p['imageUrl'] as String?,
            meta: [
              titleCase('${p['category'] ?? ''}'),
              if (p['district'] != null) '${p['district']}',
            ],
            trailing: suggested.contains(p['id'])
                ? Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.check_circle_rounded,
                        color: Theme.of(context).colorScheme.primary))
                : IconButton.filledTonal(
                    tooltip: 'Suggest',
                    onPressed: _adding.contains(p['id'])
                        ? null
                        : () => _add('${p['id']}'),
                    icon: const Icon(Icons.add_rounded),
                  ),
            onTap: () {},
          ),
        ),
    ]);
  }
}

class _VoteTab extends StatelessWidget {
  const _VoteTab(
      {required this.data, required this.decide, required this.onChange});
  final Map<String, dynamic> data;
  final bool decide;
  final VoidCallback onChange;

  Future<void> _call(
      BuildContext context, String fn, List<Object?> args) async {
    try {
      await Api.instance.rpc(fn, args);
      onChange();
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _maps(data['suggestions']);
    if (items.isEmpty) {
      return const EmptyView(
          icon: Icons.how_to_vote_outlined,
          title: 'No places suggested yet',
          message: 'Add places first, then everyone votes.');
    }
    final confirmed = items.where((s) => s['status'] == 'confirmed').length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (decide)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
              'As the organiser, confirm the places to include. $confirmed confirmed so far.',
              style: const TextStyle(color: Brand.muted)),
        ),
      for (final s in items) ...[
        Card(
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListTile(
              leading: AnyImage(_map(s['place'])['imageUrl'] as String?,
                  width: 56, height: 56, radius: 10),
              title: Text('${_map(s['place'])['name']}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle:
                  Text('Suggested by ${s['suggestedByName'] ?? 'a member'}'),
              trailing: switch (s['status']) {
                'confirmed' =>
                  const Pill('Confirmed', icon: Icons.check_rounded),
                'rejected' => const Pill('Rejected'),
                _ => null,
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: decide
                  ? Row(children: [
                      Text(
                          '🔥 ${_map(s['votes'])['mustVisit']}   👍 ${_map(s['votes'])['interested']}   👎 ${_map(s['votes'])['notInterested']}'),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Reject',
                        onPressed: () => _call(
                            context,
                            'groupTrips.decideSuggestion',
                            [s['id'], 'rejected']),
                        icon: const Icon(Icons.close_rounded),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Confirm',
                        onPressed: () => _call(
                            context,
                            'groupTrips.decideSuggestion',
                            [s['id'], 'confirmed']),
                        icon: const Icon(Icons.check_rounded),
                      ),
                    ])
                  : Wrap(spacing: 8, children: [
                      for (final (value, label) in const [
                        ('mustVisit', '🔥 Must visit'),
                        ('interested', '👍 Interested'),
                        ('notInterested', '👎 Skip')
                      ])
                        ChoiceChip(
                          label:
                              Text('$label  ${_map(s['votes'])[value] ?? 0}'),
                          selected: s['myVote'] == value,
                          onSelected: (_) => _call(context,
                              'groupTrips.voteOnSuggestion', [s['id'], value]),
                        ),
                    ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

class _ItineraryTab extends StatefulWidget {
  const _ItineraryTab(
      {required this.data, required this.isAdmin, required this.onChange});
  final Map<String, dynamic> data;
  final bool isAdmin;
  final VoidCallback onChange;
  @override
  State<_ItineraryTab> createState() => _ItineraryTabState();
}

class _ItineraryTabState extends State<_ItineraryTab> {
  bool _busy = false;

  Future<void> _generate() async {
    setState(() => _busy = true);
    try {
      await Api.instance.rpc(
          'groupTrips.generateItinerary', [_map(widget.data['trip'])['id']]);
      widget.onChange();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.data['itinerary'] == null
        ? null
        : _map(widget.data['itinerary']);
    final trip = _map(widget.data['trip']);
    final generate = widget.isAdmin
        ? FilledButton.icon(
            onPressed: _busy ? null : _generate,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(
                it == null ? 'Generate itinerary' : 'Regenerate itinerary'),
          )
        : null;
    if (it == null) {
      return EmptyView(
        icon: Icons.map_outlined,
        title: 'No itinerary yet',
        message: widget.isAdmin
            ? 'Confirm places in Decide, then generate the day-by-day plan.'
            : 'The organiser will generate it once places are confirmed.',
        action: generate,
      );
    }
    final cost = _map(it['cost']);
    final days = _maps(it['days']);
    final start =
        '${trip['startLatitude'] ?? ''},${trip['startLongitude'] ?? ''}';
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (trip['status'] == 'finalized') ...[
        BookCarButton(
          passengers: (_n(trip['travellers']).round()).clamp(1, 7),
          startDate: trip['startDate'] as String?,
          source: CarSource(
              kind: 'group',
              ref: '${trip['id']}',
              title: '${trip['name'] ?? 'Group trip'}'),
        ),
        const SizedBox(height: 14),
      ],
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF4C1D95), Color(0xFF7C3AED)]),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('GROUP TOTAL',
              style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700)),
          Text(rupees(_n(cost['total']).round()),
              style: const TextStyle(
                  color: Colors.white,
                  fontFamily: Brand.serif,
                  fontSize: 32,
                  fontWeight: FontWeight.w700)),
          Text(
              '${rupees(_n(cost['perPersonCost']).round())} per person · ${_n(it['totalDistanceKm']).round()} km',
              style: const TextStyle(color: Color(0xE6FFFFFF))),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Pill('Fuel ${rupees(_n(cost['fuelTotal']).round())}',
            icon: Icons.local_gas_station_rounded),
        Pill('Tickets ${rupees(_n(cost['entryFeesTotal']).round())}',
            icon: Icons.confirmation_number_outlined),
        Pill('Food ${rupees(_n(cost['foodTotal']).round())}',
            icon: Icons.restaurant_rounded),
      ]),
      for (final d in days) ...[
        const SizedBox(height: 18),
        Row(children: [
          Text('Day ${d['day']}',
              style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          TextButton.icon(
            icon: const Icon(Icons.navigation_rounded, size: 18),
            label: const Text('Route'),
            onPressed: () {
              final pts = _maps(d['stops'])
                  .map((s) => '${s['lat']},${s['lng']}')
                  .toList();
              if (pts.isEmpty) return;
              final hasStart = trip['startLatitude'] != null;
              openUrl(
                context,
                Uri.https('www.google.com', '/maps/dir/', {
                  'api': '1',
                  if (hasStart) 'origin': start,
                  'destination': pts.last,
                  if (pts.length > 1)
                    'waypoints': pts.sublist(0, pts.length - 1).join('|'),
                }).toString(),
              );
            },
          ),
        ]),
        for (final s in _maps(d['stops']))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: AnyImage(s['imageUrl'] as String?,
                width: 52, height: 52, radius: 10),
            title: Text('${s['name']}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
                '${_n(s['arrivalKmFromPrev']).round()} km · ${duration(_n(s['arrivalMinutesFromPrev']).round())} · ${duration(_n(s['idealMinutes']).round())} there'),
            trailing: Text(rupees(_n(s['entryFeePerPerson']).round())),
          ),
      ],
      if (generate != null) ...[const SizedBox(height: 20), generate],
    ]);
  }
}
