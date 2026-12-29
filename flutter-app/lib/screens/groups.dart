import 'package:flutter/material.dart';

import '../api/api.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/media.dart';
import 'community.dart';
import 'home.dart' show push;
import 'social.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];

/// Communities ("Groups" tab): browse, search, join and create.
class CommunitiesTab extends StatefulWidget {
  const CommunitiesTab({super.key});
  @override
  State<CommunitiesTab> createState() => _CommunitiesTabState();
}

class _CommunitiesTabState extends State<CommunitiesTab>
    with AutomaticKeepAliveClientMixin {
  String _search = '';
  Key _key = UniqueKey();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-community',
        onPressed: () async {
          final slug = await Navigator.of(context).push<String>(
              MaterialPageRoute(builder: (_) => const CreateCommunityScreen()));
          if (slug != null && context.mounted) {
            setState(() => _key = UniqueKey());
            push(context, CommunityDetailScreen(slug: slug));
          }
        },
        icon: const Icon(Icons.group_add_rounded),
        label: const Text('New group'),
      ),
      body: AsyncView<List<Map<String, dynamic>>>(
        key: _key,
        load: () async {
          final r = await Future.wait([
            Api.instance.rpc('q.communities', [_search]),
            Api.instance.rpc('q.communityHome')
          ]);
          return [_map(r[0]), _map(r[1])];
        },
        builder: (context, data, reload) {
          final list = _maps(data[0]['communities']);
          final memberships = _map(data[0]['memberships']);
          final home = data[1];
          final stats = _map(home['stats']);
          final contributors = _maps(home['contributors']);
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  Row(children: [
                    _Stat('${stats['travellers'] ?? 0}', 'Travellers'),
                    _Stat('${stats['posts'] ?? 0}', 'Posts'),
                    _Stat('${stats['communities'] ?? 0}', 'Groups'),
                  ]),
                  const SizedBox(height: 14),
                  TextField(
                    decoration: const InputDecoration(
                        hintText: 'Search groups',
                        prefixIcon: Icon(Icons.search_rounded)),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) => setState(() {
                      _search = v.trim();
                      _key = UniqueKey();
                    }),
                  ),
                  if (contributors.isNotEmpty && _search.isEmpty) ...[
                    const SizedBox(height: 18),
                    Text('Top contributors',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 92,
                      child:
                          ListView(scrollDirection: Axis.horizontal, children: [
                        for (final c in contributors)
                          GestureDetector(
                            onTap: () => push(context,
                                PublicProfileScreen(userId: '${c['userId']}')),
                            child: SizedBox(
                              width: 78,
                              child: Column(children: [
                                UserAvatar(
                                    image: c['image'] as String?,
                                    name: c['name'] as String?,
                                    size: 54),
                                const SizedBox(height: 4),
                                Text('${c['name']}'.split(' ').first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12)),
                                Text('${c['postCount']} posts',
                                    style: const TextStyle(
                                        fontSize: 11, color: Brand.muted)),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (list.isEmpty)
                    const EmptyView(
                        icon: Icons.groups_outlined,
                        title: 'No groups found',
                        message: 'Start one for the trips you love.'),
                  for (final c in list) ...[
                    _CommunityCard(
                        community: c,
                        membership: _map(memberships[c['id']]),
                        onOpen: () async {
                          await push(context,
                              CommunityDetailScreen(slug: '${c['slug']}'));
                          reload();
                        }),
                    const SizedBox(height: 10),
                  ],
                ]),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Text(value,
                  style: TextStyle(
                      fontFamily: Brand.serif,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary)),
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Brand.muted)),
            ]),
          ),
        ),
      );
}

