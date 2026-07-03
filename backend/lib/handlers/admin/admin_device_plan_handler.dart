import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/device_plan_repository.dart';
import '../../utils/response_helper.dart';

class AdminDevicePlanHandler {
  final DevicePlanRepository _plans;
  AdminDevicePlanHandler(this._plans);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.post('/', _create);
    r.patch('/<id>', _update);
    r.delete('/<id>', _delete);
    return r;
  }

  Future<Response> _list(Request req) async {
    final plans = await _plans.listAll();
    return ok(plans.map((p) => p.toJson()).toList());
  }

  Future<Response> _create(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final name = body['name'] as String?;
    final price = (body['price'] as num?)?.toDouble();
    final durationDays = (body['duration_days'] as int?) ?? 30;
    final description = body['description'] as String?;

    if (name == null || name.trim().isEmpty) return badRequest('name is required');
    if (price == null || price <= 0) return badRequest('price must be positive');

    final category = (body['category'] as String?)?.trim().toUpperCase() ?? 'GENERAL';
    final provider = (body['provider'] as String?)?.trim().toUpperCase();
    final activationType = (body['activation_type'] as String?)?.trim() ?? 'auto';
    final serverId = body['server_id'] as int?;

    // VLESS config
    final host = body['host'] as String?;
    final port = body['port'] as int?;
    final protocol = body['protocol'] as String?;
    final network = body['network'] as String?;
    final path = body['path'] as String?;
    final tls = body['tls'] as bool?;
    final sni = body['sni'] as String?;
    final alterId = body['alter_id'] as int?;
    final region = body['region'] as String?;

    if (host == null || host.trim().isEmpty) return badRequest('host is required');

    final plan = await _plans.create(
      name: name.trim(),
      price: price,
      durationDays: durationDays,
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      serverId: serverId,
      category: category,
      provider: provider?.isEmpty == true ? null : provider,
      activationType: activationType,
      host: host.trim(),
      port: port ?? 443,
      protocol: protocol?.trim() ?? 'vless',
      network: network?.trim() ?? 'ws',
      path: path?.trim() ?? '/ws',
      tls: tls ?? true,
      sni: sni?.trim().isEmpty == true ? null : sni?.trim(),
      alterId: alterId ?? 0,
      region: region?.trim() ?? 'sg',
    );
    return created(plan.toJson());
  }

  Future<Response> _update(Request req, String id) async {
    final planId = int.tryParse(id);
    if (planId == null) return badRequest('Invalid plan id');

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;

    String? _str(String key) {
      if (!body.containsKey(key)) return null;
      final v = body[key] as String?;
      return v?.trim().isEmpty == true ? null : v?.trim();
    }

    String? _upper(String key) {
      final v = _str(key);
      return v?.toUpperCase();
    }

    final plan = await _plans.update(
      planId,
      name: _str('name'),
      price: (body['price'] as num?)?.toDouble(),
      durationDays: body['duration_days'] as int?,
      description: body.containsKey('description') ? (body['description'] as String?) : null,
      isActive: body['is_active'] as bool?,
      serverId: body.containsKey('server_id') ? (body['server_id'] as int?) : null,
      clearServerId: body.containsKey('server_id') && body['server_id'] == null,
      category: body.containsKey('category') ? _upper('category') : null,
      provider: body.containsKey('provider') ? _upper('provider') : null,
      activationType: _str('activation_type'),
      host: _str('host'),
      port: body['port'] as int?,
      protocol: _str('protocol'),
      network: _str('network'),
      path: _str('path'),
      tls: body['tls'] as bool?,
      sni: _str('sni'),
      alterId: body['alter_id'] as int?,
      region: _str('region'),
    );
    if (plan == null) return notFound();
    return ok(plan.toJson());
  }

  Future<Response> _delete(Request req, String id) async {
    final planId = int.tryParse(id);
    if (planId == null) return badRequest('Invalid plan id');
    await _plans.delete(planId);
    return ok({'message': 'Plan deactivated'});
  }
}
