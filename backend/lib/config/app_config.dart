import 'package:dotenv/dotenv.dart';

class AppConfig {
  AppConfig._();
  static late final DotEnv _env;

  static void load() {
    _env = DotEnv(includePlatformEnvironment: true)..load();
  }

  static String get(String key, {String fallback = ''}) =>
      _env[key] ?? fallback;

  static int getInt(String key, {int fallback = 0}) =>
      int.tryParse(_env[key] ?? '') ?? fallback;

  static String get dbHost     => get('DB_HOST', fallback: 'localhost');
  static int    get dbPort     => getInt('DB_PORT', fallback: 5432);
  static String get dbName     => get('DB_NAME', fallback: 'nexvpn');
  static String get dbUser     => get('DB_USER', fallback: 'nexvpn_user');
  static String get dbPassword => get('DB_PASSWORD');
  static String get jwtSecret  => get('JWT_SECRET', fallback: 'changeme');
  static int    get jwtExpiryMinutes => getInt('JWT_EXPIRY_MINUTES', fallback: 60);
  static int    get refreshExpiryDays => getInt('REFRESH_TOKEN_EXPIRY_DAYS', fallback: 30);
  static int    get port       => getInt('PORT', fallback: 8080);
  static String get v2rayConfigPath  => get('V2RAY_CONFIG_PATH', fallback: '/etc/v2ray/config.json');
  static String get v2rayServiceName => get('V2RAY_SERVICE_NAME', fallback: 'v2ray');
  static String get xrayConfigPath   => get('XRAY_CONFIG_PATH',  fallback: '/usr/local/etc/xray/config.json');
  static String get xrayServiceName  => get('XRAY_SERVICE_NAME', fallback: 'xray');
  static String get corsOrigin => get('CORS_ORIGIN', fallback: '*');
}
