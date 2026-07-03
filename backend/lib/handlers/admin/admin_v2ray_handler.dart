import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/device_repository.dart';
import '../../services/xray_sync_service.dart';
import '../../services/device_activity_service.dart';
import '../../utils/response_helper.dart';

class AdminV2RayHandler {
  final XraySyncService _sync;
  final DeviceRepository _devices;
  AdminV2RayHandler(this._sync, this._devices);

  Router get router {
    final r = Router();
    r.post('/sync',     _syncHandler);
    r.get('/status',   _status);
    r.get('/activity', _activity);
    return r;
  }

  Future<Response> _syncHandler(Request req) async {
    final result = await _sync.sync();
    if (result.status == 'error') {
      return serverError(result.error ?? 'Sync failed');
    }
    return ok(result.toJson());
  }

  Future<Response> _status(Request req) async {
    final status = await _sync.serviceStatus();
    return ok(status);
  }

  Future<Response> _activity(Request req) async {
    final svc = DeviceActivityService();
    final activity = await svc.getActivity();

    for (final a in activity.values) {
      await _devices.updateActivity(
          a.uuid, a.lastSeen, a.connectionCount, a.isShared, a.uniqueIps);
    }

    return ok({
      'activity': activity.values.map((a) => a.toJson()).toList(),
      'total': activity.length,
    });
  }
}
