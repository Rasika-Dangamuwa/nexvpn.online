import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/nx_card.dart';

class TutorialsPage extends StatelessWidget {
  const TutorialsPage({super.key});

  @override
  Widget build(BuildContext context) {
    const apps = [
      _AppData(
        name: 'NetMod VPN',
        desc: 'Recommended. Best V2Ray client for Android.',
        platform: 'Android',
        icon: Icons.android_rounded,
        color: Color(0xFF22D3A0),
      ),
      _AppData(
        name: 'V2RayNG',
        desc: 'Popular open-source V2Ray client for Android.',
        platform: 'Android',
        icon: Icons.android_rounded,
        color: Color(0xFF9D97FF),
      ),
      _AppData(
        name: 'Shadowrocket',
        desc: 'Best V2Ray/VLESS client for iOS. Paid app.',
        platform: 'iOS',
        icon: Icons.apple_rounded,
        color: Color(0xFFF5A623),
      ),
      _AppData(
        name: 'V2RayX',
        desc: 'V2Ray client for macOS.',
        platform: 'macOS',
        icon: Icons.laptop_mac_rounded,
        color: Color(0xFF2AABEE),
      ),
      _AppData(
        name: 'Qv2ray',
        desc: 'Cross-platform V2Ray GUI client.',
        platform: 'Windows / Linux',
        icon: Icons.desktop_windows_rounded,
        color: Color(0xFFFF4D6A),
      ),
    ];

    const steps = [
      'Log in to your NexVPN account',
      'Go to My VPNs → Add Device',
      'Enter a device name and select a server',
      'Wait for admin to activate your config (usually within a few hours)',
      'Go to My Configs → copy your VLESS link or scan the QR code',
      'Open NetMod VPN → tap + → Import → paste or scan',
      'Tap the config → Connect. Done!',
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tutorials & Apps',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Learn how to set up NexVPN on your devices.',
                style: TextStyle(fontSize: 14, color: AppColors.text2)),
            const SizedBox(height: 28),

            // Quick start
            const Text('QUICK START GUIDE',
                style: TextStyle(fontSize: 11, color: AppColors.text3,
                    fontFamily: 'Inter', fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            NxCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: AppColors.accent.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text('${i + 1}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.accent2,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(steps[i],
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.text2,
                                      height: 1.4)),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Recommended apps
            const Text('RECOMMENDED APPS',
                style: TextStyle(fontSize: 11, color: AppColors.text3,
                    fontFamily: 'Inter', fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            ...apps.map((app) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NxCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: app.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(app.icon, color: app.color, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(app.name,
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w600)),
                              Text(app.desc,
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.text2)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: app.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(app.platform,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: app.color,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _AppData {
  final String name;
  final String desc;
  final String platform;
  final IconData icon;
  final Color color;
  const _AppData({
    required this.name,
    required this.desc,
    required this.platform,
    required this.icon,
    required this.color,
  });
}
