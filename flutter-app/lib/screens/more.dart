import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api.dart';
import '../config.dart';
import '../state/auth.dart';
import '../state/cart.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'bangalore.dart';
import 'cabs.dart';
import 'community.dart';
import 'day_trips.dart';
import 'destinations.dart';
import 'festivals.dart';
import 'group_trips.dart';
import 'home.dart' show push;
import 'login.dart';
import 'long_trips.dart';
import 'planner.dart';
import 'saved.dart';
import 'social.dart';
import 'stays.dart';
import 'trip_cart.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
num _n(Object? v) => v is num ? v : 0;

void _web(String path) =>
    launchUrl(Uri.parse('$kSiteUrl$path'), mode: LaunchMode.inAppBrowserView);

/// The "More" tab: profile and every part of Saafera, like the website's menu.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final cart = context.watch<CartState>();
    final user = auth.user;
    final t = Theme.of(context).textTheme;

    Future<void> needsAccount(Widget screen, String reason) async {
      if (await requireSignIn(context, reason: reason) && context.mounted) {
        push(context, screen);
      }
    }

    final sections = <(String, List<_Item>)>[
      (
        'Plan',
        [
          _Item(
              Icons.account_balance_wallet_rounded,
              'Trip planner',
              const Color(0xFF16A34A),
              () => push(context, const PlannerScreen())),
          _Item(
              Icons.groups_2_rounded,
              'Group trips',
              const Color(0xFF7C3AED),
              () => needsAccount(
                  const GroupTripsScreen(), 'Sign in to plan with friends.')),
          _Item(
              Icons.luggage_rounded,
              'Trip cart${cart.items.isEmpty ? '' : ' (${cart.items.length})'}',
              const Color(0xFFEA580C),
              () => push(context, const TripCartScreen())),
          _Item(Icons.route_rounded, 'Road trips', const Color(0xFFDB2777),
              () => push(context, const LongTripStatesScreen())),
          _Item(Icons.directions_car_rounded, 'Book a car',
              const Color(0xFF0F766E), () => push(context, const CabsScreen())),
        ],
      ),
      (
        'Explore',
        [
          _Item(
              Icons.flag_rounded,
              'Tourist places',
              Brand.green,
              () => push(
                  context, const DestinationsScreen(title: 'Tourist places'))),
          _Item(
              Icons.diamond_outlined,
              'Hidden places',
              const Color(0xFF0891B2),
              () => push(
                  context,
                  const DestinationsScreen(
                      hidden: true, title: 'Hidden places'))),
          _Item(
              Icons.category_rounded,
              'Trip categories',
              const Color(0xFF9333EA),
              () => push(context, const TripCategoriesScreen())),
          _Item(Icons.directions_car_filled_rounded, 'One-day trips',
              Brand.navy, () => push(context, const DayTripsScreen())),
          _Item(
              Icons.location_city_rounded,
              'Nearby places',
              const Color(0xFF7C3AED),
              () => push(context, const BangaloreScreen())),
          _Item(Icons.hotel_rounded, 'Stays', const Color(0xFF0891B2),
              () => push(context, const StaysScreen())),
          _Item(Icons.celebration_rounded, 'Festivals', const Color(0xFFEA580C),
              () => push(context, const FestivalsScreen())),
        ],
      ),
      (
        'You',
        [
          _Item(
              Icons.person_rounded,
              'My profile',
              Brand.green,
              () => needsAccount(
                  const MyProfileScreen(), 'Sign in to see your profile.')),
          _Item(Icons.favorite_rounded, 'Saved places', Colors.redAccent,
              () => push(context, const SavedScreen())),
          _Item(
              Icons.history_rounded,
              'Trip history',
              Brand.navy,
              () => needsAccount(const TripHistoryScreen(),
                  'Sign in to see your trip history.')),
          _Item(
              Icons.chat_bubble_rounded,
              'Messages',
              const Color(0xFF0EA5E9),
              () => needsAccount(
                  const MessagesScreen(), 'Sign in to message travellers.')),
          _Item(
              Icons.notifications_rounded,
              'Notifications',
              Brand.amber,
              () => needsAccount(const NotificationsScreen(),
                  'Sign in to see notifications.')),
          _Item(
              Icons.receipt_long_rounded,
              'Car bookings',
              const Color(0xFF0F766E),
              () => needsAccount(
                  const CabBookingsScreen(), 'Sign in to see bookings.')),
          _Item(Icons.settings_rounded, 'Settings', Brand.muted,
              () => push(context, const SettingsScreen())),
        ],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => user == null
                    ? requireSignIn(context,
                        reason: 'Sign in or create an account.')
                    : push(context, const MyProfileScreen()),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    UserAvatar(
                        image: user?.image,
                        name: user?.displayName ?? 'Guest',
                        size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.displayName ?? 'Guest',
                                style: t.titleLarge),
                            Text(
                                user == null
                                    ? 'Sign in to save trips and join the community'
                                    : 'View your profile',
                                style: const TextStyle(color: Brand.muted)),
                          ]),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
              ),
            ),
            for (final (title, items) in sections) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
                child: Text(title, style: t.titleMedium),
              ),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
                children: [for (final i in items) _Tile(item: i)],
              ),
            ],
            const SizedBox(height: 22),
            Card(
              child: Column(children: [
                ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('About Saafera'),
                    onTap: () => _web('/about')),
                ListTile(
                    leading: const Icon(Icons.help_outline_rounded),
                    title: const Text('FAQ'),
                    onTap: () => _web('/faq')),
                ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy policy'),
                    onTap: () => _web('/privacy')),
                ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Terms of service'),
                    onTap: () => _web('/terms')),
                ListTile(
                  leading: const Icon(Icons.mail_outline_rounded),
                  title: const Text('Contact support'),
                  onTap: () => openUrl(
                      context, 'mailto:$kSupportEmail?subject=Saafera%20app'),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            if (user != null || auth.guest)
              OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded),
                label: Text(user != null ? 'Log out' : 'Leave guest mode'),
                onPressed: () => auth.logout(),
              ),
            const SizedBox(height: 18),
            Center(
                child: Text('Saafera · Made by Rexovi Technologies',
                    style: t.bodySmall?.copyWith(color: Brand.muted))),
          ]),
    );
  }
}

