import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../features/auth/providers/auth_provider.dart';

class ClientShell extends ConsumerStatefulWidget {
  final Widget child;
  const ClientShell({super.key, required this.child});

  @override
  ConsumerState<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends ConsumerState<ClientShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  int _getBottomNavIndex(String loc) {
    if (loc.startsWith('/my-vpns') ||
        loc.startsWith('/my-configs') ||
        loc.startsWith('/add-device') ||
        loc.startsWith('/checkout')) return 1;
    if (loc.startsWith('/store')) return 2;
    if (loc.startsWith('/invoices')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    final loc = GoRouterState.of(context).matchedLocation;

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Row(
          children: [
            _Sidebar(onClose: null),
            Container(width: 1, color: AppColors.border),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    const bottomRoutes = ['/dashboard', '/my-vpns', '/store', '/invoices'];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg2,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Text('Nex',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('VPN',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent2)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text2),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
        ],
      ),
      endDrawer: Drawer(
        backgroundColor: AppColors.bg2,
        child: _MoreDrawer(
          onClose: () => _scaffoldKey.currentState?.closeEndDrawer(),
          currentLoc: loc,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.bg2,
        selectedItemColor: AppColors.accent2,
        unselectedItemColor: AppColors.text3,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        currentIndex: _getBottomNavIndex(loc),
        onTap: (i) {
          if (i == 4) {
            _scaffoldKey.currentState?.openEndDrawer();
            return;
          }
          context.go(bottomRoutes[i]);
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.vpn_key_rounded), label: 'My VPNs'),
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront_rounded), label: 'Store'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded), label: 'Invoices'),
          BottomNavigationBarItem(
              icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
      body: widget.child,
    );
  }
}

// ── More drawer (mobile) ──────────────────────────────────────────────────────

class _MoreDrawer extends ConsumerWidget {
  final VoidCallback onClose;
  final String currentLoc;
  const _MoreDrawer({required this.onClose, required this.currentLoc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    final items = [
      _NavItem(Icons.tune_rounded, 'My Configs', '/my-configs'),
      _NavItem(Icons.play_circle_outline_rounded, 'Tutorials & Apps',
          '/tutorials'),
      _NavItem(Icons.support_agent_rounded, 'Support Tickets', '/support'),
      _NavItem(Icons.person_rounded, 'My Profile', '/profile'),
    ];

    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 16),
          // User card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.accent.withOpacity(0.15),
                    child: Text(
                      (user?.fullName?.isNotEmpty == true
                              ? user!.fullName![0]
                              : user?.email[0] ?? 'U')
                          .toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.accent2,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName?.split(' ').first ?? 'User',
                          style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.text3,
                              fontFamily: 'Inter'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: items
                  .map((item) => _NavTile(
                        item: item,
                        isActive: currentLoc.startsWith(item.path),
                        onClose: onClose,
                      ))
                  .toList(),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(12),
            child: GestureDetector(
              onTap: () => ref.read(authProvider.notifier).logout(),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: AppColors.text3),
                    const SizedBox(width: 10),
                    Text('Logout',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: AppColors.text3)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sidebar (wide screen) ─────────────────────────────────────────────────────

class _Sidebar extends ConsumerWidget {
  final VoidCallback? onClose;
  const _Sidebar({this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = GoRouterState.of(context).matchedLocation;
    final user = ref.watch(authProvider).user;

    final sections = [
      [
        _NavItem(Icons.dashboard_rounded, 'Dashboard', '/dashboard'),
        _NavItem(Icons.vpn_key_rounded, 'My VPNs', '/my-vpns'),
        _NavItem(Icons.tune_rounded, 'My Configs', '/my-configs'),
      ],
      [
        _NavItem(Icons.storefront_rounded, 'Buy VPN', '/store'),
        _NavItem(Icons.receipt_long_rounded, 'My Invoices', '/invoices'),
      ],
      [
        _NavItem(Icons.play_circle_outline_rounded, 'Tutorials & Apps',
            '/tutorials'),
        _NavItem(Icons.support_agent_rounded, 'Support Tickets', '/support'),
      ],
      [
        _NavItem(Icons.person_rounded, 'My Profile', '/profile'),
      ],
    ];

    return Container(
      width: 240,
      color: AppColors.bg2,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.accent2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('N',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 10),
                const Text('Nex',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('VPN',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent2)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.accent.withOpacity(0.15),
                    child: Text(
                      (user?.fullName?.isNotEmpty == true
                              ? user!.fullName![0]
                              : user?.email[0] ?? 'U')
                          .toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.accent2,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName?.split(' ').first ?? 'User',
                          style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.text3,
                            fontFamily: 'Inter',
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (int i = 0; i < sections.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                  for (final item in sections[i])
                    _NavTile(
                        item: item,
                        isActive: loc.startsWith(item.path),
                        onClose: onClose),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(12),
            child: GestureDetector(
              onTap: () => ref.read(authProvider.notifier).logout(),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: AppColors.text3),
                    const SizedBox(width: 10),
                    Text('Logout',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: AppColors.text3)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String path;
  const _NavItem(this.icon, this.label, this.path);
}

class _NavTile extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final VoidCallback? onClose;

  const _NavTile(
      {required this.item, required this.isActive, this.onClose});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          onClose?.call();
          context.go(item.path);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.accent.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(color: AppColors.accent.withOpacity(0.25))
                : null,
          ),
          child: Row(
            children: [
              Icon(item.icon,
                  size: 18,
                  color: isActive ? AppColors.accent2 : AppColors.text2),
              const SizedBox(width: 10),
              Text(item.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isActive ? AppColors.text : AppColors.text2,
                  )),
            ],
          ),
        ),
      );
}
