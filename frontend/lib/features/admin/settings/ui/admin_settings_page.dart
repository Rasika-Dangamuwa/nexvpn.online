import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/nx_card.dart';

final _signupSettingProvider = FutureProvider<bool>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.adminSettings);
  return res.data['data']['signup_enabled'] as bool? ?? true;
});

class AdminSettingsPage extends ConsumerStatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  ConsumerState<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends ConsumerState<AdminSettingsPage> {
  bool? _signupEnabled;
  bool _saving = false;
  String? _successMsg;
  String? _errorMsg;

  Future<void> _toggle(bool value) async {
    setState(() {
      _saving = true;
      _successMsg = null;
      _errorMsg = null;
    });
    try {
      await ApiClient.instance.patch(
        ApiEndpoints.adminSettingsSignup,
        data: {'enabled': value},
      );
      setState(() => _signupEnabled = value);
      ref.invalidate(_signupSettingProvider);
      setState(() => _successMsg = value
          ? 'Sign-up is now enabled. New users can register.'
          : 'Sign-up is now disabled. Registration is blocked.');
    } catch (e) {
      setState(() => _errorMsg = 'Failed to update: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingAsync = ref.watch(_signupSettingProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Settings',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Manage system-wide configuration.',
                style: TextStyle(fontSize: 13, color: AppColors.text2)),
            const SizedBox(height: 28),

            // ── Sign-up control ──────────────────────────────────────
            NxCard(
              padding: const EdgeInsets.all(20),
              child: settingAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                        color: AppColors.accent, strokeWidth: 2),
                  ),
                ),
                error: (e, _) => _ErrorBox('Failed to load settings: $e'),
                data: (serverValue) {
                  final current = _signupEnabled ?? serverValue;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accent2.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.how_to_reg_rounded,
                                size: 18, color: AppColors.accent2),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('User Registration',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700)),
                                SizedBox(height: 2),
                                Text(
                                  'Control whether new users can sign up.',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.text2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 20),

                      // Toggle row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Allow new sign-ups',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  current
                                      ? 'Registration is open. Anyone can create an account.'
                                      : 'Registration is closed. The /register page returns an error.',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.text2,
                                      fontFamily: 'Inter'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          _saving
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      color: AppColors.accent2, strokeWidth: 2),
                                )
                              : Switch(
                                  value: current,
                                  onChanged: _toggle,
                                  activeColor: AppColors.accent2,
                                  activeTrackColor:
                                      AppColors.accent2.withOpacity(0.3),
                                  inactiveThumbColor: AppColors.text3,
                                  inactiveTrackColor:
                                      AppColors.border,
                                ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Status badge
                      _StatusBadge(enabled: current),

                      // Feedback messages
                      if (_successMsg != null) ...[
                        const SizedBox(height: 12),
                        _SuccessBox(_successMsg!),
                      ],
                      if (_errorMsg != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBox(_errorMsg!),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool enabled;
  const _StatusBadge({required this.enabled});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.green : AppColors.red;
    final icon = enabled ? Icons.lock_open_rounded : Icons.lock_rounded;
    final label = enabled ? 'Sign-up ACTIVE' : 'Sign-up DISABLED';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.3),
          ),
        ],
      ),
    );
  }
}

class _SuccessBox extends StatelessWidget {
  final String message;
  const _SuccessBox(this.message);

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.green.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.green.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_outline,
                size: 15, color: AppColors.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.green,
                      fontFamily: 'Inter')),
            ),
          ],
        ),
      );
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox(this.message);

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.red.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, size: 15, color: AppColors.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.red,
                      fontFamily: 'Inter')),
            ),
          ],
        ),
      );
}
