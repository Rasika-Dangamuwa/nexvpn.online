import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../features/auth/providers/auth_provider.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../../../../shared/widgets/nx_text_field.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  // Profile edit
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _editing = false;
  bool _saving = false;
  String? _saveError;
  String? _saveSuccess;

  // Password change
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _changingPw = false;
  bool _savingPw = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _pwError;
  String? _pwSuccess;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameCtrl.text = user?.fullName ?? '';
    _phoneCtrl.text = user?.phone ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _saveError = null;
      _saveSuccess = null;
    });
    try {
      await ApiClient.instance.patch(ApiEndpoints.me, data: {
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });
      setState(() {
        _editing = false;
        _saveSuccess = 'Profile updated.';
      });
      await ref.read(authProvider.notifier).loadFromStorage();
    } catch (e) {
      setState(() => _saveError = 'Failed to save: $e');
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    final current = _currentPwCtrl.text.trim();
    final next = _newPwCtrl.text.trim();
    final confirm = _confirmPwCtrl.text.trim();

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      setState(() => _pwError = 'All fields are required.');
      return;
    }
    if (next.length < 8) {
      setState(() => _pwError = 'New password must be at least 8 characters.');
      return;
    }
    if (next != confirm) {
      setState(() => _pwError = 'New passwords do not match.');
      return;
    }

    setState(() {
      _savingPw = true;
      _pwError = null;
      _pwSuccess = null;
    });
    try {
      await ApiClient.instance.patch(ApiEndpoints.changePass, data: {
        'current_password': current,
        'new_password': next,
      });
      _currentPwCtrl.clear();
      _newPwCtrl.clear();
      _confirmPwCtrl.clear();
      setState(() {
        _changingPw = false;
        _pwSuccess = 'Password changed successfully.';
      });
    } catch (e) {
      final msg = e.toString().contains('incorrect')
          ? 'Current password is incorrect.'
          : 'Failed to change password.';
      setState(() => _pwError = msg);
    } finally {
      setState(() => _savingPw = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    final initials = (user?.fullName?.isNotEmpty == true
            ? user!.fullName!
                .trim()
                .split(RegExp(r'\s+'))
                .map((w) => w[0])
                .take(2)
                .join()
            : user?.email[0] ?? 'U')
        .toUpperCase();

    final memberSince = user != null
        ? '${_month(user.createdAt.month)} ${user.createdAt.year}'
        : '';

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My Profile',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Manage your account and security settings.',
                style: TextStyle(fontSize: 14, color: AppColors.text2)),
            const SizedBox(height: 28),

            // ── Hero card ─────────────────────────────────────────────────
            NxCard(
              padding: const EdgeInsets.all(24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.accent, Color(0xFF4A3FE0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName?.isNotEmpty == true
                              ? user!.fullName!
                              : 'No name set',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.text2,
                              fontFamily: 'Inter'),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _StatusBadge(status: user?.status ?? 'active'),
                            if (memberSince.isNotEmpty)
                              _MetaChip(
                                icon: Icons.calendar_today_outlined,
                                label: 'Since $memberSince',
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

            // ── Personal details ──────────────────────────────────────────
            NxCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Personal Details',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (!_editing)
                        _SmallBtn(
                          icon: Icons.edit_rounded,
                          label: 'Edit',
                          onTap: () => setState(() {
                            _editing = true;
                            _saveSuccess = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_editing) ...[
                    NxTextField(
                      controller: _nameCtrl,
                      label: 'Full Name',
                      hint: 'Your full name',
                    ),
                    const SizedBox(height: 12),
                    NxTextField(
                      controller: _phoneCtrl,
                      label: 'Phone',
                      hint: '+94 77 1234567',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 6),
                    _ReadOnlyRow(
                      label: 'Email',
                      value: user?.email ?? '—',
                      note: 'Email cannot be changed',
                    ),
                    const SizedBox(height: 16),
                    if (_saveError != null) ...[
                      _ErrorBox(_saveError!),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _editing = false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent2,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _saving ? null : _saveProfile,
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white))
                                : const Text('Save Changes'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    _InfoRow('Full Name',
                        user?.fullName?.isNotEmpty == true
                            ? user!.fullName!
                            : '—'),
                    const SizedBox(height: 10),
                    _InfoRow('Phone',
                        user?.phone?.isNotEmpty == true
                            ? user!.phone!
                            : '—'),
                    const SizedBox(height: 10),
                    _InfoRow('Email', user?.email ?? '—'),
                    if (_saveSuccess != null) ...[
                      const SizedBox(height: 12),
                      _SuccessBox(_saveSuccess!),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Security / Change password ────────────────────────────────
            NxCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Security',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (!_changingPw)
                        _SmallBtn(
                          icon: Icons.lock_outline_rounded,
                          label: 'Change Password',
                          onTap: () => setState(() {
                            _changingPw = true;
                            _pwSuccess = null;
                          }),
                        ),
                    ],
                  ),
                  if (_changingPw) ...[
                    const SizedBox(height: 16),
                    NxTextField(
                      controller: _currentPwCtrl,
                      label: 'Current Password',
                      obscure: _obscureCurrent,
                      suffix: _EyeToggle(
                        obscure: _obscureCurrent,
                        onTap: () => setState(
                            () => _obscureCurrent = !_obscureCurrent),
                      ),
                    ),
                    const SizedBox(height: 12),
                    NxTextField(
                      controller: _newPwCtrl,
                      label: 'New Password',
                      obscure: _obscureNew,
                      suffix: _EyeToggle(
                        obscure: _obscureNew,
                        onTap: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    const SizedBox(height: 12),
                    NxTextField(
                      controller: _confirmPwCtrl,
                      label: 'Confirm New Password',
                      obscure: _obscureConfirm,
                      suffix: _EyeToggle(
                        obscure: _obscureConfirm,
                        onTap: () => setState(
                            () => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_pwError != null) ...[
                      _ErrorBox(_pwError!),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() {
                              _changingPw = false;
                              _pwError = null;
                              _currentPwCtrl.clear();
                              _newPwCtrl.clear();
                              _confirmPwCtrl.clear();
                            }),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent2,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _savingPw ? null : _changePassword,
                            child: _savingPw
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white))
                                : const Text('Update Password'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    if (_pwSuccess != null)
                      _SuccessBox(_pwSuccess!)
                    else
                      const Text(
                        'Use a strong password with a mix of letters, numbers and symbols.',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.text2,
                            fontFamily: 'Inter'),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Account actions ───────────────────────────────────────────
            NxCard(
              borderColor: AppColors.red.withOpacity(0.15),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Account',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: AppColors.red.withOpacity(0.4)),
                        foregroundColor: AppColors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () =>
                          ref.read(authProvider.notifier).logout(),
                      icon: const Icon(Icons.logout_rounded, size: 16),
                      label: const Text('Log Out'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _month(int m) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][m];
}

// ── Shared small widgets ────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'active';
    final color = isActive ? AppColors.green : AppColors.red;
    final label = isActive ? 'Active' : 'Suspended';
    final icon =
        isActive ? Icons.check_circle_outline : Icons.block_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.text3),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.text3,
                  fontFamily: 'Inter')),
        ],
      );
}

class _SmallBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SmallBtn(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: AppColors.text2),
              const SizedBox(width: 5),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.text2)),
            ],
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.text3)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      );
}

class _ReadOnlyRow extends StatelessWidget {
  final String label;
  final String value;
  final String note;
  const _ReadOnlyRow(
      {required this.label, required this.value, required this.note});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 90,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.text3)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.text2)),
            ),
            Text(note,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.text3,
                    fontFamily: 'Inter')),
          ],
        ),
      );
}

class _EyeToggle extends StatelessWidget {
  final bool obscure;
  final VoidCallback onTap;
  const _EyeToggle({required this.obscure, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Icon(
          obscure
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 18,
          color: AppColors.text3,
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
          border: Border.all(color: AppColors.red.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline,
                size: 15, color: AppColors.red),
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
          border: Border.all(color: AppColors.green.withOpacity(0.2)),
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
