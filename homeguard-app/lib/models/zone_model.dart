class ZoneModel {
  final String id;
  final String householdId;
  final String name;
  final String type;
  final String cameraId;
  final List<List<double>> polygonPoints;
  final List<String> assignedModules;
  final bool active;
  final DateTime createdAt;

  ZoneModel({
    required this.id,
    required this.householdId,
    required this.name,
    required this.type,
    required this.cameraId,
    required this.polygonPoints,
    required this.assignedModules,
    required this.active,
    required this.createdAt,
  });

  factory ZoneModel.fromJson(Map<String, dynamic> json) {
    return ZoneModel(
      id: json['id'] ?? json['_id'] ?? '',
      householdId: json['household_id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'custom',
      cameraId: json['camera_id'] ?? 'default',
      polygonPoints: (json['polygon_points'] as List<dynamic>? ?? [])
          .map((p) => (p as List<dynamic>).map((v) => (v as num).toDouble()).toList())
          .toList(),
      assignedModules: List<String>.from(json['assigned_modules'] ?? []),
      active: json['active'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at']).toLocal()
          : DateTime.now(),
    );
  }
}


class HouseholdSettings {
  final QuietHours quietHours;
  final EscalationSettings escalation;
  final ModulesEnabled modulesEnabled;
  final bool demoMode;
  final int demoIntervalSeconds;

  HouseholdSettings({
    required this.quietHours,
    required this.escalation,
    required this.modulesEnabled,
    required this.demoMode,
    required this.demoIntervalSeconds,
  });

  factory HouseholdSettings.fromJson(Map<String, dynamic> json) {
    return HouseholdSettings(
      quietHours: QuietHours.fromJson(json['quiet_hours'] ?? {}),
      escalation: EscalationSettings.fromJson(json['escalation'] ?? {}),
      modulesEnabled: ModulesEnabled.fromJson(json['modules_enabled'] ?? {}),
      demoMode: json['demo_mode'] ?? true,
      demoIntervalSeconds: json['demo_interval_seconds'] ?? 30,
    );
  }

  Map<String, dynamic> toJson() => {
    'quiet_hours': quietHours.toJson(),
    'escalation': escalation.toJson(),
    'modules_enabled': modulesEnabled.toJson(),
    'demo_mode': demoMode,
    'demo_interval_seconds': demoIntervalSeconds,
  };

  static HouseholdSettings defaults() => HouseholdSettings(
    quietHours: QuietHours(enabled: false, start: '22:00', end: '07:00'),
    escalation: EscalationSettings(smsDelay: 60, voiceDelay: 120, emergencyDelay: 300),
    modulesEnabled: ModulesEnabled(stove: true, fall: true, child: true, door: true, medtrack: true),
    demoMode: true,
    demoIntervalSeconds: 30,
  );
}

class QuietHours {
  final bool enabled;
  final String start;
  final String end;
  QuietHours({required this.enabled, required this.start, required this.end});
  factory QuietHours.fromJson(Map<String, dynamic> j) =>
      QuietHours(enabled: j['enabled'] ?? false, start: j['start'] ?? '22:00', end: j['end'] ?? '07:00');
  Map<String, dynamic> toJson() => {'enabled': enabled, 'start': start, 'end': end};
}

class EscalationSettings {
  final int smsDelay;
  final int voiceDelay;
  final int emergencyDelay;
  EscalationSettings({required this.smsDelay, required this.voiceDelay, required this.emergencyDelay});
  factory EscalationSettings.fromJson(Map<String, dynamic> j) =>
      EscalationSettings(smsDelay: j['sms_delay'] ?? 60, voiceDelay: j['voice_delay'] ?? 120, emergencyDelay: j['emergency_delay'] ?? 300);
  Map<String, dynamic> toJson() => {'sms_delay': smsDelay, 'voice_delay': voiceDelay, 'emergency_delay': emergencyDelay};
}

class ModulesEnabled {
  final bool stove, fall, child, door, medtrack;
  ModulesEnabled({required this.stove, required this.fall, required this.child, required this.door, required this.medtrack});
  factory ModulesEnabled.fromJson(Map<String, dynamic> j) =>
      ModulesEnabled(stove: j['stove'] ?? true, fall: j['fall'] ?? true, child: j['child'] ?? true, door: j['door'] ?? true, medtrack: j['medtrack'] ?? true);
  Map<String, dynamic> toJson() => {'stove': stove, 'fall': fall, 'child': child, 'door': door, 'medtrack': medtrack};
}