class _Item {
  const _Item(this.icon, this.label, this.color, this.onTap);
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item});
  final _Item item;
  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: item.onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: item.color.withAlpha(30),
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(item.icon, color: item.color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2)),
            ]),
          ),
        ),
      );
}

// ───────────────────────────── Trip categories ─────────────────────────────

class TripCategoriesScreen extends StatelessWidget {
  const TripCategoriesScreen({super.key});

  static const _cats = <(String, String, String, Color)>[
    ('pilgrimage', 'Pilgrimage', '🛕', Color(0xFFF59E0B)),
    ('adventure', 'Adventure', '🏔️', Color(0xFFE11D48)),
    ('beach', 'Beach', '🏖️', Color(0xFF0EA5E9)),
    ('hill_station', 'Hill Station', '⛰️', Color(0xFF10B981)),
    ('heritage', 'Heritage', '🏯', Color(0xFF8B5CF6)),
    ('wildlife', 'Wildlife', '🐅', Color(0xFF65A30D)),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Trip categories')),
        body: GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.1,
          children: [
            for (final (slug, label, emoji, color) in _cats)
              InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => push(
                    context, DestinationsScreen(category: slug, title: label)),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [color.withAlpha(220), color],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                          color: color.withAlpha(70),
                          blurRadius: 16,
                          offset: const Offset(0, 8))
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 40)),
                        const Spacer(),
                        Text(label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontFamily: Brand.serif,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        const Text('Explore places →',
                            style: TextStyle(
                                color: Color(0xE6FFFFFF), fontSize: 12.5)),
                      ]),
                ),
              ),
          ],
        ),
      );
}

