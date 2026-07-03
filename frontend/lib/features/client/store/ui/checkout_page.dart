// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/device_plan_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../../../client/devices/providers/device_provider.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  final String planId;
  const CheckoutPage({super.key, required this.planId});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  int _step = 0;
  final _nameCtrl = TextEditingController();
  String? _slipBase64;
  String? _slipName;
  bool _submitting = false;
  String? _nameError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  DevicePlanModel? _findPlan(List<DevicePlanModel> plans) {
    final id = int.tryParse(widget.planId);
    if (id == null) return null;
    try {
      return plans.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  bool _validateName() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Device name is required');
      return false;
    }
    if (!RegExp(r'^[a-zA-Z0-9_\- ]+$').hasMatch(name)) {
      setState(() => _nameError = 'Only letters, numbers, spaces, dash, underscore');
      return false;
    }
    if (name.length > 40) {
      setState(() => _nameError = 'Max 40 characters');
      return false;
    }
    setState(() => _nameError = null);
    return true;
  }

  void _pickSlip() {
    final input = html.FileUploadInputElement()
      ..accept = 'image/*,application/pdf';
    input.click();
    input.onChange.listen((_) {
      final file = input.files?.first;
      if (file == null) return;
      final reader = html.FileReader();
      reader.readAsDataUrl(file);
      reader.onLoad.listen((_) {
        setState(() {
          _slipBase64 = reader.result as String?;
          _slipName = file.name;
        });
      });
    });
  }

  Future<void> _submit(DevicePlanModel plan) async {
    if (_slipBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload your bank slip')));
      return;
    }
    setState(() => _submitting = true);
    String? deviceId;
    try {
      final devRes = await ApiClient.instance.post(ApiEndpoints.devices, data: {
        'name': _nameCtrl.text.trim(),
        'plan_id': plan.id,
      });
      deviceId = devRes.data['data']['id'] as String;

      try {
        await ApiClient.instance.post(ApiEndpoints.deviceSubscribe(deviceId), data: {
          'plan_id': plan.id,
          'bank_slip_data': _slipBase64,
          'bank_slip_name': _slipName ?? 'slip',
        });
      } catch (_) {
        // Subscription failed — delete the orphan device so it doesn't linger without a plan
        await ApiClient.instance
            .delete(ApiEndpoints.deviceById(deviceId))
            .catchError((_) {});
        rethrow;
      }

      ref.refresh(devicesProvider);

      if (mounted) {
        showDialog(
          context: context,
          useRootNavigator: false,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: AppColors.green, size: 32),
                ),
                const SizedBox(height: 16),
                const Text('Order Submitted!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Your device is now active. Admin will review your payment and confirm within a few hours.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      color: AppColors.text2,
                      fontFamily: 'Inter'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent2,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.go('/my-vpns/$deviceId');
                    },
                    child: const Text('View My VPN Config'),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(subscriptionPlansProvider);
    final w = MediaQuery.of(context).size.width;
    final isNarrow = w < 600;

    return plansAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
            child: Text('Error: $e',
                style: const TextStyle(color: AppColors.red))),
      ),
      data: (plans) {
        final plan = _findPlan(plans);
        if (plan == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/store'));
          return const Scaffold(backgroundColor: AppColors.bg);
        }

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isNarrow ? 12 : 28,
              vertical: isNarrow ? 16 : 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Checkout — ${plan.name}',
                    style: TextStyle(
                        fontSize: isNarrow ? 18 : 22,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.go('/store'),
                      child: const Text('Store',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.accent2,
                              decoration: TextDecoration.underline)),
                    ),
                    const Text(' › ',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.text3)),
                    Flexible(
                      child: Text(plan.name,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.text3),
                          overflow: TextOverflow.ellipsis),
                    ),
                    const Text(' › Checkout',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.text3)),
                  ],
                ),
                const SizedBox(height: 20),

                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: NxCard(
                      padding: EdgeInsets.all(isNarrow ? 16 : 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StepIndicator(current: _step),
                          SizedBox(height: isNarrow ? 20 : 32),

                          if (_step == 0)
                            _Step1(
                              plan: plan,
                              nameCtrl: _nameCtrl,
                              nameError: _nameError,
                              isNarrow: isNarrow,
                              onNameChanged: (_) => _nameError != null
                                  ? setState(() => _nameError = null)
                                  : null,
                              onBack: () => context.go('/store'),
                              onNext: () {
                                if (_validateName()) setState(() => _step = 1);
                              },
                            ),

                          if (_step == 1)
                            _Step2(
                              plan: plan,
                              isNarrow: isNarrow,
                              onBack: () => setState(() => _step = 0),
                              onNext: () => setState(() => _step = 2),
                            ),

                          if (_step == 2)
                            _Step3(
                              plan: plan,
                              slipName: _slipName,
                              slipBase64: _slipBase64,
                              submitting: _submitting,
                              isNarrow: isNarrow,
                              onPickSlip: _pickSlip,
                              onBack: () => setState(() => _step = 1),
                              onSubmit: () => _submit(plan),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Step indicator ────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  final int current;
  const _StepIndicator({required this.current});

  @override
  Widget build(BuildContext context) {
    const steps = ['VPN Details', 'Payment Info', 'Upload Slip'];
    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final lineIdx = i ~/ 2;
          final done = lineIdx < current;
          return Expanded(
            child: Container(
              height: 2,
              color: done ? AppColors.accent2 : AppColors.border,
            ),
          );
        }
        final idx = i ~/ 2;
        final isDone = idx < current;
        final isActive = idx == current;
        Color circleBg;
        Color circleText;
        if (isDone) {
          circleBg = AppColors.green;
          circleText = Colors.white;
        } else if (isActive) {
          circleBg = AppColors.accent2;
          circleText = Colors.white;
        } else {
          circleBg = AppColors.surface2;
          circleText = AppColors.text3;
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circleBg,
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text('${idx + 1}',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: circleText,
                            fontSize: 13)),
              ),
            ),
            const SizedBox(height: 4),
            Text(steps[idx],
                style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.w400,
                    color:
                        isActive ? AppColors.accent2 : AppColors.text3)),
          ],
        );
      }),
    );
  }
}

