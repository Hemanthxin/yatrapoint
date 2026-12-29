import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'community.dart';
import 'groups.dart';
import 'home.dart' show push;

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];

// ───────────────────────────── Profile ─────────────────────────────

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key, required this.userId});
  final String userId;
  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  bool? _following;
  int? _followers;
  bool _busy = false;

  Future<void> _toggleFollow(bool now, int followers) async {
    setState(() => _busy = true);
    try {
      final r =
          _map(await Api.instance.rpc('follows.toggleFollow', [widget.userId]));
      if (!mounted) return;
      final f = r['following'] == true;
      setState(() {
        _following = f;
        _followers = (r['followerCount'] as num?)?.toInt() ??
            (followers + (f ? 1 : -1)).clamp(0, 1 << 30);
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthState>().user?.id ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: AsyncView<Map<String, dynamic>>(
        load: () async =>
            _map(await Api.instance.rpc('q.publicProfile', [widget.userId])),
        builder: (context, data, reload) {
          final p = _map(data['profile']);
          final counts = _map(data['counts']);
          final bundle = FeedBundle(data);
          final isMe = data['isMe'] == true;
          final following = _following ?? data['following'] == true;
          final followers =
              _followers ?? (counts['followers'] as num?)?.toInt() ?? 0;
          final name = '${p['name'] ?? p['username'] ?? 'Traveller'}';
          return RefreshIndicator(
            onRefresh: reload,
            child:
                ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(children: [
                  UserAvatar(
                      image: p['image'] as String?, name: name, size: 92),
                  const SizedBox(height: 12),
                  Text(name, style: Theme.of(context).textTheme.headlineSmall),
                  if (p['username'] != null)
                    Text('@${p['username']}',
                        style: const TextStyle(color: Brand.muted)),
                  if ((p['bio'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('${p['bio']}', textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 16),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Count('${bundle.posts.length}', 'Posts'),
                        _Count('$followers', 'Followers',
                            onTap: () => push(
                                context,
                                FollowListScreen(
                                    userId: widget.userId, followers: true))),
                        _Count('${counts['following'] ?? 0}', 'Following',
                            onTap: () => push(
                                context,
                                FollowListScreen(
                                    userId: widget.userId, followers: false))),
                      ]),
                  if (!isMe) ...[
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(
                        child: following
                            ? OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => _toggleFollow(following, followers),
                                child: const Text('Following'))
                            : FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () => _toggleFollow(following, followers),
                                child: const Text('Follow')),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18),
                          label: const Text('Message'),
                          onPressed: () => push(
                              context,
                              ThreadScreen(
                                  userId: widget.userId,
                                  name: name,
                                  image: p['image'] as String?)),
                        ),
                      ),
                    ]),
                  ],
                ]),
              ),
              const Divider(),
              if (bundle.posts.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: EmptyView(
                      icon: Icons.photo_outlined, title: 'No posts yet'),
                ),
              for (final post in bundle.posts)
                PostCard(post: post, bundle: bundle, currentUserId: me),
            ]),
          );
        },
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, {this.onTap});
  final String value, label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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

class FollowListScreen extends StatelessWidget {
  const FollowListScreen(
      {super.key, required this.userId, required this.followers});
  final String userId;
  final bool followers;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(followers ? 'Followers' : 'Following')),
        body: AsyncView<List<Map<String, dynamic>>>(
          load: () async => _maps(await Api.instance
              .rpc(followers ? 'q.followers' : 'q.following', [userId])),
          builder: (context, rows, _) => rows.isEmpty
              ? EmptyView(
                  icon: Icons.people_outline_rounded,
                  title: followers
                      ? 'No followers yet'
                      : 'Not following anyone yet')
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, i) => _UserTile(user: rows[i]),
                ),
        ),
      );
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});
  final Map<String, dynamic> user;
  @override
  Widget build(BuildContext context) {
    final name = '${user['name'] ?? user['username'] ?? 'Traveller'}';
    return ListTile(
      leading: UserAvatar(image: user['image'] as String?, name: name),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: user['username'] != null ? Text('@${user['username']}') : null,
      onTap: () => push(context, PublicProfileScreen(userId: '${user['id']}')),
    );
  }
}

// ───────────────────────────── Search ─────────────────────────────

class CommunitySearchScreen extends StatefulWidget {
  const CommunitySearchScreen({super.key});
  @override
  State<CommunitySearchScreen> createState() => _CommunitySearchScreenState();
}

