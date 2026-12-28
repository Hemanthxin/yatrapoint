import 'package:flutter/material.dart';
import 'car_booking.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../config.dart';
import '../location.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/detail.dart';
import 'home.dart' show push;
import 'live_trip.dart';
import 'trip_cart.dart';

const _distances = <int>[30, 60, 100, 150];

class DayTripsScreen extends StatefulWidget {
  const DayTripsScreen({super.key});
  @override
  State<DayTripsScreen> createState() => _DayTripsScreenState();
}

class _DayTripsScreenState extends State<DayTripsScreen> {
  int? _maxKm;
  String? _category;
  // Set when the person asks for "nearest to me".
  (double, double)? _here;
  bool _locating = false;
  Key _key = UniqueKey();

  Future<void> _nearMe() async {
    if (_here != null) return setState(() => _here = null);
    setState(() => _locating = true);
    try {
      final p = await currentPosition();
      if (mounted) setState(() => _here = (p.latitude, p.longitude));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('One-day trips')),
      body: AsyncView<List<DayTrip>>(
        key: _key,
        load: () async => listOf(
          (await Api.instance.get('/day-trips', {'maxKm': _maxKm}))['items'],
          DayTrip.fromJson,
        ),
        builder: (context, all, reload) {
          final categories = {for (final t in all) t.category}.toList()..sort();
          var trips = _category == null
              ? all
              : all.where((t) => t.category == _category).toList();
          final here = _here;
          final away = <String, double>{};
          if (here != null) {
            for (final t in trips) {
              if (t.lat != null && t.lng != null) {
                away[t.id] = distanceKm(here.$1, here.$2, t.lat!, t.lng!);
              }
            }
            trips = [
              ...trips
            ]..sort((a, b) => (away[a.id] ?? 1e9).compareTo(away[b.id] ?? 1e9));
          }
          return Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  children: [
                    FilterChip(
                      avatar: _locating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text('Nearest to me'),
                      selected: _here != null,
                      onSelected: _locating ? null : (_) => _nearMe(),
                    ),
                    for (final km in _distances) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('≤ $km km'),
                        selected: _maxKm == km,
                        onSelected: (on) => setState(() {
                          _maxKm = on ? km : null;
                          _key = UniqueKey();
                        }),
                      ),
                    ],
                    for (final c in categories) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(titleCase(c)),
                        selected: _category == c,
                        onSelected: (on) =>
                            setState(() => _category = on ? c : null),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: trips.isEmpty
                    ? const EmptyView(
                        icon: Icons.directions_car_outlined,
                        title: 'No trips in this range')
                    : RefreshIndicator(
                        onRefresh: reload,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: trips.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final t = trips[i];
                            final d = away[t.id];
                            return ListCard(
                              title: t.name,
                              subtitle: t.shortDescription,
                              imageUrl: t.imageUrl,
                              meta: [
                                d != null
                                    ? '${d.round()} km from you'
                                    : '${t.distanceKm} km from ${t.baseCity}',
                                '${duration(t.drivingMinutes)} drive',
                                if (t.entryFeePerPerson > 0)
                                  rupees(t.entryFeePerPerson)
                                else
                                  'Free entry',
                              ],
                              onTap: () => push(
                                  context,
                                  DayTripDetailScreen(
                                      slug: t.slug, title: t.name)),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class DayTripDetailScreen extends StatelessWidget {
  const DayTripDetailScreen(
      {super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  @override
  Widget build(BuildContext context) {
    return AsyncView<Json>(
      title: title,
      load: () => Api.instance.get('/day-trips/${Uri.encodeComponent(slug)}'),
      builder: (context, data, _) {
        final t = DayTrip.fromJson(data['place'] as Map<String, dynamic>);
        return DetailScaffold(
          title: t.name,
          subtitle: '${t.distanceKm} km from ${t.baseCity}',
          imageUrl: t.imageUrl,
          gallery: GalleryImage.listFrom(data['gallery']),
          actions: [
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => shareText(
                  'Day trip: ${t.name}\n$kSiteUrl/one-day-trips/${t.slug}'),
            ),
          ],
          bottomBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.radar_rounded),
                    label: const Text('Live track'),
                    onPressed: t.lat == null || t.lng == null
                        ? null
                        : () => push(
                            context,
                            LiveTripScreen(
                              title: t.name,
                              plannedMinutes: t.drivingMinutes,
                              stops: [
                                LiveStop(name: t.name, lat: t.lat!, lng: t.lng!)
                              ],
                            )),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.navigation_rounded),
                    label: const Text('Navigate'),
                    onPressed: () => openDirections(context,
                        lat: t.lat, lng: t.lng, name: t.name),
                  ),
                ),
              ]),
            ),
          ),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(titleCase(t.category)),
              if (t.rating != null)
                RatingBadge(rating: t.rating!, count: t.ratingCount),
            ]),
            StatRow(stats: [
              ('Drive', duration(t.drivingMinutes)),
              ('Time there', '${t.idealHoursAtPlace} h'),
              ('Entry', rupees(t.entryFeePerPerson)),
            ]),
            const SizedBox(height: 14),
            CartButton(
                id: 'nearby-${t.id}',
                name: t.name,
                subtitle: '${t.distanceKm} km from ${t.baseCity}',
                kind: 'trip'),
            CarPackagesCard(source: CarSource(kind: 'one-day', ref: t.slug, title: 'Day trip to ${t.name}')),
            if (t.description.isNotEmpty)
              DetailSection(title: 'About', child: BodyText(t.description)),
            if (t.highlights.isNotEmpty)
              DetailSection(
                title: 'Highlights',
                child: Column(
                  children: [
                    for (final h in t.highlights)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.check_circle_rounded,
                            color: Theme.of(context).colorScheme.primary),
                        title: Text(h),
                      ),
                  ],
                ),
              ),
            DetailSection(
              title: 'Plan your day',
              child: Column(children: [
                if (t.bestStartTime != null)
                  InfoTile(
                      icon: Icons.alarm_rounded,
                      label: 'Best time to leave',
                      value: t.bestStartTime!),
                InfoTile(
                  icon: Icons.route_rounded,
                  label: 'Round trip',
                  value:
                      '${t.distanceKm * 2} km · about ${duration(t.drivingMinutes * 2)} on the road',
                ),
              ]),
            ),
            if (t.bookingUrl != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.confirmation_number_outlined),
                  label: const Text('Official booking'),
                  onPressed: () => openUrl(context, t.bookingUrl!),
                ),
              ),
          ],
        );
      },
    );
  }
}
