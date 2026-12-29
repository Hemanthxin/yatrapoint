import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/auth.dart';
import '../state/cart.dart';
import '../state/theme_mode.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/media.dart';
import 'car_booking.dart';
import 'destinations.dart';
import 'group_trips.dart';
import 'login.dart';
import 'more.dart';
import 'nearby.dart';
import 'planner.dart';
import 'social.dart';
import 'trip_cart.dart';

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

/// What the dashboard shows beyond the fixed hero and shortcuts.
class _DashData {
  _DashData(
      {required this.popular,
      required this.state,
      this.stats,
      this.upcoming = const []});
  final List<Destination> popular;

  /// Name of the state the popular places are from ("Karnataka"), or null for
  /// the all-India fallback.
  final String? state;
  final Map<String, dynamic>? stats;
  final List<Map<String, dynamic>> upcoming;
}

const _categories = <(String, String, IconData)>[
  ('pilgrimage', 'Pilgrimage', Icons.account_balance_rounded),
  ('adventure', 'Adventure', Icons.landscape_rounded),
  ('beach', 'Beach', Icons.waves_rounded),
  ('hill_station', 'Hill Station', Icons.terrain_rounded),
  ('heritage', 'Heritage', Icons.castle_rounded),
  ('wildlife', 'Wildlife', Icons.pets_rounded),
];

/// The website's dashboard, as it looks on a phone.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _DashData? _data;
  String? _error;
  bool? _signedIn;
  int _nearbyKey = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = context.watch<AuthState>().signedIn;
    if (now != _signedIn) {
      _signedIn = now;
      _load();
    }
  }

  Map<String, dynamic> _map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
  List<Map<String, dynamic>> _maps(Object? v) => v is List
      ? v.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : [];

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      if (_signedIn == true) {
        try {
          final r = _map(await Api.instance.rpc('q.dashboard'));
          final popular =
              _maps(r['popular']).map(Destination.fromJson).toList();
          if (popular.isNotEmpty) {
            if (!mounted) return;
            setState(() => _data = _DashData(
                popular: popular,
                state: 'Karnataka',
                stats: _map(r['stats']),
                upcoming: _maps(r['upcoming'])));
            return;
          }
        } catch (_) {
          // Fall through to the public list below.
        }
      }
      final j = await Api.instance.get('/home');
      if (!mounted) return;
      setState(() => _data = _DashData(
          popular: listOf(j['popular'], Destination.fromJson), state: null));
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _refresh() async {
    setState(() => _nearbyKey++);
    await _load();
  }

  String _hello() {
    final h = DateTime.now().hour;
    if (h < 5) return 'good night';
    if (h < 12) return 'good morning';
    if (h < 17) return 'good afternoon';
    return 'good evening';
  }

  Future<void> _needsAccount(Widget screen, String reason) async {
    if (await requireSignIn(context, reason: reason) && mounted) {
      push(context, screen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final c = context.c;
    final first = (auth.user?.name ?? '').trim().split(' ').first;
    final data = _data;

    // Each entry is built only when scrolled near, so its entrance animation
    // plays as it arrives.
    final items = <Widget Function()>[
      () => _TopBar(),
      () => _Hero(hello: _hello(), name: first.isEmpty ? 'traveller' : first),
      () => _Actions(onNeedsAccount: _needsAccount),
      if (data != null)
        () => _StatsSection(stats: data.stats, signedIn: auth.signedIn),
      if (data != null && data.popular.length >= 5)
        () => _Popular(places: data.popular, state: data.state),
      () => _NearbySection(key: ValueKey('nearby$_nearbyKey')),
      () => const FadeUp(child: WeatherCard()),
      if (auth.signedIn && data != null)
        () => FadeUp(
              child: UpcomingTripsCard(
                trips: data.upcoming,
                onViewAll: () => push(context, const MyProfileScreen()),
              ),
            ),
      if (data == null && _error == null)
        () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator())),
      if (_error != null)
        () => DashCard(
              child: Column(children: [
                Icon(Icons.cloud_off_rounded, color: c.muted, size: 36),
                const SizedBox(height: 8),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.soft)),
                const SizedBox(height: 12),
                FilledButton.tonal(
                    onPressed: _load, child: const Text('Try again')),
              ]),
            ),
    ];

    // Sections are separated by white space and a rule, not by boxes.
    double gap(int i) => i == 0 ? 12 : (i < items.length - 3 ? 52 : 36);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
            itemCount: items.length,
            itemBuilder: (_, i) => Padding(
              padding:
                  EdgeInsets.only(bottom: i == items.length - 1 ? 0 : gap(i)),
              child: items[i](),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Top bar ─────────────────────────────

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final auth = context.watch<AuthState>();
    final cart = context.watch<CartState>();
    final theme = context.watch<ThemeController>();
    final user = auth.user;
    return SizedBox(
      height: 56,
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Image.asset('assets/icon.png', width: 36, height: 36)),
        const SizedBox(width: 10),
        Text('Saafera',
            style: displayStyle(context, 21, height: 1, color: c.ink)),
        const Spacer(),
        IconButton(
          tooltip:
              theme.isDark ? 'Switch to light theme' : 'Switch to dark theme',
          icon: Icon(theme.isDark
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined),
          onPressed: theme.toggle,
        ),
        IconButton(
          tooltip: 'Trip cart',
          icon: Badge(
            isLabelVisible: cart.items.isNotEmpty,
            label: Text('${cart.items.length}'),
            child: const Icon(Icons.shopping_bag_outlined),
          ),
          onPressed: () => push(context, const TripCartScreen()),
        ),
        if (auth.signedIn)
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => push(context, const NotificationsScreen()),
          ),
        GestureDetector(
          onTap: () => user == null
              ? requireSignIn(context, reason: 'Sign in or create an account.')
              : push(context, const MyProfileScreen()),
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: UserAvatar(
                image: user?.image,
                name: user?.displayName ?? 'Guest',
                size: 34),
          ),
        ),
      ]),
    );
  }
}

