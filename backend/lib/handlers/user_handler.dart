import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../middleware/auth_middleware.dart';
import '../repositories/user_repository.dart';
import '../services/auth_service.dart';
import '../utils/response_helper.dart';

class UserHandler {
  final UserRepository _users;
  final AuthService _auth;
  UserHandler(this._users, this._auth);

  Router get router {
    final r = Router();
    r.get('/me', _getMe);
    r.patch('/me', _updateMe);
    r.patch('/change-password', _changePassword);
    return r;
  }

  Future<Response> _getMe(Request req) async {
    final id = getUserId(req);
    final user = await _users.findById(id);
    if (user == null) return notFound('User not found');
    return ok(user.toJson());
  }

  Future<Response> _updateMe(Request req) async {
    final id = getUserId(req);
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final fields = <String, dynamic>{};
    if (body['full_name'] != null) fields['full_name'] = body['full_name'];
    if (body['phone'] != null) fields['phone'] = body['phone'];
    final user = await _users.update(id, fields);
    return ok(user?.toJson());
  }

  Future<Response> _changePassword(Request req) async {
    final id = getUserId(req);
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final currentPw = body['current_password'] as String?;
    final newPw = body['new_password'] as String?;
    if (currentPw == null || newPw == null) {
      return badRequest('current_password and new_password are required');
    }
    if (newPw.length < 8) return badRequest('New password must be at least 8 characters');

    final user = await _users.findById(id);
    if (user == null) return notFound();
    if (!_auth.verifyPassword(currentPw, user.passwordHash)) {
      return badRequest('Current password is incorrect');
    }

    await _users.update(id, {'password_hash': _auth.hashPassword(newPw)});
    return noContent();
  }
}
