import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../config.dart';
import '../location.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'groups.dart';
import 'home.dart' show push;
import 'login.dart';
import 'social.dart';

// ───────────────────────────── Data ─────────────────────────────

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];

/// Posts plus their reactions, extra media and author badges, as the server sends them.
class FeedBundle {
  FeedBundle(Object? raw)
      : posts = _maps(_map(raw)['posts']),
        social = _map(_map(raw)['social']).map((k, v) => MapEntry(k, _map(v))),
        media = _map(_map(raw)['media']).map((k, v) => MapEntry(k, _maps(v))),
        tiers = _map(_map(raw)['tiers']).map((k, v) => MapEntry(k, '$v'));
  final List<Map<String, dynamic>> posts;
  final Map<String, Map<String, dynamic>> social;
  final Map<String, List<Map<String, dynamic>>> media;
  final Map<String, String> tiers;
}

/// Every photo/video of a post: the extra media rows, else the single photo.
List<Map<String, dynamic>> postMedia(Map<String, dynamic> post, FeedBundle b) {
  final extra = b.media[post['id']] ?? const [];
  if (extra.isNotEmpty) return extra;
  final photo = post['photoUrl'];
  return photo is String && photo.isNotEmpty
      ? [
          {'url': photo, 'kind': 'image'}
        ]
      : const [];
}

const postTypes = <(String, String, IconData)>[
  ('story', 'Trip Story', Icons.menu_book_rounded),
  ('tip', 'Travel Tip', Icons.lightbulb_outline_rounded),
  ('question', 'Question', Icons.help_outline_rounded),
  ('photo', 'Photo', Icons.image_outlined),
  ('event', 'Event', Icons.event_rounded),
];

// ───────────────────────────── Community tab ─────────────────────────────

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  int _unreadMessages = 0;
  int _unreadNotes = 0;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _counts();
    _poll = Timer.periodic(const Duration(seconds: 45), (_) => _counts());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _counts() async {
    if (!context.read<AuthState>().signedIn) return;
    try {
      final r = await Future.wait([
        Api.instance.rpc('messages.getMyUnreadMessageCount'),
        Api.instance.rpc('notifications.getMyUnreadNotificationCount'),
      ]);
      if (!mounted) return;
      setState(() {
        _unreadMessages = (r[0] as num?)?.toInt() ?? 0;
        _unreadNotes = (r[1] as num?)?.toInt() ?? 0;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Community')),
        body: EmptyView(
          icon: Icons.groups_rounded,
          title: 'Travellers sharing real trips',
          message:
              'Sign in to see stories, photos and reels from other travellers, follow them and share your own.',
          action: FilledButton(
            onPressed: () => requireSignIn(context,
                reason: 'Sign in to join the Saafera community.'),
            child: const Text('Sign in'),
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Community'),
          actions: [
            IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => push(context, const CommunitySearchScreen())),
            _Badge(
              count: _unreadNotes,
              child: IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () async {
                  await push(context, const NotificationsScreen());
                  _counts();
                },
              ),
            ),
            _Badge(
              count: _unreadMessages,
              child: IconButton(
                tooltip: 'Messages',
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                onPressed: () async {
                  await push(context, const MessagesScreen());
                  _counts();
                },
              ),
            ),
          ],
          bottom: const TabBar(tabs: [
            Tab(text: 'Feed'),
            Tab(text: 'Reels'),
            Tab(text: 'Groups')
          ]),
        ),
        body: const TabBarView(
            children: [FeedTab(), ReelsTab(), CommunitiesTab()]),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count, required this.child});
  final int count;
  final Widget child;
  @override
  Widget build(BuildContext context) => count <= 0
      ? child
      : Badge(
          label: Text(count > 9 ? '9+' : '$count'),
          offset: const Offset(-6, 6),
          child: child);
}

// ───────────────────────────── Feed ─────────────────────────────