// ── Step 1: VPN Details ───────────────────────────────────────────────────────

class _Step1 extends StatelessWidget {
  final DevicePlanModel plan;
  final TextEditingController nameCtrl;
  final String? nameError;
  final bool isNarrow;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _Step1({
    required this.plan,
    required this.nameCtrl,
    required this.nameError,
    required this.isNarrow,
    required this.onNameChanged,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: AppColors.accent2),
              SizedBox(width: 8),
              Text('Configure Your VPN',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accent2.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.accent2.withOpacity(0.25)),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.vpn_lock_outlined,
                        size: 14, color: AppColors.accent2),
                    const SizedBox(width: 6),
                    Text(plan.name,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent2)),
                  ],
                ),
                _PlanTag(plan.category, _planCategoryColor(plan.category),
                    filled: true),
                if (plan.provider != null && plan.provider!.isNotEmpty)
                  _PlanTag(plan.provider!, AppColors.text2, filled: false),
                _PlanTag(
                  plan.isAuto ? 'Auto' : 'Manual',
                  plan.isAuto ? AppColors.green : AppColors.amber,
                  filled: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text('VPN Display Name *',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('letters, numbers, spaces, dash, underscore',
              style: TextStyle(
                  fontSize: 11,
                  color: AppColors.text3,
                  fontFamily: 'Inter')),
          const SizedBox(height: 8),
          TextField(
            controller: nameCtrl,
            onChanged: onNameChanged,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'e.g. MyHome or Office-PC',
              hintStyle: const TextStyle(
                  color: AppColors.text3, fontFamily: 'Inter'),
              errorText: nameError,
              filled: true,
              fillColor: AppColors.bg3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: AppColors.accent2, width: 1.5),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 24),

          const Text('Plan Selected',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppColors.accent2.withOpacity(0.4), width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 5,
                        runSpacing: 3,
                        children: [
                          _PlanTag(plan.category,
                              _planCategoryColor(plan.category),
                              filled: true),
                          if (plan.provider != null &&
                              plan.provider!.isNotEmpty)
                            _PlanTag(plan.provider!, AppColors.text2,
                                filled: false),
                          _PlanTag(
                            plan.isAuto ? 'Auto' : 'Manual',
                            plan.isAuto ? AppColors.green : AppColors.amber,
                            filled: false,
                          ),
                          _PlanTag('${plan.durationDays} days',
                              AppColors.text3,
                              filled: false),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  'LKR ${plan.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          _StepButtons(
            isNarrow: isNarrow,
            onBack: onBack,
            onNext: onNext,
            backLabel: 'Back to Store',
            nextLabel: 'Next: Payment Details',
          ),
        ],
      );
}

// ── Step 2: Payment Info ──────────────────────────────────────────────────────

