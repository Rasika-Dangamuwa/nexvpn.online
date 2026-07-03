import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../features/auth/providers/auth_provider.dart';

class AdminShell extends ConsumerWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width > 900;

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Row(
          children: [
            _AdminSidebar(onClose: null),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      drawer: Drawer(child: _AdminSidebar(onClose: () => Navigator.of(context).pop())),
      appBar: AppBar(
        backgroundColor: AppColors.bg2,
        title: const Text('NexVPN Admin', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 20),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: child,
    );
  }
}

class _AdminSidebar extends ConsumerWidget {
  final VoidCallback? onClose;
  const _AdminSidebar({this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;

    final items = [
      (icon: Icons.dashboard_outlined,   label: 'Dashboard', path: '/admin/dashboard'),
      (icon: Icons.people_outline,       label: 'Users',     path: '/admin/users'),
      (icon: Icons.devices_other,        label: 'Devices',   path: '/admin/devices'),
      (icon: Icons.dns_outlined,         label: 'Servers',   path: '/admin/servers'),
      (icon: Icons.receipt_long_outlined,label: 'Payments',  path: '/admin/payments'),
      (icon: Icons.inventory_2_outlined, label: 'Packages',  path: '/admin/packages'),
      (icon: Icons.sync,                 label: 'Xray Sync', path: '/admin/v2ray'),
      (icon: Icons.settings_outlined,    label: 'Settings',  path: '/admin/settings'),
    ];

    return Container(
      width: 220,
      color: AppColors.bg2,
      child: Column(
        children: [
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text('Nex', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const Text('VPN', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                    color: AppColors.accent2)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x146C63FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Admin', style: TextStyle(fontSize: 11, color: AppColors.accent2,
                      fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: items.map((item) {
                final active = location == item.path;
                return GestureDetector(
                  onTap: () {
                    onClose?.call();
                    context.go(item.path);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? const Color(0x126C63FF) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: active ? Border.all(color: const Color(0x306C63FF)) : null,
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon,
                            size: 18,
                            color: active ? AppColors.accent2 : AppColors.text2),
                        const SizedBox(width: 10),
                        Text(item.label,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                              color: active ? AppColors.text : AppColors.text2,
                            )),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: GestureDetector(
              onTap: () => ref.read(authProvider.notifier).logout(),
              child: Row(
                children: [
                  const Icon(Icons.logout, size: 16, color: AppColors.text3),
                  const SizedBox(width: 8),
                  const Text('Logout', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.text3)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