// ───────────────────────────── My profile ─────────────────────────────

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});
  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  Key _key = UniqueKey();

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthState>().user?.id ?? '';
    return AsyncView<Map<String, dynamic>>(
      key: _key,
      title: 'My profile',
      load: () async => _map(await Api.instance.rpc('q.myProfile')),
      builder: (context, data, reload) {
        final u = _map(data['user']);
        final counts = _map(data['counts']);
        final bundle = FeedBundle(data);
        final plans = _maps(data['plans']);
        final saved = _maps(data['savedTrips']);
        final name = '${u['name'] ?? u['username'] ?? 'Traveller'}';
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(title: const Text('My profile'), actions: [
              IconButton(
                tooltip: 'Edit profile',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                          builder: (_) => EditProfileScreen(user: u)));
                  if (changed == true) setState(() => _key = UniqueKey());
                },
              ),
            ]),
            body: NestedScrollView(
              headerSliverBuilder: (_, __) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Column(children: [
                      UserAvatar(
                          image: u['image'] as String?, name: name, size: 92),
                      const SizedBox(height: 10),
                      Text(name,
                          style: Theme.of(context).textTheme.headlineSmall),
                      if (u['username'] != null)
                        Text('@${u['username']}',
                            style: const TextStyle(color: Brand.muted)),
                      if ('${u['bio'] ?? ''}'.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('${u['bio']}',
                                textAlign: TextAlign.center)),
                      const SizedBox(height: 12),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _Fig('${bundle.posts.length}', 'Posts'),
                            _Fig('${counts['followers'] ?? 0}', 'Followers',
                                onTap: () => push(
                                    context,
                                    FollowListScreen(
                                        userId: me, followers: true))),
                            _Fig('${counts['following'] ?? 0}', 'Following',
                                onTap: () => push(
                                    context,
                                    FollowListScreen(
                                        userId: me, followers: false))),
                          ]),
                    ]),
                  ),
                ),
                const SliverToBoxAdapter(
                    child: TabBar(tabs: [
                  Tab(text: 'Posts'),
                  Tab(text: 'Trips'),
                  Tab(text: 'Saved')
                ])),
              ],
              body: TabBarView(children: [
                bundle.posts.isEmpty
                    ? const EmptyView(
                        icon: Icons.photo_outlined,
                        title: 'No posts yet',
                        message: 'Share a trip from the Community tab.')
                    : ListView(children: [
                        for (final p in bundle.posts)
                          PostCard(
                              post: p,
                              bundle: bundle,
                              currentUserId: me,
                              onDeleted: () =>
                                  setState(() => _key = UniqueKey())),
                      ]),
                plans.isEmpty
                    ? const EmptyView(
                        icon: Icons.work_outline_rounded,
                        title: 'No saved trips yet',
                        message: 'Save one from the trip cart.')
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [for (final p in plans) _PlanCard(plan: p)]),
                SavedTabs(savedTrips: saved),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _Fig extends StatelessWidget {
  const _Fig(this.value, this.label, {this.onTap});
  final String value, label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(children: [
            Text(value,
                style: const TextStyle(
                    fontFamily: Brand.serif,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            Text(label,
                style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
          ]),
        ),
      );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final Map<String, dynamic> plan;
  @override
  Widget build(BuildContext context) {
    final items = _maps(plan['items']);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        shape: const Border(),
        title: Text('${plan['name']}',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(
            '${plan['days']} days · ${plan['travellers']} travellers · ${rupees(_n(plan['totalBudget']).round())}'),
        children: [
          for (final d in items)
            ListTile(
              leading: AnyImage(d['imageUrl'] as String?,
                  width: 48, height: 48, radius: 8),
              title: Text('${d['name']}'),
              subtitle: Text('${d['state'] ?? ''}'),
              onTap: () => push(
                  context,
                  DestinationDetailScreen(
                      slug: '${d['slug']}', title: '${d['name']}')),
            ),
        ],
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user});
  final Map<String, dynamic> user;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name =
      TextEditingController(text: '${widget.user['name'] ?? ''}');
  late final _username =
      TextEditingController(text: '${widget.user['username'] ?? ''}');
  late final _bio = TextEditingController(text: '${widget.user['bio'] ?? ''}');
  String? _image;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await Api.instance.rpc('profile.updateProfile', [
        {
          'name': _name.text.trim(),
          'username': _username.text.trim(),
          'bio': _bio.text.trim(),
          if (_image != null) 'image': _image
        },
      ]);
      if (!mounted) return;
      await context.read<AuthState>().refreshUser();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile'), actions: [
          TextButton(
              onPressed: _busy ? null : _save, child: const Text('Save')),
        ]),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final p = await pickPhotos(max: 1, maxDim: 512, quality: 80);
                if (p.isNotEmpty) setState(() => _image = p.first);
              },
              child: Stack(children: [
                UserAvatar(
                    image: _image ?? widget.user['image'] as String?,
                    name: _name.text,
                    size: 104),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(Icons.photo_camera_rounded,
                        size: 16, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(
              controller: _username,
              decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixText: '@',
                  helperText: '3–30 letters, numbers, . or _')),
          const SizedBox(height: 12),
          TextField(
              controller: _bio,
              maxLength: 300,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Bio')),
        ]),
      );
}

