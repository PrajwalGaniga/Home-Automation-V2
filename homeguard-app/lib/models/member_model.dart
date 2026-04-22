class MemberModel {
  final String id;
  final String householdId;
  final String name;
  final String role;
  final int age;
  final String phone;
  final String? email;
  final String? photoUrl;
  final String? notes;
  final String faceEnrollmentStatus;
  final DateTime createdAt;

  MemberModel({
    required this.id,
    required this.householdId,
    required this.name,
    required this.role,
    required this.age,
    required this.phone,
    this.email,
    this.photoUrl,
    this.notes,
    this.faceEnrollmentStatus = 'pending',
    required this.createdAt,
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    return MemberModel(
      id: json['id'] ?? json['_id'] ?? '',
      householdId: json['household_id'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'adult',
      age: json['age'] ?? 0,
      phone: json['phone'] ?? '',
      email: json['email'],
      photoUrl: json['photo_url'],
      notes: json['notes'],
      faceEnrollmentStatus: json['face_enrollment_status'] ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at']).toLocal()
          : DateTime.now(),
    );
  }

  String get roleLabel {
    switch (role) {
      case 'elderly': return 'Elderly';
      case 'child':   return 'Child';
      default:        return 'Adult';
    }
  }

  String get roleEmoji {
    switch (role) {
      case 'elderly': return '👴';
      case 'child':   return '👦';
      default:        return '👤';
    }
  }
}


class GuardianModel {
  final String id;
  final String householdId;
  final String name;
  final String phone;
  final String relation;
  final String? email;

  GuardianModel({
    required this.id,
    required this.householdId,
    required this.name,
    required this.phone,
    required this.relation,
    this.email,
  });

  factory GuardianModel.fromJson(Map<String, dynamic> json) {
    return GuardianModel(
      id: json['id'] ?? json['_id'] ?? '',
      householdId: json['household_id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      relation: json['relation'] ?? '',
      email: json['email'],
    );
  }
}
