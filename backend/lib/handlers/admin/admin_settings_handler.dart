import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../repositories/settings_repository.dart';
import '../../utils/response_helper.dart';

class AdminSettingsHandler {
  final SettingsRepository _settings;
  AdminSettingsHandler(this._settings);

  Router get router {
    final r = Router();
    r.get('/', _getAll);
    r.patch('/signup', _setSignup);
    return r;
  }

  Future<Response> _getAll(Request req) async {
    final all = await _settings.getAll();
    return ok({
      'signup_enabled': all['signup_enabled'] != 'false',
    });
  }

  Future<Response> _setSignup(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final enabled = body['enabled'];
    if (enabled is! bool) return badRequest('enabled must be a boolean');

    await _settings.set('signup_enabled', enabled ? 'true' : 'false');
    return ok({'signup_enabled': enabled});
  }
}