class FeedTab extends StatefulWidget {
  const FeedTab(
      {super.key, this.communityId, this.header, this.canPost = true});
  final String? communityId;
  final Widget? header;
  final bool canPost;
  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> with AutomaticKeepAliveClientMixin {
  FeedBundle? _b;
  String? _error;
  String? _type;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.instance.rpc('q.feed', [widget.communityId]);
      if (mounted) {
        setState(() {
          _b = FeedBundle(r);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _compose() async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => ComposePostScreen(communityId: widget.communityId)),
    );
    if (posted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final b = _b;
    if (b == null) {
      return _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : const Center(child: CircularProgressIndicator());
    }
    final me = context.read<AuthState>().user?.id ?? '';
    final posts = _type == null
        ? b.posts
        : b.posts.where((p) => p['postType'] == _type).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: widget.canPost
          ? FloatingActionButton.extended(
              heroTag: 'compose-${widget.communityId}',
              onPressed: _compose,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Share'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            if (widget.header != null) widget.header!,
            if (widget.communityId == null)
              StoriesRow(bundle: b, onCompose: _compose),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [
                  ChoiceChip(
                      label: const Text('All'),
                      selected: _type == null,
                      onSelected: (_) => setState(() => _type = null)),
                  for (final (id, label, icon) in postTypes) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: Icon(icon, size: 16),
                      label: Text(label),
                      selected: _type == id,
                      onSelected: (on) =>
                          setState(() => _type = on ? id : null),
                    ),
                  ],
                ],
              ),
            ),
            if (posts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: EmptyView(
                    icon: Icons.photo_camera_back_outlined,
                    title: 'No posts yet',
                    message: 'Be the first to share a trip.'),
              ),
            for (final p in posts)
              PostCard(
                key: ValueKey(p['id']),
                post: p,
                bundle: b,
                currentUserId: me,
                onDeleted: () => setState(
                    () => b.posts.removeWhere((x) => x['id'] == p['id'])),
              ),
          ],
        ),
      ),
    );
  }
}

/// Instagram-style ring of travellers who posted in the last 24 hours.
class StoriesRow extends StatelessWidget {
  const StoriesRow({super.key, required this.bundle, required this.onCompose});
  final FeedBundle bundle;
  final VoidCallback onCompose;

  @override
  Widget build(BuildContext context) {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    final byAuthor = <String, List<Map<String, dynamic>>>{};
    for (final p in bundle.posts) {
      final t = DateTime.tryParse('${p['createdAt']}');
      if (t == null || t.isBefore(cutoff)) continue;
      byAuthor.putIfAbsent('${p['userId']}', () => []).add(p);
    }
    final me = context.read<AuthState>().user;
    final green = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        children: [
          _StoryBubble(
            label: 'Your story',
            ring: false,
            onTap: onCompose,
            child: Stack(children: [
              UserAvatar(image: me?.image, name: me?.displayName, size: 60),
              Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                    radius: 10,
                    backgroundColor: green,
                    child:
                        const Icon(Icons.add, size: 14, color: Colors.white)),
              ),
            ]),
          ),
          for (final e in byAuthor.entries.take(24))
            _StoryBubble(
              label: '${e.value.first['authorName'] ?? 'Traveller'}'
                  .split(' ')
                  .first,
              ring: true,
              onTap: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                    builder: (_) =>
                        StoryViewer(posts: e.value, bundle: bundle)),
              ),
              child: UserAvatar(
                  image: e.value.first['authorImage'] as String?,
                  name: e.value.first['authorName'] as String?,
                  size: 60),
            ),
        ],
      ),
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble(
      {required this.label,
      required this.ring,
      required this.onTap,
      required this.child});
  final String label;
  final bool ring;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: ring
                  ? const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        Color(0xFFF59E0B),
                        Color(0xFFEC4899),
                        Color(0xFF16A34A)
                      ]),
                    )
                  : null,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).scaffoldBackgroundColor),
                child: child,
              ),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5)),
          ]),
        ),
      );
}

