import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../config.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/detail.dart';
import 'home.dart' show push;

class BangaloreScreen extends StatefulWidget {
  const BangaloreScreen({super.key});
  @override
  State<BangaloreScreen> createState() => _BangaloreScreenState();
}

class _BangaloreScreenState extends State<BangaloreScreen> {
  String? _kind;
  String _query = '';
  Timer? _debounce;
  Key _key = UniqueKey();

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Bengaluru')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cafés, parks, temples, malls…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), () {
                  if (!mounted) return;
                  setState(() {
                    _query = v.trim();
                    _key = UniqueKey();
                  });
                });
              },
            ),
          ),
          Expanded(
            child: AsyncView<Json>(
              key: _key,
              load: () => Api.instance.get(
                  '/city-places', {'q': _query.length >= 2 ? _query : null}),
              builder: (context, data, reload) {
                final all = listOf(data['items'], CityPlace.fromJson);
                final kinds = stringsOf(data['kinds']);
                final places = _kind == null
                    ? all
                    : all.where((p) => p.kind == _kind).toList();
                return Column(
                  children: [
                    if (kinds.length > 1)
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _kind == null,
                              onSelected: (_) => setState(() => _kind = null),
                            ),
                            for (final k in kinds) ...[
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text(titleCase(k)),
                                selected: _kind == k,
                                onSelected: (on) =>
                                    setState(() => _kind = on ? k : null),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Expanded(
                      child: places.isEmpty
                          ? const EmptyView(
                              icon: Icons.location_city_outlined,
                              title: 'Nothing found')
                          : RefreshIndicator(
                              onRefresh: reload,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                itemCount: places.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) =>
                                    CityPlaceTile(place: places[i]),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class CityPlaceTile extends StatelessWidget {
  const CityPlaceTile({super.key, required this.place});
  final CityPlace place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    return ListCard(
      title: p.name,
      subtitle: p.shortDescription,
      imageUrl: p.imageUrl,
      meta: [
        if (p.area != null) p.area!,
        titleCase(p.kind),
        if (p.avgCostForTwo != null) '${rupees(p.avgCostForTwo)} for two',
        if (p.rating != null) '★ ${p.rating!.toStringAsFixed(1)}',
      ],
      onTap: () =>
          push(context, CityPlaceDetailScreen(slug: p.slug, title: p.name)),
    );
  }
}

class CityPlaceDetailScreen extends StatelessWidget {
  const CityPlaceDetailScreen(
      {super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  @override
  Widget build(BuildContext context) {
    return AsyncView<Json>(
      title: title,
      load: () => Api.instance.get('/city-places/${Uri.encodeComponent(slug)}'),
      builder: (context, data, _) {
        final p = CityPlace.fromJson(data['place'] as Map<String, dynamic>);
        return DetailScaffold(
          title: p.name,
          subtitle: [p.area, p.city].whereType<String>().join(', '),
          imageUrl: p.imageUrl,
          gallery: GalleryImage.listFrom(data['gallery']),
          actions: [
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => shareText(
                  '${p.name}, ${p.city}\n$kSiteUrl/explore-bangalore/${p.slug}'),
            ),
          ],
          bottomBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: FilledButton.icon(
                icon: const Icon(Icons.directions_rounded),
                label: const Text('Directions'),
                onPressed: () => openDirections(context,
                    lat: p.lat, lng: p.lng, name: '${p.name}, ${p.city}'),
              ),
            ),
          ),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(titleCase(p.kind)),
              if (p.rating != null)
                RatingBadge(rating: p.rating!, count: p.ratingCount),
            ]),
            StatRow(stats: [
              if (p.avgCostForTwo != null)
                ('Cost for two', rupees(p.avgCostForTwo))
              else
                ('Entry', rupees(p.entryFeePerPerson)),
              ('Time needed', duration(p.idealMinutesAtPlace)),
              if (p.hours != null) ('Open', p.hours!),
            ]),
            if (p.description.isNotEmpty)
              DetailSection(title: 'About', child: BodyText(p.description)),
            if (p.openDays != null || p.tags.isNotEmpty)
              DetailSection(
                title: 'Good to know',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.openDays != null)
                      InfoTile(
                          icon: Icons.event_available_rounded,
                          label: 'Open days',
                          value: p.openDays!),
                    if (p.tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: p.tags.map((t) => Pill(t)).toList()),
                      ),
                  ],
                ),
              ),
            if (p.bookingUrl != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.confirmation_number_outlined),
                  label: const Text('Book tickets'),
                  onPressed: () => openUrl(context, p.bookingUrl!),
                ),
              ),
          ],
        );
      },
    );
  }
}