// ───────────────────────────── Settings ─────────────────────────────

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _location;

  @override
  void initState() {
    super.initState();
    if (context.read<AuthState>().signedIn) {
      Api.instance.rpc('consent.getMyConsentStatus').then((r) {
        if (mounted) {
          setState(() => _location = _map(r)['locationAllowed'] == true);
        }
      }).ignore();
    }
  }

  Future<void> _delete(AuthState auth) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
        title: const Text('Delete your account?'),
        content: const Text(
            'This permanently deletes your account, saved places, trips, posts and messages. It cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await auth.deleteAccount();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (user != null) ...[
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Edit profile'),
                subtitle: Text(user.phone ?? user.email ?? ''),
                onTap: () async {
                  final data = _map(await Api.instance.rpc('q.myProfile'));
                  if (context.mounted) {
                    push(context, EditProfileScreen(user: _map(data['user'])));
                  }
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.location_on_outlined),
                title: const Text('Use my location'),
                subtitle:
                    const Text('For nearby places, distances and weather'),
                value: _location ?? false,
                onChanged: _location == null
                    ? null
                    : (v) async {
                        setState(() => _location = v);
                        try {
                          await Api.instance
                              .rpc('consent.setLocationConsent', [v]);
                        } catch (e) {
                          if (context.mounted) toast(context, '$e');
                        }
                      },
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Column(children: [
            ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy policy'),
                onTap: () => _web('/privacy')),
            ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Terms of service'),
                onTap: () => _web('/terms')),
            ListTile(
                leading: const Icon(Icons.lightbulb_outline_rounded),
                title: const Text('Suggest a festival'),
                onTap: () => push(context, const FestivalSuggestScreen())),
          ]),
        ),
        if (user != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Column(children: [
              ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Log out'),
                  onTap: () => auth.logout()),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined,
                    color: Colors.redAccent),
                title: const Text('Delete account',
                    style: TextStyle(
                        color: Colors.redAccent, fontWeight: FontWeight.w600)),
                onTap: () => _delete(auth),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

// ───────────────────────────── Trip history ─────────────────────────────

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});
  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  Key _key = UniqueKey();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Trip history'), actions: [
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              try {
                await Api.instance.rpc('longTrips.clearTripHistory');
                if (mounted) setState(() => _key = UniqueKey());
              } catch (e) {
                if (context.mounted) toast(context, '$e');
              }
            },
          ),
        ]),
        body: AsyncView<List<Map<String, dynamic>>>(
          key: _key,
          load: () async => _maps(await Api.instance.rpc('q.tripHistory')),
          builder: (context, rows, reload) => rows.isEmpty
              ? const EmptyView(
                  icon: Icons.history_rounded,
                  title: 'No trips viewed yet',
                  message: 'Road trips and plans you open show up here.')
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final h = rows[i];
                    return Dismissible(
                      key: ValueKey(h['id']),
                      direction: DismissDirection.endToStart,
                      background: Container(
                          color: Colors.redAccent,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white)),
                      onDismissed: (_) => Api.instance.rpc(
                          'longTrips.deleteTripHistoryItem',
                          [h['id']]).ignore(),
                      child: ListTile(
                        leading: Icon(
                            h['kind'] == 'long-trip'
                                ? Icons.route_rounded
                                : Icons.account_balance_wallet_rounded,
                            color: Theme.of(context).colorScheme.primary),
                        title: Text('${h['title']}'),
                        subtitle: Text(timeAgo(h['createdAt'])),
                        onTap: h['kind'] == 'long-trip' && h['refSlug'] != null
                            ? () => push(
                                context,
                                LongTripDetailScreen(
                                    slug: '${h['refSlug']}',
                                    title: '${h['title']}'))
                            : null,
                      ),
                    );
                  },
                ),
        ),
      );
}

