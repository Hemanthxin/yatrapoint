import 'package:flutter/material.dart';
import 'car_booking.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../config.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'home.dart' show push;
import 'login.dart';
import 'road_trip_route.dart';

class LongTripStatesScreen extends StatelessWidget {
  const LongTripStatesScreen({super.key});

  static const _art = <String, (IconData, Color)>{
    'Karnataka': (Icons.temple_hindu_rounded, Color(0xFFDC2626)),
    'Tamil Nadu': (Icons.account_balance_rounded, Color(0xFFD97706)),
    'Kerala': (Icons.sailing_rounded, Color(0xFF059669)),
    'Andhra Pradesh': (Icons.terrain_rounded, Color(0xFF2563EB)),
    'Maharashtra': (Icons.fort_rounded, Color(0xFF7C3AED)),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Road trips')),
      body: AsyncView<List<String>>(
        load: () async =>
            stringsOf((await Api.instance.get('/long-trips'))['states']),
        builder: (context, states, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Hand-planned multi-day drives from Bangalore, day by day.',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: Brand.muted)),
            const SizedBox(height: 16),
            for (final s in states) ...[
              Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: 24,
                    backgroundColor:
                        (_art[s]?.$2 ?? Brand.accent).withAlpha(30),
                    child: Icon(_art[s]?.$1 ?? Icons.route_rounded,
                        color: _art[s]?.$2 ?? Brand.accent),
                  ),
                  title: Text(s,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 17)),
                  subtitle: const Text('See itineraries'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => push(context, LongTripListScreen(state: s)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class LongTripListScreen extends StatelessWidget {
  const LongTripListScreen({super.key, required this.state});
  final String state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Road trips: $state')),
      body: AsyncView<List<LongTrip>>(
        load: () async => listOf(
            (await Api.instance.get('/long-trips', {'state': state}))['items'],
            LongTrip.fromJson),
        builder: (context, trips, reload) => trips.isEmpty
            ? const EmptyView(
                icon: Icons.route_outlined, title: 'No trips here yet')
            : RefreshIndicator(
                onRefresh: reload,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: trips.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => LongTripTile(trip: trips[i]),
                ),
              ),
      ),
    );
  }
}

class LongTripTile extends StatelessWidget {
  const LongTripTile({super.key, required this.trip});
  final LongTrip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListCard(
      leading: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
            color: scheme.primary.withAlpha(26),
            borderRadius: BorderRadius.circular(4)),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${trip.days}',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: scheme.primary)),
            Text(trip.days == 1 ? 'day' : 'days',
                style: TextStyle(fontSize: 11, color: scheme.primary)),
          ],
        ),
      ),
      title: trip.title,
      subtitle: trip.summary,
      meta: [
        'From ${trip.baseCity}',
        if (trip.distanceKm != null) '${trip.distanceKm} km',
        if (trip.saved) 'Saved',
      ],
      onTap: () => push(
          context, LongTripDetailScreen(slug: trip.slug, title: trip.title)),
    );
  }
}