/// Full-screen viewer for one traveller's last-24h posts.
class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.posts, required this.bundle});
  final List<Map<String, dynamic>> posts;
  final FeedBundle bundle;
  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  final _pages = PageController();
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 6), _next);
  }

  void _next() {
    if (_i < widget.posts.length - 1) {
      _pages.nextPage(
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.posts.first;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.posts.length,
            onPageChanged: (i) {
              setState(() => _i = i);
              _arm();
            },
            itemBuilder: (_, i) {
              final p = widget.posts[i];
              final media = postMedia(p, widget.bundle);
              return GestureDetector(
                onTapUp: (d) {
                  final w = MediaQuery.sizeOf(context).width;
                  if (d.localPosition.dx > w / 2) {
                    _next();
                  } else if (_i > 0) {
                    _pages.previousPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut);
                  }
                },
                child: Stack(fit: StackFit.expand, children: [
                  if (media.isNotEmpty)
                    media.first['kind'] == 'video'
                        ? VideoBox('${media.first['url']}',
                            autoplay: true, cover: true)
                        : AnyImage('${media.first['url']}', fit: BoxFit.contain)
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: context.c.heroGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 24,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p['title']}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: Brand.serif,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text('${p['description']}',
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xE6FFFFFF))),
                        ]),
                  ),
                ]),
              );
            },
          ),
          Positioned(
            left: 8,
            right: 8,
            top: 8,
            child: Column(children: [
              Row(children: [
                for (var k = 0; k < widget.posts.length; k++)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                          color:
                              k <= _i ? Colors.white : const Color(0x55FFFFFF),
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                UserAvatar(
                    image: first['authorImage'] as String?,
                    name: first['authorName'] as String?,
                    size: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      '${first['authorName'] ?? 'Traveller'}  ·  ${timeAgo(widget.posts[_i]['createdAt'])}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: 'Close',
                  color: Colors.white,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Post card ─────────────────────────────

class PostCard extends StatefulWidget {
  const PostCard(
      {super.key,
      required this.post,
      required this.bundle,
      required this.currentUserId,
      this.onDeleted});
  final Map<String, dynamic> post;
  final FeedBundle bundle;
  final String currentUserId;
  final VoidCallback? onDeleted;
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late Map<String, dynamic> _social = widget.bundle.social[widget.post['id']] ??
      {
        'counts': {'love': 0, 'wantToGo': 0, 'beenThere': 0},
        'total': 0,
        'comments': 0,
        'mine': null
      };
  int _page = 0;
  bool _heart = false;

  Map<String, dynamic> get _counts => _map(_social['counts']);
  String? get _mine => _social['mine'] as String?;

  Future<void> _react(String type) async {
    final before = Map<String, dynamic>.from(_social);
    // Optimistic update; the server's answer replaces it.
    setState(() {
      final c = Map<String, dynamic>.from(_counts);
      final prev = _mine;
      if (prev != null) {
        c[prev] = ((c[prev] as num? ?? 1) - 1).clamp(0, 1 << 30);
      }
      final next = prev == type ? null : type;
      if (next != null) c[next] = (c[next] as num? ?? 0) + 1;
      _social = {..._social, 'counts': c, 'mine': next};
    });
    try {
      final r = _map(await Api.instance
          .rpc('community.setReaction', [widget.post['id'], type]));
      if (mounted) {
        setState(() => _social = {
              ..._social,
              'counts': r['counts'] ?? _counts,
              'total': r['total'],
              'mine': r['mine']
            });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _social = before);
      toast(context, '$e');
    }
  }

  void _doubleTapLove() {
    if (_mine != 'love') _react('love');
    setState(() => _heart = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _heart = false);
    });
  }

  Future<void> _comments() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => CommentsSheet(
          postId: '${widget.post['id']}', currentUserId: widget.currentUserId),
    );
    if (n != null && mounted) {
      setState(() => _social = {..._social, 'comments': n});
    }
  }

  Future<void> _menu() async {
    final mine = widget.post['userId'] == widget.currentUserId;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share'),
              onTap: () => Navigator.pop(ctx, 'share')),
          if (!mine)
            ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('View profile'),
                onTap: () => Navigator.pop(ctx, 'profile')),
          if (mine) ...[
            ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit post'),
                onTap: () => Navigator.pop(ctx, 'edit')),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: Colors.redAccent),
              title: const Text('Delete post',
                  style: TextStyle(color: Colors.redAccent)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ]),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'share':
        shareText(
            '${widget.post['title']}\n${widget.post['description']}\n\nShared from Saafera: $kSiteUrl/community');
      case 'profile':
        push(context, PublicProfileScreen(userId: '${widget.post['userId']}'));
      case 'edit':
        final updated = await Navigator.of(context).push<Map<String, dynamic>>(
          MaterialPageRoute(builder: (_) => EditPostScreen(post: widget.post)),
        );
        if (updated != null && mounted) {
          setState(() => widget.post.addAll(updated));
        }
      case 'delete':
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete this post?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete')),
            ],
          ),
        );
        if (yes != true) return;
        try {
          await Api.instance
              .rpc('community.deleteCommunityPost', [widget.post['id']]);
          widget.onDeleted?.call();
        } catch (e) {
          if (mounted) toast(context, '$e');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final media = postMedia(p, widget.bundle);
    final tier = widget.bundle.tiers[p['userId']];
    final rating = (p['rating'] as num?)?.toInt();
    final type = postTypes.where((t) => t.$1 == p['postType']).firstOrNull;
    final t = Theme.of(context).textTheme;
    final counts = _counts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
            child: Row(children: [
              GestureDetector(
                onTap: () => push(
                    context, PublicProfileScreen(userId: '${p['userId']}')),
                child: UserAvatar(
                    image: p['authorImage'] as String?,
                    name: p['authorName'] as String?,
                    size: 38),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text('${p['authorName'] ?? 'Traveller'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        if (tier != null) ...[
                          const SizedBox(width: 6),
                          Pill(tier)
                        ],
                      ]),
                      Text(
                        [
                          timeAgo(p['createdAt']),
                          if (p['locationName'] != null) '${p['locationName']}'
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(fontSize: 12, color: Brand.muted),
                      ),
                    ]),
              ),
              IconButton(
                  tooltip: 'More',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onPressed: _menu),
            ]),
          ),
          // Media
          if (media.isNotEmpty)
            GestureDetector(
              onDoubleTap: _doubleTapLove,
              child: AspectRatio(
                aspectRatio: media.first['kind'] == 'video' ? 4 / 5 : 1,
                child: Stack(fit: StackFit.expand, children: [
                  PageView.builder(
                    itemCount: media.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => media[i]['kind'] == 'video'
                        ? VideoBox('${media[i]['url']}')
                        : AnyImage('${media[i]['url']}'),
                  ),
                  if (media.length > 1)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Pill('${_page + 1}/${media.length}', light: true),
                    ),
                  Center(
                    child: AnimatedScale(
                      scale: _heart ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: const Icon(Icons.favorite_rounded,
                          color: Colors.white,
                          size: 96,
                          shadows: [Shadow(blurRadius: 20)]),
                    ),
                  ),
                ]),
              ),
            ),
          // Text
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (type != null) ...[
                  Pill(type.$2, icon: type.$3),
                  const SizedBox(width: 8)
                ],
                if (rating != null && rating > 0)
                  Row(
                    children: List.generate(
                        5,
                        (i) => Icon(
                            i < rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: Brand.amber)),
                  ),
              ]),
              const SizedBox(height: 6),
              Text('${p['title']}', style: t.titleMedium),
              const SizedBox(height: 4),
              _ExpandableText('${p['description']}'),
            ]),
          ),
          // Reactions
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Row(children: [
              _ReactBtn(
                icon: _mine == 'love'
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _mine == 'love' ? Colors.redAccent : null,
                count: (counts['love'] as num?)?.toInt() ?? 0,
                tooltip: 'Love',
                onTap: () => _react('love'),
              ),
              _ReactBtn(
                emoji: '🎒',
                active: _mine == 'wantToGo',
                count: (counts['wantToGo'] as num?)?.toInt() ?? 0,
                tooltip: 'Want to go',
                onTap: () => _react('wantToGo'),
              ),
              _ReactBtn(
                emoji: '✅',
                active: _mine == 'beenThere',
                count: (counts['beenThere'] as num?)?.toInt() ?? 0,
                tooltip: 'Been there',
                onTap: () => _react('beenThere'),
              ),
              _ReactBtn(
                icon: Icons.mode_comment_outlined,
                count: (_social['comments'] as num?)?.toInt() ?? 0,
                tooltip: 'Comments',
                onTap: _comments,
              ),
              const Spacer(),
              if (p['latitude'] != null && p['longitude'] != null)
                IconButton(
                  tooltip: 'Directions',
                  icon: const Icon(Icons.directions_outlined),
                  onPressed: () => openDirections(context,
                      lat: double.tryParse('${p['latitude']}'),
                      lng: double.tryParse('${p['longitude']}'),
                      name: '${p['title']}'),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  const _ExpandableText(this.text);
  final String text;
  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => _open = !_open),
        child: Text(widget.text,
            maxLines: _open ? null : 3,
            overflow: _open ? null : TextOverflow.ellipsis,
            style: const TextStyle(height: 1.45)),
      );
}

