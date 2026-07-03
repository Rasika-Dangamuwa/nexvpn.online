import 'package:postgres/postgres.dart';
import 'app_config.dart';

class Database {
  Database._();
  static Pool? _pool;

  static Pool get pool {
    _pool ??= Pool.withEndpoints(
      [
        Endpoint(
          host: AppConfig.dbHost,
          port: AppConfig.dbPort,
          database: AppConfig.dbName,
          username: AppConfig.dbUser,
          password: AppConfig.dbPassword,
        ),
      ],
      settings: PoolSettings(
        maxConnectionCount: 5,
        sslMode: SslMode.disable,
      ),
    );
    return _pool!;
  }

  static Future<void> close() async {
    await _pool?.close();
    _pool = null;
  }
}