class _CommunityCard extends StatelessWidget {
  const _CommunityCard(
      {required this.community,
      required this.membership,
      required this.onOpen});
  final Map<String, dynamic> community;
  final Map<String, dynamic> membership;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = community;
    final status = membership.isEmpty
        ? null
        : (membership['role'] == 'owner'
            ? 'Owner'
            : membership['status'] == 'approved'
                ? 'Joined'
                : 'Requested');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Row(children: [
          SizedBox(
            width: 96,
            height: 96,
            child: c['coverImage'] != null
                ? AnyImage('${c['coverImage']}')
                : Container(
                    decoration: BoxDecoration(
                        gradient:
                            LinearGradient(colors: context.c.heroGradient)),
                    child: const Icon(Icons.groups_rounded,
                        color: Colors.white, size: 36),
                  ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${c['name']}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text('${c['description']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, color: Brand.muted)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, children: [
                      Pill('${c['memberCount']} members',
                          icon: Icons.people_alt_outlined),
                      Pill('${c['postCount'] ?? 0} posts'),
                      if (status != null)
                        Pill(status, icon: Icons.check_rounded),
                    ]),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class CommunityDetailScreen extends StatefulWidget {
  const CommunityDetailScreen({super.key, required this.slug});
  final String slug;
  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  Key _key = UniqueKey();
  bool _busy = false;

  Future<void> _act(String fn, List<Object?> args, String done) async {
    setState(() => _busy = true);
    try {
      await Api.instance.rpc(fn, args);
      if (!mounted) return;
      toast(context, done);
      setState(() => _key = UniqueKey());
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<Map<String, dynamic>>(
      key: _key,
      title: 'Group',
      load: () async =>
          _map(await Api.instance.rpc('q.community', [widget.slug])),
      builder: (context, data, reload) {
        final c = _map(data['community']);
        final status = '${data['status']}';
        final pending = _maps(data['pending']);
        final member = status == 'owner' || status == 'approved';
        final header =
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 160,
            child: c['coverImage'] != null
                ? AnyImage('${c['coverImage']}')
                : Container(
                    decoration: BoxDecoration(
                        gradient:
                            LinearGradient(colors: context.c.heroGradient)),
                    child: const Icon(Icons.groups_rounded,
                        color: Colors.white, size: 56),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['name']}',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('${c['description']}',
                  style: const TextStyle(color: Brand.muted)),
              const SizedBox(height: 10),
              Row(children: [
                Pill('${c['memberCount']} members',
                    icon: Icons.people_alt_outlined),
                const Spacer(),
                if (status == 'none')
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _act('communities.requestToJoin', [c['id']],
                            'Request sent'),
                    child: const Text('Join'),
                  )
                else if (status == 'pending')
                  const OutlinedButton(
                      onPressed: null, child: Text('Requested'))
                else if (status == 'approved')
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _act('communities.leaveCommunity', [c['id']],
                            'You left the group'),
                    child: const Text('Leave'),
                  )
                else
                  const Pill('You own this group', icon: Icons.star_rounded),
              ]),
            ]),
          ),
          if (pending.isNotEmpty)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
                      child: Text('Join requests',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    for (final r in pending)
                      ListTile(
                        leading: UserAvatar(
                            image: r['image'] as String?,
                            name: r['name'] as String?),
                        title: Text('${r['name']}'),
                        subtitle: Text(timeAgo(r['requestedAt'])),
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Approve',
                            icon: Icon(Icons.check_circle_rounded,
                                color: Theme.of(context).colorScheme.primary),
                            onPressed: () => _act(
                                'communities.approveJoinRequest',
                                [c['id'], r['userId']],
                                'Approved'),
                          ),
                          IconButton(
                            tooltip: 'Decline',
                            icon: const Icon(Icons.cancel_outlined),
                            onPressed: () => _act(
                                'communities.rejectJoinRequest',
                                [c['id'], r['userId']],
                                'Declined'),
                          ),
                        ]),
                      ),
                  ]),
            ),
          if (!member)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text('Join the group to post here.',
                  style: TextStyle(color: Brand.muted)),
            ),
        ]);
        return Scaffold(
          appBar: AppBar(title: Text('${c['name']}')),
          body: FeedTab(
              communityId: '${c['id']}', header: header, canPost: member),
        );
      },
    );
  }
}

class CreateCommunityScreen extends StatefulWidget {
  const CreateCommunityScreen({super.key});
  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  String? _cover;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final r = _map(await Api.instance.rpc('communities.createCommunity', [
        {
          'name': _name.text.trim(),
          'description': _desc.text.trim(),
          if (_cover != null) 'coverImage': _cover
        },
      ]));
      if (mounted) Navigator.of(context).pop(r['slug'] as String?);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New group')),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
                onPressed: _busy ? null : _create,
                child: const Text('Create group')),
          ),
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          GestureDetector(
            onTap: () async {
              final p = await pickPhotos(max: 1);
              if (p.isNotEmpty) setState(() => _cover = p.first);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 150,
                child: _cover != null
                    ? AnyImage(_cover)
                    : Container(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  size: 36),
                              SizedBox(height: 6),
                              Text('Add a cover photo'),
                            ]),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Group name')),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration:
                const InputDecoration(hintText: 'What is this group about?'),
          ),
          const SizedBox(height: 8),
          const Text('People ask to join and you approve them.',
              style: TextStyle(color: Brand.muted, fontSize: 12.5)),
        ]),
      );
}
