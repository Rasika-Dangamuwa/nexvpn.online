import 'dart:async';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/device_repository.dart';
import '../../services/xray_sync_service.dart';
import '../../utils/response_helper.dart';

class AdminDeviceHandler {
  final DeviceRepository _devices;
  final XraySyncService _v2ray;
  AdminDeviceHandler(this._devices, this._v2ray);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.delete('/<id>', _delete);
    r.patch('/<id>', _update);
    return r;
  }

  Future<Response> _list(Request req) async {
    final p = req.url.queryParameters;
    final page = int.tryParse(p['page'] ?? '1') ?? 1;
    final limit = int.tryParse(p['limit'] ?? '20') ?? 20;
    final (devices, total) = await _devices.adminList(
      page: page,
      limit: limit,
      userId: p['user_id'],
      serverId: p['server_id'] != null ? int.tryParse(p['server_id']!) : null,
    );
    return ok({
      'devices': devices.map((d) => d.toJson()).toList(),
      'total': total,
      'page': page,
      'limit': limit,
    });
  }

  Future<Response> _delete(Request req, String id) async {
    if (await _devices.findById(id) == null) return notFound();
    await _devices.delete(id);
    unawaited(_v2ray.sync().catchError((_) {}));
    return noContent();
  }

  Future<Response> _update(Request req, String id) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final fields = <String, dynamic>{};
    if (body['is_active'] != null) fields['is_active'] = body['is_active'];
    if (body['name'] != null) fields['name'] = body['name'];
    final device = await _devices.update(id, fields);
    if (device == null) return notFound();
    return ok(device.toJson());
  }
}