class _CommunitySearchScreenState extends State<CommunitySearchScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  Map<String, dynamic>? _r;
  bool _loading = false;
  int _req = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(v.trim()));
  }

  Future<void> _run(String q) async {
    final id = ++_req;
    if (q.length < 2) return setState(() => _r = null);
    setState(() => _loading = true);
    try {
      final r = _map(await Api.instance.rpc('search.searchCommunity', [q]));
      if (mounted && id == _req) setState(() => _r = r);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted && id == _req) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthState>().user?.id ?? '';
    final r = _r;
    final users = _maps(r?['users']);
    final bundle = FeedBundle({'posts': r?['posts'], 'social': r?['social']});
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _q,
            autofocus: true,
            onChanged: _changed,
            decoration: const InputDecoration(
                hintText: 'Search travellers, posts or #hashtags',
                prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : r == null
              ? const EmptyView(
                  icon: Icons.travel_explore_rounded,
                  title: 'Find travellers and trips',
                  message: 'Try a name, a place or a #hashtag.')
              : users.isEmpty && bundle.posts.isEmpty
                  ? EmptyView(
                      icon: Icons.search_off_rounded,
                      title: 'Nothing found for "${_q.text.trim()}"')
                  : ListView(children: [
                      if (users.isNotEmpty) ...[
                        const SectionHeader('Travellers'),
                        for (final u in users) _UserTile(user: u),
                      ],
                      if (bundle.posts.isNotEmpty) ...[
                        const SectionHeader('Posts'),
                        for (final p in bundle.posts)
                          PostCard(post: p, bundle: bundle, currentUserId: me),
                      ],
                    ]),
    );
  }
}

// ───────────────────────────── Messages ─────────────────────────────

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: AsyncView<List<Map<String, dynamic>>>(
          load: () async => _maps(await Api.instance.rpc('q.conversations')),
          builder: (context, rows, reload) => rows.isEmpty
              ? const EmptyView(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'No messages yet',
                  message:
                      'Open a traveller\'s profile and tap Message to start a chat.',
                )
              : RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (_, i) {
                      final c = rows[i];
                      final unread = (c['unreadCount'] as num?)?.toInt() ?? 0;
                      return ListTile(
                        leading: UserAvatar(
                            image: c['otherUserImage'] as String?,
                            name: c['otherUserName'] as String?,
                            size: 46),
                        title: Text('${c['otherUserName'] ?? 'Traveller'}',
                            style: TextStyle(
                                fontWeight: unread > 0
                                    ? FontWeight.w800
                                    : FontWeight.w600)),
                        subtitle: Text(
                            '${c['lastFromMe'] == true ? 'You: ' : ''}${c['lastBody']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(timeAgo(c['lastCreatedAt']),
                                  style: const TextStyle(
                                      fontSize: 12, color: Brand.muted)),
                              if (unread > 0) ...[
                                const SizedBox(height: 4),
                                Badge(label: Text('$unread'))
                              ],
                            ]),
                        onTap: () async {
                          await push(
                            context,
                            ThreadScreen(
                                userId: '${c['otherUserId']}',
                                name: '${c['otherUserName'] ?? 'Traveller'}',
                                image: c['otherUserImage'] as String?),
                          );
                          reload();
                        },
                      );
                    },
                  ),
                ),
        ),
      );
}

