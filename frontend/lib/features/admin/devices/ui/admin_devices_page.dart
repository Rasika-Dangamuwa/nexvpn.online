import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/widgets/nx_card.dart';

final adminDevicesProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, query) async {
  final res = await ApiClient.instance.get('${ApiEndpoints.adminDevices}?$query');
  return res.data['data'] as Map<String, dynamic>;
});

class AdminDevicesPage extends ConsumerStatefulWidget {
  const AdminDevicesPage({super.key});
  @override
  ConsumerState<AdminDevicesPage> createState() => _AdminDevicesPageState();
}

class _AdminDevicesPageState extends ConsumerState<AdminDevicesPage> {
  int _page = 1;
  bool _refreshingActivity = false;

  String get _query => 'page=$_page&limit=25';

  Future<void> _refreshActivity() async {
    setState(() => _refreshingActivity = true);
    try {
      await ApiClient.instance.get(ApiEndpoints.v2rayActivity);
      ref.refresh(adminDevicesProvider(_query));
    } finally {
      if (mounted) setState(() => _refreshingActivity = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(adminDevicesProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('All Devices'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _refreshingActivity
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                    ),
                  )
                : TextButton.icon(
                    onPressed: _refreshActivity,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Refresh Activity', style: TextStyle(fontSize: 12)),
                  ),
          ),
        ],
      ),
      body: devicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
        data: (data) {
          final devices = (data['devices'] as List)
              .map((e) => DeviceModel.fromJson(e as Map<String, dynamic>))
              .toList();
          final total = data['total'] as int? ?? 0;

          if (devices.isEmpty) {
            return const Center(
                child: Text('No devices.', style: TextStyle(color: AppColors.text2)));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: devices.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _DeviceCard(
                    device: devices[i],
                    onRevoke: () => _revokeDevice(context, devices[i].id),
                  ),
                ),
              ),
              _Pagination(
                page: _page,
                total: total,
                onPrev: _page > 1 ? () => setState(() => _page--) : null,
                onNext: _page * 25 < total ? () => setState(() => _page++) : null,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _revokeDevice(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dlg) => AlertDialog(
        title: const Text('Revoke device?'),
        content: const Text('The device will immediately lose VPN access.',
            style: TextStyle(fontFamily: 'Inter')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dlg, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dlg, true),
            child: const Text('Revoke', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ApiClient.instance.delete(ApiEndpoints.adminDeviceById(id));
      ref.refresh(adminDevicesProvider(_query));
    }
  }
}

class _DeviceCard extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onRevoke;
  const _DeviceCard({required this.device, required this.onRevoke});

  @override
  Widget build(BuildContext context) {
    final d = device;
    final online = d.isOnline;

    return NxCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Flag + server
              Text(d.serverFlag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(d.name,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        // Online / offline dot
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: online ? AppColors.greenBg : AppColors.surface2,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: online ? AppColors.green : AppColors.text3,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                online ? 'Online' : 'Offline',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: online ? AppColors.green : AppColors.text3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Payment status badge
                        _PaymentBadge(status: d.paymentStatus),
                        if (d.isShared) ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _showIpDialog(context, d),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0x25FF8C00),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: const Color(0x55FF8C00)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.warning_amber_rounded,
                                      size: 9, color: Color(0xFFFF8C00)),
                                  const SizedBox(width: 3),
                                  Text(
                                    'SHARED · ${d.uniqueIpCount} IPs',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFFF8C00)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(d.userEmail ?? 'Unknown user',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.text2, fontFamily: 'Inter')),
                    if (d.planName != null)
                      Text(
                        '${d.planName}${d.planCategory != null ? ' · ${d.planCategory}' : ''}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.accent2, fontFamily: 'Inter'),
                      ),
                  ],
                ),
              ),
              // Revoke button
              GestureDetector(
                onTap: onRevoke,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x14FF4D6A),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0x30FF4D6A)),
                  ),
                  child: const Text('Revoke',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.red, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Activity row
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _ActivityStat(
                  icon: Icons.access_time_rounded,
                  label: 'Last seen',
                  value: d.lastSeenLabel,
                  color: online ? AppColors.green : AppColors.text3,
                ),
                const SizedBox(width: 20),
                _ActivityStat(
                  icon: Icons.link_rounded,
                  label: 'Connections',
                  value: d.connectionCount.toString(),
                  color: AppColors.accent2,
                ),
                if (d.subscriptionExpiresAt != null) ...[
                  const SizedBox(width: 20),
                  _ActivityStat(
                    icon: Icons.event_rounded,
                    label: 'Expires',
                    value: _formatDate(d.subscriptionExpiresAt!),
                    color: d.isExpired ? AppColors.red : AppColors.text2,
                  ),
                ],
                const Spacer(),
                Text(d.serverLabel,
                    style: const TextStyle(fontSize: 11, color: AppColors.text3)),
              ],
            ),
          ),
          if (d.isShared && d.uniqueIps.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x10FF8C00),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0x30FF8C00)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.router_rounded, size: 11, color: Color(0xFFFF8C00)),
                      SizedBox(width: 5),
                      Text('Connected IPs',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFFF8C00),
                              letterSpacing: 0.4)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: d.uniqueIps
                        .map((ip) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.bg3,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(ip,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: AppColors.text2)),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          // UUID
          Text(d.uuid,
              style: const TextStyle(
                  fontSize: 11, fontFamily: 'monospace', color: AppColors.text3),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  void _showIpDialog(BuildContext context, DeviceModel d) {
    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('IPs for ${d.name}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${d.uniqueIps.length} unique IP${d.uniqueIps.length == 1 ? '' : 's'} detected',
                style: const TextStyle(fontSize: 12, color: AppColors.text2)),
            const SizedBox(height: 12),
            ...d.uniqueIps.map((ip) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 6, color: Color(0xFFFF8C00)),
                      const SizedBox(width: 8),
                      Text(ip,
                          style: const TextStyle(
                              fontSize: 13, fontFamily: 'monospace', color: AppColors.text)),
                    ],
                  ),
                )),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }
}

String _formatDate(DateTime dt) {
  final d = dt.toLocal();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class _PaymentBadge extends StatelessWidget {
  final String status;
  const _PaymentBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    switch (status) {
      case 'confirmed':
        color = AppColors.green;
        label = 'PAID';
      case 'pending':
        color = AppColors.amber;
        label = 'PENDING';
      default:
        color = AppColors.red;
        label = 'NO PAYMENT';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _ActivityStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _ActivityStat(
      {required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: AppColors.text3, letterSpacing: 0.5)),
              Text(value,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ],
      );
}

class _Pagination extends StatelessWidget {
  final int page;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  const _Pagination(
      {required this.page, required this.total, this.onPrev, this.onNext});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: AppColors.text2),
              onPressed: onPrev,
            ),
            Text('Page $page · $total total',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.text2, fontFamily: 'Inter')),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: AppColors.text2),
              onPressed: onNext,
            ),
          ],
        ),
      );
}