// ───────────────────────────── Hero ─────────────────────────────

class _Hero extends StatefulWidget {
  const _Hero({required this.hello, required this.name});
  final String hello, name;
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() => push(context,
      DestinationsScreen(title: 'Search', initialQuery: _query.text.trim()));

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final hello = widget.hello;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _LeadPhoto(),
      const SizedBox(height: 22),
      FadeUp(
          dy: 10,
          child: Text(
              '${hello[0].toUpperCase()}${hello.substring(1)}, ${widget.name}',
              style: TextStyle(fontSize: 14, color: c.muted))),
      const SizedBox(height: 10),
      FadeUp(
        delay: const Duration(milliseconds: 80),
        child: Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'Where to\nnext'),
            TextSpan(text: '?', style: TextStyle(color: c.terra)),
          ]),
          style: displayStyle(context, 64, height: 0.92),
        ),
      ),
      const SizedBox(height: 20),
      FadeUp(
        delay: const Duration(milliseconds: 300),
        dy: 14,
        child: Text(
          'Search temples, beaches and hidden waterfalls, then plan the trip in a minute.',
          style: TextStyle(fontSize: 16, height: 1.55, color: c.soft),
        ),
      ),
      const SizedBox(height: 24),
      FadeUp(
        delay: const Duration(milliseconds: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
          decoration: BoxDecoration(
            color: c.paper,
            borderRadius: BorderRadius.circular(Brand.corner),
            border:
                Border.all(color: c.isDark ? const Color(0xFF3A3A3A) : c.ink),
          ),
          child: Row(children: [
            Icon(Icons.search_rounded, size: 20, color: c.muted),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                style: TextStyle(fontSize: 15, color: c.ink),
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  hintText: 'Try “Coorg”, “waterfalls” or “Hampi”',
                  hintStyle: TextStyle(fontSize: 14, color: c.muted),
                ),
              ),
            ),
            Material(
              color: c.terra,
              borderRadius: BorderRadius.circular(2),
              child: InkWell(
                borderRadius: BorderRadius.circular(2),
                onTap: _search,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Search',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.onAccent)),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 16, color: c.onAccent),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 24),
      FadeUp(
        delay: const Duration(milliseconds: 550),
        dy: 12,
        child: Wrap(spacing: 20, runSpacing: 0, children: [
          for (final (slug, label, _) in _categories)
            InkWell(
              onTap: () => push(
                  context, DestinationsScreen(category: slug, title: label)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                        decoration: TextDecoration.underline,
                        decorationColor: c.terra,
                        decorationThickness: 1.5)),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/// The opening photo. It runs off the right edge of the screen and is
/// uncovered from left to right once.
class _LeadPhoto extends StatelessWidget {
  const _LeadPhoto();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: LayoutBuilder(builder: (context, box) {
        // 22 is the page margin this photo ignores on its right side.
        final w = box.maxWidth * 0.82 + 22;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned(
            right: -22,
            top: 0,
            bottom: 0,
            width: w,
            child: DelayedAnim(
              delay: const Duration(milliseconds: 120),
              duration: const Duration(milliseconds: 1100),
              curve: const Cubic(0.22, 1, 0.36, 1),
              builder: (_, t) => ClipRect(
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: t.clamp(0.001, 1),
                  child: SizedBox(
                    width: w,
                    height: 250,
                    child: Transform.scale(
                      scale: 1.12 - 0.12 * t,
                      child: Image.asset('assets/images/dash-arch.jpg',
                          fit: BoxFit.cover, excludeFromSemantics: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

// ───────────────────────────── Quick actions ─────────────────────────────

class _Actions extends StatelessWidget {
  const _Actions({required this.onNeedsAccount});
  final Future<void> Function(Widget screen, String reason) onNeedsAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <(String, String, VoidCallback)>[
      (
        'Plan a trip',
        'from your budget',
        () => push(context, const PlannerScreen())
      ),
      (
        'Tourist places',
        'all of India',
        () => push(context, const DestinationsScreen(title: 'Tourist places'))
      ),
      ('Near me', 'around you', () => push(context, const LiveNearbyScreen())),
      (
        'Group trip',
        'with friends',
        () => onNeedsAccount(
            const GroupTripsScreen(), 'Sign in to plan with friends.')
      ),
      (
        'Trip cart',
        'places you picked',
        () => push(context, const TripCartScreen())
      ),
      (
        'Book a car',
        'with a driver',
        () => push(context, const CarBookingsTab())
      ),
    ];
    return Column(children: [
      for (var i = 0; i < items.length; i++)
        FadeUp(
          delay: Duration(milliseconds: i * 55),
          dy: 14,
          child: InkWell(
            onTap: items[i].$3,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                  border: Border(
                      top: BorderSide(color: i == 0 ? c.ink : c.line),
                      bottom: i == items.length - 1
                          ? BorderSide(color: c.line)
                          : BorderSide.none)),
              child: Row(children: [
                Expanded(
                    child: Text(items[i].$1,
                        style: displayStyle(context, i == 0 ? 30 : 22,
                            height: 1.05, color: i == 0 ? c.terra : c.ink))),
                Text(items[i].$2,
                    style: TextStyle(fontSize: 13, color: c.muted)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

// ───────────────────────────── Your travel numbers ─────────────────────────────

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.stats, required this.signedIn});
  final Map<String, dynamic>? stats;
  final bool signedIn;

  String _inr(num v) => v == 0 ? '₹0' : rupees(v.round());

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = stats ?? const <String, dynamic>{};
    num n(String k) => s[k] is num ? s[k] as num : 0;
    final items = <(String label, num value, bool money, VoidCallback onTap)>[
      (
        'Trips planned',
        n('tripsPlanned'),
        false,
        () => push(context, const TripHistoryScreen())
      ),
      (
        'Places explored',
        n('placesExplored'),
        false,
        () => push(context, const DestinationsScreen(title: 'Tourist places'))
      ),
      (
        'Total budget',
        n('totalBudget'),
        true,
        () => push(context, const PlannerScreen())
      ),
      (
        'Saved vs packages',
        n('totalSaved'),
        true,
        () => push(context, const MyProfileScreen())
      ),
    ];

    final planAnother = Material(
      color: c.terra,
      borderRadius: BorderRadius.circular(Brand.corner),
      child: InkWell(
        borderRadius: BorderRadius.circular(Brand.corner),
        onTap: () => push(context, const PlannerScreen()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Plan another',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.onAccent)),
          ]),
        ),
      ),
    );

    return FadeUp(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: c.forest,
            borderRadius: BorderRadius.circular(Brand.corner),
            border: c.isDark ? Border.all(color: c.line) : null),
        child: Topo(
          color: const Color(0x12F7F2E8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                              signedIn
                                  ? 'Every trip adds up.'
                                  : 'Keep a log of\nevery trip.',
                              style: displayStyle(context, 28,
                                  height: 1.05, color: c.onForest)),
                        ]),
                    if (signedIn) planAnother,
                  ]),
              const SizedBox(height: 24),
              if (signedIn)
                LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 16) / 2;
                  return Wrap(spacing: 16, runSpacing: 20, children: [
                    for (final it in items)
                      SizedBox(
                        width: w,
                        child: InkWell(
                          onTap: it.$4,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (it.$3)
                                  Text(_inr(it.$2),
                                      style: displayStyle(context, 36,
                                          height: 1, color: c.onForest))
                                else
                                  CountUp(it.$2.round(),
                                      style: displayStyle(context, 36,
                                          height: 1, color: c.onForest)),
                                const SizedBox(height: 8),
                                Text(it.$1,
                                    style: TextStyle(
                                        fontSize: 14, color: c.onForestMuted)),
                              ]),
                        ),
                      ),
                  ]);
                })
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: c.onForest,
                      side: BorderSide(color: c.onForest.withAlpha(90))),
                  onPressed: () => requireSignIn(context,
                      reason: 'Sign in to see your trips and savings.'),
                  child: const Text('Sign in'),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Popular places ─────────────────────────────

class _Popular extends StatelessWidget {
  const _Popular({required this.places, required this.state});
  final List<Destination> places;
  final String? state;

  @override
  Widget build(BuildContext context) {
    // One lead story, then two uneven pairs.
    Widget tile(int i, double h, {bool big = false}) => _PlaceTile(
        place: places[i],
        height: h,
        big: big,
        delay: Duration(milliseconds: i * 70));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(
        script: 'Trending this season',
        title: state == null ? 'Popular' : 'Popular in',
        emphasis: state ?? 'destinations',
        onViewAll: () => push(
            context,
            DestinationsScreen(
                title: state == null
                    ? 'Popular destinations'
                    : 'Popular in $state',
                initialState: state)),
      ),
      tile(0, 300, big: true),
      const SizedBox(height: 28),
      // Uneven widths, and the narrow one hangs lower.
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 6, child: tile(1, 220)),
        const SizedBox(width: 18),
        Expanded(
            flex: 4,
            child: Padding(
                padding: const EdgeInsets.only(top: 44), child: tile(2, 150))),
      ]),
      const SizedBox(height: 28),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: tile(3, 150)),
        const SizedBox(width: 18),
        Expanded(flex: 6, child: tile(4, 190)),
      ]),
    ]);
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile(
      {required this.place,
      required this.height,
      required this.big,
      required this.delay});
  final Destination place;
  final double height;
  final bool big;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = place;
    final where = d.district != null && d.district!.isNotEmpty
        ? '${d.district}, ${d.state}'
        : d.state;
    final url = mediaUrl(d.imageUrl);
    return FadeUp(
      delay: delay,
      child: InkWell(
        onTap: () =>
            push(context, DestinationDetailScreen(slug: d.slug, title: d.name)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: ColoredBox(
                color: c.sand,
                child: url == null
                    ? Center(
                        child: Icon(Icons.landscape_outlined, color: c.muted))
                    : url.startsWith('data:')
                        ? AnyImage(url)
                        : CachedNetworkImage(
                            imageUrl: url,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 300),
                            placeholder: (_, __) => const SizedBox.shrink(),
                            errorWidget: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(d.name,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: displayStyle(context, big ? 30 : 18, height: 1.08)),
          const SizedBox(height: 4),
          Text(big ? '${titleCase(d.category)} in $where' : where,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: big ? 14 : 12.5, color: c.muted)),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Nearby places ─────────────────────────────

class _NearbySection extends StatefulWidget {
  const _NearbySection({super.key});
  @override
  State<_NearbySection> createState() => _NearbySectionState();
}

class _NearbySectionState extends State<_NearbySection> {
  List<NearPlace>? _places;
  bool _located = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loc = await HomeLocation.get();
    if (!mounted) return;
    setState(() => _located = loc.real);
    try {
      final all = await loadNearby(loc.lat, loc.lng);
      if (mounted) {
        setState(() => _places = all.where((p) => p.km <= 30).take(4).toList());
      }
    } catch (_) {
      if (mounted) setState(() => _places = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final places = _places;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(
          script: 'Around you',
          title: 'Nearby',
          emphasis: 'places',
          onViewAll: () => push(context, const LiveNearbyScreen())),
      if (places == null || places.isEmpty)
        Container(
          padding: const EdgeInsets.only(bottom: 8),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                !_located
                    ? 'We need your location'
                    : (places == null
                        ? 'Finding places near you…'
                        : 'No places found near you yet'),
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: c.soft)),
            const SizedBox(height: 2),
            Text('Allow location access for the closest spots.',
                style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        )
      else
        for (var i = 0; i < places.length; i++)
          FadeUp(
              delay: Duration(milliseconds: i * 60),
              child: _NearCard(place: places[i], first: i == 0)),
    ]);
  }
}

class _NearCard extends StatelessWidget {
  const _NearCard({required this.place, required this.first});
  final NearPlace place;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = place;
    return InkWell(
      onTap: () => openNearPlace(context, p),
      child: Container(
        padding: EdgeInsets.only(top: first ? 0 : 14, bottom: 14),
        decoration:
            BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(children: [
          SizedBox(
            width: 72,
            height: 72,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: ColoredBox(
                color: c.sand,
                child: p.imageUrl == null
                    ? Icon(Icons.landscape_outlined, color: c.muted)
                    : AnyImage(p.imageUrl),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: displayStyle(context, 18, height: 1.15)),
              const SizedBox(height: 3),
              Text(p.area?.isNotEmpty == true ? p.area! : 'Nearby',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.muted)),
            ]),
          ),
          const SizedBox(width: 12),
          Text(kmLabel(p.km),
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
        ]),
      ),
    );
  }
}
