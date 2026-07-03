import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/nx_card.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Support',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Get help from our team.',
                style: TextStyle(fontSize: 14, color: AppColors.text2)),
            const SizedBox(height: 28),

            // Contact channels
            const Text('CONTACT US',
                style: TextStyle(fontSize: 11, color: AppColors.text3,
                    fontFamily: 'Inter', fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            _ContactCard(
              icon: Icons.phone_rounded,
              color: const Color(0xFF22D3A0),
              title: 'WhatsApp / Call',
              subtitle: '+880 1XXXXXXXXX',
              detail: 'Available 10am – 10pm (BST)',
              onTap: '+880 1XXXXXXXXX',
            ),
            const SizedBox(height: 12),
            _ContactCard(
              icon: Icons.telegram,
              color: const Color(0xFF2AABEE),
              title: 'Telegram',
              subtitle: '@nexvpn_support',
              detail: 'Fastest response',
              onTap: '@nexvpn_support',
            ),
            const SizedBox(height: 12),
            _ContactCard(
              icon: Icons.email_rounded,
              color: AppColors.accent2,
              title: 'Email',
              subtitle: 'support@nexvpn.online',
              detail: 'Response within 24 hours',
              onTap: 'support@nexvpn.online',
            ),
            const SizedBox(height: 32),

            // FAQ section
            const Text('COMMON ISSUES',
                style: TextStyle(fontSize: 11, color: AppColors.text3,
                    fontFamily: 'Inter', fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            _FaqCard(
              q: 'My config link isn\'t working',
              a: 'Make sure your admin has synced your device to V2Ray. Go to My VPNs → select your device and check if the VLESS link is showing. If not, contact support.',
            ),
            const SizedBox(height: 10),
            _FaqCard(
              q: 'How do I import the config to NetMod?',
              a: 'Open NetMod VPN → tap the + button → Import → Scan QR Code. Go to My Configs → select your device → scan the QR code shown there.',
            ),
            const SizedBox(height: 10),
            _FaqCard(
              q: 'I can\'t connect after importing',
              a: 'Check that your plan is active (Dashboard → Subscription). If active, try deleting the config and re-importing. If the issue persists, contact us.',
            ),
            const SizedBox(height: 10),
            _FaqCard(
              q: 'How do I renew my plan?',
              a: 'Go to Buy VPN, choose your plan and tap Buy Now to see payment instructions. Contact us via WhatsApp or Telegram with your payment receipt.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String detail;
  final String onTap;

  const _ContactCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(18),
        onTap: () {
          Clipboard.setData(ClipboardData(text: onTap));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Copied: $onTap'), duration: const Duration(seconds: 1)),
          );
        },
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w500)),
                  Text(detail,
                      style: const TextStyle(fontSize: 12, color: AppColors.text3)),
                ],
              ),
            ),
            const Icon(Icons.copy_rounded, size: 16, color: AppColors.text3),
          ],
        ),
      );
}

class _FaqCard extends StatefulWidget {
  final String q;
  final String a;
  const _FaqCard({required this.q, required this.a});

  @override
  State<_FaqCard> createState() => _FaqCardState();
}

class _FaqCardState extends State<_FaqCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(0),
        onTap: () => setState(() => _open = !_open),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.q,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                  Icon(
                    _open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.text3,
                    size: 20,
                  ),
                ],
              ),
            ),
            if (_open) ...[
              const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(widget.a,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.text2, height: 1.5)),
              ),
            ],
          ],
        ),
      );
}
