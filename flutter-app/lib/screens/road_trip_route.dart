import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';
import '../util.dart';

// A curated road trip on a real map, with Google Maps links a driver can
// follow day by day. The data comes from the server's road trip route
// (OpenStreetMap pins + OSRM driving legs); see src/lib/long-trip-routes.ts.

Map<String, dynamic> _m(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _ms(Object? v) =>
    v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;

String fmtDrive(int min) {
  final h = min ~/ 60, m = min % 60;
  return h > 0 ? '$h h${m > 0 ? ' $m min' : ''}' : '$m min';
}

const _base = LatLng(12.9716, 77.5946);

class RoadTripRoute {
  RoadTripRoute(Map<String, dynamic> j)
      : stops = _ms(j['stops']),
        days = _ms(j['days']),
        geometry = (j['geometry'] is List ? j['geometry'] as List : const [])
            .whereType<List>()
            .map((p) => LatLng(_d(p[0]), _d(p[1])))
            .toList(),
        totalKm = j['totalKm'] == null ? null : _i(j['totalKm']),
        driveMin = j['driveMin'] == null ? null : _i(j['driveMin']),
        returnLeg = j['returnLeg'] == null ? null : _m(j['returnLeg']),
        fullRouteUrl = '${j['fullRouteUrl'] ?? ''}';

  final List<Map<String, dynamic>> stops;
  final List<Map<String, dynamic>> days;
  final List<LatLng> geometry;
  final int? totalKm;
  final int? driveMin;
  final Map<String, dynamic>? returnLeg;
  final String fullRouteUrl;

  static RoadTripRoute? tryParse(Object? v) =>
      v is Map && v['stops'] is List && (v['stops'] as List).isNotEmpty
          ? RoadTripRoute(Map<String, dynamic>.from(v))
          : null;

  Map<String, dynamic>? stopAt(int day, int item) {
    for (final s in stops) {
      if (_i(s['day']) == day && _i(s['item']) == item) return s;
    }
    return null;
  }

  Map<String, dynamic>? dayInfo(int day) {
    for (final d in days) {
      if (_i(d['day']) == day) return d;
    }
    return null;
  }

  String driverText(String title) => [
        '$title: route on Google Maps',
        for (final d in days)
          for (final n in _ms(d['navigate'])) '${n['label']}: ${n['url']}',
      ].join('\n');
}

/// Map card with day chips, a navigate button and "send to driver".
class RoadTripMapCard extends StatefulWidget {
  const RoadTripMapCard({super.key, required this.route, required this.title});
  final RoadTripRoute route;
  final String title;
  @override
  State<RoadTripMapCard> createState() => _RoadTripMapCardState();
}

class _RoadTripMapCardState extends State<RoadTripMapCard> {
  int? _day;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final r = widget.route;
    final day = _day == null ? null : r.dayInfo(_day!);
    final navs = day == null ? <Map<String, dynamic>>[] : _ms(day['navigate']);

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.paper,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Route map',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: c.ink))),
          IconButton(
            tooltip: 'Full screen',
            icon: Icon(Icons.fullscreen_rounded, color: c.soft),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text(widget.title)),
                body: RoadTripMapView(route: r, day: _day, interactive: true),
              ),
            )),
          ),
        ]),
        Text(
            'Numbered pins are the stops in order. Pick a day to highlight it.',
            style: TextStyle(fontSize: 12, color: c.muted)),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip(context, 'Whole trip', _day == null,
                () => setState(() => _day = null)),
            for (final d in r.days)
              _chip(context, 'Day ${d['day']}', _day == _i(d['day']),
                  () => setState(() => _day = _i(d['day']))),
          ]),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
              height: 260,
              child: RoadTripMapView(key: ValueKey(_day), route: r, day: _day)),
        ),
        const SizedBox(height: 10),
        if (day != null && _i(day['driveKm']) > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
                'Day ${day['day']}: about ${day['driveKm']} km of driving, ${fmtDrive(_i(day['driveMin']))}',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: c.soft)),
          ),
        if (day == null)
          _navButton(context, 'Open whole route in Google Maps', r.fullRouteUrl)
        else
          for (final n in navs)
            _navButton(context, 'Navigate ${n['label']} in Google Maps',
                '${n['url']}'),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                foregroundColor: c.ink,
                side: BorderSide(color: c.line)),
            onPressed: () => shareText(r.driverText(widget.title)),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Send day-by-day route to the driver',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
            "Each day's link starts from where the phone is, so the driver can tap it every morning. Long days are split into parts so they open on any phone.",
            style: TextStyle(fontSize: 11, color: c.muted)),
      ]),
    );
  }

  Widget _chip(BuildContext context, String label, bool on, VoidCallback tap) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: on,
        showCheckmark: false,
        onSelected: (_) => tap(),
        selectedColor: c.forest,
        backgroundColor: c.paper,
        side: BorderSide(color: on ? c.forest : c.line),
        labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: on ? c.onForest : c.ink),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4))),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

