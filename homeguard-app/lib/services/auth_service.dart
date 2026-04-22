import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'api_service.dart';

class AuthService {
  final _api = ApiService();
  final _storage = const FlutterSecureStorage();

  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  Future<String?> getToken() => _storage.read(key: 'jwt_token');

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _api.login(email, password);
    await _api.setToken(data['access_token']);
    await _storage.write(key: 'current_user', value: jsonEncode(data['user']));
    return data['user'];
  }

  Future<Map<String, dynamic>> register({
    required String householdName,
    required String adminName,
    required String email,
    required String password,
    String? address,
  }) async {
    final data = await _api.register({
      'household_name': householdName,
      'admin_name': adminName,
      'email': email,
      'password': password,
      if (address != null) 'address': address,
    });
    await _api.setToken(data['access_token']);
    await _storage.write(key: 'current_user', value: jsonEncode(data['user']));
    return data['user'];
  }

  Future<Map<String, dynamic>> me() async {
    final data = await _api.getMe();
    await _storage.write(key: 'current_user', value: jsonEncode(data));
    return data;
  }

  Future<void> logout() async {
    await _api.clearToken();
    await _storage.delete(key: 'current_user');
  }
}
