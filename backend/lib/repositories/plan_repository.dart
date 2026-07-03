import 'package:postgres/postgres.dart';

class PlanRepository {
  final Session _db;
  PlanRepository(this._db);

  Future<List<Map<String, dynamic>>> findAll({bool activeOnly = false}) async {
    final where = activeOnly ? 'WHERE is_active = TRUE' : '';
    final rows = await _db.execute(
      Sql.named('SELECT * FROM plans $where ORDER BY price'),
    );
    return rows.map((r) => r.toColumnMap()).toList();
  }

  Future<Map<String, dynamic>?> findById(int id) async {
    final rows = await _db.execute(
      Sql.named('SELECT * FROM plans WHERE id = @id LIMIT 1'),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return rows.first.toColumnMap();
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> fields) async {
    final keys = fields.keys.join(', ');
    final vals = fields.keys.map((k) => '@$k').join(', ');
    final result = await _db.execute(
      Sql.named('INSERT INTO plans ($keys) VALUES ($vals) RETURNING *'),
      parameters: fields,
    );
    return result.first.toColumnMap();
  }

  Future<Map<String, dynamic>?> update(int id, Map<String, dynamic> fields) async {
    if (fields.isEmpty) return findById(id);
    final set = fields.keys.map((k) => '$k = @$k').join(', ');
    fields['id'] = id;
    final result = await _db.execute(
      Sql.named('UPDATE plans SET $set WHERE id = @id RETURNING *'),
      parameters: fields,
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  Future<void> delete(int id) async {
    await _db.execute(
      Sql.named('DELETE FROM plans WHERE id = @id'),
      parameters: {'id': id},
    );
  }

  Future<List<Map<String, dynamic>>> revenueByPlan() async {
    final rows = await _db.execute(Sql.named(
      'SELECT p.name, p.price, COUNT(u.id) as user_count, '
      '(p.price * COUNT(u.id)) as revenue '
      "FROM plans p LEFT JOIN users u ON u.plan_id = p.id AND u.status = 'active' "
      'GROUP BY p.id ORDER BY p.price',
    ));
    return rows.map((r) => r.toColumnMap()).toList();
  }
}
