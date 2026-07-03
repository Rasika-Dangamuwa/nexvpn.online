import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/nx_card.dart';

final adminStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.adminStats);
  return res.data['data'] as Map<String, dynamic>;
});

class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Dashboard')),
      body: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
        data: (stats) {
          final revenue = (stats['revenue_by_plan'] as List?) ?? [];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Overview',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 20),

                // Stat cards grid
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _StatCard(label: 'Total Users', value: '${stats['total_users'] ?? 0}',
                        icon: Icons.people, color: AppColors.accent2),
                    _StatCard(label: 'Active Users', value: '${stats['active_users'] ?? 0}',
                        icon: Icons.check_circle_outline, color: AppColors.green),
                    _StatCard(label: 'Expired Users', value: '${stats['expired_users'] ?? 0}',
                        icon: Icons.timer_off_outlined, color: AppColors.amber),
                    _StatCard(label: 'Total Devices', value: '${stats['total_devices'] ?? 0}',
                        icon: Icons.devices, color: AppColors.accent),
                  ],
                ),
                const SizedBox(height: 28),

                // Revenue by plan
                const Text('Revenue by Plan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                if (revenue.isEmpty)
                  const Text('No revenue data yet.',
                      style: TextStyle(color: AppColors.text2, fontFamily: 'Inter'))
                else
                  ...revenue.map<Widget>((plan) {
                    final name = plan['name'] as String? ?? '';
                    final price = plan['price'];
                    final count = plan['user_count'];
                    final rev = plan['revenue'];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: NxCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                Text('Rs. $price / mo', style: const TextStyle(fontSize: 12,
                                    color: AppColors.text2, fontFamily: 'Inter')),
                              ],
                            )),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('$count users', style: const TextStyle(fontSize: 13,
                                    color: AppColors.text2, fontFamily: 'Inter')),
                                Text('Rs. $rev', style: const TextStyle(fontSize: 16,
                                    fontWeight: FontWeight.w700, color: AppColors.green)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 180,
        child: NxCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 14),
              Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.text3,
                  fontWeight: FontWeight.w500, letterSpacing: 0.5)),
            ],
          ),
        ),
      );
}
