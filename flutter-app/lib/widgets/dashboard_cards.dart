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
    final accent = c.isDark ? c.terra : Brand.green;
    final w = _w;
    final (label, icon) =
        w == null ? ('', Icons.cloud_rounded) : _describe(w.code);
    return DashCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(children: [
          // Soft sky wash so the weather card reads distinct from the others.
          if (!c.isDark)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0x99E0F2FE),
                      Color(0x00FFFFFF),
                      Color(0x80D1FAE5)
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.place_rounded, size: 14, color: accent),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(_place,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: c.ink))),
              ]),
              if (w == null)
                SizedBox(
                  height: 96,
                  child: Center(
                    child: _failed
                        ? Text('Weather unavailable',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: c.muted))
                        : SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: c.muted)),
                  ),
                )
              else ...[
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${w.temp}°C',
                              style: TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                  color: c.ink)),
                          const SizedBox(height: 6),
                          Text(label,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: c.ink)),
                          Text('Feels like ${w.feels}°',
                              style: TextStyle(fontSize: 12, color: c.muted)),
                        ]),
                  ),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: c.isDark ? c.sand : const Color(0xB3FFFFFF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, size: 36, color: accent),
                  ),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.isDark ? c.cream : const Color(0x99FFFFFF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    _Metric(
                        Icons.water_drop_outlined, 'Humidity', '${w.humidity}%',
                        accent: accent),
                    _Metric(Icons.air_rounded, 'Wind', '${w.wind} km/h',
                        accent: accent),
                    _Metric(
                        Icons.speed_rounded, 'AQI', w.aqi?.toString() ?? '—',
                        accent: accent,
                        tone: w.aqi == null ? null : _aqiColor(w.aqi!)),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.label, this.value,
      {required this.accent, this.tone});
  final IconData icon;
  final String label, value;
  final Color accent;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Column(children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: tone ?? c.ink)),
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
              child: Text('Upcoming Trips',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.ink))),
          InkWell(
            onTap: onViewAll,
            child: Text('View all →',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: c.isDark ? c.terra : const Color(0xFF047857))),
          ),
        ]),
        const SizedBox(height: 12),
        if (trips.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line)),
            child: Column(children: [
              Icon(Icons.luggage_outlined, size: 44, color: c.muted),
              const SizedBox(height: 8),
              Text('No trips yet',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.soft)),
              const SizedBox(height: 2),
              Text('Plan one and it’ll show up here.',
                  style: TextStyle(fontSize: 12, color: c.muted)),
            ]),
          )
        else
          for (final t in trips.take(3)) ...[
            Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: c.isDark
                        ? const [Color(0xFF2A2A2A), Color(0xFF141414)]
                        : const [
                            Color(0xFF34D399),
                            Color(0xFF10B981),
                            Color(0xFF15803D)
                          ],
                  ),
                ),
                child: const Text('🏞️', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${t['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: c.ink)),
                      Text(
                          _range(t['createdAt'],
                              (t['days'] as num?)?.toInt() ?? 1),
                          style: TextStyle(fontSize: 11, color: c.muted)),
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
    final (label, bg, fg) = confirmed
        ? ('Confirmed', const Color(0x2610B981), const Color(0xFF059669))
        : ('Pending', const Color(0x26F59E0B), const Color(0xFFD97706));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style:
              TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg)),
    );
  }
}
