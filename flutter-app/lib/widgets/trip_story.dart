import 'package:flutter/material.dart';

import '../theme.dart';
import '../util.dart';
import 'media.dart';

// The planner's "trip story": the same plan told as chapters, with every
// number taken from the real plan (ported from the website's quest/story-text.ts).

enum _Kind { temple, waterfall, water, hill, fort, wild, food, shop, wander }

final _rules = <(RegExp, _Kind)>[
  (RegExp(r'waterfall|falls?\b|cascade'), _Kind.waterfall),
  (
    RegExp(
        r'temple|mandir|church|mosque|masjid|gurudwara|basilica|shrine|dargah|pilgrim|devasthana|ashram|\bmath\b'),
    _Kind.temple
  ),
  (
    RegExp(
        r'lake|dam\b|river|reservoir|backwater|\btank\b|kere|beach|coast|\bsea\b|island'),
    _Kind.water
  ),
  (
    RegExp(
        r'hill|peak|trek|mountain|ghat|view ?point|betta|giri|valley|pass\b|summit|sunrise|sunset'),
    _Kind.hill
  ),
  (
    RegExp(
        r'fort|palace|heritage|museum|monument|ruins|tomb|castle|archaeolog|histor'),
    _Kind.fort
  ),
  (
    RegExp(
        r'wildlife|safari|national park|sanctuary|\bzoo\b|forest|reserve|tiger|elephant|bird|nature|garden|\bpark\b'),
    _Kind.wild
  ),
  (
    RegExp(
        r'restaurant|caf[eé]|food|dhaba|bakery|eatery|\bhotel\b|\bmess\b|kitchen|biryani|dosa|coffee|tiffin'),
    _Kind.food
  ),
  (RegExp(r'mall|market|shopping|bazaar|emporium'), _Kind.shop),
];

_Kind _kindOf(String category, String name) {
  final t = '$category $name'.toLowerCase();
  for (final (re, k) in _rules) {
    if (re.hasMatch(t)) return k;
  }
  return _Kind.wander;
}

const _emoji = {
  _Kind.temple: '🛕',
  _Kind.waterfall: '💦',
  _Kind.water: '🌊',
  _Kind.hill: '⛰️',
  _Kind.fort: '🏰',
  _Kind.wild: '🌿',
  _Kind.food: '🍛',
  _Kind.shop: '🛍️',
  _Kind.wander: '📍',
};

const _label = {
  _Kind.temple: 'A quiet blessing',
  _Kind.waterfall: 'A wild water-song',
  _Kind.water: 'A still, shining place',
  _Kind.hill: 'A climb with a view',
  _Kind.fort: 'A page of history',
  _Kind.wild: 'A green hush',
  _Kind.food: 'A delicious detour',
  _Kind.shop: 'A market maze',
  _Kind.wander: 'A happy surprise',
};

const _teddy = {
  _Kind.temple: [
    'Teddy tiptoes in as the bells hum. {name} feels hushed and golden.',
    'At {name}, Teddy lights a tiny wish and the lantern glows a little brighter.',
    'Incense, bells and cool stone floors: {name} slows the whole world down.',
  ],
  _Kind.waterfall: [
    'The roar of {name} reaches Teddy long before the mist does. He grins and gets soaked.',
    'Rainbows hide in the spray at {name}; Teddy chases every single one.',
    'Teddy stands at {name} and forgets, for one whole minute, to speak.',
  ],
  _Kind.water: [
    'At {name}, Teddy skips stones and the water skips right back.',
    '{name} shimmers like spilled coins, a perfect place to sit and do nothing.',
    'Teddy dips his paws into {name} and declares it the best seat in the house.',
  ],
  _Kind.hill: [
    'The path to {name} winds up and up; the view says it was worth every step.',
    'Teddy plants his lantern on top of {name} and the whole valley glows.',
    'Wind, sky and one very small bear at {name}. Heaven.',
  ],
  _Kind.fort: [
    '{name} remembers kings and cannon-fire; Teddy salutes the old stones.',
    'Juno traces the walls of {name} on her map while Teddy hunts for secret doors.',
    'Every arch at {name} has a story. Teddy collects as many as he can carry.',
  ],
  _Kind.wild: [
    'Something rustles in the green around {name}. Teddy whispers; Pip hoots softly back.',
    'At {name}, the forest keeps its own time, and Teddy happily keeps it too.',
    'Leaves, birdsong and dappled light at {name}. Nobody checks the clock.',
  ],
  _Kind.food: [
    "Stop! {name} smells far too good to pass. Teddy's tummy votes yes, loudly.",
    'A table, a hot plate and {name}: the finest chapter of the day.',
    'Teddy declares {name} the official snack stop of the expedition.',
  ],
  _Kind.shop: [
    '{name} is a maze of colour; Teddy leaves with one more souvenir than planned.',
    'Juno haggles, Pip winces, Teddy points at everything in {name}.',
    'Bells, bangles and bargains: {name} is a small festival of its own.',
  ],
  _Kind.wander: [
    'Teddy wanders into {name} and the road quietly rewrites the day.',
    '{name} was never on a postcard, which makes it perfect.',
    'Juno marks {name} with a tiny star; Teddy marks it with a happy sigh.',
  ],
};