class _ReactBtn extends StatelessWidget {
  const _ReactBtn(
      {this.icon,
      this.emoji,
      this.color,
      this.active = false,
      required this.count,
      required this.tooltip,
      required this.onTap});
  final IconData? icon;
  final String? emoji;
  final Color? color;
  final bool active;
  final int count;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: active
              ? BoxDecoration(
                  color: green.withAlpha(30),
                  borderRadius: BorderRadius.circular(20))
              : null,
          child: Row(children: [
            if (icon != null)
              Icon(icon, size: 22, color: color)
            else
              Text(emoji!, style: const TextStyle(fontSize: 18)),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text('$count',
                  style: const TextStyle(fontWeight: FontWeight.w700))
            ],
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────── Comments ─────────────────────────────

class CommentsSheet extends StatefulWidget {
  const CommentsSheet(
      {super.key, required this.postId, required this.currentUserId});
  final String postId;
  final String currentUserId;
  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  List<Map<String, dynamic>>? _items;
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    Api.instance.rpc('community.fetchComments', [widget.postId]).then((r) {
      if (mounted) setState(() => _items = _maps(r));
    }).catchError((Object e) {
      if (mounted) setState(() => _items = []);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = _map(await Api.instance
          .rpc('community.addComment', [widget.postId, body]));
      _text.clear();
      if (mounted && r['comment'] != null) {
        setState(() => _items = [...?_items, _map(r['comment'])]);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(String id) async {
    try {
      await Api.instance.rpc('community.deleteComment', [id]);
      if (mounted) {
        setState(() => _items = _items?.where((c) => c['id'] != id).toList());
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(items?.length);
      },
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(children: [
            Text('Comments', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Expanded(
              child: items == null
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? const EmptyView(
                          icon: Icons.mode_comment_outlined,
                          title: 'No comments yet',
                          message: 'Start the conversation.')
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (_, i) {
                            final c = items[i];
                            return ListTile(
                              leading: UserAvatar(
                                  image: c['authorImage'] as String?,
                                  name: c['authorName'] as String?,
                                  size: 36),
                              title: Text.rich(TextSpan(children: [
                                TextSpan(
                                    text: '${c['authorName'] ?? 'Traveller'}  ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                TextSpan(text: '${c['body']}'),
                              ])),
                              subtitle: Text(timeAgo(c['createdAt'])),
                              trailing: c['userId'] == widget.currentUserId
                                  ? IconButton(
                                      tooltip: 'Delete comment',
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20),
                                      onPressed: () => _delete('${c['id']}'),
                                    )
                                  : null,
                            );
                          },
                        ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                          hintText: 'Add a comment…', counterText: ''),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      tooltip: 'Send',
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send_rounded)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────── Compose / edit ─────────────────────────────

class ComposePostScreen extends StatefulWidget {
  const ComposePostScreen({super.key, this.communityId});
  final String? communityId;
  @override
  State<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends State<ComposePostScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _place = TextEditingController();
  String _type = 'story';
  int _rating = 0;
  final List<Map<String, String>> _media = [];
  (double, double)? _coords;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _addPhotos({bool camera = false}) async {
    try {
      final room = 8 -
          (_media.isNotEmpty && _media.first['kind'] == 'image'
              ? _media.length
              : 0);
      final picked = camera
          ? [if (await takePhoto() case final p?) p]
          : await pickPhotos(max: room);
      if (picked.isEmpty) return;
      setState(() {
        if (_media.isNotEmpty && _media.first['kind'] == 'video') {
          _media.clear();
        }
        _media.addAll(picked.map((u) => {'url': u, 'kind': 'image'}));
        if (_media.length > 8) _media.removeRange(8, _media.length);
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _addVideo() async {
    try {
      final v = await pickVideo();
      if (v == null) return;
      setState(() {
        _media
          ..clear()
          ..add({'url': v, 'kind': 'video'});
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _here() async {
    try {
      final p = await currentPosition();
      _coords = (p.latitude, p.longitude);
      final name = await Api.instance
          .rpc('geo.reverseGeocode', [p.latitude, p.longitude]);
      if (mounted && name is String && name.isNotEmpty) {
        setState(() => _place.text = name);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _submit() async {
    if (_title.text.trim().length < 2) {
      return toast(context, 'Add the place name.');
    }
    if (_desc.text.trim().isEmpty) {
      return toast(context, 'Write a few words about it.');
    }
    setState(() => _busy = true);
    try {
      await Api.instance.rpc('community.submitCommunityPost', [
        {
          'title': _title.text.trim(),
          'description': _desc.text.trim(),
          if (_rating > 0) 'rating': _rating,
          'media': _media,
          if (_coords != null) 'latitude': '${_coords!.$1}',
          if (_coords != null) 'longitude': '${_coords!.$2}',
          if (_place.text.trim().isNotEmpty) 'locationName': _place.text.trim(),
          if (widget.communityId != null) 'communityId': widget.communityId,
          'postType': _type,
        }
      ]);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Share a trip'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Post'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (id, label, icon) in postTypes)
              ChoiceChip(
                  avatar: Icon(icon, size: 16),
                  label: Text(label),
                  selected: _type == id,
                  onSelected: (_) => setState(() => _type = id)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            height: 110,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (var i = 0; i < _media.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 110,
                        height: 110,
                        child: _media[i]['kind'] == 'video'
                            ? const ColoredBox(
                                color: Colors.black,
                                child: Center(
                                    child: Icon(Icons.videocam_rounded,
                                        color: Colors.white, size: 36)))
                            : AnyImage(_media[i]['url']),
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _media.removeAt(i)),
                        child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Color(0x99000000),
                            child: Icon(Icons.close,
                                size: 14, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
              _AddTile(
                  icon: Icons.photo_library_outlined,
                  label: 'Photos',
                  onTap: _addPhotos),
              _AddTile(
                  icon: Icons.photo_camera_outlined,
                  label: 'Camera',
                  onTap: () => _addPhotos(camera: true)),
              _AddTile(
                  icon: Icons.videocam_outlined,
                  label: 'Video',
                  onTap: _addVideo),
            ]),
          ),
          const SizedBox(height: 6),
          const Text('Up to 8 photos, or one short video (under 3 MB).',
              style: TextStyle(fontSize: 12, color: Brand.muted)),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
                hintText: 'Place name', prefixIcon: Icon(Icons.place_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            minLines: 4,
            maxLines: 10,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                hintText:
                    'Tell travellers about it: tips, costs, best time to go…'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _place,
            decoration: InputDecoration(
              hintText: 'Location (optional)',
              prefixIcon: const Icon(Icons.map_outlined),
              suffixIcon: IconButton(
                  tooltip: 'Use my location',
                  icon: const Icon(Icons.my_location_rounded),
                  onPressed: _here),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            const Text('Your rating',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i star${i == 1 ? '' : 's'}',
                onPressed: () => setState(() => _rating = _rating == i ? 0 : i),
                icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: Brand.amber,
                    size: 30),
              ),
          ]),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 96,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Theme.of(context).dividerTheme.color ?? Brand.sand,
                  width: 1.4),
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

class EditPostScreen extends StatefulWidget {
  const EditPostScreen({super.key, required this.post});
  final Map<String, dynamic> post;
  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late final _title = TextEditingController(text: '${widget.post['title']}');
  late final _desc =
      TextEditingController(text: '${widget.post['description']}');
  late final _place =
      TextEditingController(text: '${widget.post['locationName'] ?? ''}');
  late int _rating = (widget.post['rating'] as num?)?.toInt() ?? 0;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final r = _map(await Api.instance.rpc('community.updateCommunityPost', [
        widget.post['id'],
        {
          'title': _title.text.trim(),
          'description': _desc.text.trim(),
          'rating': _rating == 0 ? null : _rating,
          'locationName': _place.text.trim().isEmpty ? null : _place.text.trim()
        },
      ]));
      if (mounted) {
        Navigator.of(context).pop(r['post'] is Map ? _map(r['post']) : null);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit post'), actions: [
          TextButton(
              onPressed: _busy ? null : _save, child: const Text('Save')),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
              controller: _title,
              decoration: const InputDecoration(hintText: 'Place name')),
          const SizedBox(height: 12),
          TextField(
              controller: _desc,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(hintText: 'Description')),
          const SizedBox(height: 12),
          TextField(
              controller: _place,
              decoration: const InputDecoration(hintText: 'Location')),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                onPressed: () => setState(() => _rating = _rating == i ? 0 : i),
                icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: Brand.amber,
                    size: 30),
              ),
          ]),
        ]),
      );
}

// ───────────────────────────── Reels ─────────────────────────────

class ReelsTab extends StatefulWidget {
  const ReelsTab({super.key});
  @override
  State<ReelsTab> createState() => _ReelsTabState();
}

class _ReelsTabState extends State<ReelsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncView<FeedBundle>(
      load: () async => FeedBundle(await Api.instance.rpc('q.reels')),
      builder: (context, b, reload) {
        final videos = b.posts
            .where((p) => postMedia(p, b).any((m) => m['kind'] == 'video'))
            .toList();
        if (videos.isEmpty) {
          return const EmptyView(
              icon: Icons.slow_motion_video_rounded,
              title: 'No reels yet',
              message: 'Share a short trip video to start.');
        }
        return PageView.builder(
          scrollDirection: Axis.vertical,
          itemCount: videos.length,
          itemBuilder: (_, i) {
            final p = videos[i];
            final v = postMedia(p, b).firstWhere((m) => m['kind'] == 'video');
            return Stack(fit: StackFit.expand, children: [
              VideoBox('${v['url']}', autoplay: true, cover: true),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xAA000000)],
                      stops: [0.6, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        UserAvatar(
                            image: p['authorImage'] as String?,
                            name: p['authorName'] as String?,
                            size: 32),
                        const SizedBox(width: 8),
                        Text('${p['authorName'] ?? 'Traveller'}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 8),
                      Text('${p['title']}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16)),
                      Text('${p['description']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xE6FFFFFF))),
                    ]),
              ),
            ]);
          },
        );
      },
    );
  }
}
