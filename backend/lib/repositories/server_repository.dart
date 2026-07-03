import 'package:postgres/postgres.dart';
import '../models/server_model.dart';

class ServerRepository {
  final Session _db;
  ServerRepository(this._db);

  Future<List<ServerModel>> findAll({bool activeOnly = true}) async {
    final where = activeOnly ? "WHERE is_active = TRUE AND status != 'failed'" : '';
    final rows = await _db.execute(Sql.named('''
      SELECT s.*,
        (SELECT COUNT(*) FROM devices d WHERE d.server_id = s.id AND d.is_active = TRUE) AS device_count
      FROM servers s $where ORDER BY s.region, s.name
    '''));
    return rows.map((r) => ServerModel.fromRow(r.toColumnMap())).toList();
  }

  Future<List<ServerModel>> findForPlan(String? planName) async {
    final rows = await _db.execute(
      Sql.named(
        'SELECT * FROM servers WHERE is_active = TRUE AND '
        '(plan_required IS NULL OR plan_required = @plan) ORDER BY region',
      ),
      parameters: {'plan': planName ?? ''},
    );
    return rows.map((r) => ServerModel.fromRow(r.toColumnMap())).toList();
  }

  Future<ServerModel?> findById(int id) async {
    final rows = await _db.execute(
      Sql.named('SELECT * FROM servers WHERE id = @id LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return ServerModel.fromRow(rows.first.toColumnMap());
  }

  Future<ServerModel> create(Map<String, dynamic> fields) async {
    final keys = fields.keys.join(', ');
    final vals = fields.keys.map((k) => '@$k').join(', ');
    final result = await _db.execute(
      Sql.named('INSERT INTO servers ($keys) VALUES ($vals) RETURNING *'),
      parameters: fields,
    );
    return ServerModel.fromRow(result.first.toColumnMap());
  }

  Future<ServerModel?> update(int id, Map<String, dynamic> fields) async {
    if (fields.isEmpty) return findById(id);
    final set = fields.keys.map((k) => '$k = @$k').join(', ');
    fields['id'] = id;
    final result = await _db.execute(
      Sql.named('UPDATE servers SET $set WHERE id = @id RETURNING *'),
      parameters: fields,
    );
    if (result.isEmpty) return null;
    return ServerModel.fromRow(result.first.toColumnMap());
  }

  Future<void> delete(int id) async {
    await _db.execute(
      Sql.named('DELETE FROM servers WHERE id = @id'),
      parameters: {'id': id},
    );
  }

  // Find a server matching host+port, or create one from plan VLESS config.
  Future<int> findOrCreateFromPlan({
    required String name,
    required String host,
    required int port,
    required String protocol,
    required String network,
    required String path,
    required bool tls,
    String? sni,
    int alterId = 0,
    String region = 'sg',
  }) async {
    final existing = await _db.execute(
      Sql.named(
        'SELECT id FROM servers WHERE host = @host AND port = @port '
        'AND sni IS NOT DISTINCT FROM @sni AND is_active = TRUE LIMIT 1',
      ),
      parameters: {'host': host, 'port': port, 'sni': sni},
    );
    if (existing.isNotEmpty) return existing.first.toColumnMap()['id'] as int;

    final result = await _db.execute(
      Sql.named(
        'INSERT INTO servers (name, region, host, port, protocol, network, path, tls, sni, alter_id) '
        'VALUES (@name, @region, @host, @port, @protocol, @network, @path, @tls, @sni, @alterId) RETURNING id',
      ),
      parameters: {
        'name': name,
        'region': region,
        'host': host,
        'port': port,
        'protocol': protocol,
        'network': network,
        'path': path,
        'tls': tls,
        'sni': sni,
        'alterId': alterId,
      },
    );
    return result.first.toColumnMap()['id'] as int;
  }

  Future<void> moveDevices(int fromServerId, int toServerId) async {
    await _db.execute(
      Sql.named('UPDATE devices SET server_id = @to WHERE server_id = @from'),
      parameters: {'from': fromServerId, 'to': toServerId},
    );
  }

  Future<void> updateStatus(int id, String status, {String? error}) async {
    await _db.execute(
      Sql.named('UPDATE servers SET status = @status, provision_error = @err WHERE id = @id'),
      parameters: {'id': id, 'status': status, 'err': error},
    );
  }

  Future<void> updateRealityKeys(int id, {
    required String pubKey,
    required String prvKey,
    required String shortId,
  }) async {
    await _db.execute(
      Sql.named(
        'UPDATE servers SET reality_pub_key = @pub, reality_prv_key = @prv, '
        'reality_short_id = @sid WHERE id = @id',
      ),
      parameters: {'id': id, 'pub': pubKey, 'prv': prvKey, 'sid': shortId},
    );
  }

  Future<ServerModel?> findBySubdomain(String subdomain) async {
    final rows = await _db.execute(Sql.named('''
      SELECT s.*,
        (SELECT COUNT(*) FROM devices d WHERE d.server_id = s.id AND d.is_active = TRUE) AS device_count
      FROM servers s WHERE s.subdomain = @sub LIMIT 1
    '''), parameters: {'sub': subdomain});
    if (rows.isEmpty) return null;
    return ServerModel.fromRow(rows.first.toColumnMap());
  }
}
