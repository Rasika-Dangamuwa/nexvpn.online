import 'dart:async';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../middleware/auth_middleware.dart';
import '../../repositories/device_repository.dart';
import '../../repositories/device_payment_repository.dart';
import '../../services/xray_sync_service.dart';
import '../../utils/response_helper.dart';

class AdminPaymentHandler {
  final DevicePaymentRepository _payments;
  final DeviceRepository _devices;
  final XraySyncService _v2ray;

  AdminPaymentHandler(this._payments, this._devices, this._v2ray);

  Router get router {
    final r = Router();
    r.get('/', _list);
    r.get('/<id>', _getOne);
    r.get('/<id>/slip', _slip);
    r.post('/<id>/confirm', _confirm);
    r.post('/<id>/reject', _reject);
    return r;
  }

  Future<Response> _list(Request req) async {
    final p = req.url.queryParameters;
    final page = int.tryParse(p['page'] ?? '1') ?? 1;
    final limit = int.tryParse(p['limit'] ?? '20') ?? 20;
    final status = p['status']; // filter by pending/confirmed/rejected

    final (payments, total) = await _payments.adminList(
      status: status,
      page: page,
      limit: limit,
    );

    return ok({
      'payments': payments.map((p) => p.toJson()).toList(),
      'total': total,
      'page': page,
      'limit': limit,
    });
  }

  Future<Response> _getOne(Request req, String id) async {
    final payment = await _payments.findById(id, includeSlip: true);
    if (payment == null) return notFound();
    return ok(payment.toJson(includeSlip: true));
  }

  Future<Response> _slip(Request req, String id) async {
    final slip = await _payments.getBankSlip(id);
    if (slip == null) return notFound('No bank slip attached');
    // Return raw base64 data URI info
    return ok({'bank_slip_data': slip});
  }

  Future<Response> _confirm(Request req, String id) async {
    final adminId = getUserId(req);
    final payment = await _payments.findById(id);
    if (payment == null) return notFound();
    if (payment.status != 'pending') {
      return badRequest('Payment is already ${payment.status}');
    }

    await _payments.confirm(id, adminId);
    // Mark device as confirmed — expiry is already set, just update payment_status
    await _devices.updateSubscription(
      id: payment.deviceId,
      expiresAt: payment.newExpiresAt,
      paymentStatus: 'confirmed',
      isActive: true,
    );

    return ok({'message': 'Payment confirmed. Device subscription active.'});
  }

  Future<Response> _reject(Request req, String id) async {
    final adminId = getUserId(req);
    final payment = await _payments.findById(id);
    if (payment == null) return notFound();
    if (payment.status != 'pending') {
      return badRequest('Payment is already ${payment.status}');
    }

    final body = req.contentLength != null && req.contentLength! > 0
        ? jsonDecode(await req.readAsString()) as Map<String, dynamic>
        : <String, dynamic>{};
    final note = body['note'] as String?;

    await _payments.reject(id, adminId, note);
    // Suspend device
    await _devices.updateSubscription(
      id: payment.deviceId,
      expiresAt: payment.newExpiresAt,
      paymentStatus: 'rejected',
      isActive: false,
    );

    // Remove from V2Ray
    unawaited(_v2ray.sync().catchError((_) {}));

    return ok({'message': 'Payment rejected. Device suspended.'});
  }
}
