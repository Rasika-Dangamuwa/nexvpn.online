import 'dart:async';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../middleware/auth_middleware.dart';
import '../repositories/device_repository.dart';
import '../repositories/device_plan_repository.dart';
import '../repositories/device_payment_repository.dart';
import '../services/xray_sync_service.dart';
import '../utils/response_helper.dart';

class DeviceSubscriptionHandler {
  final DeviceRepository _devices;
  final DevicePlanRepository _plans;
  final DevicePaymentRepository _payments;
  final XraySyncService _v2ray;

  DeviceSubscriptionHandler(this._devices, this._plans, this._payments, this._v2ray);

  Router get router {
    final r = Router();
    r.get('/plans', _listPlans);
    r.post('/<id>/subscribe', _subscribe);
    r.post('/<id>/extend', _extend);
    r.get('/<id>/payments', _devicePayments);
    return r;
  }

  Future<Response> _listPlans(Request req) async {
    final plans = await _plans.listActive();
    return ok(plans.map((p) => p.toJson()).toList());
  }

  Future<Response> _subscribe(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final planId = body['plan_id'] as int?;
    final bankSlipData = body['bank_slip_data'] as String?;
    final bankSlipName = body['bank_slip_name'] as String?;

    if (planId == null) return badRequest('plan_id is required');
    if (bankSlipData == null || bankSlipData.isEmpty) {
      return badRequest('bank_slip_data is required');
    }

    final plan = await _plans.findById(planId);
    if (plan == null || !plan.isActive) return notFound('Plan not found');

    // Instant activation: set expiry to now + plan duration
    final newExpiry = DateTime.now().toUtc().add(Duration(days: plan.durationDays));

    // Update device: activate, set expiry, mark payment pending
    await _devices.updateSubscription(
      id: id,
      expiresAt: newExpiry,
      paymentStatus: 'pending',
      isActive: true,
    );

    // Create payment record
    await _payments.create(
      deviceId: id,
      userId: uid,
      planId: planId,
      amount: plan.price,
      paymentType: 'new',
      newExpiresAt: newExpiry,
      bankSlipData: bankSlipData,
      bankSlipName: bankSlipName,
    );

    // Sync V2Ray so device is active immediately
    unawaited(_v2ray.sync().catchError((_) {}));

    return ok({
      'message': 'Subscribed successfully. Payment pending confirmation.',
      'expires_at': newExpiry.toIso8601String(),
      'payment_status': 'pending',
    });
  }

  Future<Response> _extend(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final planId = body['plan_id'] as int?;
    final bankSlipData = body['bank_slip_data'] as String?;
    final bankSlipName = body['bank_slip_name'] as String?;

    if (planId == null) return badRequest('plan_id is required');
    if (bankSlipData == null || bankSlipData.isEmpty) {
      return badRequest('bank_slip_data is required');
    }

    final plan = await _plans.findById(planId);
    if (plan == null || !plan.isActive) return notFound('Plan not found');

    // Extend from current expiry (or now if already expired)
    final base = (device.subscriptionExpiresAt != null &&
            device.subscriptionExpiresAt!.isAfter(DateTime.now().toUtc()))
        ? device.subscriptionExpiresAt!
        : DateTime.now().toUtc();
    final newExpiry = base.add(Duration(days: plan.durationDays));

    await _devices.updateSubscription(
      id: id,
      expiresAt: newExpiry,
      paymentStatus: 'pending',
      isActive: true,
    );

    await _payments.create(
      deviceId: id,
      userId: uid,
      planId: planId,
      amount: plan.price,
      paymentType: 'extend',
      newExpiresAt: newExpiry,
      bankSlipData: bankSlipData,
      bankSlipName: bankSlipName,
    );

    unawaited(_v2ray.sync().catchError((_) {}));

    return ok({
      'message': 'Extended successfully. Payment pending confirmation.',
      'expires_at': newExpiry.toIso8601String(),
      'payment_status': 'pending',
    });
  }

  Future<Response> _devicePayments(Request req, String id) async {
    final uid = getUserId(req);
    final device = await _devices.findById(id);
    if (device == null || device.userId != uid) return notFound();
    final payments = await _payments.forDevice(id);
    return ok(payments.map((p) => p.toJson()).toList());
  }
}
