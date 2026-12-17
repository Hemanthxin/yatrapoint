import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light or Dark (pure black). Light is the default; the choice is remembered.
class ThemeController extends ChangeNotifier {
  ThemeController._(this._mode);

  static const _key = 'theme-mode';
  ThemeMode _mode;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  /// Reads the saved choice before the first frame, so there is no flash of
  /// the wrong theme on launch.
  static Future<ThemeController> create() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ThemeController._(
          prefs.getString(_key) == 'dark' ? ThemeMode.dark : ThemeMode.light);
    } catch (_) {
      return ThemeController._(ThemeMode.light);
    }
  }

  Future<void> setDark(bool dark) async {
    final next = dark ? ThemeMode.dark : ThemeMode.light;
    if (next == _mode) return;
    _mode = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, dark ? 'dark' : 'light');
    } catch (_) {
      // The theme still switches for this session.
    }
  }

  Future<void> toggle() => setDark(!isDark);
}
