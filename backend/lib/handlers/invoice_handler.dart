import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../middleware/auth_middleware.dart';
import '../repositories/device_payment_repository.dart';
import '../utils/response_helper.dart';

class InvoiceHandler {
  final DevicePaymentRepository _payments;
  InvoiceHandler(this._payments);

  Router get router {
    final r = Router();
    r.get('/', _list);
    return r;
  }

  Future<Response> _list(Request req) async {
    final uid = getUserId(req);
    final page = int.tryParse(req.url.queryParameters['page'] ?? '1') ?? 1;
    final limit = int.tryParse(req.url.queryParameters['limit'] ?? '20') ?? 20;
    final (invoices, total) = await _payments.forUser(uid, page: page, limit: limit);
    return ok({
      'invoices': invoices.map((i) => i.toJson()).toList(),
      'total': total,
      'page': page,
      'limit': limit,
    });
  }
}
