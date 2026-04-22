import 'package:flutter/material.dart';
import '../models/alert_model.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class AlertProvider extends ChangeNotifier {
  final _api = ApiService();
  WebSocketService? _ws;

  List<AlertModel> _alerts = [];
  int _activeCount = 0;
  bool _loading = false;
  String? _error;

  List<AlertModel> get alerts => _alerts;
  int get activeCount => _activeCount;
  bool get loading => _loading;
  String? get error => _error;
  List<AlertModel> get activeAlerts =>
      _alerts.where((a) => a.status == 'active').toList();

  // ── WebSocket ────────────────────────────────────────────────────────────
  void connectWs(String householdId) {
    _ws = WebSocketService();
    _ws!.addListener((alert) {
      _alerts.removeWhere((a) => a.id == alert.id);
      _alerts.insert(0, alert);
      _activeCount = _alerts.where((a) => a.status == 'active').length;
      notifyListeners();
    });
    _ws!.connect(householdId);
  }

  void disconnectWs() => _ws?.disconnect();

  // ── REST ─────────────────────────────────────────────────────────────────
  Future<void> loadAlerts({String? status, int skip = 0, int limit = 50}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.getAlerts(status: status, skip: skip, limit: limit);
      if (skip == 0) {
        _alerts = data.map((j) => AlertModel.fromJson(j)).toList();
      } else {
        _alerts.addAll(data.map((j) => AlertModel.fromJson(j)));
      }
      _activeCount = _alerts.where((a) => a.status == 'active').length;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> acknowledgeAlert(String alertId) async {
    try {
      await _api.acknowledgeAlert(alertId);
      final idx = _alerts.indexWhere((a) => a.id == alertId);
      if (idx != -1) {
        _alerts[idx] = _alerts[idx].copyWith(status: 'acknowledged');
        _activeCount = _alerts.where((a) => a.status == 'active').length;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> markFalsePositive(String alertId) async {
    try {
      await _api.markFalsePositive(alertId);
      _alerts.removeWhere((a) => a.id == alertId);
      _activeCount = _alerts.where((a) => a.status == 'active').length;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
