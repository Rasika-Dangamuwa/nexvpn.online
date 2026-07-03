import 'package:shelf/shelf.dart' hide ServerHandler;
import 'package:shelf_router/shelf_router.dart';
import 'config/app_config.dart';
import 'config/database.dart';
import 'handlers/auth_handler.dart';
import 'handlers/device_handler.dart';
import 'handlers/device_subscription_handler.dart';
import 'handlers/server_handler.dart';
import 'handlers/user_handler.dart';
import 'handlers/admin/admin_device_handler.dart';
import 'handlers/admin/admin_device_plan_handler.dart';
import 'handlers/admin/admin_payment_handler.dart';
import 'handlers/admin/admin_plan_handler.dart';
import 'handlers/admin/admin_server_handler.dart';
import 'handlers/admin/admin_stats_handler.dart';
import 'handlers/admin/admin_user_handler.dart';
import 'handlers/admin/admin_settings_handler.dart';
import 'handlers/admin/admin_v2ray_handler.dart';
import 'handlers/invoice_handler.dart';
import 'middleware/auth_middleware.dart';
import 'repositories/device_plan_repository.dart';
import 'repositories/device_payment_repository.dart';
import 'repositories/device_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/server_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/user_repository.dart';
import 'services/auth_service.dart';
import 'services/server_provisioning_service.dart';
import 'services/vmess_service.dart';
import 'services/xray_sync_service.dart';

Future<Handler> buildApp() async {
  final db = Database.pool;

  // Repositories
  final userRepo       = UserRepository(db);
  final deviceRepo     = DeviceRepository(db);
  final serverRepo     = ServerRepository(db);
  final planRepo       = PlanRepository(db);
  final devicePlanRepo = DevicePlanRepository(db);
  final devicePayRepo  = DevicePaymentRepository(db);
  final settingsRepo   = SettingsRepository(db);

  // Services
  final authSvc      = AuthService(db);
  final vmessSvc     = VmessService();
  final xraySvc      = XraySyncService(deviceRepo, serverRepo, settingsRepo);
  final provisionSvc = ServerProvisioningService(serverRepo, settingsRepo, xraySvc);

  // Handlers
  final authH        = AuthHandler(userRepo, authSvc, settingsRepo);
  final userH        = UserHandler(userRepo, authSvc);
  final deviceH      = DeviceHandler(deviceRepo, serverRepo, userRepo, devicePlanRepo, vmessSvc, xraySvc);
  final serverH      = ServerHandler(serverRepo, userRepo);
  final adminStatsH  = AdminStatsHandler(userRepo, deviceRepo, planRepo);
  final adminUserH   = AdminUserHandler(userRepo, authSvc);
  final adminDevH    = AdminDeviceHandler(deviceRepo, xraySvc);
  final adminSrvH    = AdminServerHandler(serverRepo, xraySvc, provisionSvc);
  final adminPlanH   = AdminPlanHandler(planRepo);
  final adminV2RayH  = AdminV2RayHandler(xraySvc, deviceRepo);
  final deviceSubH   = DeviceSubscriptionHandler(deviceRepo, devicePlanRepo, devicePayRepo, xraySvc);
  final adminPayH    = AdminPaymentHandler(devicePayRepo, deviceRepo, xraySvc);
  final adminDevPlanH  = AdminDevicePlanHandler(devicePlanRepo);
  final adminSettingsH = AdminSettingsHandler(settingsRepo);
  final invoiceH       = InvoiceHandler(devicePayRepo);

  // Auth-protected middleware stack
  final authPipeline  = Pipeline().addMiddleware(authMiddleware(authSvc));
  final adminPipeline = authPipeline.addMiddleware(adminMiddleware());

  final router = Router()
    // Public
    ..mount('/api/auth/',    authH.router)
    // Client (auth required)
    ..mount('/api/user/',    authPipeline.addHandler(userH.router))
    ..mount('/api/devices/', authPipeline.addHandler(deviceH.router))
    ..mount('/api/servers/', authPipeline.addHandler(serverH.router))
    // Admin (auth + admin role required)
    ..mount('/api/admin/stats/',        adminPipeline.addHandler(adminStatsH.router))
    ..mount('/api/admin/users/',        adminPipeline.addHandler(adminUserH.router))
    ..mount('/api/admin/devices/',      adminPipeline.addHandler(adminDevH.router))
    ..mount('/api/admin/servers/',      adminPipeline.addHandler(adminSrvH.router))
    ..mount('/api/admin/plans/',        adminPipeline.addHandler(adminPlanH.router))
    ..mount('/api/admin/v2ray/',        adminPipeline.addHandler(adminV2RayH.router))
    ..mount('/api/subscriptions/',      authPipeline.addHandler(deviceSubH.router))
    ..mount('/api/invoices/',           authPipeline.addHandler(invoiceH.router))
    ..mount('/api/admin/payments/',     adminPipeline.addHandler(adminPayH.router))
    ..mount('/api/admin/device-plans/', adminPipeline.addHandler(adminDevPlanH.router))
    ..mount('/api/admin/settings/',     adminPipeline.addHandler(adminSettingsH.router));

  return Pipeline()
      .addMiddleware(_corsMiddleware())
      .addMiddleware(logRequests())
      .addHandler(router);
}

Middleware _corsMiddleware() {
  const corsHeaders = {
    'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Max-Age': '86400',
  };
  return (Handler inner) => (Request req) async {
    final origin = req.headers['origin'] ?? '';
    final allowed = origin.isEmpty ||
        origin == 'https://nexvpn.online' ||
        origin == 'https://www.nexvpn.online' ||
        origin.startsWith('http://localhost') ||
        origin.startsWith('http://127.0.0.1');
    final allowOrigin = allowed ? (origin.isEmpty ? '*' : origin) : 'null';

    if (req.method == 'OPTIONS') {
      return Response.ok('', headers: {
        ...corsHeaders,
        'Access-Control-Allow-Origin': allowOrigin,
      });
    }

    try {
      final res = await inner(req);
      return res.change(headers: {
        ...corsHeaders,
        'Access-Control-Allow-Origin': allowOrigin,
      });
    } catch (e) {
      return Response.internalServerError(
        body: '{"status":"error","message":"Internal server error"}',
        headers: {
          'content-type': 'application/json',
          ...corsHeaders,
          'Access-Control-Allow-Origin': allowOrigin,
        },
      );
    }
  };
}
