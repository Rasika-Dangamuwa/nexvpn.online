import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/plan_repository.dart';
import '../../utils/response_helper.dart';

class AdminPlanHandler {
  final PlanRepository _plans;
  AdminPlanHandler(this._plans);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.post('/', _create);
    r.patch('/<id>', _update);
    r.delete('/<id>', _delete);
    return r;
  }

  Future<Response> _list(Request req) async {
    return ok(await _plans.findAll());
  }

  Future<Response> _create(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    if (body['name'] == null || body['price'] == null) {
      return badRequest('name and price are required');
    }
    return created(await _plans.create({
      'name': body['name'],
      'price': body['price'],
      'max_devices': body['max_devices'] ?? 3,
      'duration_days': body['duration_days'] ?? 30,
      'usa_access': body['usa_access'] ?? false,
      'description': body['description'],
      'is_active': body['is_active'] ?? true,
    }));
  }

  Future<Response> _update(Request req, String id) async {
    final planId = int.tryParse(id);
    if (planId == null) return badRequest('Invalid plan id');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final allowed = ['name', 'price', 'max_devices', 'duration_days',
      'usa_access', 'description', 'is_active'];
    final fields = {for (final k in allowed) if (body.containsKey(k)) k: body[k]};
    final plan = await _plans.update(planId, fields);
    if (plan == null) return notFound();
    return ok(plan);
  }

  Future<Response> _delete(Request req, String id) async {
    final planId = int.tryParse(id);
    if (planId == null) return badRequest('Invalid plan id');
    await _plans.delete(planId);
    return noContent();
  }
}
