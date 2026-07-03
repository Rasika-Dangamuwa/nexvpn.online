import 'package:postgres/postgres.dart';

class SettingsRepository {
  final Session _db;
  SettingsRepository(this._db);

  Future<String?> get(String key) async {
    final result = await _db.execute(
      Sql.named('SELECT value FROM system_settings WHERE key = @key'),
      parameters: {'key': key},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap()['value'] as String?;
  }

  Future<void> set(String key, String value) async {
    await _db.execute(
      Sql.named(
        'INSERT INTO system_settings (key, value, updated_at) '
        'VALUES (@key, @value, NOW()) '
        'ON CONFLICT (key) DO UPDATE SET value = @value, updated_at = NOW()',
      ),
      parameters: {'key': key, 'value': value},
    );
  }

  Future<Map<String, String>> getAll() async {
    final rows = await _db.execute(
      Sql.named('SELECT key, value FROM system_settings ORDER BY key'),
    );
    return {for (final r in rows) r.toColumnMap()['key'] as String: r.toColumnMap()['value'] as String};
  }

  Future<bool> isSignupEnabled() async {
    final val = await get('signup_enabled');
    return val != 'false';
  }
}
