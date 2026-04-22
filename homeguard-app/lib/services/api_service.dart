import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class ApiService {
  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(milliseconds: AppConfig.connectTimeoutMs),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeoutMs),
      headers: {'Content-Type': 'application/json'},
    ));

    // Auth interceptor — auto-attach JWT
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        return handler.next(error);
      },
    ));
  }

  Dio get dio => _dio;

  Future<void> setToken(String token) async {
    await _storage.write(key: 'jwt_token', value: token);
  }

  Future<String?> getToken() => _storage.read(key: 'jwt_token');

  Future<void> clearToken() => _storage.delete(key: 'jwt_token');

  // ── Auth ──────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    final res = await _dio.post('/auth/register', data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post('/auth/login', data: {'email': email, 'password': password});
    return res.data;
  }

  Future<Map<String, dynamic>> getMe() async {
    final res = await _dio.get('/auth/me');
    return res.data;
  }

  // ── Alerts ────────────────────────────────────────────────────────────────
  Future<List<dynamic>> getAlerts({String? module, String? status, int skip = 0, int limit = 50}) async {
    final res = await _dio.get('/alerts', queryParameters: {
      if (module != null) 'module': module,
      if (status != null) 'status': status,
      'skip': skip,
      'limit': limit,
    });
    return res.data;
  }

  Future<Map<String, dynamic>> getAlert(String id) async {
    final res = await _dio.get('/alerts/$id');
    return res.data;
  }

  Future<void> acknowledgeAlert(String id) async {
    await _dio.post('/alerts/$id/acknowledge');
  }

  Future<void> markFalsePositive(String id) async {
    await _dio.post('/alerts/$id/false-positive');
  }

  Future<void> deleteAlert(String id) async {
    await _dio.delete('/alerts/$id');
  }

  // ── Members ───────────────────────────────────────────────────────────────
  Future<List<dynamic>> getMembers() async {
    final res = await _dio.get('/members');
    return res.data;
  }

  Future<Map<String, dynamic>> addMember(Map<String, dynamic> data) async {
    final res = await _dio.post('/members', data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> updateMember(String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/members/$id', data: data);
    return res.data;
  }

  Future<void> deleteMember(String id) async {
    await _dio.delete('/members/$id');
  }

  // ── Zones ─────────────────────────────────────────────────────────────────
  Future<List<dynamic>> getZones() async {
    final res = await _dio.get('/zones');
    return res.data;
  }

  Future<Map<String, dynamic>> createZone(Map<String, dynamic> data) async {
    final res = await _dio.post('/zones', data: data);
    return res.data;
  }

  Future<void> deleteZone(String id) async {
    await _dio.delete('/zones/$id');
  }

  // ── Household ─────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getSettings() async {
    final res = await _dio.get('/household/settings');
    return res.data;
  }

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> data) async {
    final res = await _dio.put('/household/settings', data: data);
    return res.data;
  }

  Future<List<dynamic>> getGuardians() async {
    final res = await _dio.get('/household/guardians');
    return res.data;
  }

  Future<Map<String, dynamic>> addGuardian(Map<String, dynamic> data) async {
    final res = await _dio.post('/household/guardians', data: data);
    return res.data;
  }

  Future<void> deleteGuardian(String id) async {
    await _dio.delete('/household/guardians/$id');
  }

  // ── Stream ────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getStreamStatus() async {
    final res = await _dio.get('/stream/status');
    return res.data;
  }

  Future<void> configureStream(String url) async {
    await _dio.post('/stream/configure', data: {'source_url': url});
  }

  // ── Demo ──────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> triggerDemo(String module) async {
    final res = await _dio.post('/demo/trigger/$module');
    return res.data;
  }

  Future<Map<String, dynamic>> setDemoTimers(int intervalSeconds) async {
    final res = await _dio.post('/demo/set-timers', data: {'interval_seconds': intervalSeconds});
    return res.data;
  }

  Future<Map<String, dynamic>> getDemoStatus() async {
    final res = await _dio.get('/demo/status');
    return res.data;
  }
}
