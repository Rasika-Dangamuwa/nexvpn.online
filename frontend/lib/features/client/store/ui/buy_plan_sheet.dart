// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/models/device_plan_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../../../client/devices/providers/device_provider.dart';

class BuyPlanSheet extends ConsumerStatefulWidget {
  final DevicePlanModel plan;

  const BuyPlanSheet({super.key, required this.plan});

  static Future<void> show(BuildContext context, DevicePlanModel plan) {
    return showDialog(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => BuyPlanSheet(plan: plan),
    );
  }

  @override
  ConsumerState<BuyPlanSheet> createState() => _BuyPlanSheetState();
}

class _BuyPlanSheetState extends ConsumerState<BuyPlanSheet> {
  DeviceModel? _selectedDevice;
  String? _slipBase64;
  String? _slipName;
  bool _submitting = false;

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

  Future<void> _submit(List<DeviceModel> devices) async {
    if (_selectedDevice == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a device')));
      return;
    }
    if (_slipBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload your bank slip')));
      return;
    }

    setState(() => _submitting = true);
    try {
      final d = _selectedDevice!;
      final isExtend = d.paymentStatus == 'confirmed' || d.paymentStatus == 'pending';
      if (isExtend) {
        await extendDevice(
          deviceId: d.id,
          planId: widget.plan.id,
          bankSlipData: _slipBase64!,
          bankSlipName: _slipName ?? 'slip',
        );
      } else {
        await subscribeDevice(
          deviceId: d.id,
          planId: widget.plan.id,
          bankSlipData: _slipBase64!,
          bankSlipName: _slipName ?? 'slip',
        );
      }
      ref.refresh(devicesProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isExtend
              ? 'Extended! Payment pending admin review.'
              : 'Subscribed! Device is active, payment pending review.'),
          backgroundColor: AppColors.green,
        ));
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
    final devicesAsync = ref.watch(devicesProvider);

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.plan.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _BuyTag(
                              widget.plan.category,
                              _categoryColor(widget.plan.category),
                              filled: true,
                            ),
                            if (widget.plan.provider != null &&
                                widget.plan.provider!.isNotEmpty)
                              _BuyTag(widget.plan.provider!, AppColors.text2,
                                  filled: false),
                            _BuyTag(
                              widget.plan.isAuto ? 'Auto' : 'Manual',
                              widget.plan.isAuto
                                  ? AppColors.green
                                  : AppColors.amber,
                              filled: false,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'LKR ${widget.plan.price.toStringAsFixed(0)} · ${widget.plan.durationDays} days',
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.accent2,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              if (widget.plan.description != null) ...[
                const SizedBox(height: 4),
                Text(widget.plan.description!,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.text2,
                        fontFamily: 'Inter')),
              ],
              const Divider(height: 28),

              // Device selector
              const Text('Select Device',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text3,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              devicesAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.accent)),
                error: (e, _) => Text('Failed to load devices: $e',
                    style: const TextStyle(color: AppColors.red)),
                data: (devices) {
                  if (devices.isEmpty) {
                    return const Text(
                      'You have no devices. Add a device first from My VPNs.',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.text2,
                          fontFamily: 'Inter'),
                    );
                  }
                  return Column(
                    children: devices
                        .map((d) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _DeviceTile(
                                device: d,
                                selected: _selectedDevice?.id == d.id,
                                onTap: () =>
                                    setState(() => _selectedDevice = d),
                              ),
                            ))
                        .toList(),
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
                    _BankRow('Bank', 'Commercial Bank', false),
                    _BankRow('Account Name', 'D R Udara', false),
                    _BankRow('Account No.', '8270070743', true),
                    _BankRow('Branch', 'Galle City Branch', false),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bank slip upload
              const Text('Bank Slip',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text3,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickSlip,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.bg3,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: _slipBase64 != null
                            ? AppColors.green
                            : AppColors.border),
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
                                fontSize: 11,
                                color: AppColors.text3,
                                fontFamily: 'Inter')),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Make the bank transfer and upload the screenshot as proof. Your device will be activated instantly and payment will be confirmed by admin.',
                style: TextStyle(
                    fontSize: 11,
                    color: AppColors.text3,
                    fontFamily: 'Inter'),
              ),
              const SizedBox(height: 24),

              // Submit button
              devicesAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (devices) => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent2,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _submitting ? null : () => _submit(devices),
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(
                            _selectedDevice != null &&
                                    (_selectedDevice!.paymentStatus ==
                                            'confirmed' ||
                                        _selectedDevice!.paymentStatus ==
                                            'pending')
                                ? 'Extend Subscription'
                                : 'Buy Now',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14),
                          ),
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

class _DeviceTile extends StatelessWidget {
  final DeviceModel device;
  final bool selected;
  final VoidCallback onTap;

  const _DeviceTile(
      {required this.device, required this.selected, required this.onTap});

  Color get _statusColor {
    switch (device.paymentStatus) {
      case 'confirmed':
        return AppColors.green;
      case 'pending':
        return const Color(0xFFFF8C00);
      case 'rejected':
        return AppColors.red;
      default:
        return AppColors.text3;
    }
  }

  String get _statusLabel {
    switch (device.paymentStatus) {
      case 'confirmed':
        return 'Active';
      case 'pending':
        return 'Pending';
      case 'rejected':
        return 'Suspended';
      default:
        return 'No sub';
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: NxCard(
          borderColor: selected ? AppColors.accent2 : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selected ? AppColors.accent2 : AppColors.border,
                      width: 2),
                  color:
                      selected ? AppColors.accent2 : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.check, size: 11, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 12),
              Text(device.serverFlag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(device.name,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(_statusLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _statusColor)),
              ),
            ],
          ),
        ),
      );
}

Color _categoryColor(String category) {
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

class _BankRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _BankRow(this.label, this.value, this.highlight);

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

class _BuyTag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _BuyTag(this.text, this.color, {required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
