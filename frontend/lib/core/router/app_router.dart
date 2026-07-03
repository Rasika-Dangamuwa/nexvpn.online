import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/ui/login_page.dart';
import '../../features/auth/ui/register_page.dart';
import '../../features/client/layout/client_shell.dart';
import '../../features/client/dashboard/ui/client_dashboard_page.dart';
import '../../features/client/devices/ui/device_list_page.dart';
import '../../features/client/devices/ui/device_detail_page.dart';
import '../../features/client/configs/ui/my_configs_page.dart';
import '../../features/client/store/ui/store_page.dart';
import '../../features/client/invoices/ui/invoices_page.dart';
import '../../features/client/support/ui/support_page.dart';
import '../../features/client/tutorials/ui/tutorials_page.dart';
import '../../features/client/profile/ui/profile_page.dart';
import '../../features/admin/layout/admin_shell.dart';
import '../../features/admin/dashboard/ui/admin_dashboard_page.dart';
import '../../features/admin/users/ui/admin_users_page.dart';
import '../../features/admin/devices/ui/admin_devices_page.dart';
import '../../features/admin/servers/ui/admin_servers_page.dart';
import '../../features/admin/v2ray/admin_v2ray_page.dart';
import '../../features/admin/payments/ui/admin_payments_page.dart';
import '../../features/admin/packages/ui/admin_packages_page.dart';
import '../../features/admin/settings/ui/admin_settings_page.dart';
import '../../features/client/store/ui/checkout_page.dart';

const _clientPaths = [
  '/dashboard', '/my-vpns', '/my-configs', '/store',
  '/invoices', '/support', '/tutorials', '/profile',
];

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final isAuth = auth.user != null;
      final loc = state.matchedLocation;
      final isLoginOrRegister = loc == '/login' || loc == '/register';

      if (!isAuth && !isLoginOrRegister) return '/login';
      if (isAuth && isLoginOrRegister) {
        return auth.user!.isAdmin ? '/admin/dashboard' : '/dashboard';
      }
      if (isAuth && !auth.user!.isAdmin && loc.startsWith('/admin')) {
        return '/dashboard';
      }
      if (isAuth && auth.user!.isAdmin &&
          _clientPaths.any((p) => loc.startsWith(p))) {
        return '/admin/dashboard';
      }
      return null;
    },
    refreshListenable: _AuthListenable(ref),
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),

      // Client routes with sidebar shell
      ShellRoute(
        builder: (_, __, child) => ClientShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const ClientDashboardPage()),
          GoRoute(path: '/my-vpns', builder: (_, __) => const DeviceListPage()),
          GoRoute(
            path: '/my-vpns/:id',
            builder: (_, s) => DeviceDetailPage(id: s.pathParameters['id']!),
          ),
          GoRoute(path: '/my-configs', builder: (_, __) => const MyConfigsPage()),
          GoRoute(path: '/store', builder: (_, __) => const StorePage()),
          GoRoute(
            path: '/store/checkout/:planId',
            builder: (_, s) => CheckoutPage(planId: s.pathParameters['planId']!),
          ),
          GoRoute(path: '/invoices', builder: (_, __) => const InvoicesPage()),
          GoRoute(path: '/support', builder: (_, __) => const SupportPage()),
          GoRoute(path: '/tutorials', builder: (_, __) => const TutorialsPage()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
        ],
      ),

      // Admin routes with sidebar shell
      ShellRoute(
        builder: (_, __, child) => AdminShell(child: child),
        routes: [
          GoRoute(path: '/admin/dashboard', builder: (_, __) => const AdminDashboardPage()),
          GoRoute(path: '/admin/users', builder: (_, __) => const AdminUsersPage()),
          GoRoute(path: '/admin/devices', builder: (_, __) => const AdminDevicesPage()),
          GoRoute(path: '/admin/servers', builder: (_, __) => const AdminServersPage()),
          GoRoute(path: '/admin/payments', builder: (_, __) => const AdminPaymentsPage()),
          GoRoute(path: '/admin/packages', builder: (_, __) => const AdminPackagesPage()),
          GoRoute(path: '/admin/v2ray', builder: (_, __) => const AdminV2RayPage()),
          GoRoute(path: '/admin/settings', builder: (_, __) => const AdminSettingsPage()),
        ],
      ),
    ],
  );
});

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(ProviderRef ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
  }
}
