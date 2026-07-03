import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../repositories/user_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/auth_service.dart';
import '../utils/response_helper.dart';

class AuthHandler {
  final UserRepository _users;
  final AuthService _auth;
  final SettingsRepository _settings;
  AuthHandler(this._users, this._auth, this._settings);

  Router get router {
    final r = Router();
    r.post('/register', _register);
    r.post('/login', _login);
    r.post('/refresh', _refresh);
    r.post('/logout', _logout);
    return r;
  }

  Future<Response> _register(Request req) async {
    final signupEnabled = await _settings.isSignupEnabled();
    if (!signupEnabled) {
      return forbidden('Registration is currently disabled. Please contact admin.');
    }

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (body['email'] as String?)?.toLowerCase().trim();
    final password = body['password'] as String?;
    final fullName = body['full_name'] as String?;
    final phone = body['phone'] as String?;

    if (email == null || email.isEmpty) return badRequest('Email is required');
    if (password == null || password.length < 8) {
      return badRequest('Password must be at least 8 characters');
    }

    final existing = await _users.findByEmail(email);
    if (existing != null) return conflict('Email already registered');

    final hash = _auth.hashPassword(password);
    final user = await _users.create(
      email: email,
      passwordHash: hash,
      fullName: fullName,
      phone: phone,
    );

    final accessToken = _auth.signAccessToken(user);
    final refreshToken = await _auth.createRefreshToken(user.id);

    return created({
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'user': user.toJson(),
    });
  }

  Future<Response> _login(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (body['email'] as String?)?.toLowerCase().trim();
    final password = body['password'] as String?;

    if (email == null || password == null) {
      return badRequest('Email and password are required');
    }

    final user = await _users.findByEmail(email);
    if (user == null || !_auth.verifyPassword(password, user.passwordHash)) {
      return unauthorized('Invalid email or password');
    }

    if (user.status == 'suspended') {
      return forbidden('Account suspended. Contact support.');
    }

    final accessToken = _auth.signAccessToken(user);
    final refreshToken = await _auth.createRefreshToken(user.id);

    return ok({
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'user': user.toJson(),
    });
  }

  Future<Response> _refresh(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final rawToken = body['refresh_token'] as String?;
    if (rawToken == null) return badRequest('refresh_token is required');

    final userId = await _auth.getUserIdFromRefreshToken(rawToken);
    if (userId == null) return unauthorized('Invalid or expired refresh token');

    final user = await _users.findById(userId);
    if (user == null) return unauthorized('User not found');

    final newRefresh = await _auth.rotateRefreshToken(rawToken);
    if (newRefresh == null) return unauthorized('Token rotation failed');

    return ok({
      'access_token': _auth.signAccessToken(user),
      'refresh_token': newRefresh,
    });
  }

  Future<Response> _logout(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final rawToken = body['refresh_token'] as String?;
    if (rawToken != null) await _auth.revokeRefreshToken(rawToken);
    return noContent();
  }
}
