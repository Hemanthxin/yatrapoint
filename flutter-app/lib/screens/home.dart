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

    // Spacing from the website: 32 around the hero and shortcuts, 40 between
    // the main sections, 20 between the widgets.
    double gap(int i) => i < 3 ? 32 : (i < items.length - 3 ? 40 : 20);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
            borderRadius: BorderRadius.circular(11),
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
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: c.paper,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.line)),
      child: Topo(
        color: c.isDark ? const Color(0x0DFFFFFF) : const Color(0x140F3A2C),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FadeUp(
                dy: 10,
                child:
                    ScriptLine('${widget.hello}, ${widget.name}!', size: 25.6)),
            const SizedBox(height: 8),
            FadeUp(
              delay: const Duration(milliseconds: 80),
              child: Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Where to\nnext? '),
                  TextSpan(
                      text: 'Let’s go.',
                      style: displayStyle(context, 38.4,
                          height: 0.96,
                          style: FontStyle.italic,
                          color: c.terra,
                          weight: FontWeight.w500)),
                ]),
                style: displayStyle(context, 38.4, height: 0.96),
              ),
            ),
            const SizedBox(height: 20),
            FadeUp(
              delay: const Duration(milliseconds: 300),
              dy: 14,
              child: Text(
                'Search temples, beaches, hill stations and hidden waterfalls — then plan the trip in a minute.',
                style: TextStyle(fontSize: 16.8, height: 1.6, color: c.soft),
              ),
            ),
            const SizedBox(height: 24),
            FadeUp(
              delay: const Duration(milliseconds: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                decoration: BoxDecoration(
                  color: c.isDark ? c.cream : Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: c.line),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x6617211C),
                        blurRadius: 50,
                        offset: Offset(0, 24),
                        spreadRadius: -28)
                  ],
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
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 4),
                        hintText: 'Try “Coorg”, “waterfalls” or “Hampi”',
                        hintStyle: TextStyle(fontSize: 14, color: c.muted),
                      ),
                    ),
                  ),
                  Material(
                    color: c.terra,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: _search,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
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
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (slug, label, icon) in _categories)
                  Material(
                    color: c.cream,
                    shape: StadiumBorder(side: BorderSide(color: c.line)),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => push(context,
                          DestinationsScreen(category: slug, title: label)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(icon, size: 14, color: c.soft),
                          const SizedBox(width: 6),
                          Text(label,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: c.soft)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            const _Collage(),
          ]),
        ),
      ),
    );
  }
}

