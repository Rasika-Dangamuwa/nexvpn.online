class User {
  final String id;
  final String email;
  final String passwordHash;
  final String? fullName;
  final String? phone;
  final String role;
  final String status;
  final int? planId;
  final String? planName;
  final DateTime? planExpiresAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const User({
    required this.id,
    required this.email,
    required this.passwordHash,
    this.fullName,
    this.phone,
    required this.role,
    required this.status,
    this.planId,
    this.planName,
    this.planExpiresAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory User.fromRow(Map<String, dynamic> row) => User(
        id: row['id'].toString(),
        email: row['email'] as String,
        passwordHash: row['password_hash'] as String,
        fullName: row['full_name'] as String?,
        phone: row['phone'] as String?,
        role: row['role'] as String,
        status: row['status'] as String,
        planId: row['plan_id'] as int?,
        planName: row['plan_name'] as String?,
        planExpiresAt: row['plan_expires_at'] as DateTime?,
        createdAt: row['created_at'] as DateTime,
        updatedAt: row['updated_at'] as DateTime,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'role': role,
        'status': status,
        'plan_id': planId,
        'plan_name': planName,
        'plan_expires_at': planExpiresAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
