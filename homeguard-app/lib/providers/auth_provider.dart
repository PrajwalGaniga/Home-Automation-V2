import 'package:flutter/material.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final _auth = AuthService();

  AuthStatus _status = AuthStatus.unknown;
  Map<String, dynamic>? _user;
  String? _error;

  AuthStatus get status => _status;
  Map<String, dynamic>? get user => _user;
  String? get error => _error;
  bool get isAdmin => _user?['role'] == 'admin';
  String get householdId => _user?['household_id'] ?? '';
  String get householdName => _user?['household_name'] ?? 'HomeGuard';

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    final token = await _auth.getToken();
    if (token != null) {
      try {
        _user = await _auth.me();
        _status = AuthStatus.authenticated;
      } catch (_) {
        await _auth.logout();
        _status = AuthStatus.unauthenticated;
      }
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _error = null;
    try {
      _user = await _auth.login(email, password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String householdName,
    required String adminName,
    required String email,
    required String password,
    String? address,
  }) async {
    _error = null;
    try {
      _user = await _auth.register(
        householdName: householdName,
        adminName: adminName,
        email: email,
        password: password,
        address: address,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
