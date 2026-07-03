import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum BadgeType { active, suspended, expired, pending, admin }

class NxBadge extends StatelessWidget {
  final BadgeType type;

  const NxBadge(this.type, {super.key});

  static NxBadge fromStatus(String status) {
    return NxBadge(switch (status) {
      'active'    => BadgeType.active,
      'suspended' => BadgeType.suspended,
      'expired'   => BadgeType.expired,
      'admin'     => BadgeType.admin,
      _           => BadgeType.pending,
    });
  }

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (type) {
      BadgeType.active    => ('Active',    AppColors.green,  AppColors.greenBg),
      BadgeType.suspended => ('Suspended', AppColors.red,    Color(0x14FF4D6A)),
      BadgeType.expired   => ('Expired',   AppColors.amber,  Color(0x14F5A623)),
      BadgeType.pending   => ('Pending',   AppColors.text3,  AppColors.surface2),
      BadgeType.admin     => ('Admin',     AppColors.accent2, Color(0x146C63FF)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