const _dayNames = [
  'The First Dawn',
  'The Second Sun',
  'The Third Horizon',
  'The Fourth Sky',
  'The Fifth Light',
  'The Sixth Wind',
  'The Seventh Star'
];

String _km(num km) =>
    km < 10 ? '${km.toStringAsFixed(1)} km' : '${km.round()} km';

/// The plan as a story: chapters grouped by day, then a summary.
class TripStory extends StatelessWidget {
  const TripStory(
      {super.key,
      required this.stops,
      required this.days,
      required this.hours,
      required this.people,
      required this.totalCost,
      required this.totalKm});
  final List<Map<String, dynamic>> stops;
  final int days;
  final num hours;
  final int people;
  final num totalCost;
  final num totalKm;

  /// Splits stops across days by cumulative time (same rule as the website).
  List<int> _dayOf() {
    final perDay =
        (hours * 60 / (days < 1 ? 1 : days)).clamp(60, double.infinity);
    var cum = 0.0;
    return [
      for (final s in stops)
        () {
          final d = (cum / perDay).floor().clamp(0, days - 1);
          cum += ((s['arrivalMinutesFromPrev'] as num?) ?? 0) +
              ((s['idealMinutes'] as num?) ?? 0);
          return d;
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dayOf = _dayOf();
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
          '${stops.length} ${stops.length == 1 ? 'chapter' : 'chapters'} · ${_km(totalKm)} of road · ${rupees(totalCost.round())} for $people traveller${people == 1 ? '' : 's'}',
          style: const TextStyle(color: Brand.muted)),
      for (var i = 0; i < stops.length; i++) ...[
        if (i == 0 || dayOf[i] != dayOf[i - 1])
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
            child: Text(
                'Day ${dayOf[i] + 1} · ${dayOf[i] < _dayNames.length ? _dayNames[dayOf[i]] : 'Day ${dayOf[i] + 1}'}',
                style: t.titleLarge),
          ),
        () {
          final s = stops[i];
          final name = '${s['name']}';
          final kind = _kindOf('${s['category'] ?? ''}', name);
          final lines = _teddy[kind]!;
          final km = (s['arrivalKmFromPrev'] as num?) ?? 0;
          final mins = ((s['arrivalMinutesFromPrev'] as num?) ?? 0).round();
          final image = s['imageUrl'] as String?;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (image != null) AnyImage(image, height: 140),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${_emoji[kind]}  Chapter ${i + 1} · ${_label[kind]}',
                              style: const TextStyle(
                                  color: Brand.muted,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(name, style: t.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                              '🐻 ${lines[i % lines.length].replaceAll('{name}', name)}',
                              style: const TextStyle(height: 1.45)),
                          const SizedBox(height: 8),
                          Text(
                            km > 0.05
                                ? '🦊 ${_km(km)} · ${duration(mins)} from the last stop'
                                : '🦊 Right where we are',
                            style: const TextStyle(
                                color: Brand.muted, fontSize: 12.5),
                          ),
                        ]),
                  ),
                ]),
          );
        }(),
      ],
      Card(
        color: Theme.of(context).colorScheme.primary.withAlpha(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
              "🦉 Pip's ledger: ${rupees(totalCost.round())} in all, about ${rupees((totalCost / (people < 1 ? 1 : people)).round())} each. Every rupee is counted from the real plan.",
              style: const TextStyle(height: 1.45)),
        ),
      ),
    ]);
  }
}
