import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/nx_card.dart';

final v2rayStatusProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.v2rayStatus);
  return res.data['data'] as Map<String, dynamic>;
});

class AdminV2RayPage extends ConsumerStatefulWidget {
  const AdminV2RayPage({super.key});
  @override
  ConsumerState<AdminV2RayPage> createState() => _AdminV2RayPageState();
}

class _AdminV2RayPageState extends ConsumerState<AdminV2RayPage> {
  bool _syncing = false;
  Map<String, dynamic>? _lastResult;
  String? _error;

  Future<void> _sync() async {
    setState(() { _syncing = true; _error = null; _lastResult = null; });
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.v2raySync);
      setState(() => _lastResult = res.data['data'] as Map<String, dynamic>);
      ref.refresh(v2rayStatusProvider);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(v2rayStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('V2Ray Sync')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('V2Ray Configuration Sync',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Clicking Sync will regenerate the V2Ray config from all active users/devices and reload the service.',
              style: TextStyle(fontSize: 14, color: AppColors.text2, fontFamily: 'Inter', height: 1.6),
            ),
            const SizedBox(height: 24),

            // Service status
            statusAsync.when(
              loading: () => const SizedBox(),
              error: (_, __) => const SizedBox(),
              data: (status) => NxCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        color: (status['active'] as bool? ?? false)
                            ? AppColors.green
                            : AppColors.red,
                        shape: BoxShape.circle,
                        boxShadow: [(status['active'] as bool? ?? false)
                            ? BoxShadow(color: AppColors.green.withOpacity(0.4), blurRadius: 6)
                            : const BoxShadow()],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(status['service'] as String? ?? 'v2ray',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        Text(status['state'] as String? ?? 'unknown',
                            style: const TextStyle(fontSize: 12, color: AppColors.text2,
                                fontFamily: 'Inter')),
                      ],
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => ref.refresh(v2rayStatusProvider),
                      child: const Text('Refresh', style: TextStyle(fontSize: 13, color: AppColors.accent2)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Sync button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _syncing
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.sync, size: 18),
                label: Text(_syncing ? 'Syncing...' : 'Sync V2Ray Config Now'),
                onPressed: _syncing ? null : _sync,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Result
            if (_lastResult != null) ...[
              NxCard(
                padding: const EdgeInsets.all(18),
                borderColor: AppColors.green.withOpacity(0.3),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.green, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Sync successful',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                  color: AppColors.green)),
                          Text(
                            '${_lastResult!['device_count']} devices synced · '
                            'V2Ray service reloaded',
                            style: const TextStyle(fontSize: 12, color: AppColors.text2,
                                fontFamily: 'Inter'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              NxCard(
                padding: const EdgeInsets.all(18),
                borderColor: AppColors.red.withOpacity(0.3),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.red, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Sync failed',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                  color: AppColors.red)),
                          Text(_error!,
                              style: const TextStyle(fontSize: 12, color: AppColors.text2,
                                  fontFamily: 'Inter')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 28),
            const Text('How it works',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const _InfoStep(
              number: '1',
              title: 'Queries all active devices',
              desc: 'Fetches every device where the user is active and their plan has not expired.',
            ),
            const _InfoStep(
              number: '2',
              title: 'Builds V2Ray config.json',
              desc: 'Generates inbounds with one client entry per device UUID, grouped by server.',
            ),
            const _InfoStep(
              number: '3',
              title: 'Writes & reloads',
              desc: 'Writes the config to /etc/v2ray/config.json and runs systemctl reload v2ray.',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoStep extends StatelessWidget {
  final String number, title, desc;
  const _InfoStep({required this.number, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: const Color(0x126C63FF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x306C63FF)),
              ),
              child: Center(
                child: Text(number,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: AppColors.accent2)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.text2,
                      fontFamily: 'Inter', height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      );
}
