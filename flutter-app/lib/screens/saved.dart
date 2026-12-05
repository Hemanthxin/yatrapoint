import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/auth.dart';
import '../widgets/common.dart';
import 'destinations.dart';
import 'login.dart';
import 'long_trips.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Saved')),
        body: EmptyView(
          icon: Icons.favorite_border_rounded,
          title: 'Keep your favourite places here',
          message:
              'Sign in to save destinations and road trips, and find them on any device.',
          action: FilledButton(
            onPressed: () => requireSignIn(context,
                reason: 'Sign in to see your saved places.'),
            child: const Text('Sign in'),
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Saved'),
          bottom: const TabBar(
              tabs: [Tab(text: 'Places'), Tab(text: 'Road trips')]),
        ),
        // Keyed by user so switching accounts reloads the lists.
        body: TabBarView(
          key: ValueKey(auth.user!.id),
          children: const [_SavedPlaces(), _SavedTrips()],
        ),
      ),
    );
  }
}

class _SavedPlaces extends StatefulWidget {
  const _SavedPlaces();
  @override
  State<_SavedPlaces> createState() => _SavedPlacesState();
}

class _SavedPlacesState extends State<_SavedPlaces>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncView<List<Destination>>(
      load: () async => listOf((await Api.instance.get('/favorites'))['items'],
          Destination.fromJson),
      builder: (context, items, reload) => RefreshIndicator(
        onRefresh: reload,
        child: items.isEmpty
            ? ListView(children: const [
                SizedBox(height: 80),
                EmptyView(
                  icon: Icons.favorite_border_rounded,
                  title: 'No saved places yet',
                  message: 'Tap the heart on any destination to keep it here.',
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => DestinationTile(destination: items[i]),
              ),
      ),
    );
  }
}

class _SavedTrips extends StatefulWidget {
  const _SavedTrips();
  @override
  State<_SavedTrips> createState() => _SavedTripsState();
}

class _SavedTripsState extends State<_SavedTrips>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AsyncView<List<LongTrip>>(
      load: () async => listOf(
          (await Api.instance.get('/saved-trips'))['items'], LongTrip.fromJson),
      builder: (context, items, reload) => RefreshIndicator(
        onRefresh: reload,
        child: items.isEmpty
            ? ListView(children: const [
                SizedBox(height: 80),
                EmptyView(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No saved road trips',
                  message: 'Open a road trip and tap the bookmark to save it.',
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => LongTripTile(trip: items[i]),
              ),
      ),
    );
  }
}

/// Saved places and saved road trips, for the profile's "Saved" tab.
class SavedTabs extends StatelessWidget {
  const SavedTabs({super.key, required this.savedTrips});
  final List<Map<String, dynamic>> savedTrips;

  @override
  Widget build(BuildContext context) {
    return AsyncView<List<Destination>>(
      load: () async => listOf((await Api.instance.get('/favorites'))['items'],
          Destination.fromJson),
      builder: (context, places, _) {
        final trips = savedTrips.map(LongTrip.fromJson).toList();
        if (places.isEmpty && trips.isEmpty) {
          return const EmptyView(
              icon: Icons.favorite_border_rounded,
              title: 'Nothing saved yet',
              message:
                  'Tap the heart on places and the bookmark on road trips.');
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (places.isNotEmpty) ...[
            Text('Places', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final d in places)
              Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DestinationTile(destination: d)),
          ],
          if (trips.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Road trips', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final t in trips)
              Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LongTripTile(trip: t)),
          ],
        ]);
      },
    );
  }
}
