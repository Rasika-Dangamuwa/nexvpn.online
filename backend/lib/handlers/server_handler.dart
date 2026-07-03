import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../middleware/auth_middleware.dart';
import '../repositories/server_repository.dart';
import '../repositories/user_repository.dart';
import '../utils/response_helper.dart';

class ServerHandler {
  final ServerRepository _servers;
  final UserRepository _users;
  ServerHandler(this._servers, this._users);

  Router get router {
    final r = Router();
    r.get('/', _list);
    return r;
  }

  Future<Response> _list(Request req) async {
    final uid = getUserId(req);
    final user = await _users.findById(uid);
    final servers = await _servers.findForPlan(user?.planName);
    return ok(servers.map((s) => s.toJson()).toList());
  }
}
