import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api.dart';
import '../api/models.dart';

/// Who is using the app: a signed-in traveller, a guest, or nobody yet.
class AuthState extends ChangeNotifier {
  final _api = Api.instance;

  bool ready = false;
  bool guest = false;
  AppUser? user;

  bool get signedIn => user != null;

  Future<void> init() async {
    _api.onUnauthorized = _signedOutByServer;
    await _api.loadToken();
    final prefs = await SharedPreferences.getInstance();
    guest = prefs.getBool('guest') ?? false;

    if (_api.token != null) {
      // Show the saved profile straight away so the app opens offline too.
      final cached = await _api.readStored('user');
      if (cached != null) {
        try {
          user = AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        } catch (_) {}
      }
      try {
        final r = await _api.get('/me');
        await _setUser(AppUser.fromJson(r['user'] as Map<String, dynamic>));
      } on ApiException catch (e) {
        if (e.status == 401) await _clear();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _setUser(AppUser u) async {
    user = u;
    await _api.writeStored('user', jsonEncode(u.toJson()));
  }

  Future<void> _signIn(Json r, {bool remember = true}) async {
    await _api.setToken(r['token'] as String, persist: remember);
    await _setUser(AppUser.fromJson(r['user'] as Map<String, dynamic>));
    await _setGuest(false);
    notifyListeners();
  }

  Future<void> login(String phone, String password,
      {bool remember = true}) async {
    await _signIn(
        await _api.post('/auth/login', {'phone': phone, 'password': password}),
        remember: remember);
  }

  Future<void> signup({
    required String name,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    await _signIn(await _api.post('/auth/signup', {
      'name': name,
      'phone': phone,
      'password': password,
      'confirmPassword': confirmPassword,
      'acceptedPrivacy': true,
      'acceptedTerms': true,
    }));
  }

  /// Returns how many seconds the code stays valid.
  Future<int> sendOtp(String phone) async {
    final r = await _api.post('/auth/otp/send', {'phone': phone});
    return (r['expiresInSeconds'] as num?)?.toInt() ?? 180;
  }

  Future<void> verifyOtp(String phone, String code) async {
    await _signIn(
        await _api.post('/auth/otp/verify', {'phone': phone, 'code': code}));
  }

  /// Reloads name/photo from the server (after editing the profile).
  Future<void> refreshUser() async {
    final r = await _api.get('/me');
    await _setUser(AppUser.fromJson(r['user'] as Map<String, dynamic>));
    notifyListeners();
  }

  Future<void> updateName(String name) async {
    final r = await _api.patch('/me', {'name': name});
    await _setUser(AppUser.fromJson(r['user'] as Map<String, dynamic>));
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _api.delete('/me');
    await _clear();
    notifyListeners();
  }

  Future<void> continueAsGuest() async {
    await _setGuest(true);
    notifyListeners();
  }

  Future<void> logout() async {
    await _clear();
    notifyListeners();
  }

  Future<void> _setGuest(bool v) async {
    guest = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest', v);
  }

  Future<void> _clear() async {
    user = null;
    await _api.setToken(null);
    await _api.writeStored('user', null);
    await _setGuest(false);
  }

  void _signedOutByServer() {
    if (user == null) return;
    _clear().then((_) => notifyListeners());
  }
}
