// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/device_plan_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../providers/device_provider.dart';

class SubscribeSheet extends ConsumerStatefulWidget {
  final String deviceId;
  final bool isExtend;
  final int? currentPlanId;
  final VoidCallback onSuccess;

  const SubscribeSheet({
    super.key,
    required this.deviceId,
    required this.isExtend,
    this.currentPlanId,
    required this.onSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    required String deviceId,
    required bool isExtend,
    int? currentPlanId,
    required VoidCallback onSuccess,
  }) {
    return showDialog(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => SubscribeSheet(
        deviceId: deviceId,
        isExtend: isExtend,
        currentPlanId: currentPlanId,
        onSuccess: onSuccess,
      ),
    );
  }

  @override
  ConsumerState<SubscribeSheet> createState() => _SubscribeSheetState();
}

class _SubscribeSheetState extends ConsumerState<SubscribeSheet> {
  int? _selectedPlanId;
  String? _slipBase64;
  String? _slipName;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.isExtend && widget.currentPlanId != null) {
      _selectedPlanId = widget.currentPlanId;
    }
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

  Future<void> _submit() async {
    if (_selectedPlanId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a plan')));
      return;
    }
    if (_slipBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload your bank slip')));
      return;
    }
    setState(() => _submitting = true);
    try {
      if (widget.isExtend) {
        await extendDevice(
          deviceId: widget.deviceId,
          planId: _selectedPlanId!,
          bankSlipData: _slipBase64!,
          bankSlipName: _slipName ?? 'slip',
        );
      } else {
        await subscribeDevice(
          deviceId: widget.deviceId,
          planId: _selectedPlanId!,
          bankSlipData: _slipBase64!,
          bankSlipName: _slipName ?? 'slip',
        );
      }
      widget.onSuccess();
      if (mounted) Navigator.of(context).pop();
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
    final title = widget.isExtend ? 'Extend Subscription' : 'Subscribe';

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Select a plan and upload your bank slip. Your device will be '
                'active instantly and an admin will review your payment.',
                style: TextStyle(
                    fontSize: 12,
                    color: AppColors.text2,
                    fontFamily: 'Inter'),
              ),
              const SizedBox(height: 20),

              // Plans
              Text(
                widget.isExtend ? 'Current Package' : 'Plan',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text3,
                    letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              plansAsync.when(
                loading: () => const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.accent)),
                error: (e, _) => Text('Failed to load plans: $e',
                    style: const TextStyle(color: AppColors.red)),
                data: (plans) {
                  final visible = (widget.isExtend &&
                          widget.currentPlanId != null)
                      ? plans.where((p) => p.id == widget.currentPlanId).toList()
                      : plans;
                  return Column(
                    children: visible.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _PlanTile(
                            plan: p,
                            selected: _selectedPlanId == p.id,
                            onTap: widget.isExtend
                                ? null // locked when extending
                                : () => setState(() => _selectedPlanId = p.id),
                          ),
                        )).toList(),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Bank details
              const Text('Bank Transfer Details',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text3,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bg3,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    _BankDetailRow('Bank', 'Commercial Bank', false),
                    _BankDetailRow('Account Name', 'D R Udara', false),
                    _BankDetailRow('Account No.', '8270070743', true),
                    _BankDetailRow('Branch', 'Galle City Branch', false),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bank slip
              const Text('Bank Slip',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: AppColors.text3, letterSpacing: 0.5)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickSlip,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.bg3,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _slipBase64 != null
                          ? AppColors.green
                          : AppColors.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _slipBase64 != null
                            ? Icons.check_circle_outline
                            : Icons.upload_file_outlined,
                        color: _slipBase64 != null
                            ? AppColors.green
                            : AppColors.text3,
                        size: 28,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _slipName ?? 'Tap to upload image or PDF',
                        style: TextStyle(
                          fontSize: 12,
                          color: _slipBase64 != null
                              ? AppColors.green
                              : AppColors.text2,
                          fontFamily: 'Inter',
                        ),
                      ),
                      if (_slipBase64 != null) ...[
                        const SizedBox(height: 4),
                        const Text('Tap to change',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.text3,
                                fontFamily: 'Inter')),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent2,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(
                          title,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final DevicePlanModel plan;
  final bool selected;
  final VoidCallback? onTap;

  const _PlanTile(
      {required this.plan, required this.selected, required this.onTap});

  Color get _categoryColor {
    switch (plan.category) {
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

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: NxCard(
          borderColor: selected ? AppColors.accent2 : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selected
                          ? AppColors.accent2
                          : AppColors.border,
                      width: 2),
                  color: selected ? AppColors.accent2 : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.check, size: 11, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.name,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        _MiniTag(plan.category, _categoryColor, filled: true),
                        if (plan.provider != null &&
                            plan.provider!.isNotEmpty)
                          _MiniTag(plan.provider!, AppColors.text2,
                              filled: false),
                        _MiniTag(
                          plan.isAuto ? 'Auto' : 'Manual',
                          plan.isAuto ? AppColors.green : AppColors.amber,
                          filled: false,
                        ),
                      ],
                    ),
                    if (plan.description != null) ...[
                      const SizedBox(height: 3),
                      Text(plan.description!,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.text2,
                              fontFamily: 'Inter')),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('LKR ${plan.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent2)),
                  Text('${plan.durationDays} days',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.text3,
                          fontFamily: 'Inter')),
                ],
              ),
            ],
          ),
        ),
      );
}

class _MiniTag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _MiniTag(this.text, this.color, {required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: filled ? null : Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: filled ? Colors.white : color,
            letterSpacing: 0.3,
          ),
        ),
      );
}

class _BankDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _BankDetailRow(this.label, this.value, this.highlight);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.text3)),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight ? AppColors.accent2 : AppColors.text,
                fontFamily: highlight ? 'monospace' : null,
              ),
            ),
          ],
        ),
      );
}