class LongTripDetailScreen extends StatefulWidget {
  const LongTripDetailScreen(
      {super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  @override
  State<LongTripDetailScreen> createState() => _LongTripDetailScreenState();
}

class _LongTripDetailScreenState extends State<LongTripDetailScreen> {
  bool? _saved;
  bool _busy = false;
  RoadTripRoute? _route;

  Future<void> _toggle(LongTrip trip) async {
    if (!await requireSignIn(context, reason: 'Sign in to save road trips.')) {
      return;
    }
    setState(() => _busy = true);
    try {
      final r =
          await Api.instance.post('/saved-trips', {'longTripId': trip.id});
      if (!mounted) return;
      setState(() => _saved = r['saved'] == true);
      toast(context, _saved! ? 'Trip saved' : 'Trip removed from saved');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<LongTrip>(
      title: widget.title,
      load: () async {
        final res = await Api.instance
            .get('/long-trips/${Uri.encodeComponent(widget.slug)}');
        final trip = LongTrip.fromJson(res['trip'] as Map<String, dynamic>);
        _route = RoadTripRoute.tryParse(res['route']);
        // Same as the website: opening a road trip adds it to trip history.
        if (Api.instance.token != null) {
          Api.instance.rpc('longTrips.logTripHistory', [
            {'kind': 'long-trip', 'refSlug': trip.slug, 'title': trip.title}
          ]).ignore();
        }
        return trip;
      },
      builder: (context, trip, _) {
        final saved = _saved ?? trip.saved;
        final scheme = Theme.of(context).colorScheme;
        final t = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: Text(trip.state),
            actions: [
              IconButton(
                tooltip: 'Share',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => shareText(
                    '${trip.title} (${trip.days} days)\n$kSiteUrl/budget-planner/long-trips/${Uri.encodeComponent(trip.state)}/${trip.slug}'),
              ),
              IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save trip',
                icon: Icon(saved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded),
                onPressed: _busy ? null : () => _toggle(trip),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(trip.title,
                  style:
                      t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(trip.summary,
                  style: t.bodyLarge?.copyWith(color: Brand.muted)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Pill('${trip.days} days', icon: Icons.calendar_month_rounded),
                Pill('From ${trip.baseCity}', icon: Icons.trip_origin_rounded),
                if (_route?.totalKm != null)
                  Pill('${_route!.totalKm} km round trip',
                      icon: Icons.route_rounded)
                else if (trip.distanceKm != null)
                  Pill('${trip.distanceKm} km', icon: Icons.route_rounded),
                if (_route?.driveMin != null)
                  Pill('${fmtDrive(_route!.driveMin!)} driving',
                      icon: Icons.directions_car_rounded),
              ]),
              if (_route != null)
                RoadTripMapCard(route: _route!, title: trip.title),
              CarPackagesCard(
                  source: CarSource(
                      kind: 'long-trip', ref: trip.slug, title: trip.title)),
              const SizedBox(height: 20),
              for (var i = 0; i < trip.itinerary.length; i++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: scheme.primary,
                            child: Text('${trip.itinerary[i].day}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800)),
                          ),
                          if (i < trip.itinerary.length - 1)
                            Expanded(
                                child: Container(
                                    width: 2,
                                    color: scheme.primary.withAlpha(60))),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 6, bottom: 6),
                                child: Text('Day ${trip.itinerary[i].day}',
                                    style: t.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800)),
                              ),
                              if (_route?.dayInfo(trip.itinerary[i].day)
                                  case final di?
                                  when (di['driveKm'] as num? ?? 0) > 0)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                      '${di['driveKm']} km · ${fmtDrive((di['driveMin'] as num).round())} driving',
                                      style: t.bodySmall?.copyWith(
                                          color: Brand.muted,
                                          fontWeight: FontWeight.w600)),
                                ),
                              for (final (j, item)
                                  in trip.itinerary[i].items.indexed)
                                if (_route?.stopAt(trip.itinerary[i].day, j)
                                    case final st?)
                                  RoadTripStopTile(text: item, stop: st)
                                else
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding:
                                              EdgeInsets.only(top: 7, right: 8),
                                          child: Icon(Icons.circle,
                                              size: 6, color: Brand.muted),
                                        ),
                                        Expanded(
                                            child:
                                                Text(item, style: t.bodyLarge)),
                                      ],
                                    ),
                                  ),
                              if (i == trip.itinerary.length - 1 &&
                                  _route?.returnLeg != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                      'Drive back to ${trip.baseCity} · ${(_route!.returnLeg!['km'] as num).round()} km · ${fmtDrive((_route!.returnLeg!['min'] as num).round())}',
                                      style: t.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w700)),
                                ),
                              if (_route?.dayInfo(trip.itinerary[i].day)
                                  case final di?)
                                for (final n
                                    in (di['navigate'] as List? ?? const [])
                                        .whereType<Map>())
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          openUrl(context, '${n['url']}'),
                                      icon: const Icon(Icons.navigation_rounded,
                                          size: 16),
                                      label: Text('Navigate ${n['label']}'),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
