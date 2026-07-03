import 'package:postgres/postgres.dart';
import '../models/device_plan.dart';

class DevicePlanRepository {
  final Session _db;
  DevicePlanRepository(this._db);

  static const _selectSql =
      'SELECT dp.*, s.name AS server_name FROM device_plans dp '
      'LEFT JOIN servers s ON dp.server_id = s.id';

  Future<List<DevicePlan>> listActive() async {
    final rows = await _db.execute(
      Sql.named('$_selectSql WHERE dp.is_active = TRUE ORDER BY dp.price ASC'),
    );
    return rows.map((r) => DevicePlan.fromRow(r.toColumnMap())).toList();
  }

  Future<List<DevicePlan>> listAll() async {
    final rows = await _db.execute(
      Sql.named('$_selectSql ORDER BY dp.id ASC'),
    );
    return rows.map((r) => DevicePlan.fromRow(r.toColumnMap())).toList();
  }

  Future<DevicePlan?> findById(int id) async {
    final rows = await _db.execute(
      Sql.named('$_selectSql WHERE dp.id = @id LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return DevicePlan.fromRow(rows.first.toColumnMap());
  }

  Future<DevicePlan> create({
    required String name,
    required double price,
    required int durationDays,
    String? description,
    int? serverId,
    String category = 'GENERAL',
    String? provider,
    String activationType = 'auto',
    String? host,
    int? port,
    String? protocol,
    String? network,
    String? path,
    bool? tls,
    String? sni,
    int? alterId,
    String? region,
  }) async {
    final rows = await _db.execute(
      Sql.named(
        'INSERT INTO device_plans '
        '(name, price, duration_days, description, server_id, category, provider, activation_type, host, port, protocol, network, path, tls, sni, alter_id, region) '
        'VALUES (@name, @price, @days, @desc, @serverId, @category, @provider, @activationType, @host, @port, @protocol, @network, @path, @tls, @sni, @alterId, @region) '
        'RETURNING id',
      ),
      parameters: {
        'name': name,
        'price': price,
        'days': durationDays,
        'desc': description,
        'serverId': serverId,
        'category': category,
        'provider': provider,
        'activationType': activationType,
        'host': host,
        'port': port,
        'protocol': protocol ?? 'vless',
        'network': network ?? 'ws',
        'path': path ?? '/ws',
        'tls': tls ?? true,
        'sni': sni,
        'alterId': alterId ?? 0,
        'region': region ?? 'sg',
      },
    );
    final id = rows.first.toColumnMap()['id'] as int;
    return (await findById(id))!;
  }

  Future<DevicePlan?> update(int id, {
    String? name,
    double? price,
    int? durationDays,
    String? description,
    bool? isActive,
    int? serverId,
    bool clearServerId = false,
    String? category,
    String? provider,
    String? activationType,
    String? host,
    int? port,
    String? protocol,
    String? network,
    String? path,
    bool? tls,
    String? sni,
    int? alterId,
    String? region,
  }) async {
    final sets = <String>[];
    final params = <String, dynamic>{'id': id};
    if (name != null)           { sets.add('name = @name');                    params['name'] = name; }
    if (price != null)          { sets.add('price = @price');                  params['price'] = price; }
    if (durationDays != null)   { sets.add('duration_days = @days');           params['days'] = durationDays; }
    if (description != null)    { sets.add('description = @desc');             params['desc'] = description; }
    if (isActive != null)       { sets.add('is_active = @active');             params['active'] = isActive; }
    if (clearServerId)          { sets.add('server_id = NULL'); }
    else if (serverId != null)  { sets.add('server_id = @serverId');           params['serverId'] = serverId; }
    if (category != null)       { sets.add('category = @category');            params['category'] = category; }
    if (provider != null)       { sets.add('provider = @provider');            params['provider'] = provider; }
    if (activationType != null) { sets.add('activation_type = @actType');      params['actType'] = activationType; }
    if (host != null)           { sets.add('host = @host');                    params['host'] = host; }
    if (port != null)           { sets.add('port = @port');                    params['port'] = port; }
    if (protocol != null)       { sets.add('protocol = @protocol');            params['protocol'] = protocol; }
    if (network != null)        { sets.add('network = @network');              params['network'] = network; }
    if (path != null)           { sets.add('path = @path');                    params['path'] = path; }
    if (tls != null)            { sets.add('tls = @tls');                      params['tls'] = tls; }
    if (sni != null)            { sets.add('sni = @sni');                      params['sni'] = sni; }
    if (alterId != null)        { sets.add('alter_id = @alterId');             params['alterId'] = alterId; }
    if (region != null)         { sets.add('region = @region');                params['region'] = region; }
    if (sets.isEmpty) return findById(id);
    await _db.execute(
      Sql.named('UPDATE device_plans SET ${sets.join(', ')} WHERE id = @id'),
      parameters: params,
    );
    return findById(id);
  }

  Future<void> delete(int id) async {
    await _db.execute(
      Sql.named('UPDATE device_plans SET is_active = FALSE WHERE id = @id'),
      parameters: {'id': id},
    );
  }
}