class ThreadScreen extends StatefulWidget {
  const ThreadScreen(
      {super.key, required this.userId, required this.name, this.image});
  final String userId;
  final String name;
  final String? image;
  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final _msgs = <Map<String, dynamic>>[];
  final _text = TextEditingController();
  final _scroll = ScrollController();
  Timer? _poll;
  bool _loaded = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Same approach as the website: poll for new messages.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = _map(await Api.instance.rpc('q.thread', [widget.userId]));
      _msgs
        ..clear()
        ..addAll(_maps(r['messages']));
      Api.instance.rpc('messages.markThreadRead', [widget.userId]).ignore();
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
    if (!mounted) return;
    setState(() => _loaded = true);
    _toEnd();
  }

  Future<void> _refresh() async {
    if (!_loaded) return;
    final since = _msgs.isEmpty ? null : _msgs.last['createdAt'];
    try {
      final r = _map(await Api.instance
          .rpc('messages.refreshThread', [widget.userId, since]));
      final fresh = _maps(r['messages'])
          .where((m) => !_msgs.any((x) => x['id'] == m['id']))
          .toList();
      if (fresh.isEmpty || !mounted) return;
      setState(() => _msgs.addAll(fresh));
      Api.instance.rpc('messages.markThreadRead', [widget.userId]).ignore();
      _toEnd();
    } catch (_) {}
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = _map(await Api.instance
          .rpc('messages.sendMessage', [widget.userId, body]));
      _text.clear();
      if (r['message'] is Map) {
        setState(() => _msgs.add(_map(r['message'])));
        _toEnd();
      } else {
        await _refresh();
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthState>().user?.id;
    final green = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: () =>
              push(context, PublicProfileScreen(userId: widget.userId)),
          child: Row(children: [
            UserAvatar(image: widget.image, name: widget.name, size: 34),
            const SizedBox(width: 10),
            Flexible(child: Text(widget.name, overflow: TextOverflow.ellipsis)),
          ]),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: !_loaded
              ? const Center(child: CircularProgressIndicator())
              : _msgs.isEmpty
                  ? EmptyView(
                      icon: Icons.waving_hand_outlined,
                      title: 'Say hi to ${widget.name.split(' ').first}')
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(12),
                      itemCount: _msgs.length,
                      itemBuilder: (_, i) {
                        final m = _msgs[i];
                        final mine = m['senderId'] == me;
                        return Align(
                          alignment: mine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.75),
                            decoration: BoxDecoration(
                              color: mine
                                  ? green
                                  : Theme.of(context).cardTheme.color,
                              border: mine
                                  ? null
                                  : Border.all(
                                      color: Theme.of(context)
                                              .dividerTheme
                                              .color ??
                                          Brand.sand),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${m['body']}',
                                      style: TextStyle(
                                          color: mine ? Colors.white : null,
                                          height: 1.35)),
                                  const SizedBox(height: 2),
                                  Text(timeAgo(m['createdAt']),
                                      style: TextStyle(
                                          fontSize: 10.5,
                                          color: mine
                                              ? const Color(0xCCFFFFFF)
                                              : Brand.muted)),
                                ]),
                          ),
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
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Message…'),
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
    );
  }
}

// ───────────────────────────── Notifications ─────────────────────────────

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Api.instance.rpc('notifications.markAllNotificationsRead').ignore();
  }

  String _text(Map<String, dynamic> n) {
    final post = n['postTitle'] != null ? ' "${n['postTitle']}"' : ' your post';
    return switch (n['type']) {
      'love' => 'loved$post',
      'wantToGo' => 'wants to go to$post',
      'beenThere' => 'has been to$post',
      'comment' => 'commented on$post: ${n['commentBody'] ?? ''}',
      'follow' => 'started following you',
      'message' => 'sent you a message',
      'communityJoinRequest' =>
        'asked to join ${n['communityName'] ?? 'your community'}',
      'communityJoinApproved' =>
        'approved you to join ${n['communityName'] ?? 'the community'}',
      _ => 'interacted with you',
    };
  }

  void _open(Map<String, dynamic> n) {
    switch (n['type']) {
      case 'message':
        push(
            context,
            ThreadScreen(
                userId: '${n['actorId']}',
                name: '${n['actorName'] ?? 'Traveller'}',
                image: n['actorImage'] as String?));
      case 'communityJoinRequest' || 'communityJoinApproved':
        if (n['communitySlug'] != null) {
          push(context, CommunityDetailScreen(slug: '${n['communitySlug']}'));
        }
      default:
        push(context, PublicProfileScreen(userId: '${n['actorId']}'));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: AsyncView<List<Map<String, dynamic>>>(
          load: () async => _maps(await Api.instance.rpc('q.notifications')),
          builder: (context, rows, reload) => rows.isEmpty
              ? const EmptyView(
                  icon: Icons.notifications_none_rounded,
                  title: 'No notifications yet')
              : RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final n = rows[i];
                      return ListTile(
                        tileColor: n['read'] == true
                            ? null
                            : Theme.of(context)
                                .colorScheme
                                .primary
                                .withAlpha(14),
                        leading: UserAvatar(
                            image: n['actorImage'] as String?,
                            name: n['actorName'] as String?,
                            size: 42),
                        title: Text.rich(TextSpan(children: [
                          TextSpan(
                              text: '${n['actorName'] ?? 'Someone'} ',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          TextSpan(text: _text(n)),
                        ])),
                        subtitle: Text(timeAgo(n['createdAt'])),
                        trailing: n['postPhotoUrl'] != null
                            ? AnyImage('${n['postPhotoUrl']}',
                                width: 44, height: 44, radius: 8)
                            : null,
                        onTap: () => _open(n),
                      );
                    },
                  ),
                ),
        ),
      );
}
