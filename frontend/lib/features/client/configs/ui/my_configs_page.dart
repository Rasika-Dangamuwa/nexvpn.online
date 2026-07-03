import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../../devices/providers/device_provider.dart';

class MyConfigsPage extends ConsumerWidget {
  const MyConfigsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(devicesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My Configs',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Your VLESS config links for each device.',
                style: TextStyle(fontSize: 14, color: AppColors.text2)),
            const SizedBox(height: 28),
            devicesAsync.when(
              loading: () => const Center(
                  child: Padding(
                padding: EdgeInsets.all(48),
                child: CircularProgressIndicator(color: AppColors.accent),
              )),
              error: (e, _) => NxCard(
                borderColor: AppColors.red.withOpacity(0.3),
                child: Text('Failed to load devices: $e',
                    style: const TextStyle(color: AppColors.red)),
              ),
              data: (devices) {
                if (devices.isEmpty) {
                  return _EmptyState(onAdd: () => context.go('/store'));
                }
                return Column(
                  children: devices
                      .map((d) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _ConfigCard(deviceId: d.id, deviceName: d.name, serverFlag: d.serverFlag, serverLabel: d.serverLabel),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            const Icon(Icons.tune_rounded, color: AppColors.text3, size: 48),
            const SizedBox(height: 16),
            const Text('No configs yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text('Add a VPN device first to see your configs here.',
                style: TextStyle(color: AppColors.text2, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Device'),
            ),
          ],
        ),
      );
}

class _ConfigCard extends ConsumerWidget {
  final String deviceId;
  final String deviceName;
  final String serverFlag;
  final String serverLabel;

  const _ConfigCard({
    required this.deviceId,
    required this.deviceName,
    required this.serverFlag,
    required this.serverLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(deviceConfigProvider(deviceId));

    return NxCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Device header
          Row(
            children: [
              Text(serverFlag, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deviceName,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(serverLabel,
                        style: const TextStyle(fontSize: 12, color: AppColors.text2)),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go('/my-vpns/$deviceId'),
                child: const Text('Details', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),

          // Config links
          configAsync.when(
            loading: () => const Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                ),
                SizedBox(width: 10),
                Text('Loading config...', style: TextStyle(color: AppColors.text3, fontSize: 13)),
              ],
            ),
            error: (e, _) => Text('Could not load config',
                style: const TextStyle(color: AppColors.red, fontSize: 13)),
            data: (config) {
              final realityLink = config['reality_link'] as String? ?? '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LinkRow(
                    label: 'VLESS',
                    link: config['vless_link'] ?? '',
                    color: AppColors.accent2,
                  ),
                  const SizedBox(height: 10),
                  _LinkRow(
                    label: 'VMess',
                    link: config['vmess_link'] ?? '',
                    color: AppColors.amber,
                  ),
                  if (realityLink.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _RealityLinkRow(link: realityLink),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RealityLinkRow extends StatelessWidget {
  final String link;
  const _RealityLinkRow({required this.link});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('REALITY',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.greenBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.green.withOpacity(0.3)),
                ),
                child: const Text('DPI-RESISTANT',
                    style: TextStyle(
                        fontSize: 9,
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.green.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    link,
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: AppColors.text2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: link));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Copied!'),
                      duration: Duration(seconds: 1),
                    ));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.copy_rounded, size: 12, color: AppColors.text2),
                        SizedBox(width: 4),
                        Text('Copy', style: TextStyle(fontSize: 11, color: AppColors.text2)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _LinkRow extends StatelessWidget {
  final String label;
  final String link;
  final Color color;
  const _LinkRow({required this.label, required this.link, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    link.isEmpty ? '(not yet synced by admin)' : link,
                    style: TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: link.isEmpty ? AppColors.text3 : AppColors.text2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (link.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: link));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Copied!'),
                        duration: Duration(seconds: 1),
                      ));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.copy_rounded, size: 12, color: AppColors.text2),
                          SizedBox(width: 4),
                          Text('Copy', style: TextStyle(fontSize: 11, color: AppColors.text2)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
}