// ───────────────────────────── Festival suggestion ─────────────────────────────

class FestivalSuggestScreen extends StatefulWidget {
  const FestivalSuggestScreen({super.key});
  @override
  State<FestivalSuggestScreen> createState() => _FestivalSuggestScreenState();
}

class _FestivalSuggestScreenState extends State<FestivalSuggestScreen> {
  final _name = TextEditingController();
  final _hub = TextEditingController();
  final _about = TextEditingController();
  DateTime? _date;
  String? _image;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _hub.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!await requireSignIn(context, reason: 'Sign in to suggest a festival.')) {
      return;
    }
    setState(() => _busy = true);
    try {
      final d = _date;
      final label = d == null
          ? null
          : MaterialLocalizations.of(context).formatMediumDate(d);
      await Api.instance.rpc('festivals.suggestFestival', [
        {
          'name': _name.text.trim(),
          if (_hub.text.trim().isNotEmpty) 'hub': _hub.text.trim(),
          if (d != null)
            'dateISO':
                '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
          if (label != null) 'dateLabel': label,
          if (_about.text.trim().isNotEmpty) 'significance': _about.text.trim(),
          if (_image != null) 'imageUrl': _image,
        }
      ]);
      if (!mounted) return;
      toast(context, 'Thanks! The Saafera team will review it.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Suggest a festival')),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: const Text('Send suggestion')),
          ),
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
              'Know a local jatre or utsav that travellers should see? Tell us and we will add it after a quick check.',
              style: TextStyle(color: Brand.muted)),
          const SizedBox(height: 16),
          TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Festival name')),
          const SizedBox(height: 12),
          TextField(
              controller: _hub,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'Where is it celebrated?')),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text(_date == null
                  ? 'Date (optional)'
                  : MaterialLocalizations.of(context).formatMediumDate(_date!)),
              onTap: () async {
                final d = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 730)));
                if (d != null) setState(() => _date = d);
              },
            ),
          ),
          const SizedBox(height: 12),
          TextField(
              controller: _about,
              minLines: 3,
              maxLines: 6,
              decoration:
                  const InputDecoration(labelText: 'What makes it special?')),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label:
                Text(_image == null ? 'Add a photo (optional)' : 'Photo added'),
            onPressed: () async {
              final p = await pickPhotos(max: 1);
              if (p.isNotEmpty) setState(() => _image = p.first);
            },
          ),
        ]),
      );
}
