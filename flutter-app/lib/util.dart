import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

String rupees(int? value) {
  if (value == null) return '—';
  if (value == 0) return 'Free';
  final s = value.toString();
  // Indian grouping: 1,23,456
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}

String duration(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m min';
}

String titleCase(String s) => s
    .replaceAll('_', ' ')
    .replaceAll('-', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1))
    .join(' ');

Future<void> openUrl(BuildContext context, String url) async {
  final ok =
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, 'Could not open the link.');
}

/// Opens Google Maps directions to a point, or a search by name.
Future<void> openDirections(BuildContext context,
    {double? lat, double? lng, required String name}) {
  final dest =
      lat != null && lng != null ? '$lat,$lng' : Uri.encodeComponent(name);
  return openUrl(
      context, 'https://www.google.com/maps/dir/?api=1&destination=$dest');
}

Future<void> shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
