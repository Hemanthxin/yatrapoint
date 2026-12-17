import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../location.dart';
import '../theme.dart';
import '../util.dart';

/// One place on a live trip.
class LiveStop {
  const LiveStop({required this.name, required this.lat, required this.lng});
  final String name;
  final double lat, lng;
}

/// Live trip tracking with the phone's GPS (the website's one-day-trip and
/// multi-stop "Live" pages): distance left, ETA from your real speed,
/// distance covered, and arrival at each stop in turn.
class LiveTripScreen extends StatefulWidget {
  const LiveTripScreen(
      {super.key,
      required this.title,
      required this.stops,
      this.plannedMinutes});
  final String title;
  final List<LiveStop> stops;

  /// Planned driving time to the first stop, used for ETA before you are moving.
  final int? plannedMinutes;

  @override
  State<LiveTripScreen> createState() => _LiveTripScreenState();
}

enum _Phase { ready, tracking, paused, arrived }

class _LiveTripScreenState extends State<LiveTripScreen> {
  // Real roads are longer than a straight line; same idea as the website's estimate.
  static const _roadFactor = 1.3;
  static const _arriveMeters = 200.0;

  StreamSubscription<Position>? _sub;
  _Phase _phase = _Phase.ready;
  Position? _pos;
  Position? _last;
  double _covered = 0;
  double _speedKmh = 0;
  int _next = 0;
  final _reached = <int>{};
  String? _error;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final p = await currentPosition();
      if (!mounted) return;
      setState(() {
        _pos = p;
        _last = p;
        _phase = _Phase.tracking;
        _error = null;
      });
      _sub?.cancel();
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, distanceFilter: 15),
      ).listen(_onPosition, onError: (Object e) {
        if (mounted) {
          setState(() => _error =
              'Lost the GPS signal. Tracking will resume when it is back.');
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _onPosition(Position p) {
    if (_phase != _Phase.tracking) return;
    final last = _last;
    setState(() {
      if (last != null) {
        final km =
            distanceKm(last.latitude, last.longitude, p.latitude, p.longitude);
        final hours =
            p.timestamp.difference(last.timestamp).inMilliseconds / 3600000;
        if (km < 5) _covered += km;
        if (hours > 0) {
          _speedKmh = (p.speed > 0 ? p.speed * 3.6 : km / hours)
              .clamp(0, 200)
              .toDouble();
        }
      }
      _pos = p;
      _last = p;
      final s = widget.stops[_next];
      if (distanceKm(p.latitude, p.longitude, s.lat, s.lng) * 1000 <=
          _arriveMeters) {
        _reached.add(_next);
        if (_next < widget.stops.length - 1) {
          _next++;
        } else {
          _phase = _Phase.arrived;
          _sub?.cancel();
        }
      }
    });
  }

  double _remainingKm() {
    final p = _pos;
    if (p == null) return 0;
    var km = distanceKm(p.latitude, p.longitude, widget.stops[_next].lat,
        widget.stops[_next].lng);
    for (var i = _next; i < widget.stops.length - 1; i++) {
      km += distanceKm(widget.stops[i].lat, widget.stops[i].lng,
          widget.stops[i + 1].lat, widget.stops[i + 1].lng);
    }
    return km * _roadFactor;
  }

  double _toNextKm() {
    final p = _pos;
    if (p == null) return 0;
    return distanceKm(p.latitude, p.longitude, widget.stops[_next].lat,
            widget.stops[_next].lng) *
        _roadFactor;
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.stops[_next];
    final toNext = _toNextKm();
    final remaining = _remainingKm();
    // ETA from live speed when moving; otherwise an average 40 km/h (or the plan).
    final speed = _speedKmh > 5 ? _speedKmh : 40.0;
    final etaMin = _pos == null && widget.plannedMinutes != null
        ? widget.plannedMinutes!.toDouble()
        : toNext / speed * 60;
    final eta = DateTime.now().add(Duration(minutes: etaMin.round()));
    final l = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: context.c.heroGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _PhasePill(_phase),
              const Spacer(),
              Text('Stop ${_next + 1} of ${widget.stops.length}',
                  style: const TextStyle(color: Color(0xCCFFFFFF))),
            ]),
            const SizedBox(height: 12),
            Text(
                _phase == _Phase.arrived
                    ? 'You have arrived!'
                    : 'Next: ${next.name}',
                style: const TextStyle(
                    color: Colors.white,
                    fontFamily: Brand.serif,
                    fontSize: 24,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(children: [
              _Big('${toNext.toStringAsFixed(toNext < 10 ? 1 : 0)} km',
                  'to next stop'),
              _Big(l.formatTimeOfDay(TimeOfDay.fromDateTime(eta)),
                  'ETA · ${duration(etaMin.round())}'),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _Big('${_speedKmh.round()} km/h',
                  _speedKmh > 0 ? 'live speed' : 'speed'),
              _Big('${_covered.toStringAsFixed(1)} km', 'covered'),
            ]),
            if (widget.stops.length > 1) ...[
              const SizedBox(height: 12),
              Text('${remaining.round()} km left in the whole trip',
                  style: const TextStyle(color: Color(0xCCFFFFFF))),
            ],
          ]),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const SizedBox(height: 16),
        if (_phase == _Phase.ready)
          FilledButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start live tracking'))
        else if (_phase != _Phase.arrived)
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _phase =
                    _phase == _Phase.paused ? _Phase.tracking : _Phase.paused),
                icon: Icon(_phase == _Phase.paused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded),
                label: Text(_phase == _Phase.paused ? 'Resume' : 'Pause'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => openDirections(context,
                    lat: next.lat, lng: next.lng, name: next.name),
                icon: const Icon(Icons.navigation_rounded),
                label: const Text('Navigate'),
              ),
            ),
          ]),
        if (widget.stops.length > 1 &&
            _phase != _Phase.arrived &&
            _phase != _Phase.ready)
          TextButton(
            onPressed: () => setState(() {
              _reached.add(_next);
              if (_next < widget.stops.length - 1) {
                _next++;
              } else {
                _phase = _Phase.arrived;
                _sub?.cancel();
              }
            }),
            child: const Text('Mark this stop as visited'),
          ),
        const SizedBox(height: 18),
        Text('Stops', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        for (var i = 0; i < widget.stops.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: _reached.contains(i)
                  ? Theme.of(context).colorScheme.primary
                  : i == _next
                      ? Brand.amber
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
              child: _reached.contains(i)
                  ? const Icon(Icons.check_rounded, color: Colors.white)
                  : Text('${i + 1}',
                      style: TextStyle(
                          color: i == _next ? Colors.white : null,
                          fontWeight: FontWeight.w800)),
            ),
            title: Text(widget.stops[i].name,
                style: TextStyle(
                    fontWeight:
                        i == _next ? FontWeight.w800 : FontWeight.w500)),
            subtitle: i == _next && _phase != _Phase.arrived
                ? const Text('Next stop')
                : null,
          ),
        const SizedBox(height: 8),
        const Text(
            'Keep the app open while you drive. Location is only used on this screen.',
            style: TextStyle(color: Brand.muted, fontSize: 12.5)),
      ]),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12)),
        ]),
      );
}

class _PhasePill extends StatelessWidget {
  const _PhasePill(this.phase);
  final _Phase phase;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (phase) {
      _Phase.ready => ('Ready', Colors.white24),
      _Phase.tracking => ('Live', Colors.redAccent),
      _Phase.paused => ('Paused', Colors.orange),
      _Phase.arrived => ('Arrived', Colors.deepPurpleAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (phase == _Phase.tracking) ...[
          const Icon(Icons.fiber_manual_record_rounded,
              size: 12, color: Colors.white),
          const SizedBox(width: 4)
        ],
        Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12)),
      ]),
    );
  }
}
