import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/device_repository.dart';
import '../../repositories/plan_repository.dart';
import '../../repositories/user_repository.dart';
import '../../utils/response_helper.dart';

class AdminStatsHandler {
  final UserRepository _users;
  final DeviceRepository _devices;
  final PlanRepository _plans;
  AdminStatsHandler(this._users, this._devices, this._plans);

  Router get router {
    final r = Router();
    r.get('/', _stats);
    return r;
  }

  Future<Response> _stats(Request req) async {
    final userStats = await _users.stats();
    final totalDevices = await _devices.totalCount();
    final revenue = await _plans.revenueByPlan();

    return ok({
      'total_users': userStats['total_users'],
      'active_users': userStats['active_users'],
      'expired_users': userStats['expired_users'],
      'total_devices': totalDevices,
      'revenue_by_plan': revenue,
    });
  }
}
