import 'dart:async';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../middleware/auth_middleware.dart';
import '../../repositories/server_repository.dart';
import '../../services/server_provisioning_service.dart';
import '../../services/xray_sync_service.dart';
import '../../utils/response_helper.dart';

class AdminServerHandler {
  final ServerRepository _servers;
  final XraySyncService _sync;
  final ServerProvisioningService _provisioner;

  AdminServerHandler(this._servers, this._sync, this._provisioner);

  Router get router {
    final r = Router();
    r.get('/',                _list);
    r.post('/',               _create);
    r.patch('/<id>',          _update);
    r.delete('/<id>',         _delete);
    r.post('/<id>/provision', _provision);
    r.get('/<id>/status',     _status);
    r.post('/<id>/move-devices', _moveDevices);
    r.post('/<id>/sync',      _syncServer);
    return r;
  }

  Future<Response> _list(Request req) async {
    final servers = await _servers.findAll(activeOnly: false);
    return ok(servers.map((s) => s.toJson()).toList());
  }

  Future<Response> _create(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    if (body['name'] == null || body['host'] == null) {
      return badRequest('name and host are required');
    }
    final fields = <String, dynamic>{
      'name':          body['name'],
      'region':        body['region']    ?? 'sg',
      'host':          body['host'],
      'port':          body['port']      ?? 443,
      'protocol':      body['protocol'] ?? 'vless',
      'network':       body['network']  ?? 'ws',
      'path':          body['path']     ?? '/ws',
      'tls':           body['tls']      ?? true,
      'sni':           body['sni'],
      'alter_id':      body['alter_id'] ?? 0,
      'plan_required': body['plan_required'],
      'is_active':     body['is_active'] ?? true,
      'subdomain':     body['subdomain'],
      'status':        body['auto_provision'] == true ? 'pending' : 'ready',
      'reality_dest':  body['reality_dest'] ?? 'www.microsoft.com:443',
      'xray_port':     body['xray_port'] ?? 8443,
      'is_local':      false,
    };
    final server = await _servers.create(fields);

    // Auto-provision if password provided
    if (body['auto_provision'] == true && body['root_password'] != null) {
      unawaited(
        _provisioner.provision(server.id, body['root_password'] as String)
            .catchError((_) {}),
      );
    }

    return created(server.toJson());
  }

  Future<Response> _update(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final allowed = [
      'name', 'region', 'host', 'port', 'protocol', 'network',
      'path', 'tls', 'sni', 'alter_id', 'plan_required', 'is_active',
      'subdomain', 'reality_dest', 'xray_port', 'status',
    ];
    final fields = {for (final k in allowed) if (body.containsKey(k)) k: body[k]};
    final server = await _servers.update(serverId, fields);
    if (server == null) return notFound();

    // Sync Xray config so new host/settings take effect
    unawaited(_sync.syncServer(serverId).catchError((_) {}));
    return ok(server.toJson());
  }

  Future<Response> _delete(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');

    final server = await _servers.findById(serverId);
    if (server == null) return notFound();
    if (server.isLocal) return forbidden('Cannot delete the local server');

    await _servers.delete(serverId);
    return noContent();
  }

  /// Trigger or retry provisioning on an existing server record.
  Future<Response> _provision(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final password = body['root_password'] as String?;
    if (password == null || password.isEmpty) return badRequest('root_password is required');

    unawaited(
      _provisioner.provision(serverId, password).catchError((_) {}),
    );
    return ok({'message': 'Provisioning started'});
  }

  /// Poll provisioning status.
  Future<Response> _status(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');
    final server = await _servers.findById(serverId);
    if (server == null) return notFound();
    return ok({
      'status': server.status,
      'provision_error': server.provisionError,
      'has_reality': server.hasReality,
    });
  }

  /// Bulk-move all devices from this server to another server.
  Future<Response> _moveDevices(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final targetId = body['target_server_id'] as int?;
    if (targetId == null) return badRequest('target_server_id is required');

    final target = await _servers.findById(targetId);
    if (target == null || target.status != 'ready') {
      return badRequest('Target server is not ready');
    }

    await _servers.moveDevices(serverId, targetId);

    // Sync both servers
    unawaited(_sync.syncServer(serverId).catchError((_) {}));
    unawaited(_sync.syncServer(targetId).catchError((_) {}));

    return ok({'message': 'Devices moved and sync started'});
  }

  /// Manually trigger Xray sync for this server.
  Future<Response> _syncServer(Request req, String id) async {
    final serverId = int.tryParse(id);
    if (serverId == null) return badRequest('Invalid server id');
    final result = await _sync.syncServer(serverId);
    return ok(result.toJson());
  }
}
