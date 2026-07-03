class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://nexvpn.online',
  );

  // Auth
  static const auth         = '/api/auth';
  static const login        = '$auth/login';
  static const register     = '$auth/register';
  static const refresh      = '$auth/refresh';
  static const logout       = '$auth/logout';

  // Client
  static const me           = '/api/user/me';
  static const changePass   = '/api/user/change-password';
  static const devices      = '/api/devices/';
  static const servers      = '/api/servers/';

  static String deviceById(String id)     => '/api/devices/$id';
  static String deviceConfig(String id)   => '/api/devices/$id/config';
  static String downloadJson(String id)   => '/api/devices/$id/download/json';
  static String downloadBash(String id)   => '/api/devices/$id/download/bash';

  // Admin
  static const adminStats   = '/api/admin/stats/';
  static const adminUsers   = '/api/admin/users/';
  static const adminDevices = '/api/admin/devices/';
  static const adminServers = '/api/admin/servers/';
  static const adminPlans   = '/api/admin/plans/';
  static const v2raySync     = '/api/admin/v2ray/sync';
  static const v2rayStatus   = '/api/admin/v2ray/status';
  static const v2rayActivity = '/api/admin/v2ray/activity';

  // Subscriptions
  static const subscriptionPlans = '/api/subscriptions/plans';
  static String deviceSubscribe(String id)  => '/api/subscriptions/$id/subscribe';
  static String deviceExtend(String id)     => '/api/subscriptions/$id/extend';
  static String devicePayments(String id)   => '/api/subscriptions/$id/payments';

  // Admin device plans
  static const adminDevicePlans = '/api/admin/device-plans/';
  static String adminDevicePlanById(int id) => '/api/admin/device-plans/$id';

  // Admin payments
  static const adminPayments = '/api/admin/payments/';
  static String adminPaymentById(String id)      => '/api/admin/payments/$id';
  static String adminPaymentSlip(String id)      => '/api/admin/payments/$id/slip';
  static String adminPaymentConfirm(String id)   => '/api/admin/payments/$id/confirm';
  static String adminPaymentReject(String id)    => '/api/admin/payments/$id/reject';

  // Admin settings
  static const adminSettings        = '/api/admin/settings/';
  static const adminSettingsSignup  = '/api/admin/settings/signup';

  static String adminUserById(String id)   => '/api/admin/users/$id';
  static String adminSuspend(String id)    => '/api/admin/users/$id/suspend';
  static String adminActivate(String id)   => '/api/admin/users/$id/activate';
  static String adminDeviceById(String id) => '/api/admin/devices/$id';
  static String adminServerById(int id)           => '/api/admin/servers/$id';
  static String adminServerProvision(int id)      => '/api/admin/servers/$id/provision';
  static String adminServerStatus(int id)         => '/api/admin/servers/$id/status';
  static String adminServerMoveDevices(int id)    => '/api/admin/servers/$id/move-devices';
  static String adminServerSync(int id)           => '/api/admin/servers/$id/sync';
  static String adminPlanById(int id)             => '/api/admin/plans/$id';
}
