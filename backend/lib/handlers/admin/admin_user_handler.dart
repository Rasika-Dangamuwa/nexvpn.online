import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/user_repository.dart';
import '../../services/auth_service.dart';
import '../../utils/response_helper.dart';

class AdminUserHandler {
  final UserRepository _users;
  final AuthService _auth;
  AdminUserHandler(this._users, this._auth);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.post('/', _create);
    r.get('/<id>', _get);
    r.patch('/<id>', _update);
    r.delete('/<id>', _delete);
    r.post('/<id>/suspend', _suspend);
    r.post('/<id>/activate', _activate);
    return r;
  }

  Future<Response> _list(Request req) async {
    final params = req.url.queryParameters;
    final page = int.tryParse(params['page'] ?? '1') ?? 1;
    final limit = int.tryParse(params['limit'] ?? '20') ?? 20;
    final (users, total) = await _users.list(
      page: page,
      limit: limit,
      search: params['search'],
      status: params['status'],
    );
    return ok({
      'users': users.map((u) => u.toJson()).toList(),
      'total': total,
      'page': page,
      'limit': limit,
    });
  }

  Future<Response> _create(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (body['email'] as String?)?.toLowerCase().trim();
    final password = body['password'] as String?;
    if (email == null || email.isEmpty) return badRequest('email required');
    if (password == null || password.length < 8) return badRequest('password min 8 chars');
    if (await _users.findByEmail(email) != null) return conflict('Email in use');

    final user = await _users.create(
      email: email,
      passwordHash: _auth.hashPassword(password),
      fullName: body['full_name'] as String?,
      phone: body['phone'] as String?,
    );

    // Optionally set plan
    if (body['plan_id'] != null || body['plan_expires_at'] != null) {
      final fields = <String, dynamic>{};
      if (body['plan_id'] != null) fields['plan_id'] = body['plan_id'];
      if (body['plan_expires_at'] != null) {
        fields['plan_expires_at'] = DateTime.parse(body['plan_expires_at'] as String);
      }
      await _users.update(user.id, fields);
    }

    final updated = await _users.findById(user.id);
    return created(updated?.toJson());
  }

  Future<Response> _get(Request req, String id) async {
    final user = await _users.findById(id);
    if (user == null) return notFound();
    return ok(user.toJson());
  }

  Future<Response> _update(Request req, String id) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final fields = <String, dynamic>{};
    if (body['full_name'] != null) fields['full_name'] = body['full_name'];
    if (body['phone'] != null) fields['phone'] = body['phone'];
    if (body['plan_id'] != null) fields['plan_id'] = body['plan_id'];
    if (body['status'] != null) fields['status'] = body['status'];
    if (body['plan_expires_at'] != null) {
      fields['plan_expires_at'] = DateTime.parse(body['plan_expires_at'] as String);
    }
    final user = await _users.update(id, fields);
    if (user == null) return notFound();
    return ok(user.toJson());
  }

  Future<Response> _delete(Request req, String id) async {
    if (await _users.findById(id) == null) return notFound();
    await _users.delete(id);
    return noContent();
  }

  Future<Response> _suspend(Request req, String id) async {
    final user = await _users.update(id, {'status': 'suspended'});
    if (user == null) return notFound();
    return ok(user.toJson());
  }

  Future<Response> _activate(Request req, String id) async {
    final user = await _users.update(id, {'status': 'active'});
    if (user == null) return notFound();
    return ok(user.toJson());
  }
}
