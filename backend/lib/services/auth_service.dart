import 'dart:convert';
import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import '../models/user.dart';

class AuthService {
  final Session _db;
  AuthService(this._db);

  String hashPassword(String plain) => BCrypt.hashpw(plain, BCrypt.gensalt(logRounds: 12));

  bool verifyPassword(String plain, String hash) => BCrypt.checkpw(plain, hash);

  String signAccessToken(User user) {
    final jwt = JWT(
      {'sub': user.id, 'email': user.email, 'role': user.role},
      issuer: 'nexvpn',
    );
    return jwt.sign(
      SecretKey(AppConfig.jwtSecret),
      expiresIn: Duration(minutes: AppConfig.jwtExpiryMinutes),
    );
  }

  Map<String, dynamic>? verifyAccessToken(String token) {
    try {
      final jwt = JWT.verify(token, SecretKey(AppConfig.jwtSecret));
      return jwt.payload as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<String> createRefreshToken(String userId) async {
    final raw = const Uuid().v4();
    final hash = sha256.convert(utf8.encode(raw)).toString();
    final expires = DateTime.now().add(Duration(days: AppConfig.refreshExpiryDays));
    await _db.execute(
      Sql.named(
        'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) '
        'VALUES (@uid::uuid, @hash, @exp)',
      ),
      parameters: {'uid': userId, 'hash': hash, 'exp': expires},
    );
    return raw;
  }

  Future<String?> rotateRefreshToken(String rawToken) async {
    final hash = sha256.convert(utf8.encode(rawToken)).toString();
    final rows = await _db.execute(
      Sql.named(
        'DELETE FROM refresh_tokens WHERE token_hash = @hash AND expires_at > NOW() '
        'RETURNING user_id',
      ),
      parameters: {'hash': hash},
    );
    if (rows.isEmpty) return null;
    final userId = rows.first.toColumnMap()['user_id'].toString();
    return createRefreshToken(userId);
  }

  Future<String?> getUserIdFromRefreshToken(String rawToken) async {
    final hash = sha256.convert(utf8.encode(rawToken)).toString();
    final rows = await _db.execute(
      Sql.named(
        'SELECT user_id FROM refresh_tokens WHERE token_hash = @hash AND expires_at > NOW() LIMIT 1',
      ),
      parameters: {'hash': hash},
    );
    if (rows.isEmpty) return null;
    return rows.first.toColumnMap()['user_id'].toString();
  }

  Future<void> revokeRefreshToken(String rawToken) async {
    final hash = sha256.convert(utf8.encode(rawToken)).toString();
    await _db.execute(
      Sql.named('DELETE FROM refresh_tokens WHERE token_hash = @hash'),
      parameters: {'hash': hash},
    );
  }
}
