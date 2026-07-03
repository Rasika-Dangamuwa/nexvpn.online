import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../features/auth/providers/auth_provider.dart';
import '../../../../features/client/devices/providers/device_provider.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/widgets/nx_card.dart';

class ClientDashboardPage extends ConsumerWidget {
  const ClientDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final devicesAsync = ref.watch(devicesProvider);

    final firstName =
        user?.fullName?.trim().split(' ').first ?? 'there';

    final memberSince = user != null
        ? '${_month(user.createdAt.month)} ${user.createdAt.year}'
        : '';

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Greeting ──────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $firstName',
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.text3,
                            fontFamily: 'Inter'),
                      ),
                    ],
                  ),
                ),
                if (memberSince.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'Member since $memberSince',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.text3,
                          fontFamily: 'Inter'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Alert banner (urgent state) ───────────────────────────
            devicesAsync.maybeWhen(
              data: (devices) {
                final alert = _resolveAlert(devices);
                if (alert == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _AlertBanner(
                    icon: alert.icon,
                    message: alert.message,
                    color: alert.color,
                    actionLabel: alert.actionLabel,
                    onAction: () => context.go(alert.route),
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            // ── VPN status overview ───────────────────────────────────
            devicesAsync.when(
              loading: () => const _StatusRowSkeleton(),
              error: (_, __) => const SizedBox.shrink(),
              data: (devices) {
                final active = devices
                    .where((d) =>
                        d.paymentStatus == 'confirmed' && !d.isExpired)
                    .length;
                final pending = devices
                    .where((d) => d.paymentStatus == 'pending')
                    .length;
                final expiring = devices
                    .where((d) =>
                        d.paymentStatus == 'confirmed' &&
                        !d.isExpired &&
                        _daysLeft(d) <= 5 &&
                        _daysLeft(d) >= 0)
                    .length;
                final noPlan = devices
                    .where((d) =>
                        d.paymentStatus == 'none' ||
                        d.paymentStatus == 'rejected' ||
                        (d.paymentStatus == 'confirmed' && d.isExpired))
                    .length;

                return Row(
                  children: [
                    _StatusBox(
                      label: 'Active',
                      value: '$active',
                      color: AppColors.green,
                      icon: Icons.check_circle_outline_rounded,
                      onTap: () => context.go('/my-vpns'),
                    ),
                    const SizedBox(width: 10),
                    _StatusBox(
                      label: 'Pending',
                      value: '$pending',
                      color: AppColors.amber,
                      icon: Icons.hourglass_top_rounded,
                      onTap: () => context.go('/my-vpns'),
                    ),
                    const SizedBox(width: 10),
                    _StatusBox(
                      label: 'Expiring',
                      value: '$expiring',
                      color: expiring > 0
                          ? AppColors.amber
                          : AppColors.text3,
                      icon: Icons.schedule_rounded,
                      onTap: () => context.go('/my-vpns'),
                    ),
                    const SizedBox(width: 10),
                    _StatusBox(
                      label: 'No Plan',
                      value: '$noPlan',
                      color: noPlan > 0
                          ? AppColors.red
                          : AppColors.text3,
                      icon: Icons.block_rounded,
                      onTap: () => context.go('/store'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // ── Quick actions ─────────────────────────────────────────
            const _SectionLabel('QUICK ACTIONS'),
            const SizedBox(height: 10),
            LayoutBuilder(builder: (ctx, box) {
              final wide = box.maxWidth > 500;
              final tiles = [
                _QuickTile(
                  icon: Icons.vpn_key_rounded,
                  label: 'My VPNs',
                  sub: 'Manage devices',
                  color: AppColors.accent2,
                  onTap: () => context.go('/my-vpns'),
                ),
                _QuickTile(
                  icon: Icons.storefront_rounded,
                  label: 'Buy VPN',
                  sub: 'View plans',
                  color: AppColors.green,
                  onTap: () => context.go('/store'),
                ),
                _QuickTile(
                  icon: Icons.receipt_long_rounded,
                  label: 'Invoices',
                  sub: 'Payment history',
                  color: AppColors.amber,
                  onTap: () => context.go('/invoices'),
                ),
                _QuickTile(
                  icon: Icons.play_circle_outline_rounded,
                  label: 'Tutorials',
                  sub: 'How to connect',
                  color: const Color(0xFF6C63FF),
                  onTap: () => context.go('/tutorials'),
                ),
              ];
              if (wide) {
                return Row(
                  children: tiles
                      .map((t) => Expanded(
                            child: Padding(
                              padding: tiles.indexOf(t) < tiles.length - 1
                                  ? const EdgeInsets.only(right: 10)
                                  : EdgeInsets.zero,
                              child: t,
                            ),
                          ))
                      .toList(),
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: tiles
                    .map((t) => SizedBox(
                          width: (box.maxWidth - 10) / 2,
                          child: t,
                        ))
                    .toList(),
              );
            }),
            const SizedBox(height: 24),

            // ── My VPNs preview ───────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _SectionLabel('MY VPNS'),
                TextButton(
                  onPressed: () => context.go('/my-vpns'),
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero),
                  child: const Text('View all',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.accent2)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            devicesAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(
                      color: AppColors.accent, strokeWidth: 2),
                ),
              ),
              error: (e, _) => NxCard(
                child: Text('Failed to load: $e',
                    style: const TextStyle(
                        color: AppColors.red, fontSize: 13)),
              ),
              data: (devices) {
                if (devices.isEmpty) {
                  return NxCard(
                    child: Column(
                      children: [
                        const Icon(Icons.devices_other_rounded,
                            color: AppColors.text3, size: 36),
                        const SizedBox(height: 12),
                        const Text('No VPN devices yet',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        const Text(
                          'Buy a plan to get your first device.',
                          style: TextStyle(
                              fontSize: 13,
                              color: AppColors.text2),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => context.go('/store'),
                          icon: const Icon(
                              Icons.storefront_rounded,
                              size: 15),
                          label: const Text('Browse Plans'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent2,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Sort: online first, then by expiry
                final sorted = [...devices]..sort((a, b) {
                    if (a.isOnline != b.isOnline) {
                      return a.isOnline ? -1 : 1;
                    }
                    final ae = a.subscriptionExpiresAt;
                    final be = b.subscriptionExpiresAt;
                    if (ae == null && be == null) return 0;
                    if (ae == null) return 1;
                    if (be == null) return -1;
                    return ae.compareTo(be);
                  });

                return Column(
                  children: sorted.take(3).map((d) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DeviceRow(
                        device: d,
                        onTap: () => context.go('/my-vpns/${d.id}'),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  _AlertData? _resolveAlert(List<DeviceModel> devices) {
    final rejected =
        devices.where((d) => d.paymentStatus == 'rejected').length;
    if (rejected > 0) {
      return _AlertData(
        icon: Icons.block_rounded,
        message:
            '$rejected device${rejected > 1 ? 's' : ''} suspended — payment was rejected.',
        color: AppColors.red,
        actionLabel: 'View invoices',
        route: '/invoices',
      );
    }

    final expiringSoon = devices
        .where((d) =>
            d.paymentStatus == 'confirmed' &&
            !d.isExpired &&
            _daysLeft(d) <= 3)
        .length;
    if (expiringSoon > 0) {
      return _AlertData(
        icon: Icons.schedule_rounded,
        message:
            '$expiringSoon device${expiringSoon > 1 ? 's' : ''} expiring in 3 days or less.',
        color: AppColors.amber,
        actionLabel: 'Extend now',
        route: '/my-vpns',
      );
    }

    final pending =
        devices.where((d) => d.paymentStatus == 'pending').length;
    if (pending > 0) {
      return _AlertData(
        icon: Icons.hourglass_top_rounded,
        message:
            '$pending payment${pending > 1 ? 's' : ''} under review. Your device${pending > 1 ? 's are' : ' is'} active.',
        color: AppColors.amber,
        actionLabel: 'View',
        route: '/invoices',
      );
    }

    return null;
  }

  static int _daysLeft(DeviceModel d) {
    if (d.subscriptionExpiresAt == null) return 9999;
    return d.subscriptionExpiresAt!
        .toLocal()
        .difference(DateTime.now())
        .inDays;
  }

  static String _month(int m) => const [
        '',
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m];
}

// ── Alert data model ────────────────────────────────────────────────────────

class _AlertData {
  final IconData icon;
  final String message;
  final Color color;
  final String actionLabel;
  final String route;
  const _AlertData({
    required this.icon,
    required this.message,
    required this.color,
    required this.actionLabel,
    required this.route,
  });
}

// ── Alert banner ────────────────────────────────────────────────────────────

class _AlertBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  final String actionLabel;
  final VoidCallback onAction;

  const _AlertBanner({
    required this.icon,
    required this.message,
    required this.color,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: TextStyle(
                      fontSize: 13,
                      color: color,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onAction,
              child: Text(actionLabel,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                      decoration: TextDecoration.underline,
                      decorationColor: color)),
            ),
          ],
        ),
      );
}

// ── Status box ──────────────────────────────────────────────────────────────

class _StatusBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _StatusBox({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
                vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: color.withOpacity(0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(height: 8),
                Text(value,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.text3,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      );
}

class _StatusRowSkeleton extends StatelessWidget {
  const _StatusRowSkeleton();

  @override
  Widget build(BuildContext context) => Row(
        children: List.generate(
          4,
          (i) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 3 ? 10 : 0),
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
              ),
            ),
          ),
        ),
      );
}

// ── Quick action tile ───────────────────────────────────────────────────────

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 10),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color)),
              Text(sub,
                  style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.text3,
                      fontFamily: 'Inter')),
            ],
          ),
        ),
      );
}

// ── Device row ──────────────────────────────────────────────────────────────

class _DeviceRow extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onTap;
  const _DeviceRow({required this.device, required this.onTap});

  Color get _statusColor {
    if (device.paymentStatus == 'confirmed' && !device.isExpired)
      return AppColors.green;
    if (device.paymentStatus == 'pending') return AppColors.amber;
    if (device.paymentStatus == 'rejected' || device.isExpired)
      return AppColors.red;
    return AppColors.text3;
  }

  String get _statusLabel {
    if (device.paymentStatus == 'confirmed' && !device.isExpired)
      return 'Active';
    if (device.paymentStatus == 'pending') return 'Pending';
    if (device.isExpired) return 'Expired';
    if (device.paymentStatus == 'rejected') return 'Suspended';
    return 'No Plan';
  }

  String _fmtExpiry() {
    final exp = device.subscriptionExpiresAt;
    if (exp == null) return '';
    const m = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final d = exp.toLocal();
    final days = exp.toLocal().difference(DateTime.now()).inDays;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Expires today';
    if (days <= 5) return '$days days left';
    return '${d.day} ${m[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor;
    final expiryStr = _fmtExpiry();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Flag in box
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(device.serverFlag,
                    style: const TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 12),

            // Name + plan
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (device.isOnline) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                              color: AppColors.green,
                              shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 5),
                      ],
                      Expanded(
                        child: Text(device.name,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    device.planName ??
                        device.serverLabel,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.text2,
                        fontFamily: 'Inter'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Status + expiry
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(_statusLabel,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color)),
                ),
                if (expiryStr.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(expiryStr,
                      style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.text3,
                          fontFamily: 'Inter')),
                ],
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded,
                size: 16, color: AppColors.text3),
          ],
        ),
      ),
    );
  }
}

// ── Section label ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.text3,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      );
}
