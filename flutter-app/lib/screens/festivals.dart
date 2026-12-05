import 'package:flutter/material.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'more.dart' show FestivalSuggestScreen;

String _when(Festival f) {
  final d = f.daysUntil;
  if (d == null) return f.dateLabel;
  if (d == 0) return 'Today';
  if (d == 1) return 'Tomorrow';
  if (d > 0 && d < 60) return 'In $d days';
  return f.dateLabel;
}

class FestivalChip extends StatelessWidget {
  const FestivalChip({super.key, required this.festival});
  final Festival festival;

  @override
  Widget build(BuildContext context) {
    final f = festival;
    return SizedBox(
      width: 200,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => showFestival(context, f),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Text(f.emoji, style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, height: 1.2)),
                      const SizedBox(height: 4),
                      Text(_when(f),
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showFestival(BuildContext context, Festival f) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.emoji, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            Text(f.name,
                style: Theme.of(ctx)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${f.dateLabel}${f.hub != null ? ' · ${f.hub}' : ''}',
                style: const TextStyle(color: Brand.muted)),
            if (f.significance != null) ...[
              const SizedBox(height: 14),
              Text(f.significance!,
                  style:
                      Theme.of(ctx).textTheme.bodyLarge?.copyWith(height: 1.5)),
            ],
            const SizedBox(height: 18),
            Row(children: [
              if (f.hub != null)
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.place_outlined),
                    label: const Text('Where'),
                    onPressed: () => openDirections(ctx, name: f.hub!),
                  ),
                ),
              if (f.hub != null) const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                  onPressed: () => shareText(
                      '${f.emoji} ${f.name}: ${f.dateLabel}${f.hub != null ? ' in ${f.hub}' : ''}'),
                ),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}

class FestivalsScreen extends StatelessWidget {
  const FestivalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Festivals'), actions: [
        TextButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: const Text('Suggest'),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FestivalSuggestScreen())),
        ),
      ]),
      body: AsyncView<List<Festival>>(
        load: () async => listOf(
            (await Api.instance.get('/festivals'))['items'], Festival.fromJson),
        builder: (context, items, reload) => RefreshIndicator(
          onRefresh: reload,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final f = items[i];
              return Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: Text(f.emoji, style: const TextStyle(fontSize: 32)),
                  title: Text(f.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      [f.dateLabel, if (f.hub != null) f.hub!].join(' · ')),
                  trailing: Pill(_when(f)),
                  onTap: () => showFestival(context, f),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
