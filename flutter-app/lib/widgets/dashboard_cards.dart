import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../location.dart';
import '../theme.dart';
import 'dashboard_widgets.dart';

/// Where the traveller is, shared by the dashboard's widgets so the phone is
/// asked once. Falls back to Bengaluru when location is off.
class HomeLocation {
  HomeLocation(this.lat, this.lng, {required this.real});
  final double lat, lng;
  final bool real;

  static Future<HomeLocation>? _cached;
  static DateTime _at = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<HomeLocation> get({bool refresh = false}) {
    if (!refresh &&
        _cached != null &&
        DateTime.now().difference(_at) < const Duration(minutes: 5)) {
      return _cached!;
    }
    _at = DateTime.now();
    return _cached = () async {
      try {
        final p = await currentPosition();
        return HomeLocation(p.latitude, p.longitude, real: true);
      } catch (_) {
        return HomeLocation(12.9716, 77.5946, real: false);
      }
    }();
  }
}

class _Weather {
  _Weather(
      this.temp, this.feels, this.humidity, this.wind, this.code, this.aqi);
  final int temp, feels, humidity, wind, code;
  final int? aqi;
}

(String, IconData) _describe(int code) {
  if (code == 0) return ('Clear sky', Icons.wb_sunny_rounded);
  if (code <= 2) return ('Partly Cloudy', Icons.wb_cloudy_outlined);
  if (code == 3) return ('Overcast', Icons.cloud_rounded);
  if (code <= 48) return ('Foggy', Icons.foggy);
  if (code <= 67) return ('Rainy', Icons.water_drop_rounded);
  if (code <= 77) return ('Snowy', Icons.ac_unit_rounded);
  if (code <= 82) return ('Rain showers', Icons.umbrella_rounded);
  if (code <= 86) return ('Snow showers', Icons.ac_unit_rounded);
  return ('Thunderstorm', Icons.thunderstorm_rounded);
}

/// Live weather and air quality for the traveller's location, from the same
/// free Open-Meteo and BigDataCloud services the website uses.
class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});
  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  _Weather? _w;
  String _place = 'Your location';
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Map<String, dynamic>?> _json(String url) async {
    final r =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) return null;
    final d = jsonDecode(r.body);
    return d is Map<String, dynamic> ? d : null;
  }

  Future<void> _load() async {
    final loc = await HomeLocation.get();
    if (!mounted) return;
    try {
      final cur = (await _json(
              'https://api.open-meteo.com/v1/forecast?latitude=${loc.lat}&longitude=${loc.lng}'
              '&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code'))?[
          'current'] as Map?;
      if (cur == null) throw 'no weather';
      int? aqi;
      try {
        final a = await _json(
            'https://air-quality-api.open-meteo.com/v1/air-quality?latitude=${loc.lat}&longitude=${loc.lng}&current=us_aqi');
        final v = (a?['current'] as Map?)?['us_aqi'];
        if (v is num) aqi = v.round();
      } catch (_) {
        // Air quality is a bonus; the weather still shows without it.
      }
      int n(Object? v) => v is num ? v.round() : 0;
      if (!mounted) return;
      setState(() => _w = _Weather(
          n(cur['temperature_2m']),
          n(cur['apparent_temperature']),
          n(cur['relative_humidity_2m']),
          n(cur['wind_speed_10m']),
          n(cur['weather_code']),
          aqi));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
    try {
      final g = await _json(
          'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${loc.lat}&longitude=${loc.lng}&localityLanguage=en');
      final name = [g?['city'] ?? g?['locality'], g?['principalSubdivision']]
          .where((e) => e is String && e.isNotEmpty)
          .join(', ');
      if (mounted && name.isNotEmpty) setState(() => _place = name);
    } catch (_) {
      // Keep the default label.
    }
  }

  Color _aqiColor(int aqi) => aqi <= 50
      ? const Color(0xFF059669)
      : (aqi <= 100 ? const Color(0xFFD97706) : const Color(0xFFE11D48));

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final w = _w;
    final (label, icon) =
        w == null ? ('', Icons.cloud_rounded) : _describe(w.code);
    return DashCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Weather in $_place',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: c.muted)),
        if (w == null)
          SizedBox(
            height: 96,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(_failed ? 'Weather unavailable' : 'Checking the sky…',
                  style: TextStyle(fontSize: 14, color: c.soft)),
            ),
          )
        else ...[
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${w.temp}°', style: displayStyle(context, 72, height: 0.95)),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: displayStyle(context, 19, height: 1.15)),
                      const SizedBox(height: 2),
                      Text('Feels like ${w.feels}°',
                          style: TextStyle(fontSize: 13, color: c.muted)),
                    ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Icon(icon, size: 34, color: c.ink),
            ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            _Metric('Humidity', '${w.humidity}%'),
            _Metric('Wind', '${w.wind} km/h'),
            _Metric('Air quality', w.aqi?.toString() ?? '—',
                tone: w.aqi == null ? null : _aqiColor(w.aqi!)),
          ]),
        ],
      ]),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, {this.tone});
  final String label, value;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: tone ?? c.ink)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
      ]),
    );
  }
}

/// "Upcoming Trips": the traveller's latest plans with Confirmed / Pending.
class UpcomingTripsCard extends StatelessWidget {
  const UpcomingTripsCard(
      {super.key, required this.trips, required this.onViewAll});
  final List<Map<String, dynamic>> trips;
  final VoidCallback onViewAll;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

  String _range(Object? created, int days) {
    final start = DateTime.tryParse('$created')?.toLocal();
    if (start == null) return '';
    String f(DateTime d) => '${d.day} ${_months[d.month - 1]}';
    final end = start.add(Duration(days: days > 1 ? days - 1 : 0));
    return days > 1 ? '${f(start)} – ${f(end)}' : f(start);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return DashCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Your next trips',
                  style: displayStyle(context, 24, height: 1.1))),
          InkWell(
            onTap: onViewAll,
            child: Text('View all',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: c.terra)),
          ),
        ]),
        const SizedBox(height: 12),
        if (trips.isEmpty)
          Text('No trips yet. Plan one and it’ll show up here.',
              style: TextStyle(fontSize: 14, height: 1.5, color: c.soft))
        else
          for (final t in trips.take(3)) ...[
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${t['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: c.ink)),
                      Text(
                          _range(t['createdAt'],
                              (t['days'] as num?)?.toInt() ?? 1),
                          style: TextStyle(fontSize: 12.5, color: c.muted)),
                    ]),
              ),
              _StatusBadge(
                  confirmed: t['status'] != null && t['status'] != 'draft'),
            ]),
            if (t != trips.take(3).last) const SizedBox(height: 12),
          ],
      ]),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.confirmed});
  final bool confirmed;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Text(confirmed ? 'Confirmed' : 'Draft',
        style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: confirmed ? c.terra : c.muted));
  }
}
