import 'package:flutter/material.dart';
import '../models/member_model.dart';
import '../models/zone_model.dart';
import '../services/api_service.dart';

class HouseholdProvider extends ChangeNotifier {
  final _api = ApiService();

  List<MemberModel> _members = [];
  List<ZoneModel> _zones = [];
  Map<String, dynamic>? _settings;
  bool _loading = false;
  String? _error;

  List<MemberModel> get members => _members;
  List<ZoneModel> get zones => _zones;
  Map<String, dynamic>? get settings => _settings;
  bool get loading => _loading;
  String? get error => _error;

  // ── Members ──────────────────────────────────────────────────────────────
  Future<void> loadMembers() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.getMembers();
      _members = data.map((j) => MemberModel.fromJson(j)).toList();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> addMember(Map<String, dynamic> body) async {
    try {
      final data = await _api.addMember(body);
      _members.add(MemberModel.fromJson(data));
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateMember(String id, Map<String, dynamic> body) async {
    try {
      final data = await _api.updateMember(id, body);
      final idx = _members.indexWhere((m) => m.id == id);
      if (idx != -1) _members[idx] = MemberModel.fromJson(data);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMember(String id) async {
    try {
      await _api.deleteMember(id);
      _members.removeWhere((m) => m.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Zones ────────────────────────────────────────────────────────────────
  Future<void> loadZones() async {
    _loading = true;
    notifyListeners();
    try {
      final data = await _api.getZones();
      _zones = data.map((j) => ZoneModel.fromJson(j)).toList();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteZone(String id) async {
    try {
      await _api.deleteZone(id);
      _zones.removeWhere((z) => z.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Settings ─────────────────────────────────────────────────────────────
  Future<void> loadSettings() async {
    try {
      _settings = await _api.getSettings();
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> saveSettings(Map<String, dynamic> body) async {
    try {
      _settings = await _api.updateSettings(body);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
