import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage(
    webOptions: WebOptions(dbName: 'nexvpn_store', publicKey: 'nexvpn_key'),
  );

  static Future<void> setAccessToken(String token) =>
      _storage.write(key: 'access_token', value: token);

  static Future<String?> getAccessToken() =>
      _storage.read(key: 'access_token');

  static Future<void> setRefreshToken(String token) =>
      _storage.write(key: 'refresh_token', value: token);

  static Future<String?> getRefreshToken() =>
      _storage.read(key: 'refresh_token');

  static Future<void> setRole(String role) =>
      _storage.write(key: 'role', value: role);

  static Future<String?> getRole() =>
      _storage.read(key: 'role');

  static Future<void> clear() async {
    await _storage.deleteAll();
  }
}