Widget _navButton(BuildContext context, String label, String url) {
  final c = context.c;
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
            backgroundColor: c.forest,
            foregroundColor: c.onForest,
            minimumSize: const Size.fromHeight(48)),
        onPressed: url.isEmpty ? null : () => openUrl(context, url),
        icon: const Icon(Icons.navigation_rounded, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    ),
  );
}

/// The map itself: OpenStreetMap tiles, the driving line and numbered pins.
class RoadTripMapView extends StatelessWidget {
  const RoadTripMapView(
      {super.key, required this.route, this.day, this.interactive = false});
  final RoadTripRoute route;
  final int? day;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pins = [
      for (var i = 0; i < route.stops.length; i++)
        (
          n: i + 1,
          day: _i(route.stops[i]['day']),
          at: LatLng(_d(route.stops[i]['lat']), _d(route.stops[i]['lng'])),
          name: '${route.stops[i]['name']}'
        ),
    ];
    final focus = day == null
        ? pins.map((p) => p.at).toList()
        : pins.where((p) => p.day == day).map((p) => p.at).toList();
    final fit = [
      ...(focus.isEmpty ? pins.map((p) => p.at) : focus),
      if (day == null) _base
    ];
    final bounds = fit.length > 1 ? LatLngBounds.fromPoints(fit) : null;

    return FlutterMap(
      options: MapOptions(
        initialCenter: fit.isNotEmpty ? fit.first : _base,
        initialZoom: 10,
        initialCameraFit: bounds == null
            ? null
            : CameraFit.bounds(
                bounds: bounds, padding: const EdgeInsets.all(36)),
        interactionOptions: InteractionOptions(
            flags: interactive
                ? InteractiveFlag.all & ~InteractiveFlag.rotate
                : InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom),
      ),
      children: [
        TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.saafera.app'),
        if (route.geometry.length > 1)
          PolylineLayer(polylines: [
            Polyline(
                points: route.geometry,
                strokeWidth: 4.5,
                color: c.forest.withAlpha(200)),
          ]),
        MarkerLayer(markers: [
          Marker(
            point: _base,
            width: 22,
            height: 22,
            child: Container(
                decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3))),
          ),
          for (final p in pins)
            Marker(
              point: p.at,
              width: 30,
              height: 30,
              child: Tooltip(
                message: '${p.n}. ${p.name} (Day ${p.day})',
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: day != null && p.day == day
                        ? const Color(0xFFF59E0B)
                        : c.forest,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 4,
                          offset: Offset(0, 1))
                    ],
                  ),
                  child: Text('${p.n}',
                      style: TextStyle(
                          color: day != null && p.day == day
                              ? Colors.white
                              : c.onForest,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ),
        ]),
        const SimpleAttributionWidget(
            source: Text('OpenStreetMap contributors')),
      ],
    );
  }
}

/// One pinned stop in the day-by-day plan: drive from the last stop, details
/// from Saafera's catalogue when it knows the place, and directions.
class RoadTripStopTile extends StatelessWidget {
  const RoadTripStopTile({super.key, required this.text, required this.stop});
  final String text;
  final Map<String, dynamic> stop;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = stop['place'] is Map ? _m(stop['place']) : null;
    final km = stop['driveKm'] == null ? null : _d(stop['driveKm']);
    final image = p?['image'] as String?;
    final fee = _i(p?['entryFee']);
    final hours = _i(p?['hours']);
    final lat = _d(stop['lat']), lng = _d(stop['lng']);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: c.cream,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (km != null && km > 0.5)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.directions_car_rounded, size: 14, color: c.muted),
              const SizedBox(width: 4),
              Text(
                  '${km.round()} km · ${fmtDrive(_i(stop['driveMin']))} from the last stop',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: c.muted)),
            ]),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (image != null && image.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Image.network(image,
                    width: 72,
                    height: 58,
                    fit: BoxFit.cover,
                    cacheWidth: 216,
                    errorBuilder: (_, __, ___) => const SizedBox(width: 0)),
              ),
            ),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 6, top: 1),
                  decoration:
                      BoxDecoration(color: c.forest, shape: BoxShape.circle),
                  child: Text('${_i(stop['n'])}',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: c.onForest)),
                ),
                Expanded(
                    child: Text(text,
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: c.ink))),
              ]),
              if ((p?['summary'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('${p!['summary']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.soft)),
                ),
              if ((p?['timings'] ?? '').toString().isNotEmpty ||
                  hours > 0 ||
                  fee > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    [
                      if ((p?['timings'] ?? '').toString().isNotEmpty)
                        '${p!['timings']}',
                      if (hours > 0) 'about $hours h here',
                      if (fee > 0) '₹$fee entry',
                    ].join(' · '),
                    style: TextStyle(fontSize: 11, color: c.muted),
                  ),
                ),
              const SizedBox(height: 6),
              TextButton.icon(
                style: TextButton.styleFrom(
                    foregroundColor: c.forest,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 34),
                    visualDensity: VisualDensity.compact),
                onPressed: () => openUrl(context,
                    'https://www.google.com/maps/dir/?api=1&travelmode=driving&destination=$lat,$lng'),
                icon: const Icon(Icons.navigation_rounded, size: 15),
                label: const Text('Directions',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}
