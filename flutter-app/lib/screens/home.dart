import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'assistant.dart';
import 'bangalore.dart';
import 'cabs.dart';
import 'group_trips.dart';
import 'trip_cart.dart';
import 'day_trips.dart';
import 'destinations.dart';
import 'festivals.dart';
import 'long_trips.dart';
import 'search.dart';
import 'stays.dart';

class HomeData {
  HomeData(Json j)
      : categories = listOf(j['categories'], Category.fromJson),
        festivals = listOf(j['festivals'], Festival.fromJson),
        popular = listOf(j['popular'], Destination.fromJson),
        hidden = listOf(j['hidden'], Destination.fromJson),
        dayTrips = listOf(j['dayTrips'], DayTrip.fromJson),
        longTripStates = stringsOf(j['longTripStates']);
  final List<Category> categories;
  final List<Festival> festivals;
  final List<Destination> popular;
  final List<Destination> hidden;
  final List<DayTrip> dayTrips;
  final List<String> longTripStates;
}

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Key _key = UniqueKey();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final firstName = user?.name?.split(' ').first;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: RefreshIndicator(
          onRefresh: () async => setState(() => _key = UniqueKey()),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              _Hero(
                greeting:
                    firstName != null ? '$greeting, $firstName' : greeting,
                onSearch: () => push(context, const SearchScreen()),
              ),
              const SizedBox(height: 6),
              const _QuickActions(),
              const _Dashboard(),
              AsyncView<HomeData>(
                key: _key,
                load: () async => HomeData(await Api.instance.get('/home')),
                builder: (context, data, reload) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader('Trip types', subtitle: 'Pick a mood'),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: data.categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final c = data.categories[i];
                          return ActionChip(
                            avatar: Text(c.emoji),
                            label: Text(c.label),
                            onPressed: () => push(
                                context,
                                DestinationsScreen(
                                    category: c.slug, title: c.label)),
                          );
                        },
                      ),
                    ),
                    if (data.popular.isNotEmpty) ...[
                      SectionHeader('Popular destinations',
                          onSeeAll: () => push(
                              context,
                              const DestinationsScreen(
                                  title: 'All destinations'))),
                      Rail(children: [
                        for (final d in data.popular)
                          RailCard(
                            title: d.name,
                            subtitle:
                                '${d.state} · ${rupees(d.budgetPerDay)}/day',
                            imageUrl: d.imageUrl,
                            badge: d.rating != null
                                ? '★ ${d.rating!.toStringAsFixed(1)}'
                                : null,
                            onTap: () => push(
                                context,
                                DestinationDetailScreen(
                                    slug: d.slug, title: d.name)),
                          ),
                      ]),
                    ],
                    if (data.festivals.isNotEmpty) ...[
                      SectionHeader('Upcoming festivals',
                          onSeeAll: () =>
                              push(context, const FestivalsScreen())),
                      SizedBox(
                        height: 112,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: data.festivals.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (_, i) =>
                              FestivalChip(festival: data.festivals[i]),
                        ),
                      ),
                    ],
                    if (data.dayTrips.isNotEmpty) ...[
                      SectionHeader('One-day trips',
                          subtitle: 'Easy drives from the city',
                          onSeeAll: () =>
                              push(context, const DayTripsScreen())),
                      Rail(height: 210, children: [
                        for (final t in data.dayTrips)
                          RailCard(
                            width: 190,
                            title: t.name,
                            subtitle:
                                '${t.distanceKm} km · ${duration(t.drivingMinutes)} drive',
                            imageUrl: t.imageUrl,
                            onTap: () => push(
                                context,
                                DayTripDetailScreen(
                                    slug: t.slug, title: t.name)),
                          ),
                      ]),
                    ],
                    if (data.longTripStates.isNotEmpty) ...[
                      SectionHeader('Road trips from Bangalore',
                          onSeeAll: () =>
                              push(context, const LongTripStatesScreen())),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in data.longTripStates)
                              ActionChip(
                                avatar:
                                    const Icon(Icons.route_rounded, size: 18),
                                label: Text(s),
                                onPressed: () =>
                                    push(context, LongTripListScreen(state: s)),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (data.hidden.isNotEmpty) ...[
                      SectionHeader('Hidden gems',
                          subtitle: 'Fewer crowds, same wow',
                          onSeeAll: () => push(
                              context,
                              const DestinationsScreen(
                                  hidden: true, title: 'Hidden gems'))),
                      Rail(height: 210, children: [
                        for (final d in data.hidden)
                          RailCard(
                            width: 190,
                            title: d.name,
                            subtitle: d.state,
                            imageUrl: d.imageUrl,
                            onTap: () => push(
                                context,
                                DestinationDetailScreen(
                                    slug: d.slug, title: d.name)),
                          ),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Photo header with greeting and a search bar that floats over its edge.
class _Hero extends StatelessWidget {
  const _Hero({required this.greeting, required this.onSearch});
  final String greeting;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 262 + top,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 30,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(32)),
              child: Stack(fit: StackFit.expand, children: [
                Image.asset('assets/images/welcome-1.jpg',
                    fit: BoxFit.cover, alignment: const Alignment(0, 0.35)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66000000),
                        Color(0x22000000),
                        Color(0xB30B2A1F)
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            top: top + 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(greeting,
                        style: const TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 15,
                            fontWeight: FontWeight.w500)),
                  ),
                  // Pip, the assistant (it used to be a bottom tab).
                  Material(
                    color: const Color(0x33FFFFFF),
                    shape: const StadiumBorder(
                        side: BorderSide(color: Color(0x40FFFFFF))),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => push(context, const AssistantScreen()),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text('Ask Pip',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ]),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 40),
                const Text('Where to',
                    style: TextStyle(
                        color: Colors.white,
                        fontFamily: Brand.serif,
                        fontWeight: FontWeight.w700,
                        fontSize: 38,
                        height: 1,
                        letterSpacing: -0.8)),
                const Text('next?',
                    style: TextStyle(
                        color: Brand.sunset,
                        fontFamily: Brand.script,
                        fontWeight: FontWeight.w700,
                        fontSize: 44,
                        height: 1.05)),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: DecoratedBox(
              // Shadow sits under the bar, outside the white Material surface.
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: Brand.shadow(1.6)),
              child: Material(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                elevation: 0,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onSearch,
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(children: [
                      Icon(Icons.search_rounded,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Search places, temples, beaches…',
                            style: TextStyle(color: Brand.muted, fontSize: 15)),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Color, Widget)>[
      (
        Icons.landscape_rounded,
        'Places',
        Brand.green,
        const DestinationsScreen(title: 'All destinations')
      ),
      (
        Icons.directions_car_rounded,
        'Day trips',
        Brand.navy,
        const DayTripsScreen()
      ),
      (
        Icons.route_rounded,
        'Road trips',
        const Color(0xFFDB2777),
        const LongTripStatesScreen()
      ),
      (
        Icons.location_city_rounded,
        'Bengaluru',
        const Color(0xFF7C3AED),
        const BangaloreScreen()
      ),
      (
        Icons.hotel_rounded,
        'Stays',
        const Color(0xFF0891B2),
        const StaysScreen()
      ),
      (
        Icons.celebration_rounded,
        'Festivals',
        const Color(0xFFEA580C),
        const FestivalsScreen()
      ),
      (
        Icons.groups_2_rounded,
        'Group trips',
        const Color(0xFF7C3AED),
        const GroupTripsScreen()
      ),
      (
        Icons.directions_car_filled_rounded,
        'Book a car',
        const Color(0xFF0F766E),
        const CabsScreen()
      ),
      (
        Icons.luggage_rounded,
        'Trip cart',
        const Color(0xFFDB2777),
        const TripCartScreen()
      ),
    ];
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final (icon, label, color, screen) = items[i];
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => push(context, screen),
            child: SizedBox(
              width: 72,
              child: Column(children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color.withAlpha(235), color],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: color.withAlpha(70),
                          blurRadius: 14,
                          offset: const Offset(0, 6))
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 8),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12.5)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Signed-in travellers' numbers, like the website's dashboard widgets.
class _Dashboard extends StatelessWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AuthState>().signedIn) return const SizedBox.shrink();
    return AsyncView<Map<String, dynamic>>(
      load: () async {
        final r = await Api.instance.rpc('q.dashboard');
        return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
      },
      builder: (context, data, _) {
        final s = data['stats'] is Map
            ? Map<String, dynamic>.from(data['stats'] as Map)
            : <String, dynamic>{};
        final upcoming = data['upcoming'] is List
            ? (data['upcoming'] as List).whereType<Map>().toList()
            : const <Map>[];
        num n(Object? v) => v is num ? v : 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your travel',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Row(children: [
                      _DashFig('${n(s['tripsPlanned'])}', 'Trips planned',
                          Icons.map_rounded),
                      _DashFig('${n(s['placesExplored'])}', 'Places explored',
                          Icons.place_rounded),
                      _DashFig(rupees(n(s['totalSaved']).round()),
                          'Saved vs packages', Icons.savings_rounded),
                    ]),
                    if (upcoming.isNotEmpty) ...[
                      const Divider(height: 26),
                      Text('Upcoming trips',
                          style: Theme.of(context).textTheme.labelLarge),
                      for (final t in upcoming.take(3))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.event_available_rounded,
                              color: Brand.green),
                          title: Text('${t['name']}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${t['days']} days · ${titleCase('${t['status']}')}'),
                        ),
                    ],
                  ]),
            ),
          ),
        );
      },
    );
  }
}

class _DashFig extends StatelessWidget {
  const _DashFig(this.value, this.label, this.icon);
  final String value, label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontFamily: Brand.serif,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Brand.muted)),
        ]),
      );
}