class _Step2 extends StatelessWidget {
  final DevicePlanModel plan;
  final bool isNarrow;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _Step2(
      {required this.plan,
      required this.isNarrow,
      required this.onBack,
      required this.onNext});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_rounded,
                  size: 16, color: AppColors.accent2),
              SizedBox(width: 8),
              Text('Payment Information',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Transfer the exact amount to the bank account below, then proceed to upload your slip.',
            style: TextStyle(
                fontSize: 12,
                color: AppColors.text2,
                fontFamily: 'Inter'),
          ),
          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F1A2A), Color(0xFF0A1220)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.accent2.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AMOUNT DUE',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.text3,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1)),
                const SizedBox(height: 6),
                Text(
                  'LKR ${plan.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent2),
                ),
                Text(
                  plan.name,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.text3,
                      fontFamily: 'Inter'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text('Bank Transfer Details',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: [
                _BankRow('Bank', 'Commercial Bank', false),
                _BankRow('Account Name', 'D R Udara', false),
                _BankRow('Account No.', '8270070743', true),
                _BankRow('Branch', 'Galle City Branch', false),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.amber.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.amber.withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 14, color: AppColors.amber),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Use your registered email or VPN name as the payment reference.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.amber,
                        fontFamily: 'Inter'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          _StepButtons(
            isNarrow: isNarrow,
            onBack: onBack,
            onNext: onNext,
            backLabel: 'Back',
            nextLabel: 'Next: Upload Slip',
          ),
        ],
      );
}

class _BankRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _BankRow(this.label, this.value, this.highlight);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.text3)),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      highlight ? FontWeight.w700 : FontWeight.w500,
                  color: highlight ? AppColors.accent2 : AppColors.text,
                  fontFamily: highlight ? 'monospace' : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

// ── Step 3: Upload Slip ───────────────────────────────────────────────────────

class _Step3 extends StatelessWidget {
  final DevicePlanModel plan;
  final String? slipName;
  final String? slipBase64;
  final bool submitting;
  final bool isNarrow;
  final VoidCallback onPickSlip;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  const _Step3({
    required this.plan,
    required this.slipName,
    required this.slipBase64,
    required this.submitting,
    required this.isNarrow,
    required this.onPickSlip,
    required this.onBack,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.upload_rounded, size: 16, color: AppColors.accent2),
              SizedBox(width: 8),
              Text('Upload Payment Slip',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 20),

          GestureDetector(
            onTap: onPickSlip,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: 160,
              decoration: BoxDecoration(
                color: slipBase64 != null
                    ? AppColors.green.withOpacity(0.06)
                    : AppColors.bg3,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: slipBase64 != null
                      ? AppColors.green
                      : AppColors.border,
                  width: slipBase64 != null ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    slipBase64 != null
                        ? Icons.check_circle_rounded
                        : Icons.image_outlined,
                    size: 32,
                    color: slipBase64 != null
                        ? AppColors.green
                        : AppColors.text3,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    slipBase64 != null
                        ? (slipName ?? 'File uploaded')
                        : 'Tap to upload slip',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: slipBase64 != null
                          ? AppColors.green
                          : AppColors.text2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    slipBase64 != null
                        ? 'Tap to change file'
                        : 'JPG, PNG, or PDF · Max 5MB',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.text3,
                        fontFamily: 'Inter'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.shield_outlined, size: 12, color: AppColors.text3),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Slips are stored securely and only visible to our admin team.',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppColors.text3,
                      fontFamily: 'Inter'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TOTAL AMOUNT',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.text3,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 4),
                      Text(
                        'LKR ${plan.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Text(
                  plan.name,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.text3,
                      fontFamily: 'Inter'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          if (isNarrow) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: submitting
                    ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded, size: 14),
                label: const Text('Submit Order'),
                onPressed: submitting ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent2,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.arrow_back, size: 14),
                label: const Text('Back'),
                onPressed: submitting ? null : onBack,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text2,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ] else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.arrow_back, size: 14),
                  label: const Text('Back'),
                  onPressed: submitting ? null : onBack,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text2,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                ),
                ElevatedButton.icon(
                  icon: submitting
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.send_rounded, size: 14),
                  label: const Text('Submit Order'),
                  onPressed: submitting ? null : onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent2,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
        ],
      );
}

// ── Shared button row ─────────────────────────────────────────────────────────

class _StepButtons extends StatelessWidget {
  final bool isNarrow;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final String backLabel;
  final String nextLabel;

  const _StepButtons({
    required this.isNarrow,
    required this.onBack,
    required this.onNext,
    required this.backLabel,
    required this.nextLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (isNarrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent2,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(nextLabel),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.arrow_back, size: 14),
            label: Text(backLabel),
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text2,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.arrow_back, size: 14),
          label: Text(backLabel),
          onPressed: onBack,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.text2,
            side: const BorderSide(color: AppColors.border),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        ElevatedButton(
          onPressed: onNext,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent2,
            foregroundColor: Colors.white,
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(nextLabel),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward, size: 14),
            ],
          ),
        ),
      ],
    );
  }
}

Color _planCategoryColor(String category) {
  switch (category) {
    case 'ROUTER':
      return AppColors.accent2;
    case 'SIM':
      return AppColors.green;
    case 'TEST':
      return AppColors.amber;
    default:
      return const Color(0xFF6C63FF);
  }
}

class _PlanTag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _PlanTag(this.text, this.color, {required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: filled ? null : Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: filled ? Colors.white : color,
            letterSpacing: 0.2,
          ),
        ),
      );
}