/// The photo collage: an arch photo, a round photo and the spinning stamp.
class _Collage extends StatelessWidget {
  const _Collage();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 260,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        return Stack(children: [
          // Arch photo rises from the bottom.
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: w * 0.58,
            child: DelayedAnim(
              delay: const Duration(milliseconds: 150),
              duration: const Duration(milliseconds: 1300),
              curve: const Cubic(0.22, 1, 0.36, 1),
              builder: (_, t) => ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: t.clamp(0.001, 1),
                  child: SizedBox(
                    height: 260,
                    width: w * 0.58,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(999),
                        topRight: Radius.circular(999),
                        bottomLeft: Radius.circular(28),
                        bottomRight: Radius.circular(28),
                      ),
                      child: Image.asset('assets/images/dash-arch.jpg',
                          fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Round photo with a ring the colour of the card.
          Positioned(
            left: w * 0.06 - 8,
            top: 10 - 8,
            child: DelayedAnim(
              delay: const Duration(milliseconds: 450),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutBack,
              builder: (_, t) => Opacity(
                opacity: t.clamp(0, 1),
                child: Transform.scale(
                  scale: 0.6 + 0.4 * t,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration:
                        BoxDecoration(shape: BoxShape.circle, color: c.paper),
                    child: ClipOval(
                        child: Image.asset('assets/images/dash-circle.jpg',
                            width: 112, height: 112, fit: BoxFit.cover)),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: w * 0.16,
            bottom: 260 * 0.06,
            child: DelayedAnim(
              delay: const Duration(milliseconds: 800),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutBack,
              builder: (_, t) => Opacity(
                opacity: t.clamp(0, 1),
                child: Transform.scale(
                    scale: 0.4 + 0.6 * t, child: const StampBadge(size: 80)),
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
    final items = <(String, IconData, VoidCallback)>[
      (
        'Plan a trip',
        Icons.account_balance_wallet_outlined,
        () => push(context, const PlannerScreen())
      ),
      (
        'Tourist places',
        Icons.flag_outlined,
        () => push(context, const DestinationsScreen(title: 'Tourist places'))
      ),
      (
        'Near me',
        Icons.place_outlined,
        () => push(context, const LiveNearbyScreen())
      ),
      (
        'Group trip',
        Icons.groups_outlined,
        () => onNeedsAccount(
            const GroupTripsScreen(), 'Sign in to plan with friends.')
      ),
      (
        'Trip cart',
        Icons.shopping_bag_outlined,
        () => push(context, const TripCartScreen())
      ),
      (
        'Book a car',
        Icons.directions_car_outlined,
        () => push(context, const CarBookingsTab())
      ),
    ];
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (var i = 0; i < items.length; i++)
          SizedBox(
            width: w,
            child: FadeUp(
              delay: Duration(milliseconds: i * 50),
              dy: 18,
              child: Material(
                color: c.paper,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: c.line)),
                child: InkWell(
                  customBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                  onTap: items[i].$3,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: c.sand),
                        child: Icon(items[i].$2,
                            size: 20, color: c.isDark ? c.ink : c.forest),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(items[i].$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: displayStyle(context, 16, height: 1.1))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]);
    });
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
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => push(context, const PlannerScreen()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Plan another',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.onAccent)),
            const SizedBox(width: 10),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: c.onAccent.withAlpha(46)),
              child:
                  Icon(Icons.north_east_rounded, size: 14, color: c.onAccent),
            ),
          ]),
        ),
      ),
    );

    return FadeUp(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: c.forest,
            borderRadius: BorderRadius.circular(28),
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
                          ScriptLine(
                              signedIn
                                  ? 'your travel so far'
                                  : 'your travel log',
                              size: 27.2,
                              color: c.gold),
                          const SizedBox(height: 4),
                          Text(
                              signedIn
                                  ? 'Every trip adds up.'
                                  : 'Sign in to track it.',
                              style: displayStyle(context, 24,
                                  height: 1.1, color: c.onForest)),
                        ]),
                    planAnother,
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
                                      style: displayStyle(context, 27.2,
                                          height: 1, color: c.onForest))
                                else
                                  CountUp(it.$2.round(),
                                      style: displayStyle(context, 27.2,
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
    // The website's phone layout: one wide tile, a pair, then the rest.
    // Its grid leaves the right-hand cell of the fourth row empty, and this
    // matches it.
    Widget tile(int i, double h, {bool big = false}) => _PlaceTile(
        place: places[i],
        height: h,
        big: big,
        delay: Duration(milliseconds: i * 70));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(
        script: 'trending this season',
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
      tile(0, 224, big: true),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: tile(1, 160)),
        const SizedBox(width: 12),
        Expanded(child: tile(2, 160))
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: tile(3, 160)),
        const SizedBox(width: 12),
        const Expanded(child: SizedBox.shrink())
      ]),
      const SizedBox(height: 12),
      tile(4, 160),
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
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => push(context,
                  DestinationDetailScreen(slug: d.slug, title: d.name)),
              child: Stack(fit: StackFit.expand, children: [
                // Fallback for places with no photo: a deep gradient and a pin.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: c.isDark
                          ? const [Color(0xFF2B2B2B), Color(0xFF0A0A0A)]
                          : const [Color(0xFF1F6B45), Color(0xFF0F3A2C)],
                    ),
                  ),
                  child: const Center(
                      child: Text('📍', style: TextStyle(fontSize: 48))),
                ),
                if (url != null)
                  url.startsWith('data:')
                      ? AnyImage(url)
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          fadeInDuration: const Duration(milliseconds: 300),
                          placeholder: (_, __) => const SizedBox.shrink(),
                          errorWidget: (_, __, ___) => const SizedBox.shrink(),
                        ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xCC0B1F17),
                        Color(0x1A0B1F17),
                        Colors.transparent
                      ],
                      stops: [0, 0.5, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 16,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: c.isDark ? c.cream : const Color(0xFFF7F2E8),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(titleCase(d.category),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.isDark ? c.ink : c.forest)),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 20,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(children: [
                          const Icon(Icons.place_outlined,
                              size: 14, color: Color(0xCCFFFFFF)),
                          const SizedBox(width: 4),
                          Expanded(
                              child: Text(where,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 13, color: Color(0xCCFFFFFF)))),
                        ]),
                        const SizedBox(height: 4),
                        Text(d.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: displayStyle(context, big ? 25.6 : 17.6,
                                height: 1.05, color: Colors.white)),
                      ]),
                ),
              ]),
            ),
          ),
        ),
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
          script: 'around you',
          title: 'Nearby',
          emphasis: 'places',
          onViewAll: () => push(context, const LiveNearbyScreen())),
      if (places == null || places.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line)),
          child: Column(children: [
            Icon(Icons.location_searching_rounded, size: 48, color: c.muted),
            const SizedBox(height: 8),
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
        LayoutBuilder(builder: (context, box) {
          final w = (box.maxWidth - 16) / 2;
          return Wrap(spacing: 16, runSpacing: 16, children: [
            for (var i = 0; i < places.length; i++)
              SizedBox(
                  width: w,
                  child: FadeUp(
                      delay: Duration(milliseconds: i * 60),
                      child: _NearCard(place: places[i]))),
          ]);
        }),
    ]);
  }
}

class _NearCard extends StatelessWidget {
  const _NearCard({required this.place});
  final NearPlace place;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = place;
    return Material(
      color: Theme.of(context).cardTheme.color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.line)),
      child: InkWell(
        onTap: () => openNearPlace(context, p),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 128,
            child: Stack(fit: StackFit.expand, children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: c.isDark
                          ? const [Color(0xFF2B2B2B), Color(0xFF0A0A0A)]
                          : const [Color(0xFF34D399), Color(0xFF15803D)]),
                ),
                alignment: Alignment.center,
                child: const Text('📍', style: TextStyle(fontSize: 36)),
              ),
              if (p.imageUrl != null) AnyImage(p.imageUrl),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: const Color(0x8C000000),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(kmLabel(p.km),
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: c.ink)),
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(Icons.place_outlined, size: 12, color: c.muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                              p.area?.isNotEmpty == true ? p.area! : 'Nearby',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: c.muted)),
                        ),
                      ]),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, border: Border.all(color: c.line)),
                child: Icon(Icons.favorite_border_rounded,
                    size: 16, color: c.muted),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
