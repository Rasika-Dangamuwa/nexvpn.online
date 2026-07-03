import 'dart:convert';
import 'package:postgres/postgres.dart';
import '../models/device.dart';

const _joinSql = '''
  SELECT d.*,
    s.name as server_name, s.region as server_region, s.host as server_host,
    s.port as server_port, s.protocol as server_protocol,
    s.network as server_network, s.path as server_path,
    s.tls as server_tls, s.sni as server_sni,
    s.subdomain as server_subdomain,
    s.reality_pub_key as server_reality_pub_key,
    s.reality_short_id as server_reality_short_id,
    s.reality_dest as server_reality_dest,
    s.xray_port as server_xray_port,
    u.email as user_email, u.full_name as user_name,
    pl.id as plan_id, pl.name as plan_name, pl.category as plan_category,
    pl.provider as plan_provider, pl.sni as plan_sni
  FROM devices d
  JOIN servers s ON d.server_id = s.id
  JOIN users u ON d.user_id = u.id
  LEFT JOIN LATERAL (
    SELECT plan_id FROM device_payments
    WHERE device_id = d.id AND plan_id IS NOT NULL
    ORDER BY created_at DESC LIMIT 1
  ) lp ON TRUE
  LEFT JOIN device_plans pl ON pl.id = lp.plan_id
''';

class DeviceRepository {
  final Session _db;
  DeviceRepository(this._db);

  Future<List<Device>> findByUser(String userId) async {
    final rows = await _db.execute(
      Sql.named('$_joinSql WHERE d.user_id = @uid::uuid ORDER BY d.created_at DESC'),
      parameters: {'uid': userId},
    );
    return rows.map((r) => Device.fromRow(r.toColumnMap())).toList();
  }

  Future<Device?> findById(String id) async {
    final rows = await _db.execute(
      Sql.named('$_joinSql WHERE d.id = @id::uuid LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return Device.fromRow(rows.first.toColumnMap());
  }

  Future<Device> create({
    required String userId,
    required int serverId,
    required String name,
    bool isActive = true,
  }) async {
    final result = await _db.execute(
      Sql.named(
        'INSERT INTO devices (user_id, server_id, name, is_active) '
        'VALUES (@uid::uuid, @sid, @name, @active) RETURNING id',
      ),
      parameters: {'uid': userId, 'sid': serverId, 'name': name, 'active': isActive},
    );
    final id = result.first.toColumnMap()['id'].toString();
    return (await findById(id))!;
  }

  Future<Device?> update(String id, Map<String, dynamic> fields) async {
    if (fields.isEmpty) return findById(id);
    final set = fields.keys.map((k) => '$k = @$k').join(', ');
    fields['id'] = id;
    await _db.execute(
      Sql.named('UPDATE devices SET $set WHERE id = @id::uuid'),
      parameters: fields,
    );
    return findById(id);
  }

  Future<void> delete(String id) async {
    await _db.execute(
      Sql.named('DELETE FROM devices WHERE id = @id::uuid'),
      parameters: {'id': id},
    );
  }

  Future<(List<Device>, int)> adminList({
    int page = 1,
    int limit = 20,
    String? userId,
    int? serverId,
  }) async {
    final offset = (page - 1) * limit;
    final conditions = <String>[];
    final filterParams = <String, dynamic>{};
    if (userId != null) {
      conditions.add('d.user_id = @uid::uuid');
      filterParams['uid'] = userId;
    }
    if (serverId != null) {
      conditions.add('d.server_id = @sid');
      filterParams['sid'] = serverId;
    }
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final countRes = await _db.execute(
      Sql.named('SELECT COUNT(*) FROM devices d $where'),
      parameters: filterParams,
    );
    final total = (countRes.first.toColumnMap()['count'] as int?) ?? 0;

    final rows = await _db.execute(
      Sql.named('$_joinSql $where ORDER BY d.created_at DESC LIMIT @limit OFFSET @offset'),
      parameters: {...filterParams, 'limit': limit, 'offset': offset},
    );
    return (rows.map((r) => Device.fromRow(r.toColumnMap())).toList(), total);
  }

  Future<List<Device>> fetchAllActiveWithUsers() async {
    final rows = await _db.execute(Sql.named(
      '$_joinSql WHERE d.is_active = TRUE AND u.status = \'active\' '
      'AND (d.subscription_expires_at IS NULL OR d.subscription_expires_at > NOW()) '
      'ORDER BY d.server_id, d.created_at',
    ));
    return rows.map((r) => Device.fromRow(r.toColumnMap())).toList();
  }

  Future<void> updateSubscription({
    required String id,
    required DateTime expiresAt,
    required String paymentStatus,
    required bool isActive,
  }) async {
    await _db.execute(
      Sql.named(
        'UPDATE devices SET subscription_expires_at = @expires, '
        'payment_status = @ps, is_active = @active WHERE id = @id::uuid',
      ),
      parameters: {
        'id': id,
        'expires': expiresAt,
        'ps': paymentStatus,
        'active': isActive,
      },
    );
  }

  Future<int> countByUser(String userId) async {
    final res = await _db.execute(
      Sql.named('SELECT COUNT(*) FROM devices WHERE user_id = @uid::uuid AND is_active = TRUE'),
      parameters: {'uid': userId},
    );
    return (res.first.toColumnMap()['count'] as int?) ?? 0;
  }

  Future<int> totalCount() async {
    final res = await _db.execute(Sql.named('SELECT COUNT(*) FROM devices WHERE is_active = TRUE'));
    return (res.first.toColumnMap()['count'] as int?) ?? 0;
  }

  Future<void> updateActivity(
    String uuid,
    DateTime lastSeen,
    int count,
    bool isShared,
    List<String> uniqueIps,
  ) async {
    await _db.execute(
      Sql.named(
        'UPDATE devices SET last_seen_at = @ts, connection_count = @count, '
        'is_shared = @shared, unique_ip_count = @ipCount, '
        'unique_ips = @ips::jsonb WHERE uuid = @uuid',
      ),
      parameters: {
        'uuid': uuid,
        'ts': lastSeen,
        'count': count,
        'shared': isShared,
        'ipCount': uniqueIps.length,
        'ips': jsonEncode(uniqueIps),
      },
    );
  }
}
