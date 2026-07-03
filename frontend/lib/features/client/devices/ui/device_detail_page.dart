import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../providers/device_provider.dart';
import 'subscribe_sheet.dart';

class DeviceDetailPage extends ConsumerStatefulWidget {
  final String id;
  const DeviceDetailPage({super.key, required this.id});

  @override
  ConsumerState<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends ConsumerState<DeviceDetailPage> {
  bool _toggling = false;
  bool _localIsActive = false;
  bool _activeInitialized = false;
  bool _showQr = false;

  Color _statusColor(DeviceModel d) {
    if (!_localIsActive) return AppColors.text3;
    if (d.paymentStatus == 'confirmed' && !d.isExpired) return AppColors.green;
    if (d.paymentStatus == 'pending') return AppColors.amber;
    if (d.paymentStatus == 'rejected' || d.isExpired) return AppColors.red;
    return AppColors.text3;
  }

  String _statusLabel(DeviceModel d) {
    if (!_localIsActive) return 'Disabled';
    if (d.paymentStatus == 'confirmed' && !d.isExpired) return 'Active';
    if (d.paymentStatus == 'pending') return 'Pending';
    if (d.isExpired) return 'Expired';
    if (d.paymentStatus == 'rejected') return 'Suspended';
    return 'No Plan';
  }

  Future<void> _handleToggle(DeviceModel device) async {
    final newVal = !_localIsActive;
    setState(() {
      _toggling = true;
      _localIsActive = newVal;
    });
    try {
      await toggleDevice(device.id, newVal);
      ref.refresh(devicesProvider);
    } catch (_) {
      if (mounted) {
        setState(() => _localIsActive = !newVal);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to update VPN status'),
              duration: Duration(seconds: 2)),
        );
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dlg) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove device?'),
        content: const Text(
            'This will permanently revoke VPN access for this device. '
            'Any active subscription will be cancelled.',
            style: TextStyle(fontFamily: 'Inter', fontSize: 13,
                color: AppColors.text2)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dlg, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dlg, true),
            child: const Text('Remove',
                style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await deleteDevice(widget.id);
      ref.refresh(devicesProvider);
      if (mounted) context.go('/my-vpns');
    }
  }

  void _download(String url) {
    final fullUrl = '${ApiEndpoints.baseUrl}$url';
    launchUrl(Uri.parse(fullUrl));
  }

