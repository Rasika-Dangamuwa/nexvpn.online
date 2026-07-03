import 'package:postgres/postgres.dart';
import '../models/device_payment.dart';

const _joinSql = '''
  SELECT dp.*,
    d.name  AS device_name,
    u.email AS user_email,
    pl.name AS plan_name,
    pl.price AS plan_price
  FROM device_payments dp
  JOIN devices d  ON dp.device_id = d.id
  JOIN users   u  ON dp.user_id   = u.id
  JOIN device_plans pl ON dp.plan_id = pl.id
''';

class DevicePaymentRepository {
  final Session _db;
  DevicePaymentRepository(this._db);

  Future<DevicePayment> create({
    required String deviceId,
    required String userId,
    required int planId,
    required double amount,
    required String paymentType,
    required DateTime newExpiresAt,
    String? bankSlipData,
    String? bankSlipName,
  }) async {
    final rows = await _db.execute(
      Sql.named(
        'INSERT INTO device_payments '
        '(device_id, user_id, plan_id, amount, payment_type, new_expires_at, bank_slip_data, bank_slip_name) '
        'VALUES (@did::uuid, @uid::uuid, @pid, @amount, @type, @expires, @slip, @slipName) '
        'RETURNING id',
      ),
      parameters: {
        'did': deviceId,
        'uid': userId,
        'pid': planId,
        'amount': amount,
        'type': paymentType,
        'expires': newExpiresAt,
        'slip': bankSlipData,
        'slipName': bankSlipName,
      },
    );
    final id = rows.first.toColumnMap()['id'].toString();
    return (await findById(id, includeSlip: false))!;
  }

  Future<DevicePayment?> findById(String id, {bool includeSlip = false}) async {
    final rows = await _db.execute(
      Sql.named('$_joinSql WHERE dp.id = @id::uuid LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return DevicePayment.fromRow(rows.first.toColumnMap(), includeSlip: includeSlip);
  }

  Future<String?> getBankSlip(String id) async {
    final rows = await _db.execute(
      Sql.named('SELECT bank_slip_data FROM device_payments WHERE id = @id::uuid LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return rows.first.toColumnMap()['bank_slip_data'] as String?;
  }

  Future<(List<DevicePayment>, int)> adminList({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final offset = (page - 1) * limit;
    final filterParams = <String, dynamic>{};
    final where = status != null
        ? (filterParams['status'] = status, 'WHERE dp.status = @status').$2
        : '';

    final countRes = await _db.execute(
      Sql.named('SELECT COUNT(*) FROM device_payments dp $where'),
      parameters: filterParams,
    );
    final total = (countRes.first.toColumnMap()['count'] as int?) ?? 0;

    final rows = await _db.execute(
      Sql.named('$_joinSql $where ORDER BY dp.created_at DESC LIMIT @limit OFFSET @offset'),
      parameters: {...filterParams, 'limit': limit, 'offset': offset},
    );
    return (rows.map((r) => DevicePayment.fromRow(r.toColumnMap())).toList(), total);
  }

  Future<(List<DevicePayment>, int)> forUser(String userId, {int page = 1, int limit = 20}) async {
    final offset = (page - 1) * limit;
    final countRes = await _db.execute(
      Sql.named('SELECT COUNT(*) FROM device_payments WHERE user_id = @uid::uuid'),
      parameters: {'uid': userId},
    );
    final total = (countRes.first.toColumnMap()['count'] as int?) ?? 0;
    final rows = await _db.execute(
      Sql.named('$_joinSql WHERE dp.user_id = @uid::uuid ORDER BY dp.created_at DESC LIMIT @limit OFFSET @offset'),
      parameters: {'uid': userId, 'limit': limit, 'offset': offset},
    );
    return (rows.map((r) => DevicePayment.fromRow(r.toColumnMap())).toList(), total);
  }

  Future<List<DevicePayment>> forDevice(String deviceId) async {
    final rows = await _db.execute(
      Sql.named('$_joinSql WHERE dp.device_id = @did::uuid ORDER BY dp.created_at DESC'),
      parameters: {'did': deviceId},
    );
    return rows.map((r) => DevicePayment.fromRow(r.toColumnMap())).toList();
  }

  Future<void> confirm(String id, String adminId) async {
    await _db.execute(
      Sql.named(
        'UPDATE device_payments SET status = \'confirmed\', reviewed_at = NOW(), reviewed_by = @admin::uuid '
        'WHERE id = @id::uuid',
      ),
      parameters: {'id': id, 'admin': adminId},
    );
  }

  Future<void> reject(String id, String adminId, String? note) async {
    await _db.execute(
      Sql.named(
        'UPDATE device_payments SET status = \'rejected\', admin_note = @note, '
        'reviewed_at = NOW(), reviewed_by = @admin::uuid WHERE id = @id::uuid',
      ),
      parameters: {'id': id, 'admin': adminId, 'note': note},
    );
  }
}
