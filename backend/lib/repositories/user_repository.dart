import 'package:postgres/postgres.dart';
import '../models/user.dart';

class UserRepository {
  final Session _db;
  UserRepository(this._db);

  Future<User?> findByEmail(String email) async {
    final result = await _db.execute(
      Sql.named(
        'SELECT u.*, p.name as plan_name FROM users u '
        'LEFT JOIN plans p ON u.plan_id = p.id '
        'WHERE u.email = @email LIMIT 1',
      ),
      parameters: {'email': email},
    );
    if (result.isEmpty) return null;
    return User.fromRow(result.first.toColumnMap());
  }

  Future<User?> findById(String id) async {
    final result = await _db.execute(
      Sql.named(
        'SELECT u.*, p.name as plan_name FROM users u '
        'LEFT JOIN plans p ON u.plan_id = p.id '
        'WHERE u.id = @id::uuid LIMIT 1',
      ),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return User.fromRow(result.first.toColumnMap());
  }

  Future<User> create({
    required String email,
    required String passwordHash,
    String? fullName,
    String? phone,
    String role = 'client',
  }) async {
    final result = await _db.execute(
      Sql.named(
        'INSERT INTO users (email, password_hash, full_name, phone, role) '
        'VALUES (@email, @hash, @name, @phone, @role) RETURNING *',
      ),
      parameters: {
        'email': email,
        'hash': passwordHash,
        'name': fullName,
        'phone': phone,
        'role': role,
      },
    );
    return User.fromRow(result.first.toColumnMap());
  }

  Future<User?> update(String id, Map<String, dynamic> fields) async {
    if (fields.isEmpty) return findById(id);
    final setClauses = fields.keys.map((k) => '$k = @$k').join(', ');
    fields['id'] = id;
    final result = await _db.execute(
      Sql.named('UPDATE users SET $setClauses WHERE id = @id::uuid RETURNING *'),
      parameters: fields,
    );
    if (result.isEmpty) return null;
    return User.fromRow(result.first.toColumnMap());
  }

  Future<void> delete(String id) async {
    await _db.execute(
      Sql.named('DELETE FROM users WHERE id = @id::uuid'),
      parameters: {'id': id},
    );
  }

  Future<(List<User>, int)> list({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
  }) async {
    final offset = (page - 1) * limit;
    final conditions = <String>[];
    final filterParams = <String, dynamic>{};

    if (search != null && search.isNotEmpty) {
      conditions.add('(u.email ILIKE @search OR u.full_name ILIKE @search)');
      filterParams['search'] = '%$search%';
    }
    if (status != null && status.isNotEmpty) {
      conditions.add('u.status = @status');
      filterParams['status'] = status;
    }
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final countResult = await _db.execute(
      Sql.named('SELECT COUNT(*) FROM users u $where'),
      parameters: filterParams,
    );
    final total = (countResult.first.toColumnMap()['count'] as int?) ?? 0;

    final rows = await _db.execute(
      Sql.named(
        'SELECT u.*, p.name as plan_name FROM users u '
        'LEFT JOIN plans p ON u.plan_id = p.id '
        '$where ORDER BY u.created_at DESC LIMIT @limit OFFSET @offset',
      ),
      parameters: {...filterParams, 'limit': limit, 'offset': offset},
    );
    return (rows.map((r) => User.fromRow(r.toColumnMap())).toList(), total);
  }

  Future<Map<String, dynamic>> stats() async {
    final result = await _db.execute(Sql.named(
      "SELECT "
      "  COUNT(*) FILTER (WHERE u.role = 'client') AS total_users,"
      "  COUNT(*) FILTER (WHERE u.role = 'client' AND u.status = 'active') AS active_users,"
      "  COUNT(*) FILTER (WHERE u.role = 'client' AND u.plan_expires_at < NOW()) AS expired_users"
      " FROM users u",
    ));
    return result.first.toColumnMap();
  }
}
