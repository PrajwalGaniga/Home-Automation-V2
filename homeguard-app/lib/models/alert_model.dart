class AlertModel {
  final String id;
  final String householdId;
  final String module;
  final int severity;
  final String status;
  final String label;
  final String? description;
  final String? zoneId;
  final String? memberId;
  final String? snapshotUrl;
  final DateTime triggeredAt;
  final DateTime? resolvedAt;
  final bool acknowledged;
  final String? acknowledgedBy;
  final DateTime? acknowledgedAt;
  final List<EscalationEntry> escalationLog;
  final Map<String, dynamic> meta;
  final double? confidence;


  AlertModel({
    required this.id,
    required this.householdId,
    required this.module,
    required this.severity,
    required this.status,
    required this.label,
    this.description,
    this.zoneId,
    this.memberId,
    this.snapshotUrl,
    required this.triggeredAt,
    this.resolvedAt,
    this.acknowledged = false,
    this.acknowledgedBy,
    this.acknowledgedAt,
    this.escalationLog = const [],
    this.meta = const {},
    this.confidence,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] ?? json['_id'] ?? '',
      householdId: json['household_id'] ?? '',
      module: json['module'] ?? 'unknown',
      severity: json['severity'] ?? 1,
      status: json['status'] ?? 'active',
      label: json['label'] ?? '',
      description: json['description'],
      zoneId: json['zone_id'],
      memberId: json['member_id'],
      snapshotUrl: json['snapshot_url'],
      triggeredAt: json['triggered_at'] != null
          ? DateTime.parse(json['triggered_at']).toLocal()
          : DateTime.now(),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at']).toLocal()
          : null,
      acknowledged: json['acknowledged'] ?? false,
      acknowledgedBy: json['acknowledged_by'],
      acknowledgedAt: json['acknowledged_at'] != null
          ? DateTime.parse(json['acknowledged_at']).toLocal()
          : null,
      escalationLog: (json['escalation_log'] as List<dynamic>? ?? [])
          .map((e) => EscalationEntry.fromJson(e))
          .toList(),
      meta: json['meta'] ?? {},
      confidence: (json['confidence'] as num?)?.toDouble(),
    );
  }

  bool get isActive => status == 'active';
  bool get isMock => meta['mock'] == true;

  AlertModel copyWith({
    String? id,
    String? householdId,
    String? module,
    int? severity,
    String? status,
    String? label,
    String? description,
    String? zoneId,
    String? memberId,
    String? snapshotUrl,
    DateTime? triggeredAt,
    DateTime? resolvedAt,
    bool? acknowledged,
    String? acknowledgedBy,
    DateTime? acknowledgedAt,
    List<EscalationEntry>? escalationLog,
    Map<String, dynamic>? meta,
    double? confidence,
  }) {
    return AlertModel(
      id: id ?? this.id,
      householdId: householdId ?? this.householdId,
      module: module ?? this.module,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      label: label ?? this.label,
      description: description ?? this.description,
      zoneId: zoneId ?? this.zoneId,
      memberId: memberId ?? this.memberId,
      snapshotUrl: snapshotUrl ?? this.snapshotUrl,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      acknowledged: acknowledged ?? this.acknowledged,
      acknowledgedBy: acknowledgedBy ?? this.acknowledgedBy,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      escalationLog: escalationLog ?? this.escalationLog,
      meta: meta ?? this.meta,
      confidence: confidence ?? this.confidence,
    );
  }
}

class EscalationEntry {
  final String level;
  final DateTime sentAt;
  final String? twilioSid;
  final String? recipient;

  EscalationEntry({
    required this.level,
    required this.sentAt,
    this.twilioSid,
    this.recipient,
  });

  factory EscalationEntry.fromJson(Map<String, dynamic> json) {
    return EscalationEntry(
      level: json['level'] ?? '',
      sentAt: json['sent_at'] != null
          ? DateTime.parse(json['sent_at']).toLocal()
          : DateTime.now(),
      twilioSid: json['twilio_sid'],
      recipient: json['recipient'],
    );
  }
}