  void _copy(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('$label copied'),
          duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(devicesProvider);
    final configAsync = ref.watch(deviceConfigProvider(widget.id));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/my-vpns'),
        ),
        title: devicesAsync.maybeWhen(
          data: (list) {
            final d = list.where((x) => x.id == widget.id).firstOrNull;
            return Text(d?.name ?? 'Device');
          },
          orElse: () => const Text('Device'),
        ),
      ),
      body: devicesAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: AppColors.red))),
        data: (devices) {
          final device =
              devices.where((x) => x.id == widget.id).firstOrNull;
          if (device == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Device not found'),
                  TextButton(
                      onPressed: () => context.go('/my-vpns'),
                      child: const Text('Go back')),
                ],
              ),
            );
          }

          if (!_activeInitialized) {
            _localIsActive = device.isActive;
            _activeInitialized = true;
          }

          final statusColor = _statusColor(device);
          final statusLabel = _statusLabel(device);
          final canToggle = device.paymentStatus == 'confirmed' &&
              !device.isExpired;
          final vlessLink = device.vlessLink ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Hero card ─────────────────────────────────────────
                NxCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top strip with server info
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.07),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13)),
                          border: Border(
                              bottom: BorderSide(
                                  color: statusColor.withOpacity(0.15))),
                        ),
                        child: Row(
                          children: [
                            Text(device.serverFlag,
                                style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 8),
                            Text(
                              '${device.serverName ?? device.serverLabel}',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text2),
                            ),
                            if (device.serverProtocol != null) ...[
                              const SizedBox(width: 8),
                              _Chip(
                                  device.serverProtocol!.toUpperCase(),
                                  AppColors.text3,
                                  filled: false),
                            ],
                            const Spacer(),
                            if (device.isOnline) ...[
                              _Chip('Online', AppColors.green,
                                  filled: false),
                              const SizedBox(width: 6),
                            ],
                            _Chip(statusLabel, statusColor, filled: true),
                          ],
                        ),
                      ),

                      // Body
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Device name + toggle
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(device.name,
                                      style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800)),
                                ),
                                if (_toggling)
                                  const SizedBox(
                                    width: 48,
                                    height: 28,
                                    child: Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.accent2),
                                      ),
                                    ),
                                  )
                                else
                                  _ToggleButton(
                                    value: _localIsActive,
                                    canToggle: canToggle,
                                    onTap: () => _handleToggle(device),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Plan badges
                            if (device.planName != null ||
                                device.planCategory != null)
                              Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                children: [
                                  _Chip(
                                    device.planName ??
                                        device.planCategory ??
                                        'VPN Plan',
                                    _categoryColor(device.planCategory),
                                    filled: device.planCategory != null,
                                  ),
                                  if (device.planProvider != null &&
                                      device.planProvider!.isNotEmpty)
                                    _Chip(device.planProvider!,
                                        AppColors.text2,
                                        filled: false),
                                ],
                              ),

                            const SizedBox(height: 14),

                            // Last seen + toggle label
                            Row(
                              children: [
                                Icon(
                                  device.isOnline
                                      ? Icons.circle
                                      : Icons.circle_outlined,
                                  size: 8,
                                  color: device.isOnline
                                      ? AppColors.green
                                      : AppColors.text3,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  device.isOnline
                                      ? 'Connected now'
                                      : 'Last seen ${device.lastSeenLabel}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.text2,
                                      fontFamily: 'Inter'),
                                ),
                                if (device.lastClientIp != null) ...[
                                  const SizedBox(width: 8),
                                  Text('· ${device.lastClientIp}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.text3,
                                          fontFamily: 'monospace')),
                                ],
                              ],
                            ),

                            const SizedBox(height: 14),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: 14),

                            // Stats row
                            Row(
                              children: [
                                _StatBox(
                                  label: 'Sessions',
                                  value: '${device.connectionCount}',
                                  icon: Icons.wifi_rounded,
                                  color: AppColors.accent2,
                                ),
                                const SizedBox(width: 12),
                                _StatBox(
                                  label: 'Unique IPs',
                                  value: '${device.uniqueIpCount}',
                                  icon: Icons.router_rounded,
                                  color: device.isShared
                                      ? AppColors.amber
                                      : AppColors.text2,
                                ),
                                const SizedBox(width: 12),
                                _StatBox(
                                  label: 'Shared',
                                  value: device.isShared ? 'Yes' : 'No',
                                  icon: device.isShared
                                      ? Icons.people_alt_rounded
                                      : Icons.person_rounded,
                                  color: device.isShared
                                      ? AppColors.amber
                                      : AppColors.green,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Subscription card ─────────────────────────────────
                _SubscriptionCard(
                  device: device,
                  onRefresh: () => ref.refresh(devicesProvider),
                ),
                const SizedBox(height: 14),

                // ── VPN Config card ───────────────────────────────────
                NxCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.vpn_key_rounded,
                              size: 15, color: AppColors.accent2),
                          SizedBox(width: 8),
                          Text('VPN Configuration',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // VLESS link
                      const Text('VLESS LINK',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text3,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bg3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                vlessLink.isNotEmpty
                                    ? vlessLink
                                    : 'Config not available',
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                    color: AppColors.text2),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (vlessLink.isNotEmpty) ...[
                              const SizedBox(width: 10),
                              _CopyPill(
                                onTap: () => _copy(
                                    context, vlessLink, 'VLESS link'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // UUID
                      const Text('DEVICE UUID',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text3,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.bg3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(device.uuid,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: AppColors.text2)),
                            ),
                            _CopyPill(
                              onTap: () =>
                                  _copy(context, device.uuid, 'UUID'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // VMess (from API, collapsible)
                      configAsync.maybeWhen(
                        data: (cfg) {
                          final vmess = cfg['vmess_link'] ?? '';
                          if (vmess.isEmpty) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('VMESS LINK (LEGACY)',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.text3,
                                      letterSpacing: 0.8)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.bg3,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        vmess,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontFamily: 'monospace',
                                            color: AppColors.text2),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    _CopyPill(
                                      onTap: () => _copy(
                                          context, vmess, 'VMess link'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          );
                        },
                        orElse: () => const SizedBox.shrink(),
                      ),

                      // QR toggle button
                      if (vlessLink.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showQr = !_showQr),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                vertical: 10),
                            decoration: BoxDecoration(
                              color: _showQr
                                  ? AppColors.accent2.withOpacity(0.08)
                                  : AppColors.surface2,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _showQr
                                    ? AppColors.accent2.withOpacity(0.3)
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _showQr
                                      ? Icons.qr_code_2_rounded
                                      : Icons.qr_code_rounded,
                                  size: 16,
                                  color: _showQr
                                      ? AppColors.accent2
                                      : AppColors.text2,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _showQr ? 'Hide QR Code' : 'Show QR Code',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _showQr
                                        ? AppColors.accent2
                                        : AppColors.text2,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  _showQr
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: _showQr
                                      ? AppColors.accent2
                                      : AppColors.text3,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showQr) ...[
                          const SizedBox(height: 14),
                          Center(
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0F0F8),
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                  child: QrImageView(
                                    data: vlessLink,
                                    version: QrVersions.auto,
                                    size: 200,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Color(0xFF0A0A0F),
                                    ),
                                    dataModuleStyle:
                                        const QrDataModuleStyle(
                                      dataModuleShape:
                                          QrDataModuleShape.square,
                                      color: Color(0xFF0A0A0F),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Open NetMod VPN → Import → Scan QR Code',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.text3,
                                      fontFamily: 'Inter'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Download card ─────────────────────────────────────
                NxCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.download_rounded,
                              size: 15, color: AppColors.accent2),
                          SizedBox(width: 8),
                          Text('Download Config',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Import the JSON into any V2Ray client, or run the bash script on a Linux device.',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.text2,
                            fontFamily: 'Inter'),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.code_rounded,
                                  size: 15),
                              label: const Text('JSON Config'),
                              onPressed: () => _download(
                                  ApiEndpoints.downloadJson(widget.id)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.terminal_rounded,
                                  size: 15),
                              label: const Text('Bash Script'),
                              onPressed: () => _download(
                                  ApiEndpoints.downloadBash(widget.id)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Danger zone ───────────────────────────────────────
                NxCard(
                  borderColor: AppColors.red.withOpacity(0.2),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 15, color: AppColors.red),
                          SizedBox(width: 8),
                          Text('Danger Zone',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.red)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Removing this device permanently revokes VPN access. This cannot be undone.',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.text2,
                            fontFamily: 'Inter'),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 15),
                          label: const Text('Remove Device'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.red,
                            side: BorderSide(
                                color: AppColors.red.withOpacity(0.4)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _confirmDelete(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Subscription card ───────────────────────────────────────────────────────

class _SubscriptionCard extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onRefresh;
  const _SubscriptionCard(
      {required this.device, required this.onRefresh});

  Color get _statusColor {
    switch (device.paymentStatus) {
      case 'confirmed':
        return device.isExpired ? AppColors.red : AppColors.green;
      case 'pending':
        return AppColors.amber;
      case 'rejected':
        return AppColors.red;
      default:
        return AppColors.text3;
    }
  }

  String get _statusLabel {
    switch (device.paymentStatus) {
      case 'confirmed':
        return device.isExpired ? 'EXPIRED' : 'ACTIVE';
      case 'pending':
        return 'PENDING REVIEW';
      case 'rejected':
        return 'SUSPENDED';
      default:
        return 'NO SUBSCRIPTION';
    }
  }

  String _fmtDate(DateTime d) {
    return DateFormat('dd MMM yyyy').format(d.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor;
    final expiresAt = device.subscriptionExpiresAt;
    final canExtend = device.paymentStatus == 'confirmed' ||
        device.paymentStatus == 'pending';

    int daysLeft = 0;
    if (expiresAt != null) {
      daysLeft =
          expiresAt.toLocal().difference(DateTime.now()).inDays;
    }

    return NxCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header strip
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(
                  bottom:
                      BorderSide(color: color.withOpacity(0.15))),
            ),
            child: Row(
              children: [
                const Text('Subscription',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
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
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Plan name
                if (device.planName != null) ...[
                  Text(device.planName!,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                ],

                // Expiry info
                if (expiresAt != null) ...[
                  Row(
                    children: [
                      Icon(
                        daysLeft < 0
                            ? Icons.cancel_outlined
                            : Icons.calendar_today_outlined,
                        size: 13,
                        color: color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        daysLeft < 0
                            ? 'Expired on ${_fmtDate(expiresAt)}'
                            : device.paymentStatus == 'confirmed'
                                ? 'Active until ${_fmtDate(expiresAt)}'
                                : 'Expiry set to ${_fmtDate(expiresAt)}',
                        style: TextStyle(
                            fontSize: 13,
                            color: color,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500),
                      ),
                      if (!device.isExpired && daysLeft >= 0 &&
                          daysLeft <= 7) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            daysLeft == 0
                                ? 'Today'
                                : '$daysLeft days left',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: color),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                ],

                // Status messages
                if (device.paymentStatus == 'pending') ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Payment is under review. Device is active while we verify.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.amber,
                        fontFamily: 'Inter'),
                  ),
                ],
                if (device.paymentStatus == 'rejected') ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Payment was rejected and access has been suspended.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.red,
                        fontFamily: 'Inter'),
                  ),
                ],

                const SizedBox(height: 14),

                // Action button
                if (canExtend)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 15),
                      label: const Text('Extend Subscription'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent2,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => SubscribeSheet.show(
                        context,
                        deviceId: device.id,
                        isExtend: true,
                        currentPlanId: device.planId,
                        onSuccess: onRefresh,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(
                          Icons.storefront_outlined,
                          size: 15),
                      label: const Text('Get Subscription'),
                      onPressed: () => context.go('/store'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared small widgets ────────────────────────────────────────────────────

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatBox(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.07),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(height: 6),
              Text(value,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.text3,
                      fontFamily: 'Inter')),
            ],
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _Chip(this.text, this.color, {required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(5),
          border: filled
              ? null
              : Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: filled ? Colors.white : color,
                letterSpacing: 0.3)),
      );
}

class _CopyPill extends StatelessWidget {
  final VoidCallback onTap;
  const _CopyPill({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.accent2.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: AppColors.accent2.withOpacity(0.3)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.copy_rounded,
                  size: 11, color: AppColors.accent2),
              SizedBox(width: 4),
              Text('Copy',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent2)),
            ],
          ),
        ),
      );
}

class _ToggleButton extends StatelessWidget {
  final bool value;
  final bool canToggle;
  final VoidCallback onTap;
  const _ToggleButton(
      {required this.value,
      required this.canToggle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final trackColor = !canToggle
        ? AppColors.surface2
        : value
            ? AppColors.accent2
            : AppColors.surface2;
    final borderColor = !canToggle
        ? AppColors.border
        : value
            ? AppColors.accent2
            : AppColors.border;

    return MouseRegion(
      cursor: canToggle
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canToggle ? onTap : null,
        child: Opacity(
          opacity: canToggle ? 1.0 : 0.45,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 48,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: trackColor,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              alignment: value
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                margin:
                    const EdgeInsets.symmetric(horizontal: 2),
                decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _categoryColor(String? cat) {
  switch (cat) {
    case 'ROUTER':
      return AppColors.accent2;
    case 'SIM':
      return AppColors.green;
    case 'TEST':
      return AppColors.amber;
    case null:
      return AppColors.text3;
    default:
      return const Color(0xFF6C63FF);
  }
}
