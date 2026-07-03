import 'package:shelf/shelf.dart';
import '../services/auth_service.dart';
import '../utils/response_helper.dart';

const _authKey = 'authClaims';

Middleware authMiddleware(AuthService authService) {
  return (Handler inner) {
    return (Request request) async {
      final authHeader = request.headers['authorization'] ?? '';
      if (!authHeader.startsWith('Bearer ')) {
        return unauthorized('Missing or invalid Authorization header');
      }
      final token = authHeader.substring(7);
      final claims = authService.verifyAccessToken(token);
      if (claims == null) return unauthorized('Invalid or expired token');
      final updated = request.change(context: {_authKey: claims});
      return inner(updated);
    };
  };
}

Middleware adminMiddleware() {
  return (Handler inner) {
    return (Request request) async {
      final claims = request.context[_authKey] as Map<String, dynamic>?;
      if (claims == null || claims['role'] != 'admin') {
        return forbidden('Admin access required');
      }
      return inner(request);
    };
  };
}

Map<String, dynamic> getClaims(Request request) =>
    (request.context[_authKey] as Map<String, dynamic>?) ?? {};

String getUserId(Request request) => getClaims(request)['sub'] as String? ?? '';
String getUserRole(Request request) => getClaims(request)['role'] as String? ?? '';
