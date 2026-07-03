class DevicePayment {
  final String id;
  final String deviceId;
  final String userId;
  final int planId;
  final double amount;
  final String paymentType; // 'new' | 'extend'
  final String? bankSlipData; // base64 — omitted in list responses
  final String? bankSlipName;
  final String status; // 'pending' | 'confirmed' | 'rejected'
  final String? adminNote;
  final DateTime newExpiresAt;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  final String? invoiceNumber;

  // Joined fields
  final String? deviceName;
  final String? userEmail;
  final String? planName;
  final double? planPrice;

  const DevicePayment({
    required this.id,
    required this.deviceId,
    required this.userId,
    required this.planId,
    required this.amount,
    required this.paymentType,
    this.bankSlipData,
    this.bankSlipName,
    required this.status,
    this.adminNote,
    required this.newExpiresAt,
    required this.createdAt,
    this.reviewedAt,
    this.invoiceNumber,
    this.deviceName,
    this.userEmail,
    this.planName,
    this.planPrice,
  });

  factory DevicePayment.fromRow(Map<String, dynamic> row, {bool includeSlip = false}) =>
      DevicePayment(
        id: row['id'].toString(),
        deviceId: row['device_id'].toString(),
        userId: row['user_id'].toString(),
        planId: row['plan_id'] as int,
        amount: double.parse(row['amount'].toString()),
        paymentType: row['payment_type'] as String,
        bankSlipData: includeSlip ? row['bank_slip_data'] as String? : null,
        bankSlipName: row['bank_slip_name'] as String?,
        status: row['status'] as String,
        adminNote: row['admin_note'] as String?,
        newExpiresAt: row['new_expires_at'] as DateTime,
        createdAt: row['created_at'] as DateTime,
        reviewedAt: row['reviewed_at'] as DateTime?,
        invoiceNumber: row['invoice_number'] as String?,
        deviceName: row['device_name'] as String?,
        userEmail: row['user_email'] as String?,
        planName: row['plan_name'] as String?,
        planPrice: row['plan_price'] != null ? double.parse(row['plan_price'].toString()) : null,
      );

  Map<String, dynamic> toJson({bool includeSlip = false}) => {
        'id': id,
        'device_id': deviceId,
        'user_id': userId,
        'plan_id': planId,
        'amount': amount,
        'payment_type': paymentType,
        if (includeSlip && bankSlipData != null) 'bank_slip_data': bankSlipData,
        'bank_slip_name': bankSlipName,
        'status': status,
        'admin_note': adminNote,
        'new_expires_at': newExpiresAt.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'reviewed_at': reviewedAt?.toIso8601String(),
        'invoice_number': invoiceNumber,
        'device_name': deviceName,
        'user_email': userEmail,
        'plan_name': planName,
        'plan_price': planPrice,
      };
}
