import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The trip cart: places picked to visit together, kept on the phone
/// (like the website, which keeps it in the browser). Ids match the website:
/// "dest-<placeId>" for destinations, "nearby-<placeId>" for day trips.
class CartState extends ChangeNotifier {
  static const _key = 'trip-cart';
  final List<Map<String, String>> items = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      items
        ..clear()
        ..addAll((jsonDecode(raw) as List)
            .whereType<Map>()
            .map((m) => m.map((k, v) => MapEntry('$k', '$v'))));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items));
    notifyListeners();
  }

  bool contains(String id) => items.any((i) => i['id'] == id);

  /// Adds or removes; returns true when the place is now in the cart.
  Future<bool> toggle(
      {required String id,
      required String name,
      String subtitle = '',
      String kind = 'destination'}) async {
    if (contains(id)) {
      items.removeWhere((i) => i['id'] == id);
      await _save();
      return false;
    }
    items.add({'id': id, 'name': name, 'subtitle': subtitle, 'kind': kind});
    await _save();
    return true;
  }

  Future<void> remove(String id) async {
    items.removeWhere((i) => i['id'] == id);
    await _save();
  }

  Future<void> clear() async {
    items.clear();
    await _save();
  }
}
