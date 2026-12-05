import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'bangalore.dart';
import 'day_trips.dart';
import 'destinations.dart';
import 'home.dart' show push;

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  String? _error;
  List<Destination> _destinations = [];
  List<DayTrip> _dayTrips = [];
  List<CityPlace> _cityPlaces = [];
  int _request = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(v.trim()));
  }

  Future<void> _run(String q) async {
    final id = ++_request;
    if (q.length < 2) {
      setState(() {
        _destinations = [];
        _dayTrips = [];
        _cityPlaces = [];
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('/search', {'q': q});
      if (!mounted || id != _request) return;
      setState(() {
        _destinations = listOf(r['destinations'], Destination.fromJson);
        _dayTrips = listOf(r['dayTrips'], DayTrip.fromJson);
        _cityPlaces = listOf(r['cityPlaces'], CityPlace.fromJson);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _request) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _controller.text.trim();
    final empty =
        _destinations.isEmpty && _dayTrips.isEmpty && _cityPlaces.isEmpty;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _changed,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => _run(v.trim()),
            decoration: const InputDecoration(
                hintText: 'Search Saafera',
                prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: () => _run(q))
              : q.length < 2
                  ? const EmptyView(
                      icon: Icons.travel_explore_rounded,
                      title: 'Find your next trip',
                      message:
                          'Try "Hampi", "Coorg", "waterfall" or "Lalbagh".',
                    )
                  : empty
                      ? EmptyView(
                          icon: Icons.search_off_rounded,
                          title: 'Nothing found for "$q"')
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            if (_destinations.isNotEmpty) ...[
                              _heading(context, 'Destinations'),
                              for (final d in _destinations)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: DestinationTile(destination: d)),
                            ],
                            if (_dayTrips.isNotEmpty) ...[
                              _heading(context, 'One-day trips'),
                              for (final t in _dayTrips)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: ListCard(
                                    title: t.name,
                                    subtitle: t.shortDescription,
                                    imageUrl: t.imageUrl,
                                    meta: [
                                      '${t.distanceKm} km from ${t.baseCity}',
                                      duration(t.drivingMinutes)
                                    ],
                                    onTap: () => push(
                                        context,
                                        DayTripDetailScreen(
                                            slug: t.slug, title: t.name)),
                                  ),
                                ),
                            ],
                            if (_cityPlaces.isNotEmpty) ...[
                              _heading(context, 'In Bengaluru'),
                              for (final p in _cityPlaces)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: CityPlaceTile(place: p)),
                            ],
                          ],
                        ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}
