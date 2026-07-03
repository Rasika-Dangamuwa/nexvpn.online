class UserModel {
  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String role;
  final String status;
  final int? planId;
  final String? planName;
  final DateTime? planExpiresAt;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    required this.role,
    required this.status,
    this.planId,
    this.planName,
    this.planExpiresAt,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        email: json['email'] as String,
        fullName: json['full_name'] as String?,
        phone: json['phone'] as String?,
        role: json['role'] as String,
        status: json['status'] as String,
        planId: json['plan_id'] as int?,
        planName: json['plan_name'] as String?,
        planExpiresAt: json['plan_expires_at'] != null
            ? DateTime.parse(json['plan_expires_at'] as String)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  bool get isAdmin => role == 'admin';
  bool get isActive => status == 'active';
  bool get planExpired =>
      planExpiresAt != null && planExpiresAt!.isBefore(DateTime.now());

  UserModel copyWith({
    String? fullName,
    String? phone,
    String? status,
    int? planId,
    String? planName,
    DateTime? planExpiresAt,
  }) =>
      UserModel(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        role: role,
        status: status ?? this.status,
        planId: planId ?? this.planId,
        planName: planName ?? this.planName,
        planExpiresAt: planExpiresAt ?? this.planExpiresAt,
        createdAt: createdAt,
      );
}
