import 'dart:async';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../middleware/auth_middleware.dart';
import '../repositories/device_repository.dart';
import '../repositories/device_plan_repository.dart';
import '../repositories/server_repository.dart';
import '../repositories/user_repository.dart';
import '../services/xray_sync_service.dart';
import '../services/vmess_service.dart';
import '../utils/response_helper.dart';

class DeviceHandler {
  final DeviceRepository _devices;
  final ServerRepository _servers;
  final UserRepository _users;
  final DevicePlanRepository _plans;
  final VmessService _vmess;
  final XraySyncService _v2ray;

  DeviceHandler(this._devices, this._servers, this._users, this._plans, this._vmess, this._v2ray);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.post('/', _create);
    r.get('/<id>', _get);
    r.patch('/<id>', _update);
    r.delete('/<id>', _delete);
    r.get('/<id>/config', _getConfig);
    r.get('/<id>/download/json', _downloadJson);
    r.get('/<id>/download/bash', _downloadBash);
    return r;
  }

  Future<Response> _list(Request req) async {
    final uid = getUserId(req);
    final devices = await _devices.findByUser(uid);
    return ok(devices.map((d) => d.toJson()).toList());
  }

  Future<Response> _create(Request req) async {
    final uid = getUserId(req);
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final name = (body['name'] as String?)?.trim();
    if (name == null || name.isEmpty) return badRequest('name is required');

    final planId = body['plan_id'] as int?;
    final serverId = body['server_id'] as int?;

    int? resolvedServerId = serverId;
    bool requiresPayment = false;

    if (planId != null) {
      final plan = await _plans.findById(planId);
      if (plan == null || !plan.isActive) return notFound('Plan not found');

      // Use the plan's linked server directly; fall back to legacy findOrCreate only for old plans
      if (plan.serverId != null) {
        resolvedServerId = plan.serverId;
      } else {
        if (!plan.hasVlessConfig) return badRequest('Plan has no server configuration');
        resolvedServerId = await _servers.findOrCreateFromPlan(
          name: plan.name,
          host: plan.host!,
          port: plan.port ?? 443,
          protocol: plan.protocol ?? 'vless',
          network: plan.network ?? 'ws',
          path: plan.path ?? '/ws',
          tls: plan.tls ?? true,
          sni: plan.sni,
          alterId: plan.alterId ?? 0,
          region: plan.region ?? 'sg',
        );
      }
      requiresPayment = true;
    }

    if (resolvedServerId == null) return badRequest('plan_id or server_id is required');

    final server = await _servers.findById(resolvedServerId);
    if (server == null || !server.isActive) return notFound('Server not found');

    // Admin users get devices activated immediately; regular users need payment confirmation
    final isAdmin = getUserRole(req) == 'admin';
    final device = await _devices.create(
      userId: uid,
      serverId: resolvedServerId,
      name: name,
      isActive: isAdmin || !requiresPayment,
    );
    unawaited(_v2ray.sync().catchError((_) {}));
    return created(device.toJson());
  }

  Future<Response> _get(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    return ok(device.toJson());
  }

  Future<Response> _update(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final fields = <String, dynamic>{};
    if (body['name'] != null) fields['name'] = body['name'];
    if (body['server_id'] != null) fields['server_id'] = body['server_id'];
    if (body.containsKey('is_active')) {
      final wantActive = body['is_active'] as bool;
      if (wantActive) {
        final isExpired = device.subscriptionExpiresAt != null &&
            device.subscriptionExpiresAt!.isBefore(DateTime.now().toUtc());
        if (device.paymentStatus != 'confirmed' || isExpired) {
          return forbidden('Cannot activate a suspended or expired device');
        }
      }
      fields['is_active'] = wantActive;
    }

    final updated = await _devices.update(id, fields);
    if (fields.containsKey('is_active')) {
      unawaited(_v2ray.sync().catchError((_) {}));
    }
    return ok(updated?.toJson());
  }

  Future<Response> _delete(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    await _devices.delete(id);
    unawaited(_v2ray.sync().catchError((_) {}));
    return noContent();
  }

  Future<Response> _getConfig(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    return ok({
      'vless_link':   _vmess.buildVlessLink(device),
      'vmess_link':   _vmess.buildVmessLink(device),
      'reality_link': _vmess.buildRealityLink(device),
    });
  }

  Future<Response> _downloadJson(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    final json = _vmess.buildClientJson(device);
    return Response.ok(
      json,
      headers: {
        'content-type': 'application/json',
        'content-disposition': 'attachment; filename="nexvpn-${device.name}.json"',
      },
    );
  }

  Future<Response> _downloadBash(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    final script = _vmess.buildBashScript(device);
    return Response.ok(
      script,
      headers: {
        'content-type': 'text/x-shellscript',
        'content-disposition': 'attachment; filename="nexvpn-${device.name}.sh"',
      },
    );
  }
}
